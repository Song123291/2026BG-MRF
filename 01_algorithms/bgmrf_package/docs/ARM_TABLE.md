# 逐臂登记表（ARM_TABLE）

本表是包内**所有可调用臂**的唯一事实源。`api/algo_arms.m` 是它的机器可读版本；
两者的参数必须一致（改一处就要改另一处）。

统一契约：`impl(Y, A, sigma2, cfg) -> struct.h_hat`（Q×1 复数）。
`Y` 是 P×L 观测（L = 训练向量数），`A` 是 P×Q 感知/字典矩阵，`sigma2` 是**每列噪声方差**（正有限标量）。
臂内部一律用 `ybar = mean(Y,2)`、`tau_eff = sigma2 / L`。

---

## 一、冻结族（family = 'frozen'）

| key | 实现函数 | SHA256（前 16 位） | 登记参数 | 网格约束 |
|---|---|---|---|---|
| `BG_MRF` | `fun2_bgmrf_uamp_v2` | `b71a27d2a0738643` | Tsweeps=30, v_act=0.0236921, eta=0.4, kappa=0.3 | **Q ≥ 102**（E4 边表 181 条，102 节点） |
| `GMD_GAMP_SBL` | `fun1_gmd_gamp_sbl_v2` | `d4e2ae16c8123e4a` | Tmax=30, TA=10, TB=10, tol=1e-6, damping=0.1, a=1, b=1e-8, c=1, d=1e-8, fixed_prior=false, fixed_noise=true, tol_diag=1e-13, max_sweeps=200000, phi_recon_tol=1e-10 | 任意（P×Q 需可做 GMD 分解） |
| `UAMP_PCPRIOR` | `fun3_pcprior_uamp_v2` | `0d14c93ee4765436` | Tmax=30, beta=0.5, b=0.01, **nD=6** | Q > nD |
| `UAMP_HBPRIOR` | `fun4_hbprior_uamp_v2` | `ddbc2e4295feca46` | Tmax=30, **nL=6**, beta_hb=0.5, chi=0.5, init=0.25 | **nL 必须整除 Q**（Q=102 ⇒ nK=17） |
| `UAMP_NIGPRIOR` | `fun5_nigprior_uamp_v2` | `eeb9b4afede0a5cc` | Tmax=30, nu=1, theta=1e-2, kappa=0.3 | 任意 |
| `BGMRF_ANISO` | `fun6_anisotropic_bgmrf_uamp_v1` | `3f164f063be61d61` | Tsweeps=30, **K=17, Lg=6** | **Q = K·Lg = 102**（须给坐标，否则报 `ANPK:COORD`） |

**身份串**（臂自己报出来的 `out.algorithm_version`）：
- `BG_MRF` → `V599U5-A2-BGMRF-faithful-v2`
- `GMD_GAMP_SBL` → `V599U5-A1-GMD-GAMP-SBL-native-gamp-v3`
- `UAMP_PCPRIOR` → `V599U5-A3-UAMP-PCSBL-prior-derived-v2`
- `UAMP_HBPRIOR` → `V599U5-A4-UAMP-HBVBI-prior-derived-v2`
- `UAMP_NIGPRIOR` → `V599U5-A5-UAMP-NIGSBL-prior-derived-v2`

**包内另有一支未进五臂主程序的**：`current_program_r2/algorithms/gmd_prior_uamp/fun1_gmdprior_uamp_v2.m`
（身份串 `V599U5-A1-UAMP-GammaSBL-prior-derived-v2`）——它是**臂 1 换引擎前的旧 UAMP 链**，
文件保留但**已退出主程序调用链**，且与现役的 GAMP 链**数值轨迹不同，不得互相替代**。
本包**未**把它登记进 `algo_arms`（避免误用），但文件在，可直接调用。

### 冻结族的内部结构（为什么它们能独立跑）

- `fun2_bgmrf_uamp_v2` → `uamp5_config_v1`（config/）+ `uamp_bgmrf_eq13_bg_ctrl567_local`（同目录）+ 读 `assets/fig2_v5492_strict_config.mat` 的 **E4**。
- `uamp_bgmrf_eq13_bg_ctrl567_local` → `uamp_likelihood_paper_local`（common/）+ **自身局部子函数** `bp_core_field_local` / `sigmoid_local` / `lse2_local`。
- `fun6_anisotropic_bgmrf_uamp_v1` → **全部 `fa_*` / `tud_*` 都是它自己的局部子函数**，因此单文件自洽（`fa_learn_bp` / `fa_objective` / `fa_mstep` / `fa_fd_grad` / `fa_envelope_grad` / `fa_pair_beliefs` / `tud_transform` / `tud_uamp_linear` / `tud_emv`）。
- `fun1_gmd_gamp_sbl_v2` → `gmd_decomp_v5361` + `gmd_two_module_v5361` → `validate_inputs` + `uamp5_config_v1`。
- 其余三臂 → `uamp5_config_v1` + `uamp_likelihood_paper_local`。

---

## 二、修改族（family = 'modified'）

| key | 实现函数 | SHA256（前 16 位） | 登记参数 | 网格约束 |
|---|---|---|---|---|
| `PC_SBL_MOD` | `v3_pc_arm` | `895508aba1484154` | Tmax=30, beta=0.5, **b=0.01**, **nD=40**, a=1, estep='uamp', mstep='exact', evidence=true | Q > nD |
| `HB_VBI_MOD` | `v3_hb_arm` | `feb3ff310505b2cc` | Tmax=30, **nL=40**, beta_hb=0.5, chi=0.5, init=0.25, variant='closed_joint_bc', save_at=30, mstep_sweeps=60, mstep_tol=1e-12, diverge_limit=1e30 | **nL 必须整除 Q**（Q=840 ⇒ nK=21） |

**身份串**（臂自己报出来的 `out.identity`）：
- `PC_SBL_MOD` → `V3_PC/uamp+exact [b=0.01, beta=0.5, nD=40, a=1, Tmax=30]`
- `HB_VBI_MOD` → `HB_V3_CLOSED_JOINT_BC`

### PC-SBL 的四格 2×2（`v3_pc_arm` 的 `estep` × `mstep`）

| | `mstep='frozen'` | `mstep='exact'` |
|---|---|---|
| **`estep='uamp'`** | 生产近似 E 步 + 生产 M 步 `α_j = 2/(0.5·(C·e)_j + b)` | **本包登记的那一格**（UAMP E 步 + 精确 MAP M 步） |
| **`estep='exact'`** | 精确后验 E 步 + 生产 M 步 | 精确后验 E 步 + 精确 MAP M 步 |

> **口径提醒**：`mstep='exact'` 里的 "exact" **只指 M 步**。
> 本包登记的配置 E 步是 `estep='uamp'`（**近似**），不是精确后验。

### HB-VBI 的变体（`cfg.variant`）——改名字就是**换算法**

基名：`frozen_plug` / `gig_moment` / `closed_joint` / `gig_moment_wronginv`（**故意错的负对照，不是候选**）。
标志位（出现在基名之后，用 `_` 连接）：`_gp`（γ 的超先验由 Exp 改为 Gamma(nK+1,λ)，**模型变更**）、
`_z`（ζ 改用联合条件极大 `nK/(2Σα)`，**改不动点**）、`_h3`（h 块先验精度 ×3）、
`_bc`（γ 条件的 b 用完整数据的 `S_l + 2T_l`）、`_fl`（先验精度下限，**约束变分族**）、
`_pv`（先验方差上限，**约束变分族**）。

**本包登记的是 `closed_joint_bc`**。它 = GIG 矩 + 模型自身的联合条件极大 + 完整数据 b。

> ⚠ **HB 的已知机制性缺陷（务必随结论一起引用）**：在声明的 `Exp(λ)` 超先验下，变分目标的 γ 分量
> **沿 γ→0 无上界**，因此**任何迭代都无法收敛**。`closed_joint_bc` 通过完整数据 b 走到了 −29.9 dB，
> 但这是**在已曝光信道上的固定 30 轮重跑**，**不是独立确认**。

---

## 三、冻结族 vs 修改族的对照关系

| | 冻结版 | 修改版（V3） | 差异 |
|---|---|---|---|
| PC-SBL | `fun3_pcprior_uamp_v2`（nD=6, b=0.01, 生产 M 步） | `v3_pc_arm`（nD=40, b=0.01, **精确 MAP M 步**） | **网格不同 + M 步形式不同** |
| HB-VBI | `fun4_hbprior_uamp_v2`（nL=6, 点值 GIG, 代理 alpha 映射） | `v3_hb_arm`（nL=40, **GIG 矩 + 联合条件极大 + 完整数据 b**） | **网格不同 + 整个条件分布的语义不同** |
| BG+MRF | `fun2_bgmrf_uamp_v2` | —（本包**不含**闭环修复版） | 两者**不是同一个实现** |

> **两个族的数字不能混在一张表里比较**：网格不同（Q=102 vs Q=840）、
> 先验结构不同（nD=6 vs nD=40、nL=6 vs nL=40）、修复内容不同。
