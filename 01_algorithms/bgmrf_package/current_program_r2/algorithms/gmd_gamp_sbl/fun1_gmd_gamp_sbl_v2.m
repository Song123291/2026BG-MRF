function out = fun1_gmd_gamp_sbl_v2(Y, A, sigma2, cfg)
% FUN1_GMD_GAMP_SBL_V2 — 臂 1：GMD-GAMP-SBL（【新算法身份】= 原 GMD 分解 + 双模块 GAMP）
%
% 身份声明（总指挥指令 2026-10-09：本臂由 UAMP 改为 GAMP）：
%   本臂【运行】原 GMD-GAMP-SBL 的完整推断链：
%     (1) GMD 分解   gmd_decomp_v5361(A, tol_diag, max_sweeps) -> G, F
%         并核验 Phi ~= G*F（相对 Frobenius 误差 <= cfg.gmd_phi_recon_tol）
%     (2) 双模块 GAMP gmd_two_module_v5361(ybar, G, F, [], alpha_eff, prm)
%         内含 Gamma 稀疏先验的逐坐标精度更新 alpha_i=(2a-1)/(E[|h_i|^2]+2b)
%         （fixed_prior=false 时逐外层迭代学习，即原 EM 先验更新式）
%   本臂【不再调用】统一共享似然模块：函数体内不存在该模块的任何调用
%   （由 r2_preflight P1 的静态扫描门 U5R2:P1_GMD_ENGINE 强制）。
%   与被替换的 UAMP-GammaSBL 臂（fun1_gmdprior_uamp_v2，文件保留但已退出主程序
%   调用链）的关系：仅保留 Gamma 先验更新式的语义；推断引擎由共享 UAMP 似然
%   改为 GMD 分解 + 双模块 GAMP。两条链的数值轨迹不同，不得互相替代。
%
% 统一契约（与其余四臂同签名、同返回字段）：
%   输入 Y(P x L) / A(P x Q) / sigma2（每列噪声方差 tau_w）/ cfg
%   内部 ybar=mean(Y,2)；tau_eff=sigma2/L；噪声以【精度】alpha_eff=L/sigma2
%     传入（=1/tau_eff；fixed_noise=true 时全程固定，无噪声再学习）。
%   外层预算从统一配置 cfg.Tmax 传入（<=30，由 uamp5_config_v1 的 gmd_Tmax 给出）。
%   返回统一字段 h_hat/iters/stop_reason/cost/algorithm_version，另加
%   cost_prep_s（GMD 分解耗时）、cost_iter_s（迭代求解耗时）与 state 诊断。
%
% 计时口径：cost = 端到端（输入校验 + 分解 + 迭代）；cost_prep_s 与
%   cost_iter_s 为其两个分量。不做跨调用缓存/记忆化 —— 每次调用都真实执行
%   一次 GMD 分解，使耗时字段反映真实计算量（不得用缓存把分解成本隐藏掉）。
%
if nargin < 4, cfg = struct(); end
uc = uamp5_config_v1();
if ~isfield(cfg, 'Tmax'),        cfg.Tmax = uc.gmd_Tmax; end
if ~isfield(cfg, 'a'),           cfg.a = uc.gmd_a; end
if ~isfield(cfg, 'b'),           cfg.b = uc.gmd_b; end
if ~isfield(cfg, 'c'),           cfg.c = uc.gmd_c; end
if ~isfield(cfg, 'd'),           cfg.d = uc.gmd_d; end
if ~isfield(cfg, 'TA'),          cfg.TA = uc.gmd_TA; end
if ~isfield(cfg, 'TB'),          cfg.TB = uc.gmd_TB; end
if ~isfield(cfg, 'tol'),         cfg.tol = uc.gmd_tol; end
if ~isfield(cfg, 'damping'),     cfg.damping = uc.gmd_damping; end
if ~isfield(cfg, 'fixed_prior'), cfg.fixed_prior = (uc.gmd_fixed_prior ~= 0); end
if ~isfield(cfg, 'fixed_noise'), cfg.fixed_noise = (uc.gmd_fixed_noise ~= 0); end
if ~isfield(cfg, 'tol_diag'),    cfg.tol_diag = uc.gmd_tol_diag; end
if ~isfield(cfg, 'max_sweeps'),  cfg.max_sweeps = uc.gmd_max_sweeps; end
if ~isfield(cfg, 'phi_recon_tol'), cfg.phi_recon_tol = uc.gmd_phi_recon_tol; end
if isfield(cfg, 'Tmax_outer'), cfg.Tmax = cfg.Tmax_outer; end

% ---- 统一预算断言（与其余四臂同规则：整数 1..30） ----------------------------
assert(isscalar(cfg.Tmax) && cfg.Tmax == fix(cfg.Tmax) && cfg.Tmax >= 1 && cfg.Tmax <= 30, ...
    'U5G3:F1_BUDGET', 'outer iterations must be an integer in 1..30');
assert(uc.gmd_Tmax == uc.Tmax_outer, 'U5G3:F1_BUDGET_MISMATCH', ...
    'GMD outer budget gmd_Tmax (%g) must equal unified Tmax_outer (%g)', ...
    uc.gmd_Tmax, uc.Tmax_outer);
% cfg.Tmax may be overridden DOWNWARD for budget-scaling experiments (same rule
% as the other four arms: integer 1..30). main pins the production path to the
% unified value 30 via cfg (and preflight P3 asserts the coupling), so a full
% production run always uses Tmax = Tmax_outer.

% ---- 输入契约（与其余四臂同风格；sigma2 = 每列噪声方差） ---------------------
assert(ismatrix(Y) && all(isfinite(Y(:))), 'U5:F1_Y', 'Y must be finite');
assert(ismatrix(A) && all(isfinite(A(:))), 'U5:F1_A', 'A must be finite');
assert(isscalar(sigma2) && sigma2 > 0 && isfinite(sigma2), 'U5:F1_S2', ...
    'sigma2 must be positive finite (per-column noise VARIANCE)');
P = size(Y, 1); Q = size(A, 2); L = size(Y, 2);
assert(size(A, 1) == P && L >= 1, 'U5:F1_DIM', 'Y rows must equal A rows');

t_all = tic;

% ---- 共享观测口径：与其余四臂完全相同 ---------------------------------------
ybar = mean(Y, 2);
tau_eff = sigma2 / L;
alpha_eff = L / sigma2;                 % 噪声【精度】；= 1/tau_eff
assert(alpha_eff > 0 && isfinite(alpha_eff), 'U5G3:F1_ALPHA_EFF', ...
    'noise precision L/sigma2 invalid');

% ---- (1) GMD 分解 Phi ~= G*F -------------------------------------------------
t_decomp = tic;
gPh = gmd_decomp_v5361(A, cfg.tol_diag, cfg.max_sweeps);
cost_prep_s = toc(t_decomp);
assert(isfield(gPh, 'G') && isfield(gPh, 'F') && ...
    isequal(size(gPh.G, 1), P) && isequal(size(gPh.F, 2), Q), ...
    'U5G3:F1_GMD_SHAPE', 'GMD decomposition returned incompatible G/F shapes');
recon_err = norm(A - gPh.G * gPh.F, 'fro') / max(norm(A, 'fro'), eps);
assert(isfinite(recon_err) && recon_err <= cfg.phi_recon_tol, 'U5G3:F1_GMD_RECON', ...
    'GMD reconstruction ||Phi-G*F||/||Phi|| = %.6g exceeds tol %.6g', ...
    recon_err, cfg.phi_recon_tol);

% ---- (2) 双模块 GAMP（内含 Gamma 稀疏先验 alpha 精度更新） --------------------
prm = struct('Tmax', cfg.Tmax, 'TA', cfg.TA, 'TB', cfg.TB, 'tol', cfg.tol, ...
    'damping', cfg.damping, 'a', cfg.a, 'b', cfg.b, 'c', cfg.c, 'd', cfg.d, ...
    'fixed_prior', cfg.fixed_prior, 'fixed_noise', cfg.fixed_noise, ...
    'alpha1_0', alpha_eff);
t_iter = tic;
oG = gmd_two_module_v5361(ybar, gPh.G, gPh.F, [], alpha_eff, prm);
cost_iter_s = toc(t_iter);

h_hat = oG.mu_h;
assert(isequal(size(h_hat), [Q 1]), 'U5G3:F1_DIM', 'h_hat must be %d x 1', Q);
assert(all(isfinite(h_hat)), 'U5V2:F1_NONFINITE', 'nonfinite estimate');
if cfg.fixed_noise
    assert(oG.alpha1 == alpha_eff, 'U5G3:F1_NOISE_DRIFT', ...
        'fixed_noise=1 but noise precision drifted: %g vs %g', oG.alpha1, alpha_eff);
end
assert(all(oG.alpha > 0) && all(isfinite(oG.alpha)), 'U5G3:F1_NONFINITE', ...
    'nonfinite or nonpositive Gamma prior precision');

iters = oG.outer_iters;
stop_reason = oG.stop_reason;
cost = toc(t_all);

out = struct('h_hat', h_hat, 'iters', iters, 'stop_reason', stop_reason, ...
    'cost', cost, 'cost_prep_s', cost_prep_s, 'cost_iter_s', cost_iter_s, ...
    'algorithm_version', 'V599U5-A1-GMD-GAMP-SBL-native-gamp-v3', ...
    'alpha', oG.alpha, ...
    'state', struct('engine', 'GAMP', 'gmd_sweeps', gPh.sweeps, ...
        'gmd_stopping_rule', gPh.stopping_rule, 'gmd_r', gPh.r, ...
        'phi_recon_rel_err', recon_err, 'alpha1', oG.alpha1, ...
        'alpha_eff_target', alpha_eff, 'tau_eff', tau_eff, ...
        'floor_clamps', oG.clamps, ...
        'dh', oG.dh, 'final_delta', oG.final_delta, ...
        'nonpos', oG.nonpos, 'TA', cfg.TA, 'TB', cfg.TB, 'tol', cfg.tol, ...
        'damping', cfg.damping, 'a', cfg.a, 'b', cfg.b, 'c', cfg.c, 'd', cfg.d, ...
        'fixed_prior', cfg.fixed_prior, 'fixed_noise', cfg.fixed_noise, ...
        'gmd_decomp_tol_diag', cfg.tol_diag, 'gmd_decomp_max_sweeps', cfg.max_sweeps));
end