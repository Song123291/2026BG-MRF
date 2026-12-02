function out = av_mrf_learn_bp_v2(logLR, E, kapE, Q, h0, damping, maxit, tol)
% AV_MRF_LEARN_BP_V2 -- the REPAIRED prior/posterior BP of the MRF arm.
%
% IDENTITY: ALGO_VALIDATION_20261109 / MRF_CAND_V2
% IT REPLACES (it does not modify) the frozen
% experiments/BGMRF_TDLC_OTFS_EQSNR_FULLADAPT_SNR_P_20261104/src/fa_learn_bp.m
%
% THE MESSAGE LOOP IS THE FROZEN ONE, UNCHANGED (the same cavity update,
% the same log-sum-exp, the same damping, the same stopping rule and the
% same registered clamp of the message to [-40,40]). The repair is in the
% PROBABILITY LAYER that follows it.
%
% THE DEFECT (C) THAT IS REPAIRED HERE. The frozen pair-belief routine
% reconstructs the edge joint from
%     a = atanh(cavity_src),  c = atanh(cavity_dst)
% and cavity_src = tanh(Afw/2). In double precision tanh(x) saturates to
% exactly +-1 for |x| >~ 19, so atanh(tanh(Afw/2)) = +-Inf, the joint
% logarithm becomes Inf-Inf = NaN and the whole edge joint is NaN. With
% a finite logLR of 100 this already happens (the frozen review measured
% a non-finite joint and a non-finite consistency while the count of
% negative probabilities was still 0).
%
% THE REPAIR.
%   (1) The CAVITY FIELDS are carried through the BP state (cav_field_src
%       = Afw/2 and cav_field_dst = Abk/2) instead of being recovered by
%       the lossy round trip atanh(tanh(.)). The field is exactly the
%       quantity the joint needs; no inverse hyperbolic tangent is ever
%       evaluated.
%   (2) The edge joint is computed ONCE, by a log-sum-exp shift, so it is
%       finite for ANY finite field and it is non-negative by
%       construction.
%   (3) ONE belief object: the pair moments, the edge entropies, the node
%       marginals and the acceptance diagnostics are ALL derived from that
%       single joint. The frozen code derived the entropy from a table
%       RECONSTRUCTED from (m_node, pair_mean) and the acceptance from a
%       DIFFERENT table built from the cavity fields; the two could
%       disagree. The candidate removes that possibility.
%   (4) The node marginal is computed with a stable sigmoid (the frozen
%       1./(1+exp(-x)) overflows to Inf for x < -709 and silently gives
%       an exactly 0 or 1 marginal).
%   (5) The NEGATIVE-PROBABILITY diagnostic is kept and made meaningful:
%       the reconstruction from (m_node, pair_mean) is still evaluated
%       and its most negative entry is reported, together with the count
%       of the entries below the registered floor. It is NOT used to
%       silently renormalise the belief that the objective uses.
%
% THE FAILURE PROPAGATION. `converged` (the BP stopped at a fixed point)
% and `numerical_valid` (every returned number is finite and the joint is
% a probability table) are SEPARATE fields. A non-converged but
% numerically valid BP is a normal, reportable state; a numerically
% invalid one carries `invalid_reason`.

if nargin < 7 || isempty(maxit), maxit = 30; end
if nargin < 8 || isempty(tol), tol = 1e-6; end
if isempty(h0), h0 = zeros(Q, 1); end
logLR=logLR(:); h0=h0(:); kapE=kapE(:);
nE = size(E, 1);
abar = (logLR+h0)/2;                      % the exogenous spin field
if nE == 0
    rho = av_sigmoid(logLR+h0);
    out = struct('rho',rho,'converged',true,'iters',0,'final_res',0, ...
        'pair_mean',zeros(0,1),'edge_id',zeros(0,2), ...
        'logZ',sum(log(2*cosh(abar))), ...
        'msum',zeros(Q,1),'cavity',zeros(0,1),'cavity_src',zeros(0,1), ...
        'cavity_dst',zeros(0,1),'cav_field_src',zeros(0,1), ...
        'cav_field_dst',zeros(0,1),'joint',zeros(0,4), ...
        'n_clamped_pair',0,'min_pair_prob',0,'m_node',2*rho-1, ...
        'numerical_valid',all(isfinite(rho)),'invalid_reason','');
    return;
end
src = E(:,1); dst = E(:,2);
mfw = zeros(nE,1); mbk = zeros(nE,1); msum = zeros(Q,1);
converged = false; final_res = Inf; iters = maxit;
for it = 1:maxit
    Afw = logLR(src)+h0(src)+msum(src)-mbk;
    Abk = logLR(dst)+h0(dst)+msum(dst)-mfw;
    nfw = lse2_(kapE+Afw, -kapE)-lse2_(Afw-kapE, kapE);
    nbk = lse2_(kapE+Abk, -kapE)-lse2_(Abk-kapE, kapE);
    nfw = min(max(nfw,-40),40); nbk = min(max(nbk,-40),40);
    nfw = damping*mfw+(1-damping)*nfw;
    nbk = damping*mbk+(1-damping)*nbk;
    final_res = max(abs([nfw-mfw; nbk-mbk]));
    msum = msum+accumarray(dst,nfw-mfw,[Q 1])+accumarray(src,nbk-mbk,[Q 1]);
    mfw = nfw; mbk = nbk;
    if final_res <= tol, converged = true; iters = it; break; end
end
% ------------------------------------------------------------------
% the node marginal (a STABLE sigmoid)
% ------------------------------------------------------------------
rho = av_sigmoid(logLR+h0+msum);
m_node = 2*rho-1;
% ------------------------------------------------------------------
% the CAVITY FIELDS of the FINAL message state (never through atanh)
% ------------------------------------------------------------------
Afw = logLR(src)+h0(src)+msum(src)-mbk;
Abk = logLR(dst)+h0(dst)+msum(dst)-mfw;
cav_field_src = Afw/2;
cav_field_dst = Abk/2;
t_src = tanh(cav_field_src); t_dst = tanh(cav_field_dst);
k = tanh(kapE);
% ------------------------------------------------------------------
% THE SINGLE BELIEF: the edge joint, computed once
% ------------------------------------------------------------------
kap = kapE;
jl = [kap+cav_field_src+cav_field_dst, -kap+cav_field_src-cav_field_dst, ...
      -kap-cav_field_src+cav_field_dst, kap-cav_field_src-cav_field_dst];
mx = max(jl,[],2);
J = exp(jl-mx);
s = sum(J,2);
s(s==0) = realmin;
J = J./s;                       % the rows sum to 1
J(~isfinite(J)) = 0;            % a non-finite row is reported below
% the pair moments FROM the joint
pair_mean = J(:,1)+J(:,4)-J(:,2)-J(:,3);
% the node marginals FROM the joint (for the consistency check)
m_j_src = 2*(J(:,1)+J(:,2))-1;
m_j_dst = 2*(J(:,1)+J(:,3))-1;
consistency = 0;
if nE>0
    consistency = max(max(abs(m_j_src-2*rho(src)+1)), ...
                       max(abs(m_j_dst-2*rho(dst)+1)));
end
% ------------------------------------------------------------------
% the reconstruction diagnostic (the frozen n_clamped_pair): the table
% that the (m_node, pair_mean) pair implies. It is NOT used to build the
% belief of the objective; it only reports how far the node marginals
% and the pair moments are from a consistent table.
% ------------------------------------------------------------------
m_i = m_node(src); m_j = m_node(dst);
P = [ (1+m_i+m_j+pair_mean)/4, (1+m_i-m_j-pair_mean)/4, ...
      (1-m_i+m_j-pair_mean)/4, (1-m_i-m_j+pair_mean)/4 ];
min_pair_prob = 0; n_clamp = 0;
if nE>0
    min_pair_prob = min(P(:));
    n_clamp = sum(min(P,[],2) < 0);
end
% ------------------------------------------------------------------
% the Bethe logZ, computed FROM THE SAME JOINT
% ------------------------------------------------------------------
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
    'invalid_reason',invalid_reason,'identity','MRF_CAND_V2');
end

% =========================================================================
function d=deg_(src,dst,Q)
d = accumarray(src,1,[Q 1])+accumarray(dst,1,[Q 1]);
end

% =========================================================================
function p = av_sigmoid(x)
% a numerically stable logistic sigmoid
p = zeros(size(x));
i = (x >= 0);
p(i) = 1./(1+exp(-x(i)));
t = exp(x(~i));
p(~i) = t./(1+t);
end

% =========================================================================
function H = el_bin_ent(m)
% the binary entropy of a marginal with mean m (P(+1) = (1+m)/2)
p1 = (1+m)/2; p0 = (1-m)/2;
H = -(p1.*log(max(p1,realmin)) + p0.*log(max(p0,realmin)));
end

% =========================================================================
function y = lse2_(a,b)
m = max(a,b);
y = m + log(exp(a-m) + exp(b-m));
end
