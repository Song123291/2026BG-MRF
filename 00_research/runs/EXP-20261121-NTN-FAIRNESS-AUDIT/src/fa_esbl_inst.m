function out = fa_esbl_inst(Y, A, sigma2, cfg)
%FA_ESBL_INST -- THE E-SBL ARM, INSTRUMENTED FOR THE FAIRNESS AUDIT.
%
% IDENTITY: EXP-20261121-NTN-FAIRNESS-AUDIT
%
% THIS IS A **COPY** OF THE FROZEN ARM
%   current_program_r2/algorithms/nig_prior_uamp/fun5_nigprior_uamp_v2.m
% (sha256 eeb9b4afede0a5cc..., 3338 B; the file that the delivered rounds
% actually resolve on their path) WITH **ONE** ADDITION: THE PER-ROUND
% RECORDING OF THE INTERNAL STATE.
%
% THE ESTIMATE PATH IS **NOT TOUCHED**: THE ARITHMETIC AND THE ORDER OF THE
% OPERATIONS ARE IDENTICAL TO THE ORIGINAL, SO THE FINAL h_hat MUST BE THE
% ORIGINAL's BIT FOR BIT. THAT IS **GATE FA1** -- IT IS CHECKED AGAINST THE
% DELIVERED PER-CASE TABLE, NOT ASSUMED.
%
% THE INPUT CONTRACT IS UNCHANGED: THE ESTIMATOR READS ONLY {Y, A, sigma2}
% PLUS THE CONFIGURATION. THE TRUTH, THE SUPPORT AND THE NMSE ARE NEVER
% INPUTS -- THE DRIVER SCORES OUTSIDE.
%
% WHY A COPY IS NEEDED AT ALL: THE FROZEN E-SBL RETURNS ONLY THE FINAL
% STATE (h_hat, alpha, tau) AND **NO TRAJECTORY**, WHILE THE PC ARM
% EXPOSES ITS PER-ROUND TRAJECTORY (v3_pc_arm's cfg.save_at). THE TRAJECTORY
% COMPARISON IS THEREFORE ONLY POSSIBLE IF THE E-SBL IS INSTRUMENTED -- AND
% THE INSTRUMENTATION IS PROVEN NEUTRAL BY FA1.
if nargin < 4, cfg = struct(); end
uc = uamp5_config_v1();
if ~isfield(cfg, 'Tmax'),  cfg.Tmax = uc.Tmax_outer; end
if ~isfield(cfg, 'nu'),    cfg.nu = uc.es_nu; end
if ~isfield(cfg, 'theta'), cfg.theta = uc.es_theta; end
if ~isfield(cfg, 'kappa'), cfg.kappa = uc.es_kappa; end
if ~isfield(cfg, 'debug'), cfg.debug = false; end
if isfield(cfg, 'Tmax_outer'), cfg.Tmax = cfg.Tmax_outer; end
assert(isscalar(cfg.Tmax) && cfg.Tmax == fix(cfg.Tmax) && cfg.Tmax >= 1 && cfg.Tmax <= 30, ...
    'U5V2:F5_BUDGET', 'outer iterations must be an integer in 1..30');

assert(ismatrix(Y) && all(isfinite(Y(:))), 'U5:F5_Y', 'Y must be finite');
assert(ismatrix(A) && all(isfinite(A(:))), 'U5:F5_A', 'A must be finite');
P = size(Y, 1); Q = size(A, 2);
assert(size(A, 1) == P && size(Y, 2) >= 1, 'U5:F5_DIM', 'Y rows must equal A rows');
assert(isscalar(sigma2) && sigma2 > 0 && isfinite(sigma2), 'U5:F5_S2', ...
    'sigma2 must be positive finite (noise VARIANCE)');
nu2 = cfg.nu / 2; theta_den = cfg.theta + 2;

ybar = mean(Y, 2);
tau_eff = sigma2 / size(Y, 2);

[U, S, ~] = svd(A);
R = U' * ybar;
Al = U' * A;
lambda = real(diag(S*S'));

alpha = ones(Q, 1); tau = ones(Q, 1);
h_hat = zeros(Q, 1); vh = 1; g = zeros(P, 1);
iters = cfg.Tmax; stop_reason = 'fixed-budget-end';
t0 = tic; sweep1 = [];
% ---- THE AUDIT's RECORDING (NEW; IT NEVER TOUCHES THE ESTIMATE) --------
T = cfg.Tmax;
MU = zeros(Q,T); VAR = zeros(Q,T); ALPHA = zeros(Q,T); TAU = zeros(Q,T);
SREC = zeros(Q,T); VH = zeros(1,T); RES = zeros(1,T);
for t = 1:cfg.Tmax
    oU = uamp_likelihood_paper_local(R, Al, lambda, h_hat, vh, tau_eff, ...
        struct('mode', 'faithful', 'g_init', g));
    g = oU.g; q_hat = oU.q_hat; vq = oU.vq;
    if t == 1 && cfg.debug, sweep1 = oU; sweep1.alpha_in = alpha; sweep1.tau_in = tau; end
    % NIG two-level prior: h~CN(0, tau*alpha), conjugate posterior per coordinate
    s_i = tau .* alpha;
    var_i = s_i .* vq ./ (s_i + vq);
    mu_i = (s_i ./ (s_i + vq)) .* q_hat;
    h_hat = mu_i;
    postMom = abs(mu_i).^2 + var_i;
    % the retained NIG hyper-parameter update (with the kappa*tau_eff floor)
    alpha = (nu2 + postMom ./ tau) ./ (nu2 + 2);
    tau = (cfg.kappa * theta_den * tau_eff + postMom ./ alpha) ./ theta_den;
    vh = mean(var_i);
    assert(all(isfinite(h_hat)) && all(isfinite(alpha)) && all(isfinite(tau)) && ...
        all(alpha > 0) && all(tau > 0) && isfinite(vh), ...
        'U5V2:F5_NONFINITE', 'nonfinite posterior or hyperparameter');
    % ---- THE AUDIT's RECORDING ------------------------------------------
    % SREC(:,t) IS THE EFFECTIVE PRIOR PRECISION **USED** BY THE E STEP AT
    % ROUND t (s_i = tau_{t-1}.*alpha_{t-1}); ALPHA/TAU(:,t) ARE THE
    % **END-OF-ROUND** HYPER-PARAMETERS (the PC ARM RECORDS THE SAME WAY:
    % alpha_new AFTER ITS M STEP).
    MU(:,t) = mu_i; VAR(:,t) = var_i; ALPHA(:,t) = alpha; TAU(:,t) = tau;
    SREC(:,t) = s_i; VH(t) = vh; RES(t) = norm(A*mu_i - ybar)^2/(P*tau_eff);
end
cost = toc(t0);

out = struct('h_hat', h_hat, 'iters', iters, 'stop_reason', stop_reason, ...
    'cost', cost, 'algorithm_version', 'V599U5-A5-UAMP-NIGSBL-prior-derived-v2', ...
    'alpha', alpha, 'tau', tau, 'debug_sweep1', sweep1);
out.traj = struct('MU',MU,'VAR',VAR,'ALPHA',ALPHA,'TAU',TAU,'SREC',SREC, ...
    'VH',VH,'RES',RES,'tau_eff',tau_eff,'config_used',cfg);
end
