function out = fun4_hbprior_uamp_v2(Y, A, sigma2, cfg)
% FUN4_HBPRIOR_UAMP_V1 — 臂 4：UAMP-HBVBI（HB-VBI 先验派生臂；【新算法身份】）
%
% 派生声明：原 HB-VBI（hb_vbi_eva_local，两层块 VBI）= 两层块先验（α/γ/ζ/λ）+ 精确
%   联合后验求解（Cholesky：A=σΦᵀΦ+diag(1/Ω) 的矩阵解）。
%   本臂【保留】其两层块先验结构与超参更新式：ν=α+β(列左+列右)；Ω=γ./ν（列序 l 最快）；
%   γ=√(max(a_num,1e-10)/λ)（Bessel 比近似，登记）；α=3χ/(γ^{-1}·μ̃+ζ)；
%   ζ=(nK+1)/Σα；λ=(nL+1)/Σγ；β=χ=0.5、init=0.25（头注登记）。
%   本臂【替换】其推断引擎：精确联合后验矩阵解移除，改用共享 UAMP 似然消息 +
%   逐坐标共轭后验（后验均值/方差按 prior CN(0,Ω_i) 与消息 CN(q̂,vq) 共轭）。
%   新名称：UAMP-HBVBI（两层块先验派生）。不是原 HB-VBI（其精确联合后验已不存在）。
%
% 统一契约：输入 Y/A/sigma2（方差）；内部 ybar=mean(Y,2)、τeff=σ²/L；噪声已知固定。
if nargin < 4, cfg = struct(); end
uc = uamp5_config_v1();
if ~isfield(cfg, 'Tmax'),   cfg.Tmax = uc.Tmax_outer; end
if ~isfield(cfg, 'nL'),     cfg.nL = uc.hb_nL; end
if ~isfield(cfg, 'beta_hb'), cfg.beta_hb = uc.hb_beta; end
if ~isfield(cfg, 'chi'),    cfg.chi = uc.hb_chi; end
if ~isfield(cfg, 'init'),   cfg.init = uc.hb_init; end
if ~isfield(cfg, 'debug'),  cfg.debug = false; end
if isfield(cfg, 'Tmax_outer'), cfg.Tmax = cfg.Tmax_outer; end
assert(isscalar(cfg.Tmax) && cfg.Tmax == fix(cfg.Tmax) && cfg.Tmax >= 1 && cfg.Tmax <= 30, ...
    'U5V2:F4_BUDGET', 'outer iterations must be an integer in 1..30');

assert(ismatrix(Y) && all(isfinite(Y(:))), 'U5:F4_Y', 'Y must be finite');
assert(ismatrix(A) && all(isfinite(A(:))), 'U5:F4_A', 'A must be finite');
P = size(Y, 1); Q = size(A, 2);
assert(size(A, 1) == P && size(Y, 2) >= 1, 'U5:F4_DIM', 'Y rows must equal A rows');
assert(isscalar(sigma2) && sigma2 > 0 && isfinite(sigma2), 'U5:F4_S2', ...
    'sigma2 must be positive finite (noise VARIANCE)');
nL = cfg.nL; nK = Q / nL;
assert(abs(nK - round(nK)) < 1e-12, 'U5:F4_NL', 'nL must divide Q');
beta_hb = cfg.beta_hb; chi = cfg.chi;

ybar = mean(Y, 2);
tau_eff = sigma2 / size(Y, 2);

[U, S, ~] = svd(A);
R = U' * ybar;
Al = U' * A;
lambda_uamp = real(diag(S*S'));

gamma = cfg.init * ones(nL, 1);           % 时延行尺度超参
alpha = cfg.init * ones(nL, nK);          % 逐格权重超参 [l 行 × k 列]
zeta = ones(nL, 1); lambda_hb = 1;
h_hat = zeros(Q, 1); vh = 1; g = zeros(P, 1);
iters = cfg.Tmax; stop_reason = 'fixed-budget-end';
t0 = tic; sweep1 = [];
for t = 1:cfg.Tmax
    oU = uamp_likelihood_paper_local(R, Al, lambda_uamp, h_hat, vh, tau_eff, ...
        struct('mode', 'faithful', 'g_init', g));
    g = oU.g; q_hat = oU.q_hat; vq = oU.vq;
    if t == 1 && cfg.debug, sweep1 = oU; end
    % 保留的两层块先验层（与原 HB 更新式同构；逐坐标共轭后验替代矩阵解）：
    num = alpha + beta_hb * [zeros(nL,1), alpha(:,1:end-1)] + ...
          beta_hb * [alpha(:,2:end), zeros(nL,1)];
    Omega_diag = reshape(gamma(:) ./ num, Q, 1);   % 列序 l 最快 = Φ 列序
    s_i = Omega_diag;  % 原 HB 精度矩阵用 diag(1./Omega_diag)，故 Omega_diag 是方差
    var_i = s_i .* vq ./ (s_i + vq);
    mu_i = (s_i ./ (s_i + vq)) .* q_hat;
    h_hat = mu_i;
    h2lk = reshape(abs(mu_i).^2 + var_i, nL, nK);
    a_num = sum(num .* h2lk, 2);
    gamma = sqrt(max(a_num, 1e-10) / lambda_hb);
    h_left = [zeros(nL,1), h2lk(:,1:end-1)];
    h_right = [h2lk(:,2:end), zeros(nL,1)];
    mu_lm = h2lk + beta_hb * (h_left + h_right);
    alpha = (3 * chi) ./ (reshape(1./gamma, nL, 1) .* mu_lm + zeta);
    zeta = (nK + 1) ./ sum(alpha, 2);
    lambda_hb = (nL + 1) / sum(gamma);
    vh = mean(var_i);
    assert(all(isfinite(h_hat)) && all(isfinite(alpha(:))) && all(isfinite(gamma)) && ...
        all(alpha(:) > 0) && all(gamma > 0) && isfinite(vh), ...
        'U5V2:F4_NONFINITE', 'nonfinite posterior or hyperparameter');
end
cost = toc(t0);

out = struct('h_hat', h_hat, 'iters', iters, 'stop_reason', stop_reason, ...
    'cost', cost, 'algorithm_version', 'V599U5-A4-UAMP-HBVBI-prior-derived-v2', ...
    'gamma', gamma, 'alpha', alpha, 'debug_sweep1', sweep1);
end
