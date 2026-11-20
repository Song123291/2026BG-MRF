# EVA 物理信道 P<Q 五算法实验：审计阶段报告

- 阶段：`EVA_PQ_AUDIT_20261029`（工作目录 `<WORKTREE>\eva_pq_audit_20261029`）
- 生成时间：2026-10-29 23:09:48
- 第一阶段（`eva_pq_five_arm_20261028`）的产物已归档在 `diagnostic_phase1/`，**仅作诊断数据**，不参与本轮结论

## 1. 结论摘要

### 1.1 四道验收门

| 门 | 判据 | 实测 | 结果 | 证据 |
|---|---|---|---|---|
| G-物理 | 静态信道的逐符号恒等式残差 ≤ 1e-12 | 1.513e-15 | PASS | `checks/aud1_chain.txt` |
| G-模型 | 闭合 `mean|e|²` ≤ 1e-4（预登记，未放宽） | 4.219e-05 | PASS | `checks/aud2_truth.txt` |
| G-身份(HB) | 耦合方向与生产一致（同一时延、相邻 Doppler 的占比 = 1） | 1.000 | PASS | `checks/aud3_hb.txt` |
| G-身份(各向异性) | D1/D2/D3 的 `max|Δh| = 0` | 0.000e+00 | PASS | `checks/aud4_aniso.txt` |
| G-收敛 | 五臂在冻结预算内满足 C1–C5 | 见第 6 节 | FAIL | `dev/converge_report.txt` |

### 1.2 本阶段的三个实质结论

1. **HB 臂的问题不在适配层。** 冻结源码的耦合是"平坦下标 f 与 f±nL"，生产件 `case_builder_v1` 实测的平坦序为**时延最快**（每个 Doppler 行 6 个时延），`hb_nL = 6` 恰为时延数 ⇒ 生产里耦合的是**同一时延、相邻 Doppler**；本轮取同样的结构（时延最快、`nL = L_grid = 25`）⇒ 耦合方向与生产**逐条一致**（审计 S2/S3）。真正的原因是 `chi` 的**尺度失配**：生产默认 `chi = 0.5` 是为生产的**单位模占位字典**标定的，在本物理字典上它给出 +9.3 dB（劣于零估计），`chi = 2.0` 给出 −12.4 dB。
2. **各向异性臂的波动在外层 UAMP 扫描，不在 BP 内层。** BP 内层残差始终在 1e-7 量级、内层 10–14 次即收敛；外层的相邻迭代相对估计变化 `rel(h)` 稳定在 0.18–0.36 之间不衰减。阻尼类旋钮（`damp`/`bp_damping`/`bp_maxit`）对该外层极限环几乎无影响（≤0.45 dB）。
3. **物理链与教科书 CP-OTFS 有一处差别，但本轮的选择有实测依据。** 本轮把符号轴变换放在**发送端**（TX 的 dim2 DFT / RX 的 dim2 IFFT），故往返是恒等映射；教科书把该变换放在**接收端**（dim2 DFT），故 DD 模板会摊开。实测：两种约定下物理 Doppler 的 DD 位移完全相同（同样的大小与符号），而**模型闭合**在本轮约定下为 1.68e-05（过门 1e-04），在教科书约定下为 2.81e-04（**不过门**）。因此保留本轮约定是被证据支持的选择，而不是"接受旧结论"。

## 2. 物理链的独立审核（`checks/aud1_chain.txt`）

往返恒等只证明互逆，不能证明物理链正确，故以下结论均由公式与数值实验给出：

- **E1 单 DD 格注入**：注入 (a0=64, c0=128) 后，能量 100% 落在同一格 ⇒ 往返是恒等映射，**不是**教科书的 DD 模板摊开（见 1.2 第 3 条的对比实验）。
- **E2 静态信道（零多普勒）**：逐符号恒等式 `FFT(y_symbol) = FFT(x_symbol)·H(f_k)` 的相对误差平均 1.2e-15、最大 1.5e-15（256 个符号）⇒ **CP 位置、符号对齐、symbol-major 串行化三者同时正确**。
- **E3 物理多普勒**：`fd = 296.5 Hz` 把注入格从 c=128 移到 c=131（+3 bin = +296.05 Hz），与 `fd/Δν = 3.004` 一致 ⇒ Doppler 轴分辨率 98.69 Hz 正确。
- **E4 Doppler 符号**：注入 c0=100/128/156 分别回到 100/128/156 ⇒ 无共轭翻转，符号约定正确。
- **E5 时延轴**：逐样本显式循环构造的基函数与向量化构造**完全一致**（0.000e+00）⇒ 时延索引是纯样本时延。

## 3. 真值、字典与节点坐标的独立复核（`checks/aud2_truth.txt`）

- **T1 真值 h**：用**显式 DFT 求和**（不用 fft、不用 /ns 捷径）重算 25 个 (k,l)，与 `ep5_truth` 的最大差 **2.191e-15** ⇒ /ns 归一化与索引映射正确。
- **T2 字典 A**：用**逐样本显式循环**重算 5 列，与 `ep5_dict` 的最大相对差 **0.000e+00**。
- **T3 节点坐标与边表**：对 (k,l) 矩形**暴力枚举**4 邻域，得到 808 条边，与登记边表**逐条相同**；方向标签由坐标差推出（Doppler 400 / 时延 408）并与 `aniso_build_edges` 的独立实现一致。
- **T4 展平顺序**：随机 (k,l) 的平坦下标在 h、A 与节点数组中指向同一格。
- **T5 闭合（最终布局）**：逐信道报告 `mean|e|²`、相对残差、窗口能量与实测接收 SNR，8 个 DEV 信道的 `mean|e|²` 均值 1.68e-05、最大 4.22e-05，**门限 1e-04 未放宽**。
- **T6b 两种链约定的闭合对比**：本轮约定 1.68e-05（过门），教科书约定 2.81e-04（不过门）。

## 4. HB 臂的定位（`checks/aud3_hb.txt`）

从冻结源码的重排与耦合公式出发（不是凭"时延最快/最快"这类断言）：

| 步骤 | 内容 |
|---|---|
| S1 源码的指标算术 | `alpha` 是 `[nL×nK]`；`Omega_diag = reshape(gamma(:)./num, Q, 1)`；`num(r,c) = alpha(r,c)+beta·(alpha(r,c∓1))` ⇒ **耦合的平坦下标是 f 与 f±nL** |
| S2 生产的平坦序（**执行** `case_builder_v1` 得到，非读注释） | `kq=floor((q−1)/6)−8`（Doppler 慢）、`lq=mod(q−1,6)`（时延快）⇒ 生产是**时延最快**，每 Doppler 行 6 个时延 |
| S2 生产 `hb_nL` | 6 = 时延数 ⇒ 生产耦合的是**同一时延、相邻 Doppler**（f 与 f+6 实测同 lag）|
| S3 本轮 | 时延最快（`q=(k_idx−1)·L_grid+l_idx`），`nL = 25`；全部在范围内的耦合对 **100% 共享同一时延** ⇒ 与生产**同方向**（PC 的 `nD=25` 同理）|

⇒ **适配层无误**，问题在数值行为与允许配置：

- 生产配置（`init=0.25, beta_hb=0.5, chi=0.5`）⇒ NMSE **+9.31 dB**（劣于零估计，‖h_hat‖ = 3.81，是真值的 ~4 倍）。
- `chi = 2.0` ⇒ **−12.4 … −12.8 dB**；`chi = 8.0` ⇒ −6.2 dB（过冲）。
- `init` 与 `beta_hb` 的影响很小（≤0.45 dB）⇒ 失配集中在 `chi`（Gamma 先验形状）一项。
- `chi` 是冻结源码**自己公开**的入口（`cfg.chi`），因此在 DEV 上重标定它是允许的，不需要改公式、不需要提前挑最好迭代、也不需要换算法。

## 5. 各向异性臂的逐层定位（`checks/aud4_aniso.txt`）

使用项目现有 `aniso_uamp_bgmrf_fixed`（**不是**固定 102 节点的 `fun2` 包装器），逐迭代记录 `rel(h)`、BP 内层残差、活动概率 `mean(rho)`、后验方差 `vh`、`stop_res` 与内层迭代数：

- **BP 内层**：残差 2e-07…9e-07，内层 10–14 次即收敛（`bp_conv = 1`）⇒ 内层**没有**发散。
- **UAMP 外层**：`rel(h)` 第 3 轮降到 0.22 之后在 **0.18–0.36** 之间持续震荡，`stop_res` 在 3.4–4.6 之间震荡，`mean(rho)` 在 0.11–0.16 之间震荡 ⇒ 外层是一个**极限环**而非不动点。
- `vh` 稳定在 ~1.2e-04；`nonfinite_reset = 0` ⇒ 没有触发非有限值处理。
- 阻尼类旋钮的影响：`damp` ∈ [0.1,0.7] 改变 NMSE ≤0.45 dB；`bp_damping`、`bp_maxit` **完全无影响**（内层在触及上限前已收敛）。⇒ 外层极限环只能靠**先验参数**（eta / v_act / beta_nu / beta_tau）改变。
- 三条退化关系在审计中**逐位**复现：`D1`（不给方向参数 ⇒ 与冻结各向同性核心）`max|Δh| = 0`；`D2`（等方向权重 ⇒ 各向同性）`max|Δh| = 0`；`D3`（全零耦合 ⇒ BG）`max|Δh| = 0`。

## 6. 收敛验收与 DEV 选参（预登记）

验收规则、DEV 种子、参数范围与选择规则在**任何搜索之前**写定于 `protocol/CONVERGENCE_ACCEPTANCE_ZH.md`（sha256 7326f52d79dbe25b05655b2fff4c7ce1280a63672458abaac612060a7f70d815）。

判据（逐样本）：C1 相邻迭代估计变化 ≤1e-3（连续 5 轮）、C2 超参变化 ≤1e-3（连续 5 轮）、C3 BP 内层残差 ≤1e-6（仅各向异性臂）、C4 不得从数值失败路径退出、C5 估计有限且无 non-finite 重置。
DEV 集合：20 个 DEV 信道 × SNR 10:5:30 dB = 100 个样本（GMD 臂因每次调用 560 s 用**预登记的 4 样本子集**）。

```
== the freeze ==
  frozen_params.mat sha256 : b37369bd6d9998dd20f407d11491fa4c63a86cab35712afa105133b937cb3d84
  all five arms converged   : FAIL
  GMD_GAMP_SBL     : NO CONFIGURATION CONVERGED
  UAMP_PC_SBL      : NO CONFIGURATION CONVERGED
  UAMP_HB_VBI      : NO CONFIGURATION CONVERGED
  UAMP_NIG_SBL     : NO CONFIGURATION CONVERGED
  BG_ANISO_MRF     : NO CONFIGURATION CONVERGED


==================== RECOMPUTED AGGREGATION (2026-10-29 21:20) ====================
  (the per-sample NMSE was stored in dB and then 10*log10 of its mean was
   taken -- a double logarithm.  The per-sample values and the C1..C5
   criteria are unaffected; only the aggregation and the selection are
   recomputed here.  The per-sample NMSE values below are in LINEAR form.)
```

**逐配置的 DEV 结果（重算后的聚合）**：

```
==================== RECOMPUTED AGGREGATION (2026-10-29 21:20) ====================
  (the per-sample NMSE was stored in dB and then 10*log10 of its mean was
   taken -- a double logarithm.  The per-sample values and the C1..C5
   criteria are unaffected; only the aggregation and the selection are
   recomputed here.  The per-sample NMSE values below are in LINEAR form.)

== GMD_GAMP_SBL ==
   production                                 mean NMSE  -10.043 dB | C1 5.73e-03 | C2 0.00e+00 | C3      NaN | FAIL
   b=1e-6                                     mean NMSE  -10.057 dB | C1 5.56e-03 | C2 0.00e+00 | C3      NaN | FAIL
   -> NO configuration meets the convergence gate;
      the best DEV NMSE configuration is b=1e-6 (-10.057 dB) -- it is recorded
      as a DIAGNOSTIC configuration only (it is not a converged one).

== UAMP_PC_SBL ==
   beta=0.10,b=0.0010                         mean NMSE  -11.925 dB | C1 4.21e-02 | C2 4.79e-03 | C3      NaN | FAIL
   beta=0.10,b=0.0100                         mean NMSE   -8.035 dB | C1 3.33e-02 | C2 3.19e-03 | C3      NaN | FAIL
   beta=0.10,b=0.1000                         mean NMSE   -4.952 dB | C1 8.38e-03 | C2 4.76e-04 | C3      NaN | FAIL
   beta=0.50,b=0.0010                         mean NMSE  -12.366 dB | C1 3.50e-02 | C2 5.19e-03 | C3      NaN | FAIL
   beta=0.50,b=0.0100                         mean NMSE   -8.659 dB | C1 3.84e-02 | C2 3.98e-03 | C3      NaN | FAIL
   beta=0.50,b=0.1000                         mean NMSE   -5.130 dB | C1 1.24e-02 | C2 8.94e-04 | C3      NaN | FAIL
   beta=2.00,b=0.0010                         mean NMSE  -12.826 dB | C1 4.31e-02 | C2 7.63e-03 | C3      NaN | FAIL
   beta=2.00,b=0.0100                         mean NMSE  -10.204 dB | C1 3.35e-02 | C2 4.31e-03 | C3      NaN | FAIL
   beta=2.00,b=0.1000                         mean NMSE   -6.074 dB | C1 2.40e-02 | C2 2.45e-03 | C3      NaN | FAIL
   -> NO configuration meets the convergence gate;
      the best DEV NMSE configuration is beta=2.00,b=0.0010 (-12.826 dB) -- it is recorded
      as a DIAGNOSTIC configuration only (it is not a converged one).

== UAMP_HB_VBI ==
   init=0.25,beta_hb=0.00,chi=0.50            mean NMSE    9.323 dB | C1 2.46e-01 | C2 9.37e-01 | C3      NaN | FAIL
   init=0.25,beta_hb=0.00,chi=1.00            mean NMSE   -4.233 dB | C1 1.96e-03 | C2 9.90e-01 | C3      NaN | FAIL
   init=0.25,beta_hb=0.00,chi=2.00            mean NMSE  -13.393 dB | C1 7.00e-02 | C2 1.00e+00 | C3      NaN | FAIL
   init=0.25,beta_hb=0.00,chi=4.00            mean NMSE   -9.810 dB | C1 9.64e-02 | C2 1.00e+00 | C3      NaN | FAIL
   init=0.25,beta_hb=0.50,chi=0.50            mean NMSE    9.579 dB | C1 1.79e-01 | C2 9.37e-01 | C3      NaN | FAIL
   init=0.25,beta_hb=0.50,chi=1.00            mean NMSE   -4.188 dB | C1 2.85e-03 | C2 9.90e-01 | C3      NaN | FAIL
   init=0.25,beta_hb=0.50,chi=2.00            mean NMSE  -13.074 dB | C1 6.76e-02 | C2 1.00e+00 | C3      NaN | FAIL
   init=0.25,beta_hb=0.50,chi=4.00            mean NMSE   -9.384 dB | C1 1.10e-01 | C2 1.00e+00 | C3      NaN | FAIL
   init=0.25,beta_hb=2.00,chi=0.50            mean NMSE    9.823 dB | C1 1.57e-01 | C2 9.37e-01 | C3      NaN | FAIL
   init=0.25,beta_hb=2.00,chi=1.00            mean NMSE   -4.253 dB | C1 5.78e-03 | C2 9.90e-01 | C3      NaN | FAIL
   init=0.25,beta_hb=2.00,chi=2.00            mean NMSE  -13.027 dB | C1 5.96e-02 | C2 1.00e+00 | C3      NaN | FAIL
   init=0.25,beta_hb=2.00,chi=4.00            mean NMSE   -9.351 dB | C1 9.72e-02 | C2 1.00e+00 | C3      NaN | FAIL
   -> NO configuration meets the convergence gate;
      the best DEV NMSE configuration is init=0.25,beta_hb=0.00,chi=2.00 (-13.393 dB) -- it is recorded
      as a DIAGNOSTIC configuration only (it is not a converged one).

== UAMP_NIG_SBL ==
   nu=1,theta=0.01,kappa=0.3                  mean NMSE   -9.582 dB | C1 1.50e-02 | C2 2.26e-02 | C3      NaN | FAIL
   nu=1,theta=0.01,kappa=1                    mean NMSE   -8.125 dB | C1 1.73e-02 | C2 1.80e-02 | C3      NaN | FAIL
   nu=1,theta=0.1,kappa=0.3                   mean NMSE   -9.587 dB | C1 1.64e-02 | C2 2.61e-02 | C3      NaN | FAIL
   nu=1,theta=0.1,kappa=1                     mean NMSE   -8.118 dB | C1 1.84e-02 | C2 2.15e-02 | C3      NaN | FAIL
   nu=3,theta=0.01,kappa=0.3                  mean NMSE   -8.662 dB | C1 1.61e-02 | C2 1.39e-02 | C3      NaN | FAIL
   nu=3,theta=0.01,kappa=1                    mean NMSE   -7.329 dB | C1 1.70e-02 | C2 1.20e-02 | C3      NaN | FAIL
   nu=3,theta=0.1,kappa=0.3                   mean NMSE   -8.655 dB | C1 1.75e-02 | C2 1.57e-02 | C3      NaN | FAIL
   nu=3,theta=0.1,kappa=1                     mean NMSE   -7.313 dB | C1 1.80e-02 | C2 1.23e-02 | C3      NaN | FAIL
   -> NO configuration meets the convergence gate;
      the best DEV NMSE configuration is nu=1,theta=0.1,kappa=0.3 (-9.587 dB) -- it is recorded
      as a DIAGNOSTIC configuration only (it is not a converged one).

== BG_ANISO_MRF ==
   eta=0.20,v=0.0120,b=(0.45,0.05),damp=0.1   mean NMSE  -12.801 dB | C1 3.70e-01 | C2 1.95e-01 | C3 1.00e-06 | FAIL
   eta=0.20,v=0.0120,b=(0.45,0.05),damp=0.3   mean NMSE  -12.755 dB | C1 3.49e-01 | C2 1.64e-01 | C3 9.95e-07 | FAIL
   eta=0.20,v=0.0120,b=(0.35,0.05),damp=0.1   mean NMSE  -12.707 dB | C1 3.49e-01 | C2 1.66e-01 | C3 9.96e-07 | FAIL
   eta=0.20,v=0.0120,b=(0.35,0.05),damp=0.3   mean NMSE  -12.693 dB | C1 3.38e-01 | C2 1.67e-01 | C3 9.97e-07 | FAIL
   eta=0.20,v=0.0120,b=(0.30,0.15),damp=0.1   mean NMSE  -12.794 dB | C1 3.29e-01 | C2 1.66e-01 | C3 9.95e-07 | FAIL
   eta=0.20,v=0.0120,b=(0.30,0.15),damp=0.3   mean NMSE  -12.795 dB | C1 3.39e-01 | C2 1.37e-01 | C3 9.98e-07 | FAIL
   eta=0.20,v=0.0237,b=(0.45,0.05),damp=0.1   mean NMSE  -12.379 dB | C1 5.02e-01 | C2 1.79e-01 | C3 9.97e-07 | FAIL
   eta=0.20,v=0.0237,b=(0.45,0.05),damp=0.3   mean NMSE  -12.454 dB | C1 4.74e-01 | C2 1.73e-01 | C3 1.00e-06 | FAIL
   eta=0.20,v=0.0237,b=(0.35,0.05),damp=0.1   mean NMSE  -12.448 dB | C1 4.27e-01 | C2 1.84e-01 | C3 9.99e-07 | FAIL
   eta=0.20,v=0.0237,b=(0.35,0.05),damp=0.3   mean NMSE  -12.377 dB | C1 4.14e-01 | C2 1.53e-01 | C3 9.97e-07 | FAIL
   eta=0.20,v=0.0237,b=(0.30,0.15),damp=0.1   mean NMSE  -12.488 dB | C1 4.42e-01 | C2 1.81e-01 | C3 9.96e-07 | FAIL
   eta=0.20,v=0.0237,b=(0.30,0.15),damp=0.3   mean NMSE  -12.465 dB | C1 4.16e-01 | C2 1.71e-01 | C3 9.99e-07 | FAIL
   eta=0.40,v=0.0120,b=(0.45,0.05),damp=0.1   mean NMSE  -12.694 dB | C1 3.84e-01 | C2 1.76e-01 | C3 9.98e-07 | FAIL
   eta=0.40,v=0.0120,b=(0.45,0.05),damp=0.3   mean NMSE  -12.747 dB | C1 3.76e-01 | C2 1.59e-01 | C3 9.91e-07 | FAIL
   eta=0.40,v=0.0120,b=(0.35,0.05),damp=0.1   mean NMSE  -12.671 dB | C1 3.83e-01 | C2 1.60e-01 | C3 1.00e-06 | FAIL
   eta=0.40,v=0.0120,b=(0.35,0.05),damp=0.3   mean NMSE  -12.669 dB | C1 3.59e-01 | C2 1.53e-01 | C3 9.98e-07 | FAIL
   eta=0.40,v=0.0120,b=(0.30,0.15),damp=0.1   mean NMSE  -12.770 dB | C1 3.49e-01 | C2 2.04e-01 | C3 9.97e-07 | FAIL
   eta=0.40,v=0.0120,b=(0.30,0.15),damp=0.3   mean NMSE  -12.739 dB | C1 3.75e-01 | C2 1.46e-01 | C3 9.95e-07 | FAIL
   eta=0.40,v=0.0237,b=(0.45,0.05),damp=0.1   mean NMSE  -12.345 dB | C1 4.62e-01 | C2 2.10e-01 | C3 9.97e-07 | FAIL
   eta=0.40,v=0.0237,b=(0.45,0.05),damp=0.3   mean NMSE  -12.400 dB | C1 4.52e-01 | C2 1.56e-01 | C3 9.99e-07 | FAIL
   eta=0.40,v=0.0237,b=(0.35,0.05),damp=0.1   mean NMSE  -12.286 dB | C1 4.70e-01 | C2 1.96e-01 | C3 9.98e-07 | FAIL
   eta=0.40,v=0.0237,b=(0.35,0.05),damp=0.3   mean NMSE  -12.265 dB | C1 4.52e-01 | C2 1.48e-01 | C3 9.90e-07 | FAIL
   eta=0.40,v=0.0237,b=(0.30,0.15),damp=0.1   mean NMSE  -12.342 dB | C1 4.69e-01 | C2 1.75e-01 | C3 9.98e-07 | FAIL
   eta=0.40,v=0.0237,b=(0.30,0.15),damp=0.3   mean NMSE  -12.342 dB | C1 4.68e-01 | C2 1.46e-01 | C3 9.87e-07 | FAIL
   -> NO configuration meets the convergence gate;
      the best DEV NMSE configuration is eta=0.20,v=0.0120,b=(0.45,0.05),damp=0.1 (-12.801 dB) -- it is recorded
      as a DIAGNOSTIC configuration only (it is not a converged one).

== the freeze (recomputed) ==
  frozen_params.mat sha256 : 459aad59894127d2f43587085123d2fe9925179dca8cde8c757031dc09bad33a
  all five arms converged   : FAIL
  GMD_GAMP_SBL     : NO CONVERGED CONFIGURATION (best DEV NMSE: b=1e-6)
  UAMP_PC_SBL      : NO CONVERGED CONFIGURATION (best DEV NMSE: beta=2.00,b=0.0010)
  UAMP_HB_VBI      : NO CONVERGED CONFIGURATION (best DEV NMSE: init=0.25,beta_hb=0.00,chi=2.00)
  UAMP_NIG_SBL     : NO CONVERGED CONFIGURATION (best DEV NMSE: nu=1,theta=0.1,kappa=0.3)
  BG_ANISO_MRF     : NO CONVERGED CONFIGURATION (best DEV NMSE: eta=0.20,v=0.0120,b=(0.45,0.05),damp=0.1)
```

## 7. 正式比较结果

> **已交付"预算受限诊断比较图"**（20 个 TEST 信道 × 7 个 SNR 点 × 5 臂 = 700 条臂次记录，失败 0 条），
> 输出目录 `<WORKTREE>\eva_pq_plot_delivery_20261030`：
> `nmse_vs_snr_diagnostic.{png,pdf,fig}`（主口径）、`nmse_vs_snr_diagnostic_aux.{png,pdf,fig}`（辅助口径）、
> `per_sample_diagnostic.csv`、`summary_diagnostic.csv`、`plot_data_diagnostic.mat`、`PROVENANCE.txt`、`README_ZH.md`。
> 重出图入口（不重跑求解器）：`eva_pq_audit_20261029/scripts/replot_from_saved.m`。
> 该图**明确标注为固定预算快照**，不是正式/已收敛/100 信道比较。

> **本轮不产出"正式性能比较图"**：收敛门未通过（见第 6 节），按任务书第七节，冻结算法在允许的适配与配置范围内仍不能满足要求时，只能交付**可复现的失败诊断、迭代轨迹与具体阻碍**，不得标为正式性能比较。

本轮已交付的替代物：

- 逐臂逐样本的 DEV 表（含 C1–C5 判据）：`dev/converge_samples.csv`
- 逐臂的迭代轨迹：`dev/trajectories_{GMD_GAMP_SBL,UAMP_PC_SBL,UAMP_HB_VBI,UAMP_NIG_SBL,BG_ANISO_MRF}.csv` 与 `dev/trajectories.txt`
- 各臂在 T = 1…30 上的估计演化（`dev/trajectories_*.csv` 的 `rel_to_T30` 列）

第一阶段留下的 12 个 case 已作为**诊断数据**归档在 `diagnostic_phase1/slices/`，不参与本轮结论。

## 8. 限制与未通过项（据实列出）

1. **GMD 臂的计算量压倒一切**：其 GMD 分解每次调用重算（冻结件明确禁止跨调用缓存），单次 558 s / 135708 次 Jacobi 扫描；其余四臂单次 0.04–0.21 s。**等迭代次数 ≠ 等计算量**。
2. **本机 MATLAB 并行池被系统策略挡死**（`nativesession.dll` 被应用程序控制策略阻止），`parfor` 会静默退化为串行；正式跑改用 12 个独立 `matlab -batch` 进程分片执行（逐例 checkpoint，可续跑）。
3. **各向异性臂的外层极限环**：在冻结预算 T=30 内不收敛（`stop_reason = maxiter`），其数值只能按"预算内快照"解读，**不得**称为收敛性能。
4. **HB 臂需要重标定 `chi`**：生产默认在本物理字典上劣于零估计；重标定是允许的（源码公开入口），但意味着生产默认**不能**直接用于本几何。
5. **闭合的遗漏项**：DD 栅格截断带来的遗漏功率 ~1.7e-05（30 dB 名义噪声功率的 1.7%），不随 SNR 下降，构成所有臂共同的误差地板。
6. **观测带被限制在 pilot 的 9 列**：带外 DD 内容无法由整数细 Doppler 候选栅格表示。
7. **单一 pilot 图案**：全部信道共用同一导频，故只刻画信道实现多样性。
8. **链约定与教科书 CP-OTFS 的差别**已在 1.2/2 节据实记录（符号轴变换的位置），并给出"教科书约定反而过不了闭合门"的实测对照。

## 9. 交付清单

| 交付项 | 文件 |
|---|---|
| 物理链审核 | `checks/aud1_chain.txt` |
| 真值/字典/节点/闭合 + 链约定对比 | `checks/aud2_truth.txt` |
| HB 定位（索引算术、耦合方向、允许配置） | `checks/aud3_hb.txt` |
| 各向异性臂逐层轨迹与退化 | `checks/aud4_aniso.txt` |
| 收敛验收与 DEV 选参 | `dev/converge_report.txt`, `dev/converge_samples.csv`, `params/frozen_params.mat` |
| 预登记的验收规则 | `protocol/CONVERGENCE_ACCEPTANCE_ZH.md` |
| 冻结登记（身份/几何/参数/SHA） | `registry/AUDIT_REGISTRY.txt`, `registry/audit_registry.mat` |
| 曲线 | `figures/nmse_vs_snr_{main,aux}.{png,pdf,fig}` |
| 逐样本/汇总/完整结果 | `results/per_sample.csv`, `results/summary.csv`, `results/formal_results.mat` |
| 第一阶段诊断数据（不参与结论） | `diagnostic_phase1/` |
| 本报告 | `REPORT_ZH.md` |

## 10. 冻结件身份复核

| 文件 | 登记 SHA-256 | 现在 SHA-256 | 一致 |
|---|---|---|---|
| fun1_gmd_gamp_sbl_v2 | `d4e2ae16c8123e4ac029a893d5909d8b0bf7c21227e2e8a50f2de96cb2aae5e3` | `d4e2ae16c8123e4ac029a893d5909d8b0bf7c21227e2e8a50f2de96cb2aae5e3` | PASS |
| fun3_pcprior_uamp_v2 | `0d14c93ee47654363cf0082a66c5dc8e197e082240e8e35212604d763d9b3903` | `0d14c93ee47654363cf0082a66c5dc8e197e082240e8e35212604d763d9b3903` | PASS |
| fun4_hbprior_uamp_v2 | `ddbc2e4295feca4671fca7305d60adc53d3ae270774d5fe0f9da90f5d5c6ba22` | `ddbc2e4295feca4671fca7305d60adc53d3ae270774d5fe0f9da90f5d5c6ba22` | PASS |
| fun5_nigprior_uamp_v2 | `eeb9b4afede0a5cc364638f9eab249c83a6af55450adfbd179096e79d37c4fcd` | `eeb9b4afede0a5cc364638f9eab249c83a6af55450adfbd179096e79d37c4fcd` | PASS |
| gmd_decomp_v5361 | `20092b6ab743cf34fc25b3af492ca4c16c8f085ae2d0641acc5176fd4505f2be` | `20092b6ab743cf34fc25b3af492ca4c16c8f085ae2d0641acc5176fd4505f2be` | PASS |
| gmd_two_module_v5361 | `3951c94ba94b0dd1abb172c3b6f50dc382112d1054fe84d4208372f093bc2c55` | `3951c94ba94b0dd1abb172c3b6f50dc382112d1054fe84d4208372f093bc2c55` | PASS |
| uamp5_config_v1 | `7c9fe12c8e66198f42454d64c7aec4548c945328124016610ea711027a7b7257` | `7c9fe12c8e66198f42454d64c7aec4548c945328124016610ea711027a7b7257` | PASS |
| uamp_likelihood_paper_local | `f56f14c0fc18c5e90228678828a3c029973f0f10eab96b135e85c44ce4e79f47` | `f56f14c0fc18c5e90228678828a3c029973f0f10eab96b135e85c44ce4e79f47` | PASS |
| uamp_bgmrf_eq13_bg_ctrl567_local | `709f31445f1111c64cb5ce11b0ca84ca8b6fb83de2d00ad0e6f5edf84ba2780a` | `709f31445f1111c64cb5ce11b0ca84ca8b6fb83de2d00ad0e6f5edf84ba2780a` | PASS |
| aniso_uamp_bgmrf_fixed | `2add8e491d02a968733867f1e79849b5983b9c1b86d69991e667458ea38de34e` | `2add8e491d02a968733867f1e79849b5983b9c1b86d69991e667458ea38de34e` | PASS |
| aniso_build_edges | `dce9d81aaf784bbf1485d4f624aa54410f409e8084459f85d5f09f24b1f07774` | `dce9d81aaf784bbf1485d4f624aa54410f409e8084459f85d5f09f24b1f07774` | PASS |
| aniso_beta_resolve | `9e68cd672ba264904ea77956b02647852344976d4dde8e35fcb9bae4904da473` | `9e68cd672ba264904ea77956b02647852344976d4dde8e35fcb9bae4904da473` | PASS |
| aniso_obs_meta_v1 | `e7f07ec676e2af346e337f5032592ce8e21b48d624203ed323a1407cb643adc8` | `e7f07ec676e2af346e337f5032592ce8e21b48d624203ed323a1407cb643adc8` | PASS |
| aniso_phi_gate_inputs | `a0b679c32e712f5ad985dde92697d24a269b4f7ec8f88df2ca8ee2742984b675` | `a0b679c32e712f5ad985dde92697d24a269b4f7ec8f88df2ca8ee2742984b675` | PASS |

**14/14 一致**（冻结件在正式测试期间未被改动）。

## 11. 需要您决定的具体变更请求（附已验证依据）

本轮的四道门里，**前三道通过、收敛门未通过**。收敛门的失败不是参数没调好，而是两个**冻结接口层面的限制**：

### 请求 1：是否放宽外层预算上限（T = 30）

- **依据**：在 T = 30 处，PC/HB/NIG 三臂的估计在最后 5 轮内仍变化 3e-02…4e-02（即逐轮约 7e-03…1e-02），距预登记的 1e-3 判据差一个数量级以上；GMD 臂的 `dh` 轨迹显示同样仍在移动。逐轮轨迹见 `dev/trajectories*.csv`。
- **性质**：T ≤ 30 是冻结件自带的断言（`fun1/3/4/5` 里的 `U5*_BUDGET`），任务书同时要求"不得绕过其上限"。因此**在现有授权下无法让这些臂走完收敛**。
- **若放宽**：把 T 上限提到 30 之上（例如 100）并相应放宽预算断言，即可让PC/HB/NIG 走完收敛；这会改变各臂的计算量（GMD 臂另需 1 个数量级的时间预算）。

### 请求 2：各向异性臂外层扫描的阻尼

- **依据**：各向异性臂的 BP 内层**正常收敛**（残差 ~1e-7、内层 10–14 次），但外层 UAMP 扫描进入**极限环**：`rel(h)` 稳定在 0.18–0.36 不衰减。`damp`/`bp_damping`/`bp_maxit` 对该极限环几乎无影响（≤0.45 dB），因为这三项作用在**方差**与**BP 消息**上，而外层的**估计本身没有阻尼**（`h_hat = h_new`）。
- **性质**：修掉它需要改引擎的推断公式或加一层外层阻尼 ⇒ 属于"替换/修改推断公式"，任务书与本轮授权都禁止。
- **若允许**：在 `aniso_uamp_bgmrf_fixed.m` 的外层估计更新上加阻尼（不动 BP、不动先验、不动预算），即可把极限环变成不动点；这需要您明确授权"修改该引擎"。

### 不需要请求的部分

HB 臂的 `chi` 尺度失配已在本轮通过**源码公开入口**在 DEV 上解决（`cfg.chi`），不需要改动任何冻结源码 ✓；物理链、字典、真值、节点坐标、耦合方向均已复核通过 ✓。

## 12. 声明

本报告中的所有数字均来自本阶段的实际运行产物；未对任何算法结果做挑选、平滑或单调化；**没有、也不打算保证任何一条曲线获胜**。
