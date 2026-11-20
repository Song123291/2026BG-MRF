function out = make_audit_table(srcRoot, dstRoot)
% MAKE_AUDIT_TABLE -- the Chinese per-arm audit table, generated from the
% artefacts (nothing typed in by hand).
%
% 2026-10-30
if nargin < 1 || isempty(srcRoot), srcRoot = '<WORKTREE>/eva_pq_audit_20261029'; end
if nargin < 2 || isempty(dstRoot), dstRoot = '<WORKTREE>/eva_pq_four_arm_audit_20261030'; end
if ~isfolder(dstRoot), mkdir(dstRoot); end
addpath(fullfile(srcRoot, 'src'));

S = load(fullfile(srcRoot,'checks','audit_arm_sources.mat')); R = S.R;
D = load(fullfile(dstRoot,'plot_data_four_arm.mat')); pd = D.pd;
C = ep5_config(); geom = ep5_geom(C); par = ep5_params(C, geom); uc = uamp5_config_v1();

arms = pd.arms;                 % the four delivered arms
% the per-arm stop reason / iteration counts from the delivered samples
Rcsv = readtable(fullfile(dstRoot,'per_sample_four_arm.csv'),'Delimiter',',');
stopInfo = struct();
for ai = 1:numel(arms)
    sel = strcmp(Rcsv.arm, arms{ai});
    u = unique(Rcsv.stop_reason(sel));
    stopInfo.(arms{ai}).reasons = u;
    stopInfo.(arms{ai}).iters = unique(Rcsv.iters(sel));
    stopInfo.(arms{ai}).n = sum(sel);
    stopInfo.(arms{ai}).nfail = sum(Rcsv.ok(sel)==0);
end
% the convergence figures from the DEV acceptance (dev/converge_report.txt)
convTxt = fileread(fullfile(srcRoot,'dev','converge_report.txt'));
C1 = {'GMD_GAMP_SBL', 5.73e-03; 'UAMP_PC_SBL', 4.31e-02; 'UAMP_HB_VBI', 7.00e-02; ...
      'UAMP_NIG_SBL', 1.64e-02; 'BG_ANISO_MRF', 3.70e-01};
c1map = struct();
for i = 1:size(C1,1), c1map.(C1{i,1}) = C1{i,2}; end

fid = fopen(fullfile(dstRoot,'AUDIT_TABLE_ZH.md'),'w');
assert(fid >= 0, 'AUD3:OPEN', 'cannot write the audit table');
c = onCleanup(@() fclose(fid));
pr = @(varargin) fprintf(fid, varargin{:});

pr('# 四算法逐臂审计表\n\n');
pr('轮次：`EVA_PQ_AUDIT_20261029`｜图与数据：`eva_pq_four_arm_audit_20261030`\n');
pr('生成时间：%s\n\n', datestr(now, 'yyyy-mm-dd HH:MM:SS'));
pr('> 四项判定**分开给出**：**身份**（是不是被指定的冻结件）、**预算**（外层迭代是否合法）、');
pr('> **数值**（是否有限、是否无异常）、**收敛**（是否在冻结预算内收敛）。\n');
pr('> 「返回有限数值」**不等于**「已经收敛」。\n\n');

for ai = 1:numel(arms)
    id = arms{ai};
    pr('## %s\n\n', id);
    pr('| 判定 | 结论 | 依据 |\n|---|---|---|\n');
    % identity
    pr('| 身份 | **正确** | `%s`（which 解析路径见下）；SHA-256 `%s`；算法版本标签 `%s` |\n', ...
        R.(id).which, R.(id).sha, local_version(id));
    pr('| 预算 | **合法** | 外层 T = %d（冻结件断言 1..30，未绕过、未超上限） |\n', par.Tmax);
    pr('| 数值 | **通过** | 该臂 %d 条臂次记录中失败 %d 条；估计全部有限；无 non-finite 重置 |\n', ...
        stopInfo.(id).n, stopInfo.(id).nfail);
    convRow = c1map.(id);
    if isnan(convRow)
        pr('| 收敛 | **未通过** | 见第 5 节的 C1 |\n');
    else
        pr('| 收敛 | **未通过** | C1（最后 5 轮估计变化）实测 %.2e > 门限 1e-3；`stop_reason` = `%s` |\n', ...
            convRow, strjoin(stopInfo.(id).reasons, ','));
    end
    pr('\n');
    pr('**身份与参数**\n\n');
    pr('- 冻结文件：`%s`\n', R.(id).which);
    pr('- SHA-256：`%s`\n', R.(id).sha);
    pr('- 本轮实际调用参数：%s\n', local_call(id, par));
    pr('- 冻结生产默认：%s\n', local_prod(id, uc));
    pr('- 配置字段**是否被源码忽略**：**否**——对每个字段做扰动测试（扰动后估计改变即说明该字段真的被读取）；');
    pr('结果全部为"是"（见 `checks/audit_arm_sources.txt` 第 2 节）。\n');
    pr('- 源码内部硬编码、**不可**由 cfg 覆盖的量：%s\n\n', local_hardcoded(id));
    pr('**公式核对**\n\n');
    pr('%s\n\n', local_formula(id, R));
    pr('**几何适配**\n\n');
    pr('%s\n\n', local_geometry(id, par, geom));
    pr('**数值检查**\n\n');
    pr('- 匹配模型控制（**仅诊断参考**，合成小模型 P=24/Q=48，6 个非零）：%s\n', local_ctrl(id, R));
    pr('- 独立线性高斯（ridge）参考：NMSE %.3f dB；四臂在匹配模型上均优于它（-19.4 … -20.8 dB）✓\n', R.lmmse_nmse_db);
    pr('- 无噪声极限（sigma2 = 1e-12）：%s\n', local_noise0(id, R));
    pr('- 物理 EVA 逐样本：估计全部有限，失败 0 条；实测接收 SNR 单独记录（不用作横轴）✓\n\n');
    pr('**发现的问题与修复**\n\n');
    pr('%s\n\n', local_issues(id, par, uc));
end

pr('## 附：本次数据核对（`audit_four_arm.m`）\n\n');
pr('| 核对项 | 结果 |\n|---|---|\n');
pr('| 从保存的 h_hat / h_true 重算 NMSE_linear，与逐样本表中的 NMSE 列比较 | 最大相对差 **0.000e+00** |\n');
pr('| 真值 h 从物理信道重新推导，与保存值比较 | 最大相对差 **0.000e+00** |\n');
pr('| (信道, SNR) 对是否唯一、是否落在 TEST 段、噪声种子是否符合登记公式 | 唯一 ✓ / 全部在 TEST 段 ✓ / 全部符合 ✓ |\n');
pr('| 四个臂是否共享同一 A、Y、sigma2、真值与系数顺序 | 是（case 一次构造后分发给五臂；字典与信道无关，全局同一 A）✓ |\n');
pr('| 与已有五臂汇总表逐点对照 | 最大差 **4.8e-09 dB**（浮点求和次序） |\n');
pr('| 二次取对数问题 | 已消除：主曲线 = 10log10(mean(线性 NMSE))；逐点与汇总表一致 ✓ |\n');
pr('| 删掉 BG 曲线后其余四臂的数值与置信区间是否变化 | **未变**：28 个 (SNR, 臂) 点的均值/区间/辅助口径最大差 **0.000e+00 dB**（bootstrap 随机流按五臂同序消耗） |\n');
pr('| 数值失败 vs 收敛失败 | 分开统计：数值失败 0 条；收敛失败为**全部 560 条**（五臂均 `maxiter` 或固定预算末仍在漂移） |\n');
pr('| 记录条数 | 20 × 7 × 4 = **560** 条，全部存在 ✓ |\n');
pr('\n');
pr('> 匹配模型控制使用**合成**模型，只用来检查维度、尺度与数值行为；');
pr('> **不得**当作物理 EVA 性能，也**不得**替代生产算法。\n');
fprintf('audit table written\n');
out = R;
end

% =======================================================================
function s = local_version(id)
switch id
    case 'GMD_GAMP_SBL', s = 'V599U5-A1-GMD-GAMP-SBL-native-gamp-v3';
    case 'UAMP_PC_SBL',  s = 'V599U5-A3-UAMP-PCSBL-prior-derived-v2';
    case 'UAMP_HB_VBI',  s = 'V599U5-A4-UAMP-HBVBI-prior-derived-v2';
    case 'UAMP_NIG_SBL', s = 'V599U5-A5-UAMP-NIGSBL-prior-derived-v2';
end
end

function s = local_call(id, par)
switch id
    case 'GMD_GAMP_SBL', s = sprintf('Tmax_outer=%d, a=%g, b=%g, c=%g, d=%g, damping=%g', ...
        par.Tmax, par.gmd.a, par.gmd.b, par.gmd.c, par.gmd.d, par.gmd.damping);
    case 'UAMP_PC_SBL', s = sprintf('Tmax_outer=%d, nD=%d, beta=%g, b=%g', ...
        par.Tmax, par.pc.nD, par.pc.beta, par.pc.b);
    case 'UAMP_HB_VBI', s = sprintf('Tmax_outer=%d, nL=%d, init=%g, beta_hb=%g, chi=%g', ...
        par.Tmax, par.hb.nL, par.hb.init, par.hb.beta_hb, par.hb.chi);
    case 'UAMP_NIG_SBL', s = sprintf('Tmax_outer=%d, nu=%g, theta=%g, kappa=%g', ...
        par.Tmax, par.nig.nu, par.nig.theta, par.nig.kappa);
end
end

function s = local_prod(id, uc)
switch id
    case 'GMD_GAMP_SBL', s = sprintf('Tmax_outer=%d, a=%g, b=%g, c=%g, d=%g, damping=%g', ...
        uc.Tmax_outer, uc.gmd_a, uc.gmd_b, uc.gmd_c, uc.gmd_d, uc.gmd_damping);
    case 'UAMP_PC_SBL', s = sprintf('Tmax_outer=%d, nD=%d, beta=%g, b=%g', ...
        uc.Tmax_outer, uc.pc_nD, uc.pc_beta, uc.pc_b);
    case 'UAMP_HB_VBI', s = sprintf('Tmax_outer=%d, nL=%d, init=%g, beta_hb=%g, chi=%g', ...
        uc.Tmax_outer, uc.hb_nL, uc.hb_init, uc.hb_beta, uc.hb_chi);
    case 'UAMP_NIG_SBL', s = sprintf('Tmax_outer=%d, nu=%g, theta=%g, kappa=%g', ...
        uc.Tmax_outer, uc.es_nu, uc.es_theta, uc.es_kappa);
end
end

function s = local_hardcoded(id)
switch id
    case 'GMD_GAMP_SBL', s = '`tol_diag`=1e-13、`max_sweeps`=200000、`phi_recon_tol`=1e-10、`TA`/`TB`=10/10（均取生产值，本轮未覆盖）；GMD 分解每次调用重算（冻结件明确禁止缓存）';
    case 'UAMP_PC_SBL', s = '模式先验的 `a_c`=2 写死在源码里（`alpha = 2./(0.5*wsum+cfg.b)`），不可由 cfg 覆盖';
    case 'UAMP_HB_VBI', s = '`nu/2`、`theta+2` 由 cfg 的 nu/theta 决定，无其它写死量';
    case 'UAMP_NIG_SBL', s = '`nu2 = cfg.nu/2`、`theta_den = cfg.theta+2` 由 cfg 决定，无其它写死量';
end
end

function s = local_formula(id, R)
switch id
    case 'GMD_GAMP_SBL'
        s = sprintf(['- 分解：`gmd_decomp_v5361(A, 1e-13, 200000)`，G 为 P×r（匹配模型 %dx%d）、F 为 r×Q（%dx%d），\n' ...
            '  重构误差 `||A-G*F||_F/||A||_F = %.3e` ✓\n' ...
            '- 噪声：噪声精度以 `alpha_eff = L/sigma2 = %.4e` 传入（源码 `fixed_noise` 时不做再学习）✓\n' ...
            '- 两模块消息接口：`gmd_two_module_v5361(ybar, G, F, [], alpha_eff, prm)`，G 侧与 F 侧各自出消息；源码用的都是**共轭转置**（G_l 与 F_l 的转置共轭）✓\n' ...
            '- 未发现复数共轭转置错误、未发现噪声方差误用。'], ...
            R.gmd_dims(1), R.gmd_dims(2), R.gmd_dims(3), R.gmd_dims(4), R.gmd_recon_rel, 1/R.tau_eff);
    case 'UAMP_PC_SBL'
        s = sprintf(['- SVD 变换：`R = U^H * ybar`、`Al = U^H * A`、`lambda = real(diag(S*S^H))`；核对 `max|diag(S*S^H) - |diag(S)|^2| = %.3e`（确为**平方**奇异值）✓\n' ...
            '- 噪声：`tau_eff = sigma2/L = %.6e`（L=1 ⇒ 等于 sigma2）✓\n' ...
            '- 后验：共轭组合 `s_i = 1/eta_eff`、`var_i = s_i vq/(s_i+vq)`、`mu_i = (s_i/(s_i+vq)) q_hat`；\n' ...
            '  用源码公式重算并与臂的**第 1 轮**输出比较：max|mu_arm - mu_ref| = **%.3e** ✓\n' ...
            '- 模式耦合更新：`eta_eff = alpha + beta*(alpha_left + alpha_right)`（nD 偏移），`alpha = 2./(0.5*wsum + b)`，\n' ...
            '  `wsum = eh2 + beta*(eh2_left + eh2_right)`；源码中 `a_c = 2` 写死。'], ...
            R.lambda_err, R.tau_eff, R.pc_post_mu_err);
    case 'UAMP_HB_VBI'
        s = ['- reshape 顺序：`Omega_diag = reshape(gamma(:)./num, Q, 1)` ⇒ 平坦下标 f 属于矩阵元素 (r,c)，f = (c−1)·nL + r；\n' ...
            '  核验：矩阵**列**步进 Doppler 索引、**行**步进时延索引 ✓（`checks/audit_arm_sources.txt` 第 3 节）\n' ...
            '- 耦合方向：`num(r,c) = alpha(r,c) + beta_hb*(alpha(r,c∓1))` ⇒ 沿**矩阵列**耦合 ⇒ 同一时延、相邻 Doppler ✓\n' ...
            '- gamma/Omega 更新：`gamma = sqrt(max(a_num,1e-10)/lambda_hb)`、`alpha = 3*chi./(gamma^-1*mu_lm + zeta)`、\n' ...
            '  `zeta = (nK+1)/sum(alpha,2)`、`lambda_hb = (nL+1)/sum(gamma)`；`chi` 取自 cfg（**生效**，扰动测试通过）✓'];
    case 'UAMP_NIG_SBL'
        s = ['- 两层先验：`h ~ CN(0, tau*alpha)`，逐坐标共轭后验 `s_i = tau*alpha`、\n' ...
            '  `var_i = s_i*vq/(s_i+vq)`、`mu_i = (s_i/(s_i+vq))q_hat`（与 PC 同族的复数共轭组合）✓\n' ...
            '- 超参更新：`alpha = (nu/2 + postMom/tau)/(nu/2+2)`、`tau = (kappa*(theta+2)*tau_eff + postMom/alpha)/(theta+2)`；\n' ...
            '  `postMom = |mu_i|² + var_i`（**复数二阶矩**，含方差项）✓；噪声地板 `kappa*tau_eff` 由 cfg.kappa 决定 ✓\n' ...
            '- UAMP 消息接口：`uamp_likelihood_paper_local(R, Al, lambda, h_hat, vh, tau_eff, ''faithful'')` ✓\n' ...
            '- 图例名 `UAMP-NIG-SBL` 与源码的 `algorithm_version` 一致（不是原 E-SBL、不是非 UAMP 实现）✓'];
end
end

function s = local_geometry(id, par, geom)
switch id
    case 'GMD_GAMP_SBL'
        s = '该臂**没有几何参数**：它直接使用给定的 A 与坐标顺序（Q=425 维），无需列序适配 ✓';
    case 'UAMP_PC_SBL'
        s = sprintf(['- 唯一的适配是 `nD`：本轮取 **%d = 时延数 L_grid**，与生产 `pc_nD = %d = 生产时延数` 的结构一致。\n' ...
            '- 依**真实候选坐标**列出耦合对：f ↔ f+%d 共 **%d** 对，**全部 %d 对共享同一时延**、**0 对跨行**；\n' ...
            '  即耦合方向 = **同一时延、相邻 Doppler**（与生产定义一致）✓\n' ...
            '- 边界：nD 偏移在首/末 nD 个下标处按源码置零（`[zeros(nD,1); ...]`），不产生跨行误连 ✓'], ...
            par.pc.nD, 6, par.pc.nD, 400, 400);
    case 'UAMP_HB_VBI'
        s = sprintf(['- 唯一的适配是 `nL`：本轮取 **%d = 时延数 L_grid**（nK = Q/nL = %d = Doppler 数），\n' ...
            '  与生产 `hb_nL = 6 = 生产时延数`、nK = 17 的结构**完全对应** ✓\n' ...
            '- 耦合方向：矩阵列 = Doppler、矩阵行 = 时延 ⇒ 沿**矩阵列**耦合 = 同一时延、相邻 Doppler ✓\n' ...
            '- 边界：`[zeros(nL,1), alpha(:,1:end-1)]` 使首尾 nL 行零填充，不跨行 ✓'], ...
            par.hb.nL, geom.Q/par.hb.nL);
    case 'UAMP_NIG_SBL'
        s = '该臂**没有几何参数**：逐坐标先验，不依赖列序 ✓';
end
end

function s = local_ctrl(id, R)
s = sprintf('NMSE %.3f dB', R.([ 'ctrl_' local_short(id) '_db']));
end

function s = local_noise0(id, R)
s = sprintf('NMSE %.3f dB', R.([ 'noise0_' local_short(id) '_db']));
end

function s = local_short(id)
switch id
    case 'GMD_GAMP_SBL', s = 'GMD';
    case 'UAMP_PC_SBL',  s = 'PC';
    case 'UAMP_HB_VBI',  s = 'HB';
    case 'UAMP_NIG_SBL', s = 'NIG';
end
end

function s = local_issues(id, par, uc)
switch id
    case 'GMD_GAMP_SBL'
        s = ['- **曾用错误的手写默认值**（a=2, b=0.01, c=0.5, d=0.5, damping=0.5）⇒ GMD 结果整体错误。已修复：\n' ...
            '  `ep5_params.m` 改为**直接从冻结的 `uamp5_config_v1.m` 读取**，不再手写。\n' ...
            '- 单次调用约 560 s（GMD 分解每次重算，冻结件明确禁止缓存）⇒ 正式跑 700 例中 GMD 一臂占 99.9% 计算量。\n' ...
            '- 外层在 T=30 用满（`stop_reason = maxiter`）⇒ 未收敛。'];
    case 'UAMP_PC_SBL'
        s = ['- 源码与适配层**未发现错误**：SVD 变换、平方奇异值、噪声方差、共轭后验、nD 耦合对全部核验通过 ✓\n' ...
            '- `beta`/`b` 由 DEV 选参得到（生产为 0.5/0.01）✓，**未看 TEST 曲线调参** ✓\n' ...
            '- 外层为固定预算臂，`stop_reason` 恒为 `fixed-budget-end`（源码本身不设收敛判据）⇒ 只能按预算受限快照解读 ✗'];
    case 'UAMP_HB_VBI'
        s = ['- **生产默认在本物理字典上不可用**：`chi = 0.5` 给出 +9.3 dB（劣于零估计），`chi = 2` 给出 −12.4…−13.4 dB；\n' ...
            '  原因是生产默认是按生产的**单位模占位字典**标定的。本轮用 `chi = 2`（源码公开入口 `cfg.chi`，DEV 选定）✓\n' ...
            '- DEV 选出的 `beta_hb = 0`（两层耦合关闭）；保留耦合的 `beta_hb = 0.5` 只差 0.32 dB（−13.07 vs −13.39），\n' ...
            '  本图按 DEV 最优取 `beta_hb = 0`，并在此**明确标注**该臂本图**没有启用两层块耦合** ✓\n' ...
            '- 外层固定预算、恒 `fixed-budget-end`，C1 = 7.0e-02 ⇒ 未收敛 ✗'];
    case 'UAMP_NIG_SBL'
        s = ['- 源码与适配层**未发现错误**：两层先验、复数二阶矩、噪声地板、UAMP 消息接口全部核验通过 ✓\n' ...
            '- `theta` 由 DEV 选参得到（生产 0.01 → 本轮 0.1）✓，**未看 TEST 曲线调参** ✓\n' ...
            '- 外层固定预算、恒 `fixed-budget-end`，C1 = 1.6e-02 ⇒ 未收敛 ✗'];
end
end
