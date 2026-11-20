function out = fun1_gmdprior_uamp_v2(Y, A, sigma2, cfg)
% FUN1_GMDPRIOR_UAMP_V1 — 臂 1：UAMP-ΓSBL（GMD-GAMP-SBL 先验派生臂；【新算法身份】）
%
% 派生声明（总指挥指令：不得沿用原名声称实现未变）：
%   原 GMD-GAMP-SBL = GMD 分解 + 双模块 GAMP（B@G / A@F）+ Γ-MAP 先验学习。
%   本臂【保留】其先验/超参更新式：逐坐标精度 α_i=(2a−1)/(E[|h_i|²]+2b)（a=1,b=1e-8）。
%   本臂【替换】其推断引擎：GMD 分解与双模块 GAMP 全部移除，改用共享 UAMP 似然消息
%   （uamp_likelihood_paper_local，步 5–12）。在本模型（A=单位模对角、102 奇异值全 1）
%   下原矩阵的奇异值全为 1；删除 GMD 双模块会改变推断轨迹与算法身份，
%   不能据矩阵条件数推断新旧估计逐位相同。
%   新名称：UAMP-ΓSBL（GMD 先验派生）。不是原 GMD-GAMP-SBL；不得沿用原名汇报。
%
% 统一契约：输入 Y(P×L)/A(P×Q)/sigma2（每列噪声方差 τw）；内部 ybar=mean(Y,2)、
%   τeff=σ²/L；噪声已知固定、无学习。外层预算从统一配置传入（≤30）。
%   输出统一字段 + state（α 诊断）。
if nargin < 4, cfg = struct(); end
uc = uamp5_config_v1();
if ~isfield(cfg, 'Tmax'), cfg.Tmax = uc.Tmax_outer; end
if ~isfield(cfg, 'a'),    cfg.a = 1;      end
if ~isfield(cfg, 'b'),    cfg.b = 1e-8;   end
if ~isfield(cfg, 'debug'), cfg.debug = false; end
if isfield(cfg, 'Tmax_outer'), cfg.Tmax = cfg.Tmax_outer; end
assert(isscalar(cfg.Tmax) && cfg.Tmax == fix(cfg.Tmax) && cfg.Tmax >= 1 && cfg.Tmax <= 30, ...
    'U5V2:F1_BUDGET', 'outer iterations must be an integer in 1..30');

assert(ismatrix(Y) && all(isfinite(Y(:))), 'U5:F1_Y', 'Y must be finite');
assert(ismatrix(A) && all(isfinite(A(:))), 'U5:F1_A', 'A must be finite');
assert(isscalar(sigma2) && sigma2 > 0 && isfinite(sigma2), 'U5:F1_S2', ...
    'sigma2 must be positive finite (per-column noise VARIANCE)');
P = size(Y, 1); Q = size(A, 2);
assert(size(A, 1) == P && size(Y, 2) >= 1, 'U5:F1_DIM', 'Y rows must equal A rows');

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
    % 原 GMD 的 alpha 是精度；先验方差必须为 1/alpha。
    prior_var = 1 ./ alpha;
    var_i = prior_var .* vq ./ (prior_var + vq);
    mu_i = (prior_var ./ (prior_var + vq)) .* q_hat;
    h_hat = mu_i;
    eh2 = abs(mu_i).^2 + var_i;                        % E[|h_i|²]
    alpha = (2*cfg.a - 1) ./ max(eh2 + 2*cfg.b, realmin); % 精度更新
    vh = mean(var_i);
    assert(all(isfinite(h_hat)) && all(isfinite(alpha)) && all(alpha > 0) && isfinite(vh), ...
        'U5V2:F1_NONFINITE', 'nonfinite posterior or precision');
end
cost = toc(t0);

out = struct('h_hat', h_hat, 'iters', iters, 'stop_reason', stop_reason, ...
    'cost', cost, 'algorithm_version', 'V599U5-A1-UAMP-GammaSBL-prior-derived-v2', ...
    'alpha', alpha, 'debug_sweep1', sweep1);
end
