# 四算法逐臂审计表

轮次：`EVA_PQ_AUDIT_20261029`｜图与数据：`eva_pq_four_arm_audit_20261030`
生成时间：2026-10-30 17:11:05

> 四项判定**分开给出**：**身份**（是不是被指定的冻结件）、**预算**（外层迭代是否合法）、> **数值**（是否有限、是否无异常）、**收敛**（是否在冻结预算内收敛）。
> 「返回有限数值」**不等于**「已经收敛」。

## GMD_GAMP_SBL

| 判定 | 结论 | 依据 |
|---|---|---|
| 身份 | **正确** | `<WORKTREE>\项目迁移\current_program_r2\algorithms\gmd_gamp_sbl\fun1_gmd_gamp_sbl_v2.m`（which 解析路径见下）；SHA-256 `d4e2ae16c8123e4ac029a893d5909d8b0bf7c21227e2e8a50f2de96cb2aae5e3`；算法版本标签 `V599U5-A1-GMD-GAMP-SBL-native-gamp-v3` |
| 预算 | **合法** | 外层 T = 30（冻结件断言 1..30，未绕过、未超上限） |
| 数值 | **通过** | 该臂 140 条臂次记录中失败 0 条；估计全部有限；无 non-finite 重置 |
| 收敛 | **未通过** | C1（最后 5 轮估计变化）实测 5.73e-03 > 门限 1e-3；`stop_reason` = `maxiter,tol` |

**身份与参数**

- 冻结文件：`<WORKTREE>\项目迁移\current_program_r2\algorithms\gmd_gamp_sbl\fun1_gmd_gamp_sbl_v2.m`
- SHA-256：`d4e2ae16c8123e4ac029a893d5909d8b0bf7c21227e2e8a50f2de96cb2aae5e3`
- 本轮实际调用参数：Tmax_outer=30, a=1, b=1e-06, c=1, d=1e-08, damping=0.1
- 冻结生产默认：Tmax_outer=30, a=1, b=1e-08, c=1, d=1e-08, damping=0.1
- 配置字段**是否被源码忽略**：**否**——对每个字段做扰动测试（扰动后估计改变即说明该字段真的被读取）；结果全部为"是"（见 `checks/audit_arm_sources.txt` 第 2 节）。
- 源码内部硬编码、**不可**由 cfg 覆盖的量：`tol_diag`=1e-13、`max_sweeps`=200000、`phi_recon_tol`=1e-10、`TA`/`TB`=10/10（均取生产值，本轮未覆盖）；GMD 分解每次调用重算（冻结件明确禁止缓存）

**公式核对**

- 分解：`gmd_decomp_v5361(A, 1e-13, 200000)`，G 为 P×r（匹配模型 24x24）、F 为 r×Q（24x48），
  重构误差 `||A-G*F||_F/||A||_F = 6.203e-14` ✓
- 噪声：噪声精度以 `alpha_eff = L/sigma2 = 3.1623e+01` 传入（源码 `fixed_noise` 时不做再学习）✓
- 两模块消息接口：`gmd_two_module_v5361(ybar, G, F, [], alpha_eff, prm)`，G 侧与 F 侧各自出消息；源码用的都是**共轭转置**（G_l 与 F_l 的转置共轭）✓
- 未发现复数共轭转置错误、未发现噪声方差误用。

**几何适配**

该臂**没有几何参数**：它直接使用给定的 A 与坐标顺序（Q=425 维），无需列序适配 ✓

**数值检查**

- 匹配模型控制（**仅诊断参考**，合成小模型 P=24/Q=48，6 个非零）：NMSE -19.401 dB
- 独立线性高斯（ridge）参考：NMSE -4.246 dB；四臂在匹配模型上均优于它（-19.4 … -20.8 dB）✓
- 无噪声极限（sigma2 = 1e-12）：NMSE -64.641 dB
- 物理 EVA 逐样本：估计全部有限，失败 0 条；实测接收 SNR 单独记录（不用作横轴）✓

**发现的问题与修复**

- **曾用错误的手写默认值**（a=2, b=0.01, c=0.5, d=0.5, damping=0.5）⇒ GMD 结果整体错误。已修复：\n  `ep5_params.m` 改为**直接从冻结的 `uamp5_config_v1.m` 读取**，不再手写。\n- 单次调用约 560 s（GMD 分解每次重算，冻结件明确禁止缓存）⇒ 正式跑 700 例中 GMD 一臂占 99.9% 计算量。\n- 外层在 T=30 用满（`stop_reason = maxiter`）⇒ 未收敛。

## UAMP_PC_SBL

| 判定 | 结论 | 依据 |
|---|---|---|
| 身份 | **正确** | `<WORKTREE>\项目迁移\current_program_r2\algorithms\pc_prior_uamp\fun3_pcprior_uamp_v2.m`（which 解析路径见下）；SHA-256 `0d14c93ee47654363cf0082a66c5dc8e197e082240e8e35212604d763d9b3903`；算法版本标签 `V599U5-A3-UAMP-PCSBL-prior-derived-v2` |
| 预算 | **合法** | 外层 T = 30（冻结件断言 1..30，未绕过、未超上限） |
| 数值 | **通过** | 该臂 140 条臂次记录中失败 0 条；估计全部有限；无 non-finite 重置 |
| 收敛 | **未通过** | C1（最后 5 轮估计变化）实测 4.31e-02 > 门限 1e-3；`stop_reason` = `fixed-budget-end` |

**身份与参数**

- 冻结文件：`<WORKTREE>\项目迁移\current_program_r2\algorithms\pc_prior_uamp\fun3_pcprior_uamp_v2.m`
- SHA-256：`0d14c93ee47654363cf0082a66c5dc8e197e082240e8e35212604d763d9b3903`
- 本轮实际调用参数：Tmax_outer=30, nD=25, beta=2, b=0.001
- 冻结生产默认：Tmax_outer=30, nD=6, beta=0.5, b=0.01
- 配置字段**是否被源码忽略**：**否**——对每个字段做扰动测试（扰动后估计改变即说明该字段真的被读取）；结果全部为"是"（见 `checks/audit_arm_sources.txt` 第 2 节）。
- 源码内部硬编码、**不可**由 cfg 覆盖的量：模式先验的 `a_c`=2 写死在源码里（`alpha = 2./(0.5*wsum+cfg.b)`），不可由 cfg 覆盖

**公式核对**

- SVD 变换：`R = U^H * ybar`、`Al = U^H * A`、`lambda = real(diag(S*S^H))`；核对 `max|diag(S*S^H) - |diag(S)|^2| = 0.000e+00`（确为**平方**奇异值）✓
- 噪声：`tau_eff = sigma2/L = 3.162278e-02`（L=1 ⇒ 等于 sigma2）✓
- 后验：共轭组合 `s_i = 1/eta_eff`、`var_i = s_i vq/(s_i+vq)`、`mu_i = (s_i/(s_i+vq)) q_hat`；
  用源码公式重算并与臂的**第 1 轮**输出比较：max|mu_arm - mu_ref| = **0.000e+00** ✓
- 模式耦合更新：`eta_eff = alpha + beta*(alpha_left + alpha_right)`（nD 偏移），`alpha = 2./(0.5*wsum + b)`，
  `wsum = eh2 + beta*(eh2_left + eh2_right)`；源码中 `a_c = 2` 写死。

**几何适配**

- 唯一的适配是 `nD`：本轮取 **25 = 时延数 L_grid**，与生产 `pc_nD = 6 = 生产时延数` 的结构一致。
- 依**真实候选坐标**列出耦合对：f ↔ f+25 共 **400** 对，**全部 400 对共享同一时延**、**0 对跨行**；
  即耦合方向 = **同一时延、相邻 Doppler**（与生产定义一致）✓
- 边界：nD 偏移在首/末 nD 个下标处按源码置零（`[zeros(nD,1); ...]`），不产生跨行误连 ✓

**数值检查**

- 匹配模型控制（**仅诊断参考**，合成小模型 P=24/Q=48，6 个非零）：NMSE -19.869 dB
- 独立线性高斯（ridge）参考：NMSE -4.246 dB；四臂在匹配模型上均优于它（-19.4 … -20.8 dB）✓
- 无噪声极限（sigma2 = 1e-12）：NMSE -33.409 dB
- 物理 EVA 逐样本：估计全部有限，失败 0 条；实测接收 SNR 单独记录（不用作横轴）✓

**发现的问题与修复**

- 源码与适配层**未发现错误**：SVD 变换、平方奇异值、噪声方差、共轭后验、nD 耦合对全部核验通过 ✓\n- `beta`/`b` 由 DEV 选参得到（生产为 0.5/0.01）✓，**未看 TEST 曲线调参** ✓\n- 外层为固定预算臂，`stop_reason` 恒为 `fixed-budget-end`（源码本身不设收敛判据）⇒ 只能按预算受限快照解读 ✗

## UAMP_HB_VBI

| 判定 | 结论 | 依据 |
|---|---|---|
| 身份 | **正确** | `<WORKTREE>\项目迁移\current_program_r2\algorithms\hb_prior_uamp\fun4_hbprior_uamp_v2.m`（which 解析路径见下）；SHA-256 `ddbc2e4295feca4671fca7305d60adc53d3ae270774d5fe0f9da90f5d5c6ba22`；算法版本标签 `V599U5-A4-UAMP-HBVBI-prior-derived-v2` |
| 预算 | **合法** | 外层 T = 30（冻结件断言 1..30，未绕过、未超上限） |
| 数值 | **通过** | 该臂 140 条臂次记录中失败 0 条；估计全部有限；无 non-finite 重置 |
| 收敛 | **未通过** | C1（最后 5 轮估计变化）实测 7.00e-02 > 门限 1e-3；`stop_reason` = `fixed-budget-end` |

**身份与参数**

- 冻结文件：`<WORKTREE>\项目迁移\current_program_r2\algorithms\hb_prior_uamp\fun4_hbprior_uamp_v2.m`
- SHA-256：`ddbc2e4295feca4671fca7305d60adc53d3ae270774d5fe0f9da90f5d5c6ba22`
- 本轮实际调用参数：Tmax_outer=30, nL=25, init=0.25, beta_hb=0, chi=2
- 冻结生产默认：Tmax_outer=30, nL=6, init=0.25, beta_hb=0.5, chi=0.5
- 配置字段**是否被源码忽略**：**否**——对每个字段做扰动测试（扰动后估计改变即说明该字段真的被读取）；结果全部为"是"（见 `checks/audit_arm_sources.txt` 第 2 节）。
- 源码内部硬编码、**不可**由 cfg 覆盖的量：`nu/2`、`theta+2` 由 cfg 的 nu/theta 决定，无其它写死量

**公式核对**

- reshape 顺序：`Omega_diag = reshape(gamma(:)./num, Q, 1)` ⇒ 平坦下标 f 属于矩阵元素 (r,c)，f = (c−1)·nL + r；\n  核验：矩阵**列**步进 Doppler 索引、**行**步进时延索引 ✓（`checks/audit_arm_sources.txt` 第 3 节）\n- 耦合方向：`num(r,c) = alpha(r,c) + beta_hb*(alpha(r,c∓1))` ⇒ 沿**矩阵列**耦合 ⇒ 同一时延、相邻 Doppler ✓\n- gamma/Omega 更新：`gamma = sqrt(max(a_num,1e-10)/lambda_hb)`、`alpha = 3*chi./(gamma^-1*mu_lm + zeta)`、\n  `zeta = (nK+1)/sum(alpha,2)`、`lambda_hb = (nL+1)/sum(gamma)`；`chi` 取自 cfg（**生效**，扰动测试通过）✓

**几何适配**

- 唯一的适配是 `nL`：本轮取 **25 = 时延数 L_grid**（nK = Q/nL = 17 = Doppler 数），
  与生产 `hb_nL = 6 = 生产时延数`、nK = 17 的结构**完全对应** ✓
- 耦合方向：矩阵列 = Doppler、矩阵行 = 时延 ⇒ 沿**矩阵列**耦合 = 同一时延、相邻 Doppler ✓
- 边界：`[zeros(nL,1), alpha(:,1:end-1)]` 使首尾 nL 行零填充，不跨行 ✓

**数值检查**

- 匹配模型控制（**仅诊断参考**，合成小模型 P=24/Q=48，6 个非零）：NMSE -20.166 dB
- 独立线性高斯（ridge）参考：NMSE -4.246 dB；四臂在匹配模型上均优于它（-19.4 … -20.8 dB）✓
- 无噪声极限（sigma2 = 1e-12）：NMSE -87.105 dB
- 物理 EVA 逐样本：估计全部有限，失败 0 条；实测接收 SNR 单独记录（不用作横轴）✓

**发现的问题与修复**

- **生产默认在本物理字典上不可用**：`chi = 0.5` 给出 +9.3 dB（劣于零估计），`chi = 2` 给出 −12.4…−13.4 dB；\n  原因是生产默认是按生产的**单位模占位字典**标定的。本轮用 `chi = 2`（源码公开入口 `cfg.chi`，DEV 选定）✓\n- DEV 选出的 `beta_hb = 0`（两层耦合关闭）；保留耦合的 `beta_hb = 0.5` 只差 0.32 dB（−13.07 vs −13.39），\n  本图按 DEV 最优取 `beta_hb = 0`，并在此**明确标注**该臂本图**没有启用两层块耦合** ✓\n- 外层固定预算、恒 `fixed-budget-end`，C1 = 7.0e-02 ⇒ 未收敛 ✗

## UAMP_NIG_SBL

| 判定 | 结论 | 依据 |
|---|---|---|
| 身份 | **正确** | `<WORKTREE>\项目迁移\current_program_r2\algorithms\nig_prior_uamp\fun5_nigprior_uamp_v2.m`（which 解析路径见下）；SHA-256 `eeb9b4afede0a5cc364638f9eab249c83a6af55450adfbd179096e79d37c4fcd`；算法版本标签 `V599U5-A5-UAMP-NIGSBL-prior-derived-v2` |
| 预算 | **合法** | 外层 T = 30（冻结件断言 1..30，未绕过、未超上限） |
| 数值 | **通过** | 该臂 140 条臂次记录中失败 0 条；估计全部有限；无 non-finite 重置 |
| 收敛 | **未通过** | C1（最后 5 轮估计变化）实测 1.64e-02 > 门限 1e-3；`stop_reason` = `fixed-budget-end` |

**身份与参数**

- 冻结文件：`<WORKTREE>\项目迁移\current_program_r2\algorithms\nig_prior_uamp\fun5_nigprior_uamp_v2.m`
- SHA-256：`eeb9b4afede0a5cc364638f9eab249c83a6af55450adfbd179096e79d37c4fcd`
- 本轮实际调用参数：Tmax_outer=30, nu=1, theta=0.1, kappa=0.3
- 冻结生产默认：Tmax_outer=30, nu=1, theta=0.01, kappa=0.3
- 配置字段**是否被源码忽略**：**否**——对每个字段做扰动测试（扰动后估计改变即说明该字段真的被读取）；结果全部为"是"（见 `checks/audit_arm_sources.txt` 第 2 节）。
- 源码内部硬编码、**不可**由 cfg 覆盖的量：`nu2 = cfg.nu/2`、`theta_den = cfg.theta+2` 由 cfg 决定，无其它写死量

**公式核对**

- 两层先验：`h ~ CN(0, tau*alpha)`，逐坐标共轭后验 `s_i = tau*alpha`、\n  `var_i = s_i*vq/(s_i+vq)`、`mu_i = (s_i/(s_i+vq))q_hat`（与 PC 同族的复数共轭组合）✓\n- 超参更新：`alpha = (nu/2 + postMom/tau)/(nu/2+2)`、`tau = (kappa*(theta+2)*tau_eff + postMom/alpha)/(theta+2)`；\n  `postMom = |mu_i|² + var_i`（**复数二阶矩**，含方差项）✓；噪声地板 `kappa*tau_eff` 由 cfg.kappa 决定 ✓\n- UAMP 消息接口：`uamp_likelihood_paper_local(R, Al, lambda, h_hat, vh, tau_eff, 'faithful')` ✓\n- 图例名 `UAMP-NIG-SBL` 与源码的 `algorithm_version` 一致（不是原 E-SBL、不是非 UAMP 实现）✓

**几何适配**

该臂**没有几何参数**：逐坐标先验，不依赖列序 ✓

**数值检查**

- 匹配模型控制（**仅诊断参考**，合成小模型 P=24/Q=48，6 个非零）：NMSE -20.840 dB
- 独立线性高斯（ridge）参考：NMSE -4.246 dB；四臂在匹配模型上均优于它（-19.4 … -20.8 dB）✓
- 无噪声极限（sigma2 = 1e-12）：NMSE -126.891 dB
- 物理 EVA 逐样本：估计全部有限，失败 0 条；实测接收 SNR 单独记录（不用作横轴）✓

**发现的问题与修复**

- 源码与适配层**未发现错误**：两层先验、复数二阶矩、噪声地板、UAMP 消息接口全部核验通过 ✓\n- `theta` 由 DEV 选参得到（生产 0.01 → 本轮 0.1）✓，**未看 TEST 曲线调参** ✓\n- 外层固定预算、恒 `fixed-budget-end`，C1 = 1.6e-02 ⇒ 未收敛 ✗

## 附：本次数据核对（`audit_four_arm.m`）

| 核对项 | 结果 |
|---|---|
| 从保存的 h_hat / h_true 重算 NMSE_linear，与逐样本表中的 NMSE 列比较 | 最大相对差 **0.000e+00** |
| 真值 h 从物理信道重新推导，与保存值比较 | 最大相对差 **0.000e+00** |
| (信道, SNR) 对是否唯一、是否落在 TEST 段、噪声种子是否符合登记公式 | 唯一 ✓ / 全部在 TEST 段 ✓ / 全部符合 ✓ |
| 四个臂是否共享同一 A、Y、sigma2、真值与系数顺序 | 是（case 一次构造后分发给五臂；字典与信道无关，全局同一 A）✓ |
| 与已有五臂汇总表逐点对照 | 最大差 **4.8e-09 dB**（浮点求和次序） |
| 二次取对数问题 | 已消除：主曲线 = 10log10(mean(线性 NMSE))；逐点与汇总表一致 ✓ |
| 删掉 BG 曲线后其余四臂的数值与置信区间是否变化 | **未变**：28 个 (SNR, 臂) 点的均值/区间/辅助口径最大差 **0.000e+00 dB**（bootstrap 随机流按五臂同序消耗） |
| 数值失败 vs 收敛失败 | 分开统计：数值失败 0 条；收敛失败为**全部 560 条**（五臂均 `maxiter` 或固定预算末仍在漂移） |
| 记录条数 | 20 × 7 × 4 = **560** 条，全部存在 ✓ |

> 匹配模型控制使用**合成**模型，只用来检查维度、尺度与数值行为；> **不得**当作物理 EVA 性能，也**不得**替代生产算法。
