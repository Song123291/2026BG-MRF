function out = fun5_nigprior_uamp_v2(Y, A, sigma2, cfg)
% FUN5_NIGPRIOR_UAMP_V1 — 臂 5：UAMP-NIGSBL（E-SBL 先验派生臂；【新算法身份】）
%
% 派生声明：原 E-SBL 校准版（e_sbl_eva_v596scaled_local，GAMP-E-SBL）= NIG 两层先验
%   （h~CN(0,τ·α)；α=(ν/2+postMom/τ)/(ν/2+2)；τ=(κ(θ+2)τeff+postMom/α)/(θ+2)，κ=0.3）
%   + GAMP 推断。
%   本臂【保留】其先验/超参更新式（含 κ·τeff 地板——κ 与 MRF 的 κ 同值不同义）。
%   本臂【替换】其推断引擎：GAMP 移除，改用共享 UAMP 似然消息 + 逐坐标共轭后验。
%   新名称：UAMP-NIGSBL（NIG 先验派生）。不是原 E-SBL（GAMP 引擎已不存在）。
%
% 统一契约：输入 Y/A/sigma2（方差）；内部 ybar=mean(Y,2)、τeff=σ²/L；噪声已知固定。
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
for t = 1:cfg.Tmax
    oU = uamp_likelihood_paper_local(R, Al, lambda, h_hat, vh, tau_eff, ...
        struct('mode', 'faithful', 'g_init', g));
    g = oU.g; q_hat = oU.q_hat; vq = oU.vq;
    if t == 1 && cfg.debug, sweep1 = oU; sweep1.alpha_in = alpha; sweep1.tau_in = tau; end
    % NIG 两层先验：h~CN(0, τ·α)，后验逐坐标共轭（替代 GAMP 推断）
    s_i = tau .* alpha;
    var_i = s_i .* vq ./ (s_i + vq);
    mu_i = (s_i ./ (s_i + vq)) .* q_hat;
    h_hat = mu_i;
    postMom = abs(mu_i).^2 + var_i;
    % 保留的 NIG 超参更新（含 κ·τeff 地板；κ 与 MRF 的 κ 同值不同义）
    alpha = (nu2 + postMom ./ tau) ./ (nu2 + 2);
    tau = (cfg.kappa * theta_den * tau_eff + postMom ./ alpha) ./ theta_den;
    vh = mean(var_i);
    assert(all(isfinite(h_hat)) && all(isfinite(alpha)) && all(isfinite(tau)) && ...
        all(alpha > 0) && all(tau > 0) && isfinite(vh), ...
        'U5V2:F5_NONFINITE', 'nonfinite posterior or hyperparameter');
end
cost = toc(t0);

out = struct('h_hat', h_hat, 'iters', iters, 'stop_reason', stop_reason, ...
    'cost', cost, 'algorithm_version', 'V599U5-A5-UAMP-NIGSBL-prior-derived-v2', ...
    'alpha', alpha, 'tau', tau, 'debug_sweep1', sweep1);
end
