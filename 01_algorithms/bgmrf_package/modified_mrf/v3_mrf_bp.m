function out = v3_mrf_bp(logLR, E, kapE, Q, h0, damping, maxit, tol, opts)
% V3_MRF_BP -- THE INNER (PRIOR AND POSTERIOR) BP, INSTRUMENTED, WITH
% THE REGISTERED SOLVER-PATH OPTIONS.
%
% IDENTITY: CONTINUOUS_REPAIR_V3_20261110 / MRF
%
% IT IS A FAITHFUL COPY OF THE MESSAGE LOOP AND THE BELIEF LAYER OF
% av_mrf_learn_bp_v2 (THE VALIDATION ROUND'S REPAIRED BP). **THE MESSAGE
% MAP, THE CLAMP, THE DAMPING SEMANTICS AND THE BELIEF LAYER ARE
% UNCHANGED**, SO THE FIXED POINT OF THE BP IS UNCHANGED. WHAT IS ADDED
% IS (a) AN INSTRUMENT AND (b) THREE **SOLVER-PATH** OPTIONS, EACH OF
% WHICH IS REGISTERED AND LABELLED:
%
%   opts.warm_mfw, opts.warm_mbk   THE MESSAGE WARM START: THE PREVIOUS
%        ROUND'S MESSAGES ARE USED AS THE INITIAL POINT INSTEAD OF ZERO.
%        **THIS CHANGES ONLY THE INITIAL POINT, NOT THE MAP** (THE
%        FIXED POINT OF THE MESSAGE MAP IS THE SAME).
%   opts.rel_tol   THE RELATIVE STOPPING CRITERION:
%        converged  <=>  final_res <= max(tol, rel_tol*SCALE), WITH
%        SCALE = max(1, max|message|). **THIS CHANGES ONLY WHEN THE
%        ITERATION STOPS, NOT WHERE IT STOPS.**
%   opts.record    THE RESIDUAL TRAJECTORY (THE INSTRUMENT).
%
% NONE OF THE THREE CHANGES THE OBJECTIVE, THE TARGET DISTRIBUTION OR
% THE FIXED POINT. THE V3 REPORT MUST SAY SO EXPLICITLY, BECAUSE THAT IS
% THE DIFFERENCE BETWEEN "A SOLVER REPAIR" AND "A MODEL CHANGE".
%
% THE DAMPING SEMANTICS (CARRIED FROM THE VALIDATION ROUND, KEPT
% UNCHANGED): `nfw = damping*mfw + (1-damping)*nfw` IS A **RETENTION**
% FACTOR OF THE OLD MESSAGE, NOT A STEP SIZE: damping = 1 MEANS "DO NOT
% MOVE THE MESSAGE AT ALL". THE V3 REPORT MUST NOT CALL IT A STEP SIZE.
if nargin < 7 || isempty(maxit), maxit = 30; end
if nargin < 8 || isempty(tol), tol = 1e-6; end
if nargin < 9 || isempty(opts), opts = struct(); end
if ~isfield(opts,'warm_mfw'), opts.warm_mfw = []; end
if ~isfield(opts,'warm_mbk'), opts.warm_mbk = []; end
if ~isfield(opts,'rel_tol'), opts.rel_tol = 0; end
if ~isfield(opts,'record'), opts.record = false; end
if isempty(h0), h0 = zeros(Q,1); end
logLR=logLR(:); h0=h0(:); kapE=kapE(:);
nE = size(E,1);
abar = (logLR+h0)/2;
if nE == 0
    rho = av_sigmoid(logLR+h0);
    out = struct('rho',rho,'converged',true,'iters',0,'final_res',0, ...
        'pair_mean',zeros(0,1),'edge_id',zeros(0,2), ...
        'logZ',sum(log(2*cosh(abar))), ...
        'msum',zeros(Q,1),'cavity',zeros(0,1),'cavity_src',zeros(0,1), ...
        'cavity_dst',zeros(0,1),'cav_field_src',zeros(0,1), ...
        'cav_field_dst',zeros(0,1),'joint',zeros(0,4), ...
        'n_clamped_pair',0,'min_pair_prob',0,'m_node',2*rho-1, ...
        'numerical_valid',all(isfinite(rho)),'invalid_reason','', ...
        'res_traj',zeros(0,1),'scale',0,'stop_rule','the absolute criterion');
    return;
end
src = E(:,1); dst = E(:,2);
mfw = zeros(nE,1); mbk = zeros(nE,1);
% ---- THE WARM START (A SOLVER-PATH OPTION) ------------------------------
n_warm = 0;
if ~isempty(opts.warm_mfw) && numel(opts.warm_mfw)==nE
    mfw = opts.warm_mfw(:); mbk = opts.warm_mbk(:); n_warm = 1;
end
msum = zeros(Q,1);
converged = false; final_res = Inf; iters = maxit;
res_traj = zeros(maxit,1);
scale = 0;
stop_rule = 'the absolute criterion';
for it = 1:maxit
    Afw = logLR(src)+h0(src)+msum(src)-mbk;
    Abk = logLR(dst)+h0(dst)+msum(dst)-mfw;
    nfw = lse2_(kapE+Afw, -kapE)-lse2_(Afw-kapE, kapE);
    nbk = lse2_(kapE+Abk, -kapE)-lse2_(Abk-kapE, kapE);
    nfw = min(max(nfw,-40),40); nbk = min(max(nbk,-40),40);
    nfw = damping*mfw+(1-damping)*nfw;
    nbk = damping*mbk+(1-damping)*nbk;
    final_res = max(abs([nfw-mfw; nbk-mbk]));
    res_traj(it) = final_res;
    msum = msum+accumarray(dst,nfw-mfw,[Q 1])+accumarray(src,nbk-mbk,[Q 1]);
    mfw = nfw; mbk = nbk;
    scale = max([1; abs(mfw); abs(mbk)]);
    if final_res <= tol
        converged = true; iters = it; break;
    end
    if opts.rel_tol>0 && final_res <= opts.rel_tol*scale
        converged = true; iters = it; stop_rule = 'the relative criterion'; break;
    end
end
if iters < maxit, res_traj = res_traj(1:iters); end
% ---- the node marginal (a STABLE sigmoid) -------------------------------
rho = av_sigmoid(logLR+h0+msum);
m_node = 2*rho-1;
% ---- the cavity fields of the FINAL message state ----------------------
Afw = logLR(src)+h0(src)+msum(src)-mbk;
Abk = logLR(dst)+h0(dst)+msum(dst)-mfw;
cav_field_src = Afw/2; cav_field_dst = Abk/2;
t_src = tanh(cav_field_src); t_dst = tanh(cav_field_dst);
k = tanh(kapE);
kap = kapE;
jl = [kap+cav_field_src+cav_field_dst, -kap+cav_field_src-cav_field_dst, ...
      -kap-cav_field_src+cav_field_dst, kap-cav_field_src-cav_field_dst];
mx = max(jl,[],2);
J = exp(jl-mx);
s = sum(J,2);
s(s==0) = realmin;
J = J./s;
J(~isfinite(J)) = 0;
pair_mean = J(:,1)+J(:,4)-J(:,2)-J(:,3);
m_j_src = 2*(J(:,1)+J(:,2))-1;
m_j_dst = 2*(J(:,1)+J(:,3))-1;
consistency = 0;
if nE>0
    consistency = max(max(abs(m_j_src-2*rho(src)+1)), ...
                       max(abs(m_j_dst-2*rho(dst)+1)));
end
m_i = m_node(src); m_j = m_node(dst);
P = [ (1+m_i+m_j+pair_mean)/4, (1+m_i-m_j-pair_mean)/4, ...
      (1-m_i+m_j-pair_mean)/4, (1-m_i-m_j+pair_mean)/4 ];
min_pair_prob = 0; n_clamp = 0;
if nE>0
    min_pair_prob = min(P(:));
    n_clamp = sum(min(P,[],2) < 0);
end
Hn = el_bin_ent(m_node);
He = -sum(J.*log(max(J,realmin)),2);
logZ = sum(abar.*m_node) + sum(kapE.*pair_mean) + sum(He) ...
    - sum((deg_(src,dst,Q)-1).*Hn);
numerical_valid = all(isfinite(rho)) && all(isfinite(J(:))) && ...
    all(isfinite(pair_mean)) && all(isfinite(logZ)) && ...
    all(abs(sum(J,2)-1) < 1e-9) && min(J(:)) >= -1e-12;
invalid_reason='';
if ~numerical_valid
    invalid_reason='a non-finite value, a non-normalised row or a negative joint entry';
end
out = struct('rho',rho,'converged',converged,'iters',iters,'final_res',final_res, ...
    'pair_mean',pair_mean,'edge_id',E,'logZ',logZ,'msum',msum, ...
    'cavity_src',t_src,'cavity_dst',t_dst, ...
    'cav_field_src',cav_field_src,'cav_field_dst',cav_field_dst, ...
    'joint',J,'n_clamped_pair',n_clamp,'min_pair_prob',min_pair_prob, ...
    'm_node',m_node,'numerical_valid',numerical_valid, ...
    'invalid_reason',invalid_reason,'identity','V3_MRF_BP', ...
    'res_traj',res_traj,'scale',scale,'stop_rule',stop_rule, ...
    'n_warm',n_warm,'mfw',mfw,'mbk',mbk);
end
% =========================================================================
function d=deg_(src,dst,Q)
d = accumarray(src,1,[Q 1])+accumarray(dst,1,[Q 1]);
end
% =========================================================================
function p = av_sigmoid(x)
p = zeros(size(x));
i = (x >= 0);
p(i) = 1./(1+exp(-x(i)));
t = exp(x(~i));
p(~i) = t./(1+t);
end
% =========================================================================
function H = el_bin_ent(m)
p1 = (1+m)/2; p0 = (1-m)/2;
H = -(p1.*log(max(p1,realmin)) + p0.*log(max(p0,realmin)));
end
% =========================================================================
function y = lse2_(a,b)
m = max(a,b);
y = m + log(exp(a-m) + exp(b-m));
end
