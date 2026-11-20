function cfg = uamp5_config_v1(overrides)
% UAMP5_CONFIG_V1 — V599-UAMP5 统一配置（单一来源）
% 外层最大迭代统一 = 30（五臂一致，从本配置传入，不在子程序硬编码）。
% 内循环保持各算法原定义并单独登记（见下方字段与 DESIGN/MAPPING 文档）。
% 边界：旧曲线（V598 系列）使用旧预算（60/300 等），不得标注为"统一 30 次迭代"的结果。
cfg = struct();
cfg.Tmax_outer = 30;          % 【统一】五臂外层最大迭代
% ---- 臂 2 BG+MRF 内循环（原定义，单独登记） ----
cfg.bp_maxit   = 30;
cfg.bp_tol     = 1e-6;
cfg.bp_damping = 0.1;
% ---- 其他注册参数（V598 沿用；逐臂语义见 MAPPING_UAMP5.md） ----
cfg.v_act        = 0.0236921; % 臂 2/6 系 BG 先验方差（本五臂仅臂 2 使用）
cfg.eta_bg       = 0.4;       % 臂 2 MRF 场（h0=−2η）
cfg.kappa_bg     = 0.3;       % 臂 2 MRF 成对耦合
% ---- 臂 1 GMD-GAMP-SBL 专用注册参数（2026-10-09 引擎改为 GAMP 后新增） ----
% 数值全部等于 V570/v598_formal.m L87-88 的正式链登记值（prmG）与其 L44 的
% GMD 分解调用；本组字段的权威副本另登记在
% results/CODE_RUNTIME_R2/runtime_contract_gmdgamp_v1.csv（CONFIG_GMD 行），
% 并由 r2_preflight P3 做【运行时值 vs 源码字面 vs 新契约 CSV】三方比对。
% 注意：本组字段【不在】冻结协议 pr.cfg 内（该资产只读、不得改写），
% 因此 P3 对它们改用新契约 CSV 作为第三方锚点，覆盖范围与原 pr.cfg 锚点等价。
cfg.gmd_Tmax           = 30;      % = cfg.Tmax_outer（外层最大迭代；跨五臂统一）
cfg.gmd_TA             = 10;      % 内层 A 模块（G@Y 侧）迭代
cfg.gmd_TB             = 10;      % 内层 B 模块（F@Y 侧）迭代
cfg.gmd_tol            = 1e-6;    % 外层停止阈值 sum|mu_h(t+1)-mu_h(t)|^2
cfg.gmd_damping        = 0.1;     % mu_h 阻尼（仅作用 mu_h，登记变体）
cfg.gmd_a              = 1;       % Gamma 先验 a（alpha_i=(2a−1)/(E|h|^2+2b)）
cfg.gmd_b              = 1e-8;    % Gamma 先验 b 正则
cfg.gmd_c              = 1;       % 噪声再学习超参 c（fixed_noise=1 时不生效）
cfg.gmd_d              = 1e-8;    % 噪声再学习超参 d（fixed_noise=1 时不生效）
cfg.gmd_fixed_prior    = 0;       % 0 = 学习 Gamma 稀疏先验 alpha（原 EM 模式）
cfg.gmd_fixed_noise    = 1;       % 1 = 噪声精度固定 alpha1=L/sigma2（无再学习）
cfg.gmd_tol_diag       = 1e-13;   % GMD 分解对角均衡停止阈值
cfg.gmd_max_sweeps     = 200000;  % GMD 分解最大扫描数
cfg.gmd_phi_recon_tol  = 1e-10;   % Phi≈G*F 相对 Frobenius 重构误差上限
cfg.pc_beta      = 0.5;       % 臂 3 模式耦合权重
cfg.pc_b         = 0.01;      % 臂 3 Γ-率正则
cfg.pc_nD        = 6;         % 臂 3 延迟块
cfg.hb_beta      = 0.5;       % 臂 4 两层耦合权重
cfg.hb_chi       = 0.5;
cfg.hb_init      = 0.25;
cfg.hb_nL        = 6;         % 时延行（Q=102=6×17）
cfg.es_nu        = 1;         % 臂 5 NIG ν
cfg.es_theta     = 1e-2;
cfg.es_kappa     = 0.3;       % 臂 5 地板比例（与 MRF κ 同值不同义）
if nargin >= 1 && isstruct(overrides)
    f = fieldnames(overrides);
    for i = 1:numel(f), cfg.(f{i}) = overrides.(f{i}); end
end
end
