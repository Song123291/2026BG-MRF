function out = fun2_bgmrf_uamp_v2(Y, A, sigma2, cfg)
% FUN2_BGMRF_UAMP_V1 — 臂 2：原 BG+MRF（忠实包装；非派生——生产臂 2 本身即 UAMP 似然）
%
% 身份：原 BG+MRF（uamp_bgmrf_eq13_bg_ctrl567_local.m）——UAMP 似然消息 + BG 激活证据
%   + Ising BP（Tang WCNC'25 Eq.(13) 记法）+ 混合后验矩。本包装器【原样调用】生产模块，
%   不改动其任何数学步骤——因此它天然通过"同一个 UAMP 似然模块"的判定。
% 统一契约：输入 Y/A/sigma2；内部 ybar=mean(Y,2)、τeff=σ²/L（方差传入生产模块）。
%   噪声已知固定（生产模块无噪声学习）。
% 外层预算：cfg.Tsweeps（默认从 uamp5_config_v1.Tmax_outer=30；本 v2 拒绝 >30）。
%   旧预算逐位回归请使用保留的 v1 包装器，不得写成统一 30 次结果。
% 输出统一字段 + state（rho/vh_vec/bp 收敛诊断）。
if nargin < 4, cfg = struct(); end
uc = uamp5_config_v1();
if ~isfield(cfg, 'Tsweeps'),  cfg.Tsweeps = uc.Tmax_outer; end
if ~isfield(cfg, 'v_act'),    cfg.v_act = uc.v_act; end
if ~isfield(cfg, 'eta'),      cfg.eta = uc.eta_bg; end
if ~isfield(cfg, 'kappa'),    cfg.kappa = uc.kappa_bg; end
if ~isfield(cfg, 'debug'),    cfg.debug = false; end
if isfield(cfg, 'Tmax_outer'), cfg.Tsweeps = cfg.Tmax_outer; end
assert(isscalar(cfg.Tsweeps) && cfg.Tsweeps == fix(cfg.Tsweeps) && ...
    cfg.Tsweeps >= 1 && cfg.Tsweeps <= 30, 'U5V2:F2_BUDGET', ...
    'outer iterations must be an integer in 1..30');

assert(ismatrix(Y) && all(isfinite(Y(:))), 'U5:F2_Y', 'Y must be finite');
assert(ismatrix(A) && all(isfinite(A(:))), 'U5:F2_A', 'A must be finite');
assert(isscalar(sigma2) && sigma2 > 0 && isfinite(sigma2), 'U5:F2_S2', ...
    'sigma2 must be positive finite (noise VARIANCE)');
assert(size(A, 1) == size(Y, 1), 'U5:F2_DIM', 'Y rows must equal A rows');

tau_eff = sigma2 / size(Y, 2);
ybar = mean(Y, 2);

% E4 注册边表 + Φ 指纹契约（与 formal 同法）
E4 = load(fullfile(fileparts(mfilename('fullpath')), '..', '..', ...
    'assets', 'fig2_v5492_strict_config.mat')).E4;
re_u = typecast(real(A(:)), 'uint8'); im_u = typecast(imag(A(:)), 'uint8');
mdj = java.security.MessageDigest.getInstance('SHA-256');
sha = lower(sprintf('%02x', typecast(mdj.digest( ...
    typecast([re_u; im_u].', 'int8')), 'uint8')));
[ri, ci] = find(A ~= 0);

prm = struct('T', cfg.Tsweeps, 'tol', 0, 'damp', 0.1, ...
    'bp_damping', 0.1, 'bp_maxit', 30, 'bp_tol', 1e-6, ...
    'phi_ref', struct('M', A, 'tol', 1e-10, 'sha256', sha, 'nnz_pos', [ri ci]));

t0 = tic;
oB = uamp_bgmrf_eq13_bg_ctrl567_local(ybar, A, cfg.v_act, tau_eff, ...
    cfg.eta, cfg.kappa, struct('E', E4), [], prm);
cost = toc(t0);
assert(oB.fingerprint_bypass == 0, 'U5:F2_BYPASS', ...
    'production contract gate must not be bypassed');

out = struct('h_hat', oB.h_hat, 'iters', oB.iters, ...
    'stop_reason', oB.stop_reason, 'cost', cost, ...
    'algorithm_version', 'V599U5-A2-BGMRF-faithful-v2', ...
    'state', struct('rho', oB.rho, 'vh_vec', oB.vh_vec, ...
    'bp_conv', oB.bp_conv, 'stop_res', oB.stop_res));
end
