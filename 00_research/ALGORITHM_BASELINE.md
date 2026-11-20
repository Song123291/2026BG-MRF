# ALGORITHM_BASELINE — 正式算法基线

> 本文件登记**受控**的算法基线。算法表是实验执行的核心依据：
> 代码、配置、实验协议都必须能追溯到这里登记的版本。
> 结构化索引见 `00_research/INDEX.json`（`baselines` 段），状态以该文件为准。

**基线登记规则**

1. 14 个字段（见下）齐全才可登记为 `ACTIVE`；缺字段者标 `table_status: PENDING_14_FIELD_TABLE` 并进 `OPEN_ISSUES.md`。
2. 公式/模型/参数语义/初始化口径/停止条件的实质变更 ⇒ `major` 版本，并作废受影响结论。
3. 推导疑点一律标 `THEORY_UNVERIFIED`，**不得**由实验结果反向宣称理论已证明。
4. 本文件由 Claude Code 审查登记；**理论内容的正确性属研究者决策权**。

---

## 基线索引

| 版本 | 名称 | 状态 | 算法表完整度 | 取代 |
|---|---|---|---|---|
| `ALG-BGMRF-UAMP5-v1.0` | BG+MRF 五臂统一 UAMP 链（生产推荐入口） | ACTIVE | **14/14**（数值已核验，见 OI-002） | — |
| `ALG-NTN-CDL-B-CHANNEL-v1.0` | NTN-CDL-B 真实场景信道实现 | ACTIVE | **14/14**（数值已核验） | — |
| `ALG-MRF-GAIN-MECH-v1.0` | MRF 收益机制受控对照实验（六臂） | ACTIVE | **14/14**（数值已核验） | — |
| `ALG-SIXARM-REPAIRED-v1.0` | 六臂修复版集合（BG+MRF 闭环修复 / BG / HB-VBI / E-SBL / PC-SBL / GMD-GAMP-SBL） | ACTIVE | **14/14**（实现身份已核验；性能结论不在本基线） | — |

---

<a id="alg-bgmrf-uamp5-v10"></a>
## ALG-BGMRF-UAMP5-v1.0 — BG+MRF 五臂统一 UAMP 链

> 出处：`项目迁移/current_program_r2/`（唯一推荐入口 `main/main_v599_uamp5_v2.m`）
> 配置单一来源：`项目迁移/current_program_r2/config/uamp5_config_v1.m`
> 身份声明文件：`项目迁移/current_program_r2/README_CURRENT.md`
> **本基线是「生产程序现状」的登记，不等于「该程序已被本协议验证」。**

### algorithm_name

BG+MRF 五臂统一 UAMP 链（UAMP-ΓSBL / BG+MRF / UAMP-PCSBL / UAMP-HBVBI / UAMP-NIGSBL）

### version

`ALG-BGMRF-UAMP5-v1.0`（生产程序当前状态快照；SHA256 见 `00_research/CHANGELOG.md`）

### research_problem

- **研究问题**：在统一 UAMP likelihood 条件下，比较 MRF 空间先验与四种替代先验（GMD / PC / HB / NIG）的估计性能。
- **适用场景**：本工程 EVA/TDL-C 离散多普勒网格上的先验对比研究。
- **明确不适用**：
  - 四条先验臂是**先验适配派生版**，**不是**原 GAMP / PC-SBL / HB-VBI / E-SBL 的完整实现，结论不得写成「复现了原算法」；
  - 不适用于真实物理场景的性能宣称；
  - 旧 V598 系列曲线使用旧迭代预算，**不得**与本基线的统一 30 次迭代结果混列。

### system_model

| # | 假设 | 出处 |
|---|---|---|
| H1 | 五臂运行在**同一统一 UAMP likelihood** 下 | `README_CURRENT.md:7-9` |
| H2 | BG+MRF 臂内嵌 BP，先验为「统一外场 + 成对耦合」的 MRF | `config/uamp5_config_v1.m:14-15` |
| H3 | 外层最大迭代五臂统一为 30；各算法内循环保持原定义并**单独登记** | `config/uamp5_config_v1.m:7` |
| H4 | 结果目录只写不覆盖（已有子目录即拒写） | `README_CURRENT.md` 输出目录规则 |

### io_definitions

| 符号 | 含义 | 维度/形状 | 量纲 | 备注 |
|---|---|---|---|---|
| `Y` | 观测（DD 网格） | `[N, M]` | 复信道系数 | 由 `common/uamp_likelihood_paper_local` 生成 |
| `mu_h` | 系数后验均值 | 与 `h` 同形 | 复 | 阻尼仅作用 `mu_h` |
| `Sigma` | 后验方差 | 与 `h` 同形 | 复 | |
| `alpha` | 先验稀疏度/活跃参数 | 标量 | 1 | GMD 臂由 EM 学习 |
| `eta` | MRF 统一外场（`h0 = -2*eta`） | 标量 | 1 | `eta_bg` |
| `kappa` | MRF 成对耦合 | 标量 | 1 | `kappa_bg` |

### initialization

| 参数 | 初值 | 来源 | 是否可学习 |
|---|---|---|---|
| `Tmax_outer` | 30 | `config/uamp5_config_v1.m:7` | 否 |
| `bp_maxit` | 30 | `config/uamp5_config_v1.m:9` | 否 |
| `bp_tol` | 1e-6 | `config/uamp5_config_v1.m:10` | 否 |
| `bp_damping` | 0.1 | `config/uamp5_config_v1.m:11` | 否 |
| `v_act` | 0.0236921 | `config/uamp5_config_v1.m:13` | 否 |
| `eta_bg` | 0.4 | `config/uamp5_config_v1.m:14` | 否 |
| `kappa_bg` | 0.3 | `config/uamp5_config_v1.m:15` | 否 |
| `gmd_a` / `gmd_b` | 1 / 1e-8 | `config/uamp5_config_v1.m:28-29` | 否（形状超参） |
| `gmd_fixed_prior` | 0 | `config/uamp5_config_v1.m:32` | 否（开关） |
| `gmd_fixed_noise` | 1 | `config/uamp5_config_v1.m:33` | 否（开关） |
| `pc_beta` / `pc_b` / `pc_nD` | 0.5 / 0.01 / 6 | `config/uamp5_config_v1.m:37-39` | 否 |
| `hb_beta` / `hb_chi` / `hb_init` / `hb_nL` | 0.5 / 0.5 / 0.25 / 6 | `config/uamp5_config_v1.m:40-43` | 否 |
| `es_nu` / `es_theta` / `es_kappa` | 1 / 1e-2 / 0.3 | `config/uamp5_config_v1.m:44-46` | 否 |

> `gmd_fixed_prior = 0` 表示 **alpha 本身**由 EM 学习（参数表记 `gmd_fixed_prior: learnable=true`）。

### update_equations

见 `项目迁移/current_program_r2/docs/` 与 `MAPPING_UAMP5.md`（包内）。
本登记**不复写**公式，避免与代码产生第二份真值；核对以 `code_mapping` 为准。

### iteration_order

1. 外层 UAMP 迭代（≤ `Tmax_outer` = 30），五臂一致。
2. 臂 2 内嵌 BP 迭代（≤ `bp_maxit` = 30，容差 `bp_tol`，阻尼 `bp_damping`）。
3. 其余臂的内循环保持原定义，**单独登记**（`gmd_TA`/`gmd_TB`=10/10 等）。

> **顺序即语义**：改动顺序即改变算法，须升 major 版本。

### stopping_criteria

| 判据 | 表达式 | 容差 | 作用范围 |
|---|---|---|---|
| 外层停止 | `sum |mu_h(t+1) - mu_h(t)|^2` | `gmd_tol = 1e-6` | GMD 臂外层 |
| BP 停止 | BP 残差 | `bp_tol = 1e-6` | 臂 2 内层 |
| 最大迭代 | 硬上限 | `Tmax_outer = 30` / `bp_maxit = 30` | 防止无限循环 |

### parameter_learning

| 参数 | 可学习？ | 更新式 | 约束/冻结 | 频率 |
|---|---|---|---|---|
| GMD `alpha` | 是 | EM（`gmd_fixed_prior=0`） | Gamma 形状约束 | 每外层迭代 |
| 噪声精度 | 否 | — | `gmd_fixed_noise=1` 冻结 | — |
| `eta_bg` / `kappa_bg` | 否 | — | 常数 | — |

### numerical_safeguards

| 场景 | 处理方式 | 计数/记录 | 是否插补 |
|---|---|---|---|
| 阻尼 | `mu_h` 阻尼 0.1（GMD 臂）；BP 阻尼 0.1（臂 2） | 配置登记 | 否 |
| 输出目录冲突 | 已有子目录即拒写（`U5V2:REFUSE_OVERWRITE`） | 退出码非 0 | 否 |
| 统计口径 | 历史 stats CSV 对照默认关闭（`compare_old=false`） | — | 否 |

### complexity

**未评估**（本登记不提供复杂度估计；未评估即写未评估，不得编造）。

### claims_to_verify

| 论断 ID | 原文 | 类型 | 判定所需实验条件 |
|---|---|---|---|
| BGM-001（**待登记为 ledger claim**，尚无实验） | 在统一 UAMP likelihood 下，BG+MRF 臂的 NMSE 优于四条替代先验臂 | 数值 | 同一观测、同一噪声、同一预算下的配对比较 |

### code_mapping

| 算法表条目 | 代码位置 | 说明 |
|---|---|---|
| 外层入口 | `项目迁移/current_program_r2/main/main_v599_uamp5_v2.m` | 唯一推荐入口 |
| 配置 | `项目迁移/current_program_r2/config/uamp5_config_v1.m` | 唯一默认配置 |
| 臂身份 | `项目迁移/current_program_r2/config/arm_identity_v2r1.m` | 五臂身份登记 |
| 臂 1 GMD | `algorithms/gmd_prior_uamp/fun1_*.m` | 先验适配派生版 |
| 臂 2 BG+MRF | `algorithms/bgmrf/fun2_*.m` + `uamp_bgmrf_eq13_bg_ctrl567_local.m` | 忠实派生，内嵌 BP |
| 臂 3 PC | `algorithms/pc_prior_uamp/fun3_*.m` | 先验适配派生版 |
| 臂 4 HB | `algorithms/hb_prior_uamp/fun4_*.m` | 先验适配派生版 |
| 臂 5 NIG | `algorithms/nig_prior_uamp/fun5_*.m` | 先验适配派生版 |

### theory_issues（理论待核验）

| ID | 疑点 | 影响范围 | 核验方式 | 状态 |
|---|---|---|---|---|
| TIV-001 | 四条先验臂是「先验适配派生版」，其与原论文算法的等价性未逐式核验 | 任何跨算法名的性能宣称 | 逐式比对原论文公式与 `fun1/fun3/fun4/fun5` | OPEN |

---

<a id="alg-ntn-cdl-b-channel-v10"></a>
## ALG-NTN-CDL-B-CHANNEL-v1.0 — NTN-CDL-B 真实场景信道实现

> 出处：`项目迁移/experiments/NTN_SCENARIO_CHANNEL_IMPLEMENTATION_20261112/`
> 配置单一来源：该目录 `protocol/CONFIG.json`（每个数值带 `expr` 未舍入表达式 + `value` 复核 + `class` 身份类）
> 标准主来源：**3GPP TR 38.811 V15.4.0**（`experiments/BGMRF_LEO_NTN_OTFS_20261109/standard/38811-f40.pdf`，SHA256 `BE9E45BB72D631B1136C923AB9946D49B65D58C69F3FF3784BFFF14B31CD21D1`）
> 次来源：**3GPP TR 38.901 V14.0.0**（SHA256 `4e155a6fe43e9bcb43826f49e997b665958be9043a760b9c6563e40dcff4835f`）
> **本基线是信道模型，不是算法。**

### algorithm_name

NTN-CDL-B 射线信道生成器（LEO 下行 / S 波段 / 密集城区 NLOS 条件场景）

### version

`ALG-NTN-CDL-B-CHANNEL-v1.0`

### research_problem

- **研究问题**：为算法实验提供**有真实场景依据**的 NTN 信道与参数，而不是地面 TDL-C/CDL-C 的扩展。
- **适用场景**：S 波段 LEO 卫星下行、室外移动终端、密集城区遮挡区段 NLOS 条件参考场景。
- **明确不适用**：
  - 不代表整段铁路均为 NLOS；
  - 室外/车顶终端与车厢内用户须区分，本基线**未**隐含车体穿透损耗；
  - 不覆盖 120/500 km/h 之外的移动性设计；
  - 不构成「3GPP 原生 NTN-CDL-* 选项」的复现——该选项自 R2026a 起提供，本机 R2023b 使用 `Custom` 接口或等价逐射线实现。

### system_model

| # | 假设 | 出处 |
|---|---|---|
| H1 | 部署 D3：LEO 下行，600 km 高度，参考载频约 2 GHz | TR 38.811 §5.1 表 5.1-1 (p24) |
| H2 | 卫星轨道速度 7562.2 m/s（**非**地速投影） | TR 38.811 §5.3.4.3 (p35) |
| H3 | 地球按半径 6371 km 的真球近似 | TR 38.811 Annex B (p111) / §6.4 |
| H4 | 参考仰角 50° | TR 38.811 §6.9.1 表 6.9.1-2 (p89) |
| H5 | 主剖面 NTN-CDL-B，4 簇 | TR 38.811 §6.9.1 表 6.9.1-2 (p89) |
| H6 | 每簇 20 条射线，簇内按标准程序随机配对 | TR 38.811 §6.9.1 |
| H7 | 终端速度 300 km/h 为**本轮研究设计取值**；500 km/h 是标准列出的高速列车评估上限之一，非典型运营速度声明 | 研究者指令 §2 |

### io_definitions

| 符号 | 含义 | 维度/形状 | 量纲 | 备注 |
|---|---|---|---|---|
| `fc_hz` | 载频 | 标量 | Hz | 2e9 |
| `altitude_m` | 卫星高度 | 标量 | m | 600000 |
| `v_orbit` | 轨道速度 | 标量 | m/s | 7562.2 |
| `elev_deg` | 仰角 | 标量 | deg | 50 |
| `v_term` | 终端速度 | 标量 | m/s | 300 km/h（设计值） |
| `tau` | 簇时延 | `[nClusters, 1]` | s | 缩放后 |
| `aod`/`aoa`/`zod`/`zoa` | 簇角度 | `[nClusters, 1]` | deg | |
| `rays` | 射线集合 | `[nClusters, nRays, ...]` | — | 每簇 20 |
| `H` | 逐射线 DD 响应 | `[nDelay, nDoppler]` | 复 | |

### initialization

| 参数 | 初值 | 来源 | 是否可学习 |
|---|---|---|---|
| `carrier_frequency_hz` | 2e9 | TR 38.811 §5.1 表 5.1-1 (p24) | 否 |
| `satellite_altitude_m` | 600000 | 同上 (p24) | 否 |
| `satellite_orbit_speed_mps` | 7562.2 | §5.3.4.3 (p35) | 否 |
| `earth_radius_m` | 6371000 | Annex B (p111) | 否 |
| `speed_of_light_mps` | 299792458 | SI | 否 |
| `elevation_deg` | 50 | §6.9.1 表 6.9.1-2 (p89) | 否 |
| RMS DS | 4.57088189615e-08 s | §6.7.2-2a (p64) | 否 |
| 目标 ASA / ZSA | 30.1995° / 27.5423° | 同上 | 否 |

> 所有数值以**未舍入表达式**存入 `CONFIG.json`；指令中的小数仅供核对，不得成为二次抄写的真值。

### update_equations

- 簇时延按**平均路径功率加权的 RMS** 严格缩放（表 B 归一化 RMS ≈ 0.999939569）；
- 角度按 §6.9.1 引用的时延/AOA/ZOA 缩放程序匹配目标 DS/ASA/ZSA；
- 每射线多普勒按真实到达方向与终端速度投影计算，**保留连续值，不按多普勒格取整**。

### iteration_order

1. 标准剖面参数 → 2. DS/ASA/ZSA 缩放 → 3. 簇内射线生成 → 4. 随机配对 → 5. 逐射线多普勒 → 6. DD 响应合成。

### stopping_criteria

确定性生成，无迭代；判据为**验收门**（`protocol/ACCEPTANCE.md` + `checks.txt`）。

### parameter_learning

无（不学习任何参数；大尺度参数本轮固定）。

### numerical_safeguards

| 场景 | 处理方式 | 计数/记录 | 是否插补 |
|---|---|---|---|
| 故障注入 | 6 个 fault fixtures（CFO 符号错、丢路径、注入 NaN、km/h 当 m/s、未去 CP、交换轴） | `results/fault_probes.csv` | 否 |
| 路径功率归一化 | 平均路径功率和为 1；保留随机实现的能量起伏 | `results/pdp_statistics.csv` | 否 |

### complexity

**未评估**。

### claims_to_verify

| 论断 ID | 原文 | 类型 | 判定条件 |
|---|---|---|---|
| CLM-NTN-001 | 生成的簇/射线参数与 TR 38.811 表 6.9.1-2 逐项一致 | 物理 | 40 条编号检查全部 PASS |
| CLM-NTN-002 | 缩放后的 RMS DS 命中目标 45.7088 ns | 数值 | 重算 RMS 与参考值一致 |
| CLM-NTN-003 | 实现对 6 类故障注入均可检出 | 负控制 | fault probes 全部被捕获 |
| CLM-NTN-004 | 交付观测已在接收端按理想公共多普勒补偿 | 物理/数值 | 残余频偏在登记主案例 MAIN01 上 ≤ 0.05 Hz；负控错符号残余 = 2·f_sat |

### code_mapping

| 算法表条目 | 代码位置 |
|---|---|
| 剖面参数 | `src/ns_profile_cdl_b.m` |
| 射线生成 | `src/ns_cdl_rays.m` |
| 角度扩展 | `src/ns_ang_spread.m` |
| 多普勒 | `src/ns_doppler.m` |
| DD 响应 | `src/ns_dd_response.m` |
| 分数时延 | `src/ns_frac_delay.m` |
| 配置 | `src/ns_config.m` |

### theory_issues

| ID | 疑点 | 状态 |
|---|---|---|
| TIV-002 | 运动方向相对接收坐标系的方位角属**研究约定**（非标准规定），其取值需在论文复述时显式声明 | OPEN |
| TIV-006 | 观测口径假定**完美公共多普勒知识**（`IDEAL_CFO` 是上限条件，本轮**无频偏估计器**） | OPEN（2026-11-20 口径已锁定） |

---

<a id="alg-mrf-gain-mech-v10"></a>
## ALG-MRF-GAIN-MECH-v1.0 — MRF 收益机制受控对照实验（六臂）

> 出处：`04_experiments/executed/MRF_GAIN_MECHANISM_20261112/`（根目录）
> 协议：`04_experiments/executed/MRF_GAIN_MECHANISM_20261112/PROTOCOL.md`（**结果产生前**写定的锁定设计）
> 动机：Zhang et al., ICCS 2018
> **明确不是论文 Fig.4/5 的完整数值复现。**

### algorithm_name

MRF 空间先验收益机制受控对照实验（6 臂 × 7 场景 × 2 实验 × 3 SNR）

### version

`ALG-MRF-GAIN-MECH-v1.0`

### research_problem

- **研究问题**：MRF 相对独立 BG 的线性 NMSE 收益中，有多少来自**邻接结构**，多少来自活动率与幅度先验标量校准。
- **适用场景**：同一观测算子内替换先验的受控对比。
- **明确不适用**：
  - 不声称复现论文 Fig.4/5 的绝对电平（该复现仍未通过）；
  - 不代表生产 MCL 估计器的最终性能；
  - 本轮信道是**已暴露的探索性数据**，不是生产评估集。

### system_model

| # | 假设 | 出处 |
|---|---|---|
| H1 | 六臂使用相同观测、复噪声方差、迭代数、变换与数值策略 | `PROTOCOL.md` Locked design |
| H2 | 进入 MRF 的 likelihood-only 消息用 equal odds（Eq.15），**绝不**包含独立 BG 的活动率 | 同上 |
| H3 | 噪声按**逐观测样本能量**校准，不按有争议的论文 SNR 标签 | 同上 |
| H4 | 合成对：80 个系数分置五个 4×4 块（40×50 网格），对照为**同一系数多重集均匀打乱** | 同上 |
| H5 | ETU 对：9 抽头 PDP（TS36.104 B.2-3），**单音多普勒是显式的镜面研究近似**，不是完整经典多普勒衰落 | 同上 |
| H6 | 项目信道取既有 `TEST_c111:126`（训练）/ `TEST_c151:166`（评估），属**已暴露的探索性数据** | 同上 |

### io_definitions

| 符号 | 含义 | 维度 | 量纲 |
|---|---|---|---|
| `x` | 真值系数 | `[numel(y), numel(x)]` | 复 |
| `y` | 观测（Turbo 或直接 AWGN） | 同上 | 复 |
| `nmse` | 线性 NMSE | 标量 | 1 |
| `rho` | K99 掩模定义的活动率（诊断量） | 标量 | 1 |
| `K99` | 承载 99% 能量的最小格点数（**非**物理路径数） | 标量 | 格 |

### initialization

| 参数 | 初值 | 来源 | 是否可学习 |
|---|---|---|---|
| `alpha_paper` | 0.4 | `PROTOCOL.md` | 否（论文臂固定） |
| `beta_paper` | 0.4 | `PROTOCOL.md` | 否 |
| `alpha`（MRF 校准臂） | 由二分法求解 | `PROTOCOL.md` Calibration | **是** |
| 活跃方差（校准臂） | 训练集上拟合 | 同上 | **是** |
| `bp_budget_main` | 150 | `equivalence/bp_budget_sensitivity.csv` | 否 |

### update_equations

- 论文空腔消息组合 ⇒ 完整支撑后验，与项目 `tud_bp` **逐项一致**（12 组检查，最大支撑概率差 3.22e-9，系数均值差 1.07e-9）。
- 线性模块与显式高斯 LMMSE：最大均值误差 1.20e-16，平均方差误差 1.39e-17。
- 全导频 Turbo 与直接去噪最大差 3.43e-19。

### iteration_order

1. 按场景生成信道/系数；2. 按协议逐样本生成观测与噪声；3. 各臂独立推断；4. 配对增益统计。
   全导频 Turbo 实验用 30 外层步、30 BP 步、**无阻尼**。

### stopping_criteria

BP 未收敛属**预算内近似**，不宣称精确后验；拒绝更新按原样计数。

### parameter_learning

| 参数 | 可学习？ | 更新式 | 约束 |
|---|---|---|---|
| `alpha`（校准臂） | 是 | 二分法 → 中性 BP 平均边缘 | 仅用**训练**信道 |
| 活跃方差（校准臂） | 是 | 训练集上拟合 | 同上 |
| `beta` | 否 | 固定 0.4 | 评估集上**不调参** |

### numerical_safeguards

| 场景 | 处理方式 | 计数 | 插补 |
|---|---|---|---|
| 无效外赋精度 | 保持上一输入并计数拒绝 | 是 | 否 |
| 最终输出非有限 | 记录失败 | 是 | **否**（不插补、不丢弃） |
| 未收敛 BP | 预算内近似，如实记录 | 是 | — |

### complexity

**未评估**。

### claims_to_verify

| 论断 ID | 原文 | 类型 | 判定条件 |
|---|---|---|---|
| CLM-MECH-001 | 论文 MRF 消息组合与项目 `tud_bp` 后验逐项一致 | 等价性 | 最大差 ≤ 1e-8 |
| CLM-MECH-002 | 邻接在**聚簇**场景带来正向线性 NMSE 增益；在**打乱**场景该增益消失 | 数值 | 配对 bootstrap 95% 区间（逐点） |
| CLM-MECH-003 | 标量校准解释了**部分但不是全部**增益 | 数值 | 校准 MRF vs 校准 BG 区间 |
| CLM-MECH-004 | 已知逐节点静态空间概率之后，邻接的**残存价值依场景而异** | 数值 | 校准 MRF vs 逐节点概率 BG 区间 |

### code_mapping

| 算法表条目 | 代码位置 |
|---|---|
| 主流程 | `focus_run.m` |
| BP | `src/focus_bp2d.m` |
| 信道 | `src/focus_channel.m` |
| 去噪/线性模块 | `src/focus_denoise.m` |
| 特征 | `src/focus_features.m` |
| Turbo | `src/focus_turbo.m` |
| 逐节点概率对照 | `focus_profile_control.m` |
| 统计 | `analyze_results.py` |
| 等价性检查 | `check_project_equivalence.m` / `check_bp_budget.m` / `check_linear_module.m` |

### theory_issues（理论待核验）

| ID | 疑点 | 影响范围 | 状态 |
|---|---|---|---|
| TIV-003 | 与论文实现的一致性依赖「Eq.15 等赔率空腔消息」这一**约定**；作者未公开实现，故为有限网格实现而非作者代码 | 一切与论文绝对值的对比 | OPEN |
| TIV-004 | 经典多普勒时变用独立 Rayleigh 抽头的 J0 时间协方差，与单音模型是**两个不同**模型 | ETU9_CLASSICAL_TF 场景结论的外推范围 | OPEN |
| TIV-005 | 逐节点概率对照是**冒烟后追加**的二次探索性对照，虽共享评估数据但非原锁定设计 | CLM-MECH-004 的强度 | OPEN（已按探索性单列报告） |

---

<a id="alg-sixarm-repaired-v10"></a>
## ALG-SIXARM-REPAIRED-v1.0 — 六臂修复版集合

> 出处：`项目迁移/experiments/TDLC_SIX_ARM_REPAIRED_RERUN_20261111/`（该轮的 `protocol/CONFIG.json` 与
> `protocol/algorithm_identity.csv` 是本基线的**身份来源**）
> 实现身份：逐文件 SHA-256 见该轮 `protocol/algorithm_identity.csv`（每个臂的每个函数一行）与
> `protocol/source_sha256.csv`
> **本基线只登记「这一组六臂是哪些代码」；它不登记、也不背书任何性能结论。**
> 该轮**未**按研究协议登记为实验（见 `EXPERIMENT_REGISTRY.md` §2），故其性能数字目前是
> **历史叙述**，不是本协议下的 `VERIFIED` 结论。

### algorithm_name

六臂修复版集合：BG+MRF（闭环修复版）/ BG（冻结独立）/ HB-VBI / E-SBL / PC-SBL / GMD-GAMP-SBL

### version

`ALG-SIXARM-REPAIRED-v1.0`

### research_problem

在**同一观测算子、同一噪声、同一迭代预算**下比较六种先验驱动的稀疏信道估计器
（统一外场 MRF、独立 BG、HB-VBI、NIG/E-SBL、PC-SBL、GMD-GAMP-SBL）。
本基线的存在是为了给「换一个信道场景重跑同一组臂」提供**稳定的算法身份**。

### system_model

| # | 假设 | 出处 |
|---|---|---|
| H1 | 观测模型为 `y = A·h + noise`，`A` 是 **P×Q 的压缩测量矩阵**，`Q` 是**候选格集合**，`ybar` 长度 P，`tau` 是**已知**复噪声方差（不学习、不重抽） | `TDLC_SIX_ARM_REPAIRED_RERUN_20261111/protocol/CONFIG.json:26-27` |
| H2 | 全网格 **N=64（多普勒行）× M=128（时延列）**，`df=15 kHz`；候选格 `Q=840 = K(21) × Lg(40)`，有符号多普勒 `k ∈ [−10,10]`、时延 `l ∈ [0,39]` | 同上 `:8-9, :13, :15-18` |
| H3 | 候选格排序 `q = (k+10)*40 + (l+1)`（**时延快排**），多普勒行按 `mod(k,64)+1` 写入 | 同上 `:19` |
| H4 | 评分在**全 64×128 网格**上做，候选格之外估计置零；评分由**独立于所有估计器**的代码重建 | 同上 `:28` |
| H5 | 独立统计单位是**信道**：先在条件的各信道上平均线性 NMSE，再取 10log10 | 同上 `:29` |
| H6 | 六臂看**同一份** `y`、**同一个** `A`、**同一个** `tau` | 同上 `:27` |

### io_definitions

| 符号 | 含义 | 维度 | 量纲 | 备注 |
|---|---|---|---|---|
| `obs` | 估计器唯一允许的输入 | struct | — | **只能含 `{A, ybar, tau}`**（`tud_solve` 断言） |
| `A` | 压缩测量矩阵 | `[P, Q]` | 复 | P=588、Q=840（该轮登记值） |
| `ybar` | 观测向量 | `[P, 1]` | 复 | 六臂共用 |
| `tau` | 复噪声方差 | 标量 | — | **已知**，规则 `tau = ‖A·h‖²/P · 10^(−SNR_eq/10)` |
| `h_hat` | 估计 | 候选格向量 → 全网格 | 复 | 候选格外为 0 |
| `h` | 真值 | `[Q, 1]` | 复 | **绝不进入估计器**（各臂自断言） |

### initialization

| 臂 | 初值来源 | 是否可学习 |
|---|---|---|
| BG | `BGMRF_TDLC_UAMP_BP_EM_DIAG_20261029/src/tud_config.m:12-15`（网格/预算/候选集） | 该轮 `learn_field/learn_coupling/learn_noise` 均为 false |
| BG+MRF（闭环修复版） | `MRF_CLOSED_LOOP_REPAIR_20261111/src/mcl_config.m`（`mcl_arm` 的 cfg） | M 步**运行**（`mcl_arm` 的 `learn`），eta/beta 盒约束见 `fa_config.m:136-139` |
| HB-VBI | `CONTINUOUS_REPAIR_V3_20261110/src/v3_config.m:56-57`（`Q=840, nD=40, beta=0.5, b=0.01, a=1, P=588`） | 该臂的更新规则见其引擎代码 |
| PC-SBL | 同上（`v3_config.m`） | 同上 |
| E-SBL | `current_program_r2/config/uamp5_config_v1.m:44-46`（`es_nu/es_theta/es_kappa`） | 按该臂定义 |
| GMD-GAMP-SBL | `current_program_r2/config/uamp5_config_v1.m:28-33`（GMD 形状与 `gmd_fixed_prior=0` ⇒ alpha 由 EM 学） | **alpha 可学习** |

> 本登记**不复写公式**，避免与代码产生第二份真值；核对以 `code_mapping` 与各臂引擎目录为准。

### update_equations

**不复写**。逐臂来源：BG → `tud_solve.m`；BG+MRF → `mcl_arm.m` / `mcl_step.m` / `mcl_mstep.m`；
HB-VBI → `v3_hb_arm.m` / `v3_hb_joint.m` / `v3_hb_model.m` / `v3_hb_gig.m`；
PC-SBL → `v3_pc_arm.m` / `v3_pc_mstep.m` / `v3_pc_model.m` / `v3_pc_grad_res.m`；
E-SBL → `current_program_r2/algorithms/nig_prior_uamp/fun5_nigprior_uamp_v2.m`；
GMD → `current_program_r2/algorithms/gmd_gamp_sbl/fun1_gmd_gamp_sbl_v2.m`。
统一 likelihood：`current_program_r2/common/uamp_likelihood_paper_local.m`（六臂共用同一 SHA）。

### iteration_order

1. 外层迭代预算 **30**（六臂一致，该轮登记值）；
2. 各臂内循环保持原定义并**单独登记**（BG 的 EMV、MRF 的 BP 内循环、GMD 的 TA/TB）；
3. **顺序即语义**：改动顺序即改算法 ⇒ 须升 major 版本。

### stopping_criteria

| 判据 | 作用范围 | 来源 |
|---|---|---|
| 外层硬上限 30 | 六臂 | `CONFIG.json:14` |
| BG 的 EMV 收敛判据 | BG | `tud_config.m` |
| MRF 的逐分量稳定门 | BG+MRF | `mcl_arm` 的 `stop_on_stable` / `stable_consec` / `final_residual_check` |
| 其余臂按其自身定义 | HB/PC/E-SBL/GMD | 各臂引擎代码 |

### parameter_learning

| 参数 | 可学习？ | 约束/冻结 |
|---|---|---|
| 噪声方差 `tau` | **否** | 已知；不得学习、不得重抽 |
| MRF 的 `eta` / `beta_nu` / `beta_delay` | 是 | 盒约束（`fa_config.m:136-139`）；迭代预算、阻尼、容差、数值下限**不学习** |
| GMD 的 `alpha` | 是 | EM（`gmd_fixed_prior=0`） |
| 其余臂超参 | 否 | 见 `initialization` |

### numerical_safeguards

| 项 | 处理方式 |
|---|---|
| 真值隔离 | 各臂只读 `{A, ybar, tau}`，断言式保护（`tud_solve` 的 `TUD:INPUT` / `TUD:IDENTITY`） |
| 非有限值 | `tud_solve` 断言 `all(isfinite(Phi(:)))` 与 `all(isfinite(y))` |
| 迭代预算 | 硬上限 30；未收敛计数**如实记录**（该轮 `per_case.csv` 有 `the_status` / `the_stop_reason` / `the_iters_actual`） |
| 评分独立 | 评分代码与估计器分离，重建全网格 NMSE |

### complexity

**已实测**（该轮 `results/cost_by_snr.csv`，SNR_eq=0 dB、每臂 70 信道的平均墙钟）：
BG **0.0564 s**、E-SBL 0.330 s、GMD-GAMP-SBL 0.779 s、PC-SBL 3.168 s、HB-VBI 3.680 s、
BG+MRF **23.028 s**（≈ BG 的 **408 倍**）。⇒ **换到更大网格时 BG+MRF 臂是成本主项**，
任何新场景复跑必须先做成本预算。

### claims_to_verify

| 论断 ID | 原文 | 类型 | 判定条件 |
|---|---|---|---|
| （本基线不提出新论断） | 本基线只登记实现身份；该轮性能数字目前是**历史叙述**，不是本协议下的 `VERIFIED` 结论 | — | 见 `EXPERIMENT_REGISTRY.md` §2 的证据分层 |

### code_mapping

| 算法表条目 | 代码位置 |
|---|---|
| 六臂身份与逐文件 SHA-256 | `TDLC_SIX_ARM_REPAIRED_RERUN_20261111/protocol/algorithm_identity.csv` |
| 该轮冻结协议（网格、噪声、评分、统计） | `TDLC_SIX_ARM_REPAIRED_RERUN_20261111/protocol/CONFIG.json` |
| BG | `BGMRF_TDLC_UAMP_BP_EM_DIAG_20261029/src/tud_solve.m` 等 |
| BG+MRF（闭环修复版） | `MRF_CLOSED_LOOP_REPAIR_20261111/src/mcl_arm.m`、`mcl_step.m`、`mcl_mstep.m`、`mcl_config.m` |
| HB-VBI | `CONTINUOUS_REPAIR_V3_20261110/src/v3_hb_*.m` |
| PC-SBL | `CONTINUOUS_REPAIR_V3_20261110/src/v3_pc_*.m` |
| E-SBL | `current_program_r2/algorithms/nig_prior_uamp/fun5_nigprior_uamp_v2.m` |
| GMD-GAMP-SBL | `current_program_r2/algorithms/gmd_gamp_sbl/fun1_gmd_gamp_sbl_v2.m` |
| 统一 likelihood | `current_program_r2/common/uamp_likelihood_paper_local.m` |
| 评分（独立重建） | `BGMRF_TDLC_OTFS_EQSNR_FULLADAPT_SNR_P_20261104/src/fa_nmse.m`、`fa_truth.m` |

### theory_issues

| ID | 疑点 | 影响范围 | 状态 |
|---|---|---|---|
| TIV-001 | 六臂中的四条（HB-VBI / E-SBL / PC-SBL / GMD-GAMP-SBL）是**先验适配派生版**，与原论文算法的逐式等价性未核验 | 一切以原算法名作出的性能或优劣宣称 | OPEN |
| TIV-007 | 该组六臂的**观测框架与候选格集合**绑定在 TDL-C 整数研究近似（`Q=840` 候选格、`k∈[−10,10]`、`l∈[0,39]`、时延快排）；换网格需要**重新装配**并另行验收 | 任何换场景复跑的可比性与可移植性 | OPEN（2026-11-20 登记） |

---

## 变更记录

算法表的任何变更在此登记并同步 `00_research/CHANGELOG.md`：
**新旧差异 / 修改理由 / 受影响实验 / 需重新验证的结果**。
