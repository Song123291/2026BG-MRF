function out = fun3_pcprior_uamp_v2(Y, A, sigma2, cfg)
% FUN3_PCPRIOR_UAMP_V1 — 臂 3：UAMP-PCSBL（PC-SBL 先验派生臂；【新算法身份】）
%
% 派生声明：原 PC-SBL-b（pc_sbl_eva_v596b_local，GAMP-PC-SBL）= 模式耦合先验 + GAMP 推断。
%   本臂【保留】其先验/超参更新式：模式耦合有效精度 η=α+β(α_左+α_右)（(β,1,β)=(0.5,1,0.5)
%   沿 nD=6 延迟块，边界置零）；α_i=a_c/(0.5·w_i+b_c)（a_c=2、b_c=0.01，w_i=耦合二阶矩）。
%   本臂【替换】其推断引擎：GAMP 全套（u/τ/p/s/τs/τr 消息）移除，改用共享 UAMP 似然消息。
%   新名称：UAMP-PCSBL（PC 先验派生）。不得与 GAMP-PC-SBL 混称，亦不得代用 Fun II。
%
% 统一契约：输入 Y/A/sigma2（方差）；内部 ybar=mean(Y,2)、τeff=σ²/L；噪声已知固定。
if nargin < 4, cfg = struct(); end
uc = uamp5_config_v1();
if ~isfield(cfg, 'Tmax'),  cfg.Tmax = uc.Tmax_outer; end
if ~isfield(cfg, 'beta'),  cfg.beta = uc.pc_beta; end
if ~isfield(cfg, 'b'),     cfg.b = uc.pc_b; end
if ~isfield(cfg, 'nD'),    cfg.nD = uc.pc_nD; end
if ~isfield(cfg, 'debug'), cfg.debug = false; end
if isfield(cfg, 'Tmax_outer'), cfg.Tmax = cfg.Tmax_outer; end
assert(isscalar(cfg.Tmax) && cfg.Tmax == fix(cfg.Tmax) && cfg.Tmax >= 1 && cfg.Tmax <= 30, ...
    'U5V2:F3_BUDGET', 'outer iterations must be an integer in 1..30');

assert(ismatrix(Y) && all(isfinite(Y(:))), 'U5:F3_Y', 'Y must be finite');
assert(ismatrix(A) && all(isfinite(A(:))), 'U5:F3_A', 'A must be finite');
P = size(Y, 1); Q = size(A, 2);
assert(size(A, 1) == P && size(Y, 2) >= 1, 'U5:F3_DIM', 'Y rows must equal A rows');
assert(isscalar(sigma2) && sigma2 > 0 && isfinite(sigma2), 'U5:F3_S2', ...
    'sigma2 must be positive finite (noise VARIANCE)');

ybar = mean(Y, 2);
tau_eff = sigma2 / size(Y, 2);

[U, S, ~] = svd(A);
R = U' * ybar;
Al = U' * A;
lambda = real(diag(S*S'));

alpha = ones(Q, 1);
h_hat = zeros(Q, 1); vh = 1; g = zeros(P, 1);
iters = cfg.Tmax; stop_reason = 'fixed-budget-end';
t0 = tic; sweep1 = [];
for t = 1:cfg.Tmax
    oU = uamp_likelihood_paper_local(R, Al, lambda, h_hat, vh, tau_eff, ...
        struct('mode', 'faithful', 'g_init', g));
    g = oU.g; q_hat = oU.q_hat; vq = oU.vq;
    if t == 1 && cfg.debug, sweep1 = oU; end
    % 模式耦合有效精度（保留的 PC 先验结构）：η=α+β(α_左块+α_右块)，nD 偏移
    am = [zeros(cfg.nD, 1); alpha(1:end-cfg.nD)];
    ap = [alpha(cfg.nD+1:end); zeros(cfg.nD, 1)];
    eta_eff = alpha + cfg.beta * (am + ap);
    % 共同共轭后验：先验 CN(0, 1/η_eff) + 似然消息 CN(q̂, vq)
    s_i = 1 ./ eta_eff;
    var_i = s_i .* vq ./ (s_i + vq);
    mu_i = (s_i ./ (s_i + vq)) .* q_hat;
    h_hat = mu_i;
    eh2 = abs(mu_i).^2 + var_i;
    % 保留的 α 更新：a_c/(0.5·w+b_c)，w=耦合二阶矩
    am_b = [zeros(cfg.nD, 1); eh2(1:end-cfg.nD)];
    ap_b = [eh2(cfg.nD+1:end); zeros(cfg.nD, 1)];
    wsum = eh2 + cfg.beta * (am_b + ap_b);
    alpha = 2 ./ (0.5 * wsum + cfg.b);
    vh = mean(var_i);
    assert(all(isfinite(h_hat)) && all(isfinite(alpha)) && all(alpha > 0) && isfinite(vh), ...
        'U5V2:F3_NONFINITE', 'nonfinite posterior or hyperparameter');
end
cost = toc(t0);

out = struct('h_hat', h_hat, 'iters', iters, 'stop_reason', stop_reason, ...
    'cost', cost, 'algorithm_version', 'V599U5-A3-UAMP-PCSBL-prior-derived-v2', ...
    'alpha', alpha, 'debug_sweep1', sweep1);
end
