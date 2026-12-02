function out = tsr_pc_arm_repair(Y, A, sigma2, cfg)
% TSR_PC_ARM_REPAIR -- **THE REPAIRED PC-SBL ARM** (THIS ROUNDS OWN COPY).
%
% IDENTITY: TDLC_SIX_ARM_REPAIRED_RERUN_20261111 / EXT_BTSGM
% **THIS IS THE SIX-ARM ROUND's OWN COPY** OF THE V3 ROUND's PC ARM,
% WITH THE **REPAIR** ADDED (SEE THE COMMENTS BELOW). THE V3 ROUND's
% COPY IS LEFT **EXACTLY AS DELIVERED**, SO THE MAIN SIX-ARM ROUND's
% RESUME KEYS AND ITS DELIVERED ROWS ARE NOT TOUCHED AT ALL.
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
% THE PAPER's Eq (27) PRUNING (Fang, Shen, Li, Wang, "Pattern-Coupled
% Sparse Bayesian Learning for Recovery of Block-Sparse Signals", IEEE TSP
% 63(2), 2015, p.365): WHEN THE HYPERPARAMETER EXCEEDS THE THRESHOLD tau
% IT IS SET TO A SUFFICIENTLY LARGE VALUE (10^8). **THE DEFAULT IS OFF**
% (prune_tau = 0), SO EVERY PREVIOUS RESULT IS UNCHANGED.
if ~isfield(cfg,'prune_tau'),   cfg.prune_tau = 0; end
if ~isfield(cfg,'prune_val'),   cfg.prune_val = 1e8; end
% cfg.prune_decouple  1 (THE DEFAULT): THE PRUNED CELLS ARE EXCLUDED FROM
% THE COUPLING's MIXING. 0 REPRODUCES THE MEASURED COLLAPSE (FOR THE
% RECORD).
if ~isfield(cfg,'prune_decouple'), cfg.prune_decouple = 1; end
% cfg.b_rel  0 (THE DEFAULT): THE HYPERPRIOR's RATE IS THE ABSOLUTE
% CONSTANT cfg.b. **1 OR MORE**: THE RATE IS **RELATIVE TO THE DATA's OWN
% SECOND-MOMENT SCALE**, i.e. b_eff = cfg.b * cfg.b_rel * (THE MEAN OF THE
% POSTERIOR SECOND MOMENTS OVER THE GRID).
if ~isfield(cfg,'b_rel'),      cfg.b_rel = 0; end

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
% THE MASK OF THE PRUNED CELLS (Eq (27)). IT IS **MONOTONE**: A PRUNED
% CELL's ALPHA IS SET TO cfg.prune_val AND ITS SECOND MOMENT COLLAPSES,
% SO IT STAYS PRUNED.
pruned = false(Q,1);
% THE SECOND MOMENTS OF THE PREVIOUS ROUND: THEY SET THE **SCALE-RELATIVE**
% HYPERPRIOR's RATE (SEE cfg.b_rel BELOW). EMPTY AT ROUND 1, SO THE FIRST
% ROUND USES THE ABSOLUTE RATE.
eh2_prev = [];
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
    % ---- THE HYPERPRIOR's RATE --------------------------------------------
    % **WHY THE RATE MUST BE SCALE-RELATIVE (THE MEASURED MECHANISM)**:
    % THE PAPER's Eq (26) IS alpha_i = a/(0.5*omega_i + b) WITH b A
    % **DIMENSIONAL** CONSTANT (THE UNITS OF A PRECISION). ITS VALUE
    % 10^-4 IS MEANINGFUL **ONLY TOGETHER WITH THE SIGNAL AMPLITUDE SCALE
    % OF THE PAPER's SIMULATIONS**. THIS PROJECT's SIGNAL IS SCALED BY
    % THE GENERATOR (THE TOTAL POWER 1 SPREAD OVER Q = 840 CELLS), SO THE
    % PAPER's b, TRANSFERRED VERBATIM, IS FAR TOO LARGE FOR THIS SCALE.
    % THE MEASURED CONSEQUENCE: THE HYPERPRIOR's CEILING a/b IS HIT BY THE
    % OFF-SUPPORT CELLS (THE MEASURED OFF-SUPPORT alpha 17227 OF THE 20000
    % CEILING) WHILE THE PRESENT CELLS SIT AT 5883, SO THE PRECISION
    % FIELD's CONTRAST IS ONLY 3 AND THE PRIOR IS ABOUT 90 TIMES TOO
    % TIGHT ON THE PRESENT CELLS. THE REPAIR KEEPS THE PAPER's NUMBER
    % (b = 1e-4) AND MAKES IT **RELATIVE TO THE DATA's OWN SCALE**:
    %     b_eff = b * (THE MEAN OF THE POSTERIOR SECOND MOMENTS).
    % THE SENSITIVITY IS BROAD (MEASURED: b_eff IN [1e-8, 1e-5] GIVES
    % -28.6 TO -31.7 dB), SO THIS IS NOT A KNIFE-EDGE TUNING.
    if cfg.b_rel > 0 && ~isempty(eh2_prev)
        b_eff = cfg.b * cfg.b_rel * (sum(eh2_prev)/Q);
    else
        b_eff = cfg.b;
    end
    pm.b = b_eff;
    % ---- the E step --------------------------------------------------------
    if strcmp(cfg.estep,'exact')
        m = v3_pc_model(alpha, A, ybar, tau_eff, info, pm);
        mu_i = m.mu; var_i = m.var; eta_eff = m.eta;
    else
        am = [zeros(cfg.nD,1); alpha(1:end-cfg.nD)];
        ap = [alpha(cfg.nD+1:end); zeros(cfg.nD,1)];
        % **THE PRUNED CELLS ARE EXCLUDED FROM THE MIXING** (Eq (27) IN
        % THIS PROJECT's COUPLING). **WHY (THE MEASURED REASON)**: THE
        % COUPLING MIXES THE **PRECISIONS**, SO A NEIGHBOUR's CLAMP OF
        % 10^8 ENTERS THE PRIOR OF THE CELL NEXT TO IT AND IS MULTIPLIED
        % BY beta. MEASURED WITH THE CLAMP PROPAGATING: THE LEAKAGE FALLS
        % TO 4.060e-07 (FROM 2.746e-03, A FACTOR OF 676) BUT THE DATA
        % MISFIT RISES FROM 0.94 TO 83.9 AND THE PROJECTION ON THE TRUE
        % SUPPORT FALLS FROM 0.9724 TO 0.9002: THE CLAMP PROPAGATES ALONG
        % THE COUPLING AXIS, THE SECOND MOMENTS COLLAPSE, EVERY CELL THEN
        % EXCEEDS THE THRESHOLD, AND THE WHOLE GRID IS PRUNED. A PRUNED
        % CELL IS A STATEMENT ABOUT **ITSELF** ("THIS COEFFICIENT IS
        % ZERO"), SO ITS PRECISION MUST NOT BE AMPLIFIED INTO ITS
        % NEIGHBOURS' PRIORS.
        if cfg.prune_decouple
            am(pruned) = 0; ap(pruned) = 0;
        end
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
        alpha_new = 2 ./ (0.5 * wsum + b_eff);
        q_before = NaN; q_after = NaN; nsw = NaN; maxrel = NaN; qdec = NaN;
        % THE KKT RESIDUAL OF THE **FROZEN** UPDATE (it is NOT an M step of
        % the declared model, so the residual is expected to be LARGE; it
        % is recorded as the MEASURE OF HOW FAR THE FROZEN UPDATE IS FROM
        % THE DECLARED MODEL'S STATIONARY POINT).
        rk = v3_pc_grad_res(alpha_new, ...
            alpha_new + cfg.beta*([zeros(cfg.nD,1); alpha_new(1:end-cfg.nD)] ...
            + [alpha_new(cfg.nD+1:end); zeros(cfg.nD,1)]), ...
            eh2, cfg.a, b_eff, cfg.beta, cfg.nD, 0);
        kkt(t) = rk(1);
    else
        [alpha_new, q_before, q_after, nsw, minfo] = tsr_pc_mstep_repair(alpha, eh2, ...
            cfg.a, b_eff, cfg.beta, cfg.nD, cfg.mstep_sweeps, cfg.mstep_tol);
        maxrel = minfo.max_rel_step; qdec = double(minfo.q_decrease);
        % THE INDEPENDENT KKT RESIDUAL (THE FISHER IDENTITY)
        eta_new = alpha_new + cfg.beta*([zeros(cfg.nD,1); alpha_new(1:end-cfg.nD)] ...
            + [alpha_new(cfg.nD+1:end); zeros(cfg.nD,1)]);
        rk = v3_pc_grad_res(alpha_new, eta_new, eh2, cfg.a, b_eff, cfg.beta, ...
            cfg.nD, q_after);
        kkt(t) = rk(1);
    end

    % ---- THE PAPER's Eq (27) PRUNING --------------------------------------
    % WHY IT IS NEEDED (THE MEASURED MECHANISM, 2026-11-15): Eq (26) IS
    % alpha_i = a/(0.5*omega_i + b), SO THE HYPERPARAMETER CANNOT EXCEED
    % THE HYPERPRIOR's CEILING a/b (WITH a = 2 AND b = 1e-4 THAT IS 2e4).
    % THE PRIOR VARIANCE 1/eta THEREFORE KEEPS A **FLOOR** OF b/(2a) ON
    % EVERY CELL WHOSE SECOND MOMENT VANISHES, AND THAT FLOOR IS THE
    % LEAKAGE INTO THE ZERO CELLS: MEASURED, THE LEAKAGE IS 2.746e-3 WITH
    % THE CEILING ACTIVE AND 3.568e-5 WITH THE CEILING REMOVED.
    % THE PAPER NOTICED THE SAME THING (Remark 2, p.365): "some coefficients
    % are reduced to small values (of order 10^-3) but will not keep
    % decreasing and reach machine precision", AND REPLACED Eq (26) BY
    % Eq (27), WHICH SETS THE HYPERPARAMETERS ABOVE tau TO 10^8.
    if cfg.prune_tau > 0
        newp = (alpha_new >= cfg.prune_tau);
        alpha_new(newp) = cfg.prune_val;
        pruned = pruned | newp;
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
    eh2_prev = eh2;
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
