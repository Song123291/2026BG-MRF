function out = v3_pc_arm(Y, A, sigma2, cfg)
% V3_PC_ARM -- THE PC ARM OF THE V3 ROUND.
%
% IDENTITY: CONTINUOUS_REPAIR_V3_20261110 / PC
%
% THE 2 x 2 FACTORIAL (THE E STEP AND THE M STEP ARE INDEPENDENT):
%   E STEP
%     'uamp'   THE PRODUCTION APPROXIMATION: the conjugate combination of
%              the per-coordinate prior variance 1/eta with the UAMP
%              extrinsic message (q_hat, vq).
%     'exact'  THE EXACT POSTERIOR OF THE DECLARED MODEL
%              (v3_pc_exact_estep.m, WITH THE CORRECTED MARGINAL
%              VARIANCES).
%   M STEP
%     'frozen' THE PRODUCTION UPDATE  alpha_j = 2/(0.5*(C*e)_j + b)  WITH
%              THE REGISTERED b = 0.01. **THIS IS THE MAIN CONTROL.**
%     'exact'  THE EXACT M STEP ON THE DECLARED COMPLETE-DATA OBJECTIVE
%              Q_c (v3_pc_mstep.m), WITH THE SAME b, THE SAME
%              NORMALISATION AND THE SAME INITIALISATION.
%
% ANY CHANGE OF b, OF THE NORMALISATION OR OF THE INITIALISATION IS A
% **SEPARATE VERSION** AND IS NOT ONE OF THESE FOUR CELLS.
%
% THE MODEL IS DEFINED IN v3_pc_model.m AND IS THE ONLY MODEL USED.
%
% THE INPUT CONTRACT: THE ESTIMATOR READS ONLY {Y, A, sigma2} PLUS THE
% CONFIGURATION. THE TRUTH, THE SUPPORT AND THE NMSE ARE NEVER INPUTS.
%
% THE BUDGET ENDPOINTS ARE READ OFF **ONE** LONG TRAJECTORY: no prefix is
% ever re-run, so the 30 / 100 / 300 / 1000 / 3000 endpoints are points
% of the same trajectory.
if nargin < 4 || isempty(cfg), cfg = struct(); end
if ~isfield(cfg,'Tmax'),         cfg.Tmax = 30; end
if ~isfield(cfg,'beta'),         cfg.beta = 0.5; end
if ~isfield(cfg,'b'),            cfg.b = 0.01; end
if ~isfield(cfg,'nD'),           cfg.nD = 40; end
if ~isfield(cfg,'a'),            cfg.a = 1; end
if ~isfield(cfg,'estep'),        cfg.estep = 'uamp'; end
if ~isfield(cfg,'mstep'),        cfg.mstep = 'frozen'; end
if ~isfield(cfg,'save_at'),      cfg.save_at = []; end
if ~isfield(cfg,'evidence'),     cfg.evidence = true; end
if ~isfield(cfg,'mstep_sweeps'), cfg.mstep_sweeps = 200; end
if ~isfield(cfg,'mstep_tol'),    cfg.mstep_tol = 1e-13; end
if ~isfield(cfg,'alpha0'),       cfg.alpha0 = []; end

assert(any(strcmp(cfg.estep,{'uamp','exact'})), 'V3:ARM_ESTEP', ...
    'the E step mode must be ''uamp'' or ''exact''');
assert(any(strcmp(cfg.mstep,{'frozen','exact'})), 'V3:ARM_MSTEP', ...
    'the M step mode must be ''frozen'' or ''exact''');
assert(isscalar(cfg.Tmax) && cfg.Tmax==fix(cfg.Tmax) && cfg.Tmax>=1, 'V3:ARM_BUDGET', ...
    'Tmax must be a positive integer');

Q = size(A,2); P = size(Y,1);
ybar = mean(Y,2);
tau_eff = sigma2 / size(Y,2);
pm = struct('beta',cfg.beta,'nD',cfg.nD,'a',cfg.a,'b',cfg.b);

% ---- the UAMP transform (ONCE) -------------------------------------------
[U,S,~] = svd(A);
R = U'*ybar;
Al = U'*A;
lambda = real(diag(S*S'));
% ---- the pre-computed quantities of the EXACT posterior (ONCE) -----------
info = struct('AtA',A'*A,'Aty',A'*ybar);

% ---- the state ------------------------------------------------------------
if ~isempty(cfg.alpha0)
    alpha = cfg.alpha0(:);
    assert(numel(alpha)==Q && all(alpha>0) && all(isfinite(alpha)), 'V3:ARM_ALPHA0', ...
        'alpha0 must be a positive finite vector of length Q');
else
    alpha = ones(Q,1);            % THE PRODUCTION INITIALISATION
end
h_hat = zeros(Q,1); vh = 1; g = zeros(P,1);
h_prev = h_hat; v_prev = zeros(Q,1);

T = cfg.Tmax;
relh = nan(T,1); relp = nan(T,1); relv = nan(T,1);
res_data = nan(T,1);         % the normalised data misfit ||A*mu-y||^2/(P*tau)
logev = nan(T,1);            % THE EXACT MARGINAL EVIDENCE OF THE MODEL
logjoint = nan(T,1);         % THE **JOINT** log posterior (the EM objective)
qc_in = nan(T,1); qc_out = nan(T,1);
kkt = nan(T,1);              % the Fisher KKT residual of the M step
support_pr = nan(T,1);
sig_energy = nan(T,1); prior_energy = nan(T,1);
alpha_mean = nan(T,1); alpha_max = nan(T,1); eta_mean = nan(T,1);
mstep_sweeps = nan(T,1); mstep_maxrel = nan(T,1); mstep_qdec = nan(T,1);
save_at = unique([cfg.save_at(:)' T]);
S_out = {}; save_idx = [];
stop_reason = 'fixed-budget-end';

t0 = tic;
for t = 1:T
    % ---- the E step --------------------------------------------------------
    if strcmp(cfg.estep,'exact')
        m = v3_pc_model(alpha, A, ybar, tau_eff, info, pm);
        mu_i = m.mu; var_i = m.var; eta_eff = m.eta;
    else
        am = [zeros(cfg.nD,1); alpha(1:end-cfg.nD)];
        ap = [alpha(cfg.nD+1:end); zeros(cfg.nD,1)];
        eta_eff = alpha + cfg.beta*(am + ap);
        oU = uamp_likelihood_paper_local(R, Al, lambda, h_hat, vh, tau_eff, ...
            struct('mode','faithful','g_init',g));
        g = oU.g; q_hat = oU.q_hat; vq = oU.vq;
        s_i = 1 ./ eta_eff;
        var_i = s_i .* vq ./ (s_i + vq);
        mu_i = (s_i ./ (s_i + vq)) .* q_hat;
    end
    h_hat = mu_i;
    eh2 = abs(mu_i).^2 + var_i;

    % ---- the M step --------------------------------------------------------
    if strcmp(cfg.mstep,'frozen')
        am_b = [zeros(cfg.nD,1); eh2(1:end-cfg.nD)];
        ap_b = [eh2(cfg.nD+1:end); zeros(cfg.nD,1)];
        wsum = eh2 + cfg.beta*(am_b + ap_b);
        alpha_new = 2 ./ (0.5 * wsum + cfg.b);
        q_before = NaN; q_after = NaN; nsw = NaN; maxrel = NaN; qdec = NaN;
        % THE KKT RESIDUAL OF THE **FROZEN** UPDATE (it is NOT an M step of
        % the declared model, so the residual is expected to be LARGE; it
        % is recorded as the MEASURE OF HOW FAR THE FROZEN UPDATE IS FROM
        % THE DECLARED MODEL'S STATIONARY POINT).
        rk = v3_pc_grad_res(alpha_new, ...
            alpha_new + cfg.beta*([zeros(cfg.nD,1); alpha_new(1:end-cfg.nD)] ...
            + [alpha_new(cfg.nD+1:end); zeros(cfg.nD,1)]), ...
            eh2, cfg.a, cfg.b, cfg.beta, cfg.nD, 0);
        kkt(t) = rk(1);
    else
        [alpha_new, q_before, q_after, nsw, minfo] = v3_pc_mstep(alpha, eh2, ...
            cfg.a, cfg.b, cfg.beta, cfg.nD, cfg.mstep_sweeps, cfg.mstep_tol);
        maxrel = minfo.max_rel_step; qdec = double(minfo.q_decrease);
        % THE INDEPENDENT KKT RESIDUAL (THE FISHER IDENTITY)
        eta_new = alpha_new + cfg.beta*([zeros(cfg.nD,1); alpha_new(1:end-cfg.nD)] ...
            + [alpha_new(cfg.nD+1:end); zeros(cfg.nD,1)]);
        rk = v3_pc_grad_res(alpha_new, eta_new, eh2, cfg.a, cfg.b, cfg.beta, ...
            cfg.nD, q_after);
        kkt(t) = rk(1);
    end


    % ---- the relative changes ---------------------------------------------
    if t>1
        relh(t) = norm(h_hat-h_prev)/max(norm(h_prev),eps);
        relp(t) = norm(alpha_new-alpha)/max(norm(alpha),eps);
        relv(t) = norm(var_i-v_prev)/max(norm(v_prev),eps);
    end
    res_data(t) = norm(A*mu_i-ybar)^2/(P*tau_eff);
    % ---- THE EXACT MARGINAL EVIDENCE AT THE alpha THAT WAS USED -----------
    % IT IS A FUNCTION OF alpha ALONE, SO IT IS COMPARABLE ACROSS ALL THE
    % ARMS AND IT IS THE ACCEPTANCE QUANTITY OF A TRUE EM.
    if cfg.evidence
        me = v3_pc_model(alpha, A, ybar, tau_eff, info, pm);
        logev(t) = me.logev;
        logjoint(t) = me.logjoint;
    end
    qc_in(t) = q_before; qc_out(t) = q_after;
    mstep_sweeps(t) = nsw; mstep_maxrel(t) = maxrel; mstep_qdec(t) = qdec;
    sa = alpha_new;
    support_pr(t) = (sum(sa)^2)/max(sum(sa.^2),eps);
    sig_energy(t) = sum(abs(mu_i).^2);
    prior_energy(t) = sum(1 ./ max(eta_eff,realmin));
    alpha_mean(t) = mean(sa); alpha_max(t) = max(sa);
    eta_mean(t) = mean(eta_eff);

    if any(save_at==t)
        save_idx(end+1) = find(save_at==t,1); %#ok<AGROW>
        S_out{end+1} = struct('alpha',sa,'mu',mu_i,'e',eh2,'eta',eta_eff, ...
            'relh',relh(t),'alpha_mean',alpha_mean(t),'alpha_max',alpha_max(t), ...
            'res_data',res_data(t),'qc_out',qc_out(t),'kkt',kkt(t), ...
            'support_pr',support_pr(t),'sig_energy',sig_energy(t), ...
            'logev',logev(t));
    end

    alpha = alpha_new;
    vh = mean(var_i);
    h_prev = h_hat; v_prev = var_i;
    assert(all(isfinite(h_hat)) && all(isfinite(alpha)) && all(alpha>0) && isfinite(vh), ...
        'V3:ARM_NONFINITE','a nonfinite posterior or hyper-parameter');
end
cost = toc(t0);

out = struct();
out.h_hat = h_hat; out.alpha = alpha; out.iters = T; out.cost = cost;
out.stop_reason = stop_reason;
out.identity = sprintf('V3_PC/%s+%s [b=%g, beta=%g, nD=%d, a=%g, Tmax=%d]', ...
    cfg.estep, cfg.mstep, cfg.b, cfg.beta, cfg.nD, cfg.a, T);
out.config_used = cfg;
out.traj = struct('relh',relh,'relp',relp,'relv',relv,'res_data',res_data, ...
    'qc_in',qc_in,'qc_out',qc_out,'kkt',kkt,'logev',logev,'logjoint',logjoint, ...
    'mstep_sweeps',mstep_sweeps,'mstep_maxrel',mstep_maxrel,'mstep_qdec',mstep_qdec, ...
    'support_pr',support_pr,'sig_energy',sig_energy,'prior_energy',prior_energy, ...
    'alpha_mean',alpha_mean,'alpha_max',alpha_max,'eta_mean',eta_mean);
out.saved = S_out;
out.saved_at = save_at(save_idx);
out.numerical_valid = all(isfinite(h_hat)) && all(isfinite(alpha)) && all(alpha>0);
out.tau_eff = tau_eff;
end
