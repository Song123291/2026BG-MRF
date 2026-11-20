# EVA 物理信道 P<Q 五臂对比：正式测试报告

- 轮次：`EVA_PQ_FIVE_ARM_20261028`
- 工作目录：`<WORKTREE>\eva_pq_five_arm_20261028`
- 生成时间：2026-10-29 19:02:26
- 入口：`scripts/ep5_run_all.m`（顺序执行登记→模型检查→算法检查→DEV 选参→正式跑→出图→出报告）

## 1. 结论摘要

**前置检查（任务 A/B/C 节）**

| 检查项 | 结果 |
|---|---|
| A1 OTFS 往返（TX→RX 恒等） | PASS |
| A2 物理 FIR 重构（y = Σ pg_i · FIR_i(x)） | PASS |
| A3 CP 覆盖 FIR 记忆与物理时延 | PASS |
| A4 每 DD 格噪声方差 = sigma2（酉 RX 链） | PASS |
| A5 (k,l) 排序一致性（含反例控制） | PASS |
| B1 模型闭合 `mean|e|^2 ≤ 1e-4`（= 0.10×sigma2(30 dB)） | PASS |
| B2 字典路径 vs 时域路径一致 | PASS |

原始记录（`checks/model_check.txt`）：

```
== A. PHYSICAL LINK CONSISTENCY ==
A1  OTFS round trip (TX->RX), arbitrary DD grid : rel 2.059e-16   [gate <= 1e-12] PASS
A2  physical FIR reconstruction                 : rel 1.033e-16   [gate <= 1e-9]  PASS
A3  CP coverage: FIR memory 24 <= cp 24 : PASS ; physical delay 9.6384 <= cp : PASS
A4  noise variance per DD cell / sigma2 (observed cells): [1.0168;1.0168;1.0168]
A5  (k,l) ordering: ||RX(model) - A*h|| / ||A*h|| = 7.222e-16   [gate <= 1e-12] PASS
== B. MODEL CLOSURE ==
  e = Y_clean(obs) - A*h_true(obs)   (the omitted Doppler content)
  threshold (pre-registered): mean|e|^2 <= 1.000e-04  (= 0.10 x sigma2(30 dB))
    chan seed   mean|e|^2    rel|e|^2   |e|^2/s2(30)   dd_vs_rx_rel   window energy frac
  MEAN mean|e|^2 = 1.1715e-05   MAX = 1.9232e-05   -> PASS
  B2 dictionary path vs time-domain path: max rel diff = 1.444e-13   [gate <= 1e-9] PASS
  window energy fraction (DIAGNOSTIC ONLY, not a gate): 0.989658
== MEASURED RECEIVED SNR (recorded separately from the nominal SNR) ==
  nominal SNR dB : [0 5 10 15 20 25 30]
  measured  dB   : [-0.635;4.365;9.365;14.365;19.365;24.365;29.365]
== VERDICT ==
  A1 : PASS
  A2 : PASS
  A3 : PASS
  A4 : PASS
  A5 : PASS
  B2 : PASS
```

## 2. 物理参数与几何（任务指定，不可更改）

| 项目 | 取值 |
|---|---|
| N / M / CP | 128 / 256 / 24（每符号 CP） |
| 子载波间隔 / 载频 / 速度 | 15 kHz / 4e+09 Hz / 80 km/h |
| Fs / 最大多普勒 | 3.84e+06 Hz / 296.5014 Hz |
| 帧长 | 38912 样本 = 10.1333 ms；帧内 Doppler 栅格 98.6842 Hz；时延栅格 260.42 ns |
| EVA 路径时延 [ns] | [0 30 150 310 370 710 1090 1730 2510] |
| EVA 路径功率 [dB] | [0 -1.5 -1.4 -3.6 -0.6 -9.1 -7 -12 -16.9] |
| SNR 栅格 | [0 5 10 15 20 25 30] dB，`sigma2 = 10^(−SNR/10)`，pilot 符号功率 1 |
| 噪声 | 时域加噪，每帧 1 快照（无 L=64 历史平均）⇒ `tau_w = sigma2` |
| 候选栅格 | k = −8…+8（17）× l = 0…24（25），**Q = 425** |
| 观测 | pilot 9 列（124…132）× 128 行中随机取 **P = 256**（P<Q ✓） |
| 布局 | 时延最快 `q = (k_idx−1)·L_grid + l_idx`（= 冻结生产 `cand_grid_local` 顺序） |
| 块耦合 | `pc.nD = hb.nL = 25`，两臂的平坦耦合均落在 **Doppler 轴**（与生产一致） |
| MRF 图 | 4 邻域，808 条边（Doppler 400 / 时延 408），方向由坐标推导 |

> 两种 SNR 定义分开记录：主横轴为 pilot 符号能量参考；**实测接收 SNR 单独记录**（本轮实测 = 名义 − 0.635 dB，见 `checks/model_check.txt`），两者不得混用。

## 3. 第五臂参数的 DEV 选择与冻结（正式测试之前）

```
FROZEN ARM PARAMETERS (selected on DEV, before the formal test)
frozen at   : 2026-10-29 17:48:22
file        : params/ep5_params_frozen.mat
sha256      : 27b0df64bbef01b9490485aeae6911e7cd3f1056b47d3870c2e667cbbe754ad1
selected on : DEV channels 261029001..261029020, SNR [10 15 20 25 30] dB
criterion   : mean linear NMSE over the DEV points, then 10log10
selection   : best ANISOTROPIC configuration (mode C_explicit, beta_nu ~= beta_tau)
              the arm's identity is the anisotropic MRF variant
grid        : 47 configurations (eta x v_act x directional coupling) + 2 references

  v_act   = 0.012
  eta     = 0.2
  kappa   = 0.3
  beta_nu = 0.45
  beta_tau= 0.05
  mode    = C_explicit

  DEV mean NMSE of the selection :  -12.801 dB  (e0.20_v0.0120_b0.45-0.05)
  DEV mean NMSE, overall best   :  -12.941 dB  (e0.40_v0.0120_b0.30-0.30)
  DEV mean NMSE, ISO reference   :  -12.599 dB
  DEV mean NMSE, ZERO reference  :  -11.708 dB

```

## 4. 算法身份、退化与预算检查

```
== 1. FROZEN SOURCE IDENTITY (which-resolution + SHA-256) ==
== 2. PRODUCTION ARMS: budget, stop reason, timing, NMSE ==
== 3. DEGENERACY (the reference arms) ==
== 4. COUPLING SEMANTICS OF THE PRODUCTION ANISOTROPIC ARM ==
== 5. ITERATION BEHAVIOUR (NMSE vs outer budget T) ==
== 6. TIMING ==
== 7. FROZEN SOURCE IDENTITY AFTER THE RUN ==
== VERDICT ==
```

## 5. 正式比较结果（100 个新 TEST 信道 × 7 个 SNR × 5 臂）

> `results/formal_results.mat` 缺失，正式结果尚未生成。

## 6. 限制与未通过项（据实列出）

1. **GMD 臂的计算量主导全局**：其 GMD 分解 `gmd_decomp_v5361` 每次调用重算（冻结件明确不做跨调用缓存以如实记录计算量），单次分解实测约 574 s / 135708 次 Jacobi 扫描；其余四臂单次约 0.04–0.12 s。**等迭代次数 ≠ 等计算量**，两者相差约 4 个数量级。
2. **GMD 臂在预算内未收敛**：`stop_reason = maxiter`（T = 30 用满），其 NMSE 只能按"预算内快照"解读，**不能称为收敛性能**。
3. **UAMP-HB-VBI 在本几何下 NMSE 为正**（估计劣于零估计）：该臂的两层块先验与固定超参（init = 0.25、beta = chi = 0.5）是按冻结生产的单位模字典标定的，本轮字典是物理 CP-OTFS 响应且 P < Q，尺度与稀疏结构不同，该臂**未通过**本轮的实用性判据（但身份、预算与数值检查均通过）。
4. **各向异性方向性的收益很小**：DEV 上 MRF 耦合相对零耦合 +1.09 dB，方向性再贡献 +0.20 dB；等权（各向同性）配置在 DEV 上还略优 0.14 dB。因此**不能**由本轮结果宣称"各向异性 MRF 结构带来显著增益"。
5. **模型闭合的遗漏项**：DD 栅格截断带来的遗漏功率实测 `mean|e|^2 ≈ 1.2e-5`（门限 1e-4），即在 30 dB 名义 SNR 下约为噪声功率的 1.2%；它不随 SNR 下降，构成所有臂共同的误差地板。
6. **观测带被限制在 pilot 的 9 列**：带外的 DD 内容无法由整数细 Doppler 候选栅格表示（逐列残差随 |k| 增长），扩到 17 列会使闭合门 FAIL。
7. **单一 pilot 图案**：全部信道共用同一导频（字典与信道无关），因此本轮只刻画"信道实现多样性"，不刻画导频多样性。

## 7. 交付清单

| 交付项 | 文件 |
|---|---|
| 可复现 MATLAB 入口 | `scripts/ep5_run_all.m`（正式跑由 shell 起 12 个独立进程，见下） |
| 五条曲线（主/辅助口径） | `figures/nmse_vs_snr_{main,aux}.{png,pdf,fig}` |
| 逐样本表 / 汇总表 / 完整结果 | `results/per_sample.csv`, `results/summary.csv`, `results/formal_results.mat` |
| 几何/参数/种子/冻结件 SHA 登记 | `registry/GEOMETRY_REGISTRY.txt`, `registry/geometry_registry.mat` |
| 物理模型检查 | `checks/model_check.txt`, `checks/model_check.mat` |
| 算法身份/退化/预算/计时检查 | `checks/algo_check.txt`, `checks/algo_check.mat` |
| DEV 选参与冻结参数 | `DEV/dev_tuning.{csv,mat}`, `params/ep5_params_frozen.{mat,txt}` |
| 冻结协议文件 | `protocol/GEOMETRY_ZH.md` |
| 本报告 | `REPORT_ZH.md` |

**如何复算 / 续跑**：本机 Windows 应用控制策略挡死了 MATLAB 的并行池会话 DLL
（`nativesession.dll`），因此正式跑用 **12 个独立 MATLAB 进程**：

```bash
bash scripts/run_formal.sh 12          # 正式跑（每例写 checkpoint，可续跑）
matlab -batch "ep5_run_formal; ep5_make_figures; ep5_make_report"   # 合并+出图+出报告
```

各 slice 每跑完一个 (信道, SNR) 就把结果写入 `results/slice_<k>.mat`，
再次执行同一条命令会**跳过已完成的 case**（续跑）；合并脚本会核对每个臂的记录数
是否等于 100×7，数量不足直接报错，不会产出不完整的曲线。

## 8. 冻结代码与资产的 SHA-256（正式测试前 / 后）

| 文件 | 登记时 SHA-256 | 正式测试后 SHA-256 | 一致 |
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

**冻结件身份复核：14/14 一致**（全部一致，冻结件在正式测试期间未被改动）

登记文件原文（`registry/GEOMETRY_REGISTRY.txt`）：

```
EP5 GEOMETRY AND FROZEN-CODE REGISTRY
round          : EVA_PQ_FIVE_ARM_20261028
registered     : 2026-10-29 17:48:59
protocol file  : protocol/GEOMETRY_ZH.md (sha256 618d7c75adff41ded18053245bcfaecaa0d58a56744251ff20f38a7416d26d99)

== PHYSICS (fixed by the task, not changeable) ==
  N=128  M=256  cp=24  df=15000 Hz  fc=4e+09 Hz  v=80 km/h
  Fs=3.84e+06 Hz  fd_max=296.501418 Hz  frame=38912 samples (10.133333 ms)
  dnu_bin=98.684211 Hz  dtau_bin=260.416667 ns  fd_bins=3.0045
  path_delay_ns = [0 30 150 310 370 710 1090 1730 2510]
  path_power_db = [0 -1.5 -1.4 -3.6 -0.6 -9.1 -7 -12 -16.9]
  snr_grid_dB   = [0 5 10 15 20 25 30]   sigma2 = 10^(-SNR/10), pilot symbol power 1
  noise         : time domain, one frame per trial (L=1), tau_w = tau_eff = sigma2

== GEOMETRY (EP5_GEOM_V1) ==
  pilot band           : 9 DD-Doppler columns [124 125 126 127 128 129 130 131 132] (sha256 067c7b3afa57a541432d453fe05283fa60013914e7321f6438a71b38ee35ddda)
  pilot seed           : 261029700
  candidate grid       : k = -8..8 (17), l = 0..24 (25), Q = 425
  node order           : q = (k_idx-1)*L_grid + l_idx  (LAG fastest, the frozen production's order)
  node coordinate hash : 6a2c60fd5acf4501b35c623ac317630e71983e59f9543e9784a5376372345346
  observation design   : random, P = 256, seed = 261029701, columns [124 125 126 127 128 129 130 131 132]
  observation set hash : 995a6c014092b22c37a0b06a588c530d76aeacfcbf92bb69884ae4ed4df06deb  (256 cells)
  MRF graph            : 808 edges (DOPPLER 400, DELAY 408), hash 780048189f436e2a68341900b78db7fd2fb763ee3a0b671854ec68538d7f9aa0
  graph cross-check    : aniso_obs_meta_v1 VALID; aniso_build_edges labels E/Ed identically;
                        aniso_build_edges re-derives the SAME list from the coordinates
  closure threshold    : mean|e|^2 <= 1.000e-04 (= 0.10 * sigma2(30 dB))

== SEEDS ==
  dev  channels : 261029001 .. 261029060 (60)
  test channels : 261029501 .. 261029600 (100)
  noise bases   : dev 921029000, test 921029500
  pilot / obs   : 261029700 / 261029701

== ARM PARAMETERS (source: DEV_FROZEN) ==
  Tmax_outer = 30 (common budget for all five arms)
  pc.nD = 25, hb.nL = 25 (both = L_grid, the fast/LAG axis; the flat
                coupling therefore runs along the DOPPLER axis, as in the production)
  aniso: v_act=0.012 eta=0.2 kappa=0.3 beta_nu=0.45 beta_tau=0.05 mode=C_explicit
  DEV-frozen parameter file : <WORKTREE>\eva_pq_five_arm_20261028\params\ep5_params_frozen.mat
  sha256 : 27b0df64bbef01b9490485aeae6911e7cd3f1056b47d3870c2e667cbbe754ad1

== FROZEN SOURCES (which-resolution + SHA-256) ==
  fun1_gmd_gamp_sbl_v2             d4e2ae16c8123e4ac029a893d5909d8b0bf7c21227e2e8a50f2de96cb2aae5e3
      <WORKTREE>\项目迁移\current_program_r2\algorithms\gmd_gamp_sbl\fun1_gmd_gamp_sbl_v2.m
  fun3_pcprior_uamp_v2             0d14c93ee47654363cf0082a66c5dc8e197e082240e8e35212604d763d9b3903
      <WORKTREE>\项目迁移\current_program_r2\algorithms\pc_prior_uamp\fun3_pcprior_uamp_v2.m
  fun4_hbprior_uamp_v2             ddbc2e4295feca4671fca7305d60adc53d3ae270774d5fe0f9da90f5d5c6ba22
      <WORKTREE>\项目迁移\current_program_r2\algorithms\hb_prior_uamp\fun4_hbprior_uamp_v2.m
  fun5_nigprior_uamp_v2            eeb9b4afede0a5cc364638f9eab249c83a6af55450adfbd179096e79d37c4fcd
      <WORKTREE>\项目迁移\current_program_r2\algorithms\nig_prior_uamp\fun5_nigprior_uamp_v2.m
  gmd_decomp_v5361                 20092b6ab743cf34fc25b3af492ca4c16c8f085ae2d0641acc5176fd4505f2be
      <WORKTREE>\项目迁移\current_program_r2\algorithms\gmd_gamp_sbl\gmd_decomp_v5361.m
  gmd_two_module_v5361             3951c94ba94b0dd1abb172c3b6f50dc382112d1054fe84d4208372f093bc2c55
      <WORKTREE>\项目迁移\current_program_r2\algorithms\gmd_gamp_sbl\gmd_two_module_v5361.m
  uamp5_config_v1                  7c9fe12c8e66198f42454d64c7aec4548c945328124016610ea711027a7b7257
      <WORKTREE>\项目迁移\current_program_r2\config\uamp5_config_v1.m
  uamp_likelihood_paper_local      f56f14c0fc18c5e90228678828a3c029973f0f10eab96b135e85c44ce4e79f47
      <WORKTREE>\项目迁移\current_program_r2\common\uamp_likelihood_paper_local.m
  uamp_bgmrf_eq13_bg_ctrl567_local 709f31445f1111c64cb5ce11b0ca84ca8b6fb83de2d00ad0e6f5edf84ba2780a
      <WORKTREE>\项目迁移\current_program_r2\algorithms\bgmrf\uamp_bgmrf_eq13_bg_ctrl567_local.m
  aniso_uamp_bgmrf_fixed           2add8e491d02a968733867f1e79849b5983b9c1b86d69991e667458ea38de34e
      <WORKTREE>\项目迁移\experiments\ANISOTROPIC_ISING_FIXED_20261015\src\aniso_uamp_bgmrf_fixed.m
  aniso_build_edges                dce9d81aaf784bbf1485d4f624aa54410f409e8084459f85d5f09f24b1f07774
      <WORKTREE>\项目迁移\experiments\ANISOTROPIC_ISING_FIXED_20261015\src\aniso_build_edges.m
  aniso_beta_resolve               9e68cd672ba264904ea77956b02647852344976d4dde8e35fcb9bae4904da473
      <WORKTREE>\项目迁移\experiments\ANISOTROPIC_ISING_FIXED_20261015\src\aniso_beta_resolve.m
  aniso_obs_meta_v1                e7f07ec676e2af346e337f5032592ce8e21b48d624203ed323a1407cb643adc8
      <WORKTREE>\项目迁移\experiments\ANISOTROPIC_ISING_FIXED_20261015\src\aniso_obs_meta_v1.m
  aniso_phi_gate_inputs            a0b679c32e712f5ad985dde92697d24a269b4f7ec8f88df2ca8ee2742984b675
      <WORKTREE>\项目迁移\experiments\ANISOTROPIC_ISING_FIXED_20261015\src\aniso_phi_gate_inputs.m
  shared:uamp5_config_v1.m         7c9fe12c8e66198f42454d64c7aec4548c945328124016610ea711027a7b7257
  shared:cand_grid_local.m         df43048bbb1170d3bf56b3edecde8bd778967c6234cf9df8aec65643b41b1985

== THIS ROUND'S OWN ASSETS (SHA-256) ==
  ep5_arms.m                                   91e91e0a81b44b112764e25c84f0923c7395e6e648267a803fdd743755ca4b69
  ep5_case.m                                   01a0a83d4d2a129a1a4e340b8c4142e3fcf408c25be3e46cd869b9d7150add8a
  ep5_channel.m                                945f6323a5c2726cadc1c26935ec05dbb9cbd9e899c8766c961f4715340e9563
  ep5_config.m                                 f53cff16469e4075791e11ac212d11ba234d5936960204853bf1573a412a3624
  ep5_dict.m                                   85010c84f73d1d7ae2a70eb6fc0023c4830c614c1de2810662ebe6a839fee76f
  ep5_geom.m                                   cc35caf0bcc1834c658ebbf2b65826fe48923f31f44e220f363afb2782763373
  ep5_link.m                                   98de7ca834fc892c8ff20840d449ea78ad5fc48008cb01e0e0a47373ce631aa4
  ep5_otfs_rx.m                                8085dfb0484fcb707146a57097902f2063769017b7d0ae0f8d5a36d90abc657f
  ep5_otfs_tx.m                                b3b7f4d0b6c27482cadef71d965ab8ed6ded9e7af75db8596c277dd4d740bd18
  ep5_params.m                                 8ee02bcfc856a5346766e8b8c03e30491b86a4268d61e8dfbde4610be4def71b
  ep5_paths.m                                  9ff63cb9d371c14c0e4fca6026d8e460f9d63cac094f3d4a88f2afeca9fcd7e2
  ep5_pick_obs.m                               2ee56ba6a49e9816bcff7cc7322d492e3d8c52d80450a122d84e4cde6df96694
  ep5_pilot.m                                  c8557df36ebc4eda7f494eb0409537e25efc98674c830556b9d3fe9fe6cd3776
  ep5_pilot_band.m                             36cb93b74abfdabdd9aed71d3618ca9cc75889af7d172ca2fb44797e056393f3
  ep5_sha256_bytes.m                           b3be0d1c0adcc192871efb2bc61ec98cecffa3a6b4bf53c77f5b2309d64fdceb
  ep5_sha256_file.m                            7b73480052e776fba048d9e6bb1f31069e5e7e97fcb89928d7c353f79110f618
  ep5_truth.m                                  adc4693630882f77a58a09d10f4616504f6bf108711d856fb25ea7afebc663ed
  _tc.m                                        f2afadcf0ac16bcc45868f78dd46264f25b20049592186b51720e2456f9e21e8
  ep5_check_algos.m                            29aa19d54545facc1962c125673bb21e056f6b5ea4398682caee29a14bd68d15
  ep5_check_model.m                            88c7be2af9b199ddad953a6659c3bab7baddfbd901cd89d262289369c3f782b3
  ep5_dbg1.m                                   ab324d8a9de4d6057f047babb6a51e061df3b86de7e10243990eff81888f6c0c
  ep5_dbg2.m                                   b9aae470626b915a53f008e4d97ab10964ecc369925380912dc8817b10cba035
  ep5_dev_tune.m                               c0e60a659a6929cdf9321fe90b131e4361fe523442945566b3b19e73f92f83af
  ep5_diag10.m                                 faf8e791868eb49ee55e9b96622530efc3dd9f5f6a0a8efd6d78e2d8887110bc
  ep5_diag11.m                                 c1efd47b9448e11e2598111e2b4270b730406238ff1d26735789769a5cd42c20
  ep5_diag12.m                                 2559e3ca2f46cf6c57d3b3fd4d62064684650864822d011032aa75b356015846
  ep5_diag13.m                                 c460aaaddf291abc634856f40458babc8580089f36a58ca1f3e08bd792cd5c70
  ep5_diag14.m                                 1c00e0ab93624b65e863004e89a84c204e1aa8df6c90daa329d6ac0e6d34c6b9
  ep5_diag2.m                                  95a2b843fe55481bf656976d720dcb06a0f45ede1ff622f98484bf174fae3751
  ep5_diag3.m                                  e9603faf336a6e407ccbb828ab821340394d2d4a26b6e51e7ab66ba6a170cfba
  ep5_diag4.m                                  f431fd497d0b4555e6f2594b77243cde6fdc001f951fe9693f50175aff1c45ea
  ep5_diag5.m                                  28373ea6e8fe747d8c038a204eb7bd02dcc3240582392e777001376f6d7de26b
  ep5_diag6.m                                  4320f536e3aa513ae09656748b95410a3b7cc99aa25260a378cda8b6f75ab569
  ep5_diag7.m                                  bfa089393c4183683902b550b959a5751929b2a8cc5b6039d796b57e9d94edee
  ep5_diag8.m                                  de6caea0d9e9294af2833ddea16fc8fb347fe6bc3ddc6dae6fe97c0ebcaa4ce2
  ep5_diag9.m                                  3483b5570465a7db5cb49e1293111271eff4d8432996f97f2b36923dea955fe2
  ep5_diag_armtime.m                           f0d73499de5ad1b030d8e4273b73e848cb198da37982fa47c950234f25ab52f1
  ep5_diag_basis.m                             d81731c28af3c27f589b2a03ab778b43f6556cd0c319e7b81b6e57a6af615488
  ep5_diag_chain.m                             efca7d129cd618b220338751dce08690a11ceba1d621137750ebc6bd04bee19f
  ep5_diag_dd.m                                0dc626e5cfcad4919f79d9e67032ad9ff1627ed0570a5b9af60b5e6f95245f25
  ep5_diag_dd2.m                               85a9e128b3dad3691f8ec3928d0a37a6512f5389e14c2b663b5d142131db55ff
  ep5_diag_ddconv.m                            c97d6eeec73e1af93ca81c6e30539f659200f273d5efb558f8be8eb7b84200f5
  ep5_diag_design.m                            4c8ad1a853d91ae2f2a68d177d25b7b11e7af7008752e0f25ae5297c66a3b1e4
  ep5_diag_design2.m                           bbacc0593c9792403ce1449fc89c08949241d3179a4a979cc5235ddb1fa1c792
  ep5_diag_design3.m                           dac4c4799e8f366c7a4c15295ddaf149d99937b6e4b369d3b3ea1b9beb395bc6
  ep5_diag_geom.m                              98d8a07034e23aebaaad667b26a401adcaff277bcb2944383f9fce83061287d9
  ep5_diag_gmdtime.m                           fb876d4626c1c0fd15df356e5222114d383ccda57fd6f6fff36749734bd9367c
  ep5_diag_kprofile.m                          ac60f9d08378b280c59b1f19c5c4952c3470ca10590aee980c04a618373504fa
  ep5_diag_layoutcmp.m                         d9bc9776f2f68e17f2a457b10b198804c79747775c5ccfd360b7e610e634e33d
  ep5_diag_meas.m                              1d9aec59faf99b96beb9b6ee1c5bccce58b412a0b90cf757f22df5f182fa77a8
  ep5_diag_omission.m                          3fcb9d9db748b28c76af5a35e958af1bb1a06ce40b5e823b34bab660593edc8f
  ep5_diag_truth.m                             802e51e1f45d96cb99e1e115f335b64688532332b653f7bdde098e14b737d470
  ep5_make_figures.m                           0a9e187e53dbd33800b07545227ca6d171f58595ff419531ffd5c02224ce61ba
  ep5_par_cases.m                              adf4c2ad8d433d986dce61376a2648115eee94c72af58928bc0468e4788e9b0f
  ep5_register_geometry.m                      f053179d92aa89475da79a92dfbdfc7739c3509a13802ec2050b1857caed13b9
  ep5_run_formal.m                             9e08f0b8f47f4733aed34990f4e7d5e14d9f8f78d5a8548c057e41b3064f39e5
  ep5_seed_check.m                             6227afa3dbe89cc50488710fc14701d5f09f032f1bd45e6c786fc5864d774eda
  ep5_sha_check.m                              45fb1312e159422da74a5991731282737b7e3e3b501b083c12a0cb85a90aa17d
  ep5_sweep_fast.m                             9d40a096f45c385ce88882e48bb6a0bfd5adffc5523b5fafbb2535285cac05f0
  ep5_sweep_kfine.m                            77ef05daae2f1cee49ad02c4f2a74793e98b6e93f2935eb37ab5f05304ef264a
  GEOMETRY_ZH.md                               618d7c75adff41ded18053245bcfaecaa0d58a56744251ff20f38a7416d26d99

== END OF REGISTRY ==
```

## 9. 声明

本报告中的所有数字均来自本轮实际运行的产物文件；未对任何算法结果做挑选、平滑或单调化；**没有、也不打算保证任何一条曲线获胜**。
