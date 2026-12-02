# PC-SBL 与 E-SBL 的身份与实现公平性审计（`EXP-20261121-NTN-FAIRNESS-AUDIT`）

> **本轮不产生新的性能比较**。它回答的是：**PC-SBL 与 E-SBL 的曲线差异里，有多少来自「不同的先验 / 不同的超参学习 / 不同的内部更新 / 不同的结构假设 / 不同的网格参数」**。
> 两臂跑在**同一份观测**（同一 `A`、`y`、`tau`；门 FA3）上，用**同一个评分器**。
> 审计对象：**来源轮主六臂轮登记的 PC-SBL 构建**（`PC_CANDIDATE_UAMPE`，b = 0.01）与**冻结的 E-SBL**（`UAMP_NIGPRIOR`）。

## 1. 被审计的执行身份（由 MATLAB 自己的 `which` 解析）

| 函数 | 解析到的文件 | SHA-256 | 大小 |
|---|---|---|---|
| `v3_pc_arm` | `项目迁移\experiments\CONTINUOUS_REPAIR_V3_20261110\src\v3_pc_arm.m` | `895508aba148415433a5f401a2570b8c844c809f87a4a6b4da607f5035cfbd73` | 8955 B |
| `v3_pc_mstep` | `项目迁移\experiments\CONTINUOUS_REPAIR_V3_20261110\src\v3_pc_mstep.m` | `f3eb20a2bfca8321b6de2d520bf3dc99bd4afbfc4d576dab190216926f3f3862` | 5624 B |
| `v3_pc_model` | `项目迁移\experiments\CONTINUOUS_REPAIR_V3_20261110\src\v3_pc_model.m` | `721d84c6d4a7c0808d908b7267248e3acbfe136d0836f8b37a287708b1a6228e` | 11448 B |
| `v3_pc_grad_res` | `项目迁移\experiments\CONTINUOUS_REPAIR_V3_20261110\src\v3_pc_grad_res.m` | `eccec1d2e19a8770a83c2eaf79d226abad50d00372498abf6319a4acc0322c74` | 1731 B |
| `fun5_nigprior_uamp_v2` | `项目迁移\current_program_r2\algorithms\nig_prior_uamp\fun5_nigprior_uamp_v2.m` | `eeb9b4afede0a5cc364638f9eab249c83a6af55450adfbd179096e79d37c4fcd` | 3338 B |
| `uamp_likelihood_paper_local` | `项目迁移\current_program_r2\common\uamp_likelihood_paper_local.m` | `f56f14c0fc18c5e90228678828a3c029973f0f10eab96b135e85c44ce4e79f47` | 7718 B |
| `uamp5_config_v1` | `项目迁移\current_program_r2\config\uamp5_config_v1.m` | `7c9fe12c8e66198f42454d64c7aec4548c945328124016610ea711027a7b7257` | 3297 B |

- 两臂自己的身份串（来自**交付表**的 `the_engine_version`，逐行自证）：
  - PC-SBL：`V3_PC/uamp+exact [b=0.01, beta=0.5, nD=20, a=1, Tmax=30]`
  - E-SBL：`V599U5-A5-UAMP-NIGSBL-prior-derived-v2`

## 2. 逐字段公平性表

| 项 | PC-SBL | E-SBL | 来源 |
|---|---|---|---|
| **the entry point** | v3_pc_arm (the frozen file, UNMODIFIED; it exposes its own trajectory through cfg.save_at) | fa_esbl_inst = a COPY of fun5_nigprior_uamp_v2 + per-round recording (GATE FA1 PROVES THE COPY IS NEUTRAL) | `v3_pc_arm.m:1 / fun5_nigprior_uamp_v2.m:1` |
| **the input contract** | {Y, A, sigma2} + cfg (the truth, the support and the NMSE are NEVER inputs) | {Y, A, sigma2} + cfg (IDENTICAL) | `v3_pc_arm.m:26-27 / fun5_nigprior_uamp_v2.m:11` |
| **the likelihood / measurement model** | uamp_likelihood_paper_local(mode='faithful') | uamp_likelihood_paper_local(mode='faithful') -- **THE SAME FUNCTION** | `v3_pc_arm.m:102 / fun5_nigprior_uamp_v2.m:44` |
| **the prior** | a PC (pairwise-coupled) prior: h ~ CN(0, 1/eta), eta = alpha + beta*(alpha_{q-nD} + alpha_{q+nD}) | a NIG two-level prior: h ~ CN(0, tau*alpha), with tau AND alpha both learned per cell | `v3_pc_arm.m:99-107 / fun5_nigprior_uamp_v2.m:48-56` |
| **the structural assumption** | a 1-D chain along the DOPPLER axis: eta couples q <-> q+nD (nD = the delay-grid length = the consecutive Doppler bins at the same delay column). THE DELAY AXIS IS **NOT** COUPLED. | **NO structure at all**: every cell is independent (there is no adjacency term) | `v3_pc_arm.m:99-101 / fun5_nigprior_uamp_v2.m:48-56` |
| **the regularisation b** | 0.01 (the hyperprior rate; it sets the alpha scale (a+1)/b) | **not applicable**: the NIG prior has no b (its analogue is the kappa*tau_eff FLOOR, kappa = 0.3) | `v3_pc_mstep.m:7 / fun5_nigprior_uamp_v2.m:56` |
| **the coupling strength beta** | 0.5 | **not applicable** (no coupling) | `v3_pc_arm.m:101 / fun5_nigprior_uamp_v2.m:48-56` |
| **the structure size nD** | 20 (the shift = the delay-grid length) | **not applicable** | `v3_pc_arm.m:36 / nt6_grid.m (the delay-fast layout)` |
| **the hyperprior shape a** | 0.5 | **not applicable** (the NIG prior has nu and theta instead) | `v3_pc_arm.m:37 / fun5_nigprior_uamp_v2.m:15-16` |
| **the other fixed constants** | none beyond (a, b, beta, nD) | nu = 1, theta = 0.01, kappa = 0.3 | `uamp5_config_v1.m:44-46` |
| **the initialisation** | alpha = ones(Q,1); h_hat = 0; vh = 1; g = 0 | alpha = ones(Q,1); tau = ones(Q,1); h_hat = 0; vh = 1; g = 0 (**the same alpha start; the extra tau is a SECOND learned field**) | `v3_pc_arm.m:72-74 / fun5_nigprior_uamp_v2.m:39-40` |
| **the learned quantities** | alpha only (one field per cell) | alpha AND tau (two fields per cell) => **one more degree of freedom per cell** | `v3_pc_mstep.m:81 / fun5_nigprior_uamp_v2.m:55-56` |
| **the update order** | E step (UAMP) -> the exact MAP M step on the complete-data objective (cyclic coordinate ascent, a safeguarded Newton per coordinate) | E step (UAMP) -> alpha update -> tau update (no M step, no complete-data objective) | `v3_pc_arm.m:93-138 / fun5_nigprior_uamp_v2.m:43-57` |
| **the E step** | the PRODUCTION approximation: the conjugate combination of 1/eta with the UAMP extrinsic message | the same production approximation, but with the prior variance tau*alpha (a PRODUCT) instead of 1/eta | `v3_pc_arm.m:102-107 / fun5_nigprior_uamp_v2.m:49-51` |
| **the M step** | exact MAP on Q_c = sum [log(eta) - eta*e] + sum [a*log(alpha) - b*alpha], with eta = C*alpha, C = I + beta*(L+R) | none (the NIG hyper-parameter updates are not an M step on a complete-data objective) | `v3_pc_mstep.m:7-8 / fun5_nigprior_uamp_v2.m:54-56` |
| **the stopping rule** | the fixed budget Tmax; stop_reason is ALWAYS 'fixed-budget-end' (no early stop, no residual gate) | the fixed budget Tmax; stop_reason is ALWAYS 'fixed-budget-end' | `v3_pc_arm.m:90 / fun5_nigprior_uamp_v2.m:41` |
| **the outer / inner iteration budget** | outer 30; the inner cyclic ascent runs up to 200 sweeps with a relative-step tolerance of 1e-13 | outer 30; **no inner iterations** | `v3_pc_mstep.m:34-35 / fun5_nigprior_uamp_v2.m:14` |
| **the numerical guards** | alpha_new = 2/(0.5*wsum + b) in the frozen cell; the exact M step solves a strictly concave 1-D problem with a safeguarded Newton (a bracket [lo,hi] and a bisection fallback); the positivity of alpha is asserted | no bracket, no line search; alpha and tau are asserted positive and finite; tau has the kappa*tau_eff FLOOR | `v3_pc_arm.m:117,176 / v3_pc_mstep.m:104-128 / fun5_nigprior_uamp_v2.m:56-60` |
| **the damping** | **NONE** (the M step is a pure coordinate ascent; there is no damping parameter) | **NONE** (the NIG updates are undamped) | `v3_pc_mstep.m:64-97 / fun5_nigprior_uamp_v2.m:55-56` |
| **the non-convergence definition** | the arm asserts finiteness only (V3:ARM_NONFINITE). A run that finishes the 30 rounds is "ok"; the ROUND's status "short_budget" means o.iters ~= 30. | the same (U5V2:F5_NONFINITE); the round's "short_budget" means o.iters ~= 30. | `v3_pc_arm.m:176 / fun5_nigprior_uamp_v2.m:58-60` |
| **the diagnostics the arm exposes** | a FULL per-round trajectory (relh, res_data, kkt, logev, logjoint, mstep sweeps, alpha_mean/max, eta_mean) + the per-round state at cfg.save_at | **NONE** (only the final h_hat, alpha and tau) => the trajectory of this arm HAD TO BE INSTRUMENTED (and the instrumentation was proved neutral by FA1) | `v3_pc_arm.m:187-193 / fun5_nigprior_uamp_v2.m:64-66` |
| **the scorer** | the SAME independent full-grid NMSE (the estimate is zero outside the candidate cells) | the SAME independent full-grid NMSE | `nt6_score.m (one implementation for every arm)` |
| **the observation** | the SAME (A, y, tau) for both arms (the input hash is identical per (case, SNR) -- GATE FA3) | the SAME (A, y, tau) | `fa_checks.m (FA3)` |

> **这张表本身就是结论的一半**：两臂**只共享**「观测 `A`/`y`/`tau`」「UAMP 似然消息」「评分器」三项；先验族、结构假设、可学习量、内层迭代、数值策略**全部不同**。

## 3. 逐 SNR 的聚合（两臂，同一观测）

| SNR (dB) | PC-SBL NMSE_dB | E-SBL NMSE_dB | PC 的 alpha 支撑内均值 | 支撑外均值 | PC 有效精度 支撑内 | 支撑外 | alpha 上限触碰率 | 活跃格数 (|mu|>=1e-3 max) |
|---|---|---|---|---|---|---|---|---|
| 0 | -3.925 | -9.352 | 45.4 | 127.2 | 103.6 | 246.4 | 0.0000 | 339.9 |
| 5 | -7.283 | -14.416 | 46.1 | 144.8 | 107.4 | 280.6 | 0.0020 | 339.8 |
| 10 | -11.181 | -19.525 | 47.1 | 157.4 | 110.9 | 305.1 | 0.0041 | 339.3 |
| 15 | -14.806 | -24.615 | 47.7 | 164.1 | 113.0 | 318.2 | 0.0054 | 337.9 |
| 20 | -17.349 | -29.690 | 48.0 | 167.0 | 114.0 | 323.7 | 0.0057 | 335.4 |
| 25 | -18.635 | -34.730 | 48.1 | 168.0 | 114.4 | 325.7 | 0.0059 | 332.4 |
| 30 | -19.136 | -39.757 | 48.2 | 168.3 | 114.5 | 326.4 | 0.0060 | 329.4 |

## 4. 逐轮轨迹（NMSE_dB，先在信道上平均线性 NMSE 再取 10log10）

| SNR (dB) | 臂 | r=1 | r=5 | r=10 | r=20 | r=30 |
|---|---|---|---|---|---|---|
| 0 | PC-SBL | -1.659 | -3.235 | -3.806 | -3.925 | -3.925 |
| 0 | E-SBL | -1.791 | -3.848 | -9.282 | -9.379 | -9.352 |
| 5 | PC-SBL | -2.115 | -4.610 | -6.955 | -7.280 | -7.283 |
| 5 | E-SBL | -3.018 | -5.019 | -13.669 | -14.456 | -14.416 |
| 10 | PC-SBL | -2.270 | -5.198 | -10.424 | -11.150 | -11.181 |
| 10 | E-SBL | -3.490 | -5.478 | -17.721 | -19.585 | -19.525 |
| 15 | PC-SBL | -2.319 | -5.405 | -13.263 | -14.686 | -14.806 |
| 15 | E-SBL | -3.650 | -5.634 | -21.251 | -24.709 | -24.615 |
| 20 | PC-SBL | -2.334 | -5.472 | -14.915 | -17.107 | -17.349 |
| 20 | E-SBL | -3.701 | -5.684 | -23.864 | -29.833 | -29.690 |
| 25 | PC-SBL | -2.339 | -5.493 | -15.622 | -18.304 | -18.635 |
| 25 | E-SBL | -3.717 | -5.699 | -25.309 | -34.943 | -34.730 |
| 30 | PC-SBL | -2.340 | -5.499 | -15.874 | -18.765 | -19.136 |
| 30 | E-SBL | -3.722 | -5.704 | -25.921 | -40.055 | -39.757 |

## 5. PC 的结构假设与 NTN 的实际 DD 几何（支撑的邻接实测）

- 每个案例的平均被占格数：**8.15**；平均「PC 耦合边（相邻多普勒、同延迟列）」上的支撑对：**5.30**；平均「延迟方向边（同多普勒、相邻延迟列）」上的支撑对：**2.20**。
- 被占格中**至少有一个 PC 耦合邻居**的比例：**0.9017**；**至少有一个延迟邻居**的比例：**0.5239**。
- **只有 PC 邻居、没有延迟邻居**的被占格比例：**0.3840**；**两个方向都没有邻居**的比例：**0.0921**。
- 支撑能量中「**至少有一个 PC 耦合邻居**」的格所占的比例：**0.9707**。

> **读法**：PC 臂的结构项只沿**多普勒轴**耦合（`eta` 的邻接是 `q <-> q+nD`），**延迟轴完全没有耦合**；而 NTN 的支撑在两个轴上都有邻接结构。上表把「模型假定的邻接」与「真实支撑的邻接」逐案例量化——**这是结构假设是否匹配的实测**。

## 6. 判决门（`checks.txt`）

```
the_group,the_check,the_case,the_detail,the_verdict
FA1,the instrumented E-SBL reproduces the delivered NMSE,all slots,560 slots compared; the max |NMSE_audit - NMSE_delivered| = 8.327e-17,PASS
FA2,the audit's PC run reproduces the delivered NMSE,all slots,the max |NMSE_audit - NMSE_delivered| = 2.220e-16 over 560 slots,PASS
FA3,the input hash equals the delivered round's,all slots,"560/560 slots have the SAME input hash (=> the same A, y, tau)",PASS
FA4a,the estimator sources reference no truth/support/path parameter,7 estimator sources scanned (the comment lines are stripped),the forbidden references found: 0 ,PASS
FA4b,"the estimator call sites pass only {y, A, tau, cfg}",fa_run.m,"the two call sites pass (obs.y, obs.A, obs.tau, cfg): 1; no truth/support argument: 1",PASS
FA5,the coverage is complete,all slots,560 slots (expected 560); the 5 trace rounds present on 2800 of 2800 slot-rounds,PASS
FA6,the geometry of the support is measured for every case,geometry.csv,40 rows (expected 40),PASS
FA7,the closed-form per-round score equals nt6_score,all slots,the max |closed form - nt6_score| = 2.220e-16 (PC) / 8.327e-17 (E-SBL),PASS
```

## 7. 结论与边界

1. **能说的**：在**同一份观测**、**同一评分器**、**同一 30 轮预算**下，PC-SBL（b = 0.01 的登记构建）与 E-SBL（NIG 先验）的差异**同时**包含：不同的先验族、不同的可学习量（PC 只有一个 alpha，E-SBL 有 alpha 与 tau）、不同的内层更新（PC 是完整数据目标上的精确 MAP M 步，E-SBL 没有 M 步）、不同的结构假设（PC 有多普勒轴耦合，E-SBL 无结构）、不同的数值策略。
   ⇒ **当前曲线**只能证明「**在当前登记的 PC-SBL 构建、b = 0.01、nD = 20、30 轮预算下**，PC-SBL 在 NTN 整数格代理目标上表现较差」。
2. **不能说的**：**不能**由此推出「PC-SBL 这个先验不适合 NTN」——那需要把 `b`、结构耦合（beta）与先验族**分开**做对照（`EXP-20261122-NTN-PCREL` 已经做了 `paper_rel` 这一支：修复速率正则化后该臂在七个 SNR 点逐点占优 ⇒ 平台确由实现缺陷造成）。
3. **信道表述**（论文用词）：本轮信道是 **「a standards-based conditional NTN channel realization」**——NTN-CDL-B 的簇/射线/角度/公共多普勒公式来自 TR 38.811；S 波段、LEO、600 km、50° 仰角、密集城区 NLOS 是**条件场景**；300 km/h、UE 方位角、OTFS 栅格、Q = 340、P = 238、整数格代理目标是**研究设计**。**不得**写成实测信道 / 真实铁路信道 / 实际卫星链路。
4. **前提**：观测按理想公共多普勒补偿（完美知识，`TIV-006`）；目标是**整数格路径栅格**这一代理（`OI-008`）；绝对 NMSE 电平**不可**与 TDL-C 那张六臂图并列（`TIV-007`）。

## 8. 本轮**没有**回答的（后续轮次）

- **C 的剩余变体**：`b = 1e-4` 但仍用绝对速率（`PC-paper`）与 `beta = 0` 的**去耦合**对照（`PC-no-coupling`）。
- **D 消融轮**：统一条件下的多臂消融与八张图（含占用格 NMSE、alpha 支撑内外比、上限触碰率、逐轮轨迹、成本）。
- **E 物理对照**：加入有限频偏残差 / 频偏估计误差的条件，以及信道与参数的来源表（三层：标准 / 场景 / 研究）。

