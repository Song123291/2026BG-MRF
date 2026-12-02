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
| `ALG-SIXARM-REPAIRED-v1.0` | 六臂修复版集合（BG+MRF 闭环修复 / BG / HB-VBI / E-SBL / PC-SBL / GMD-GAMP-SBL） | ACTIVE | **14/14**（实现身份已核验；性能结论不在本基线）✅ **PC-SBL 身份行已重新登记（2026-11-21，`OI-010` 已结案）**：登记值 = `895508aba148…`（磁盘上的 b = 0.01 主控版，8955 B）= 跑出 11-11 交付表的那一版；此前登记的 `2c304097cd7f…`（8956 B）与它**只差一个空行**（逐位重建可复现 ⇒ 行为相同），已撤回并记入身份表的 `note` 列；45 行现与磁盘**逐位一致** | — |
| `ALG-MD-EXP001-P1-v1.0` | MD-EXP-001 先验层证书（被审轮的实现） | ACTIVE | **14/14**（数值已核验；**该轮 2026-11-27 执行但当日未登记**，2026-11-28 补登记；按原判据复判 **30 PASS / 6 FAIL / 2 NOT_DISCHARGED**（38 项）） | — |
| `ALG-MD-EXP001-REPAIR-v1.0` | MD-EXP-001 先验层证书（整改轮的实现） | ACTIVE | **14/14**（数值已核验；身份覆盖配置/参数表/验收协议/种子/输入/全部脚本，E1–E4 驱动归 **EST**） | — |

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
>
> **身份登记的更正（2026-11-21，`OI-010` 结案）**：身份表与源轮冻结清单**各有一行**与磁盘不符，
> 已按「**登记的必须是跑出交付结果的那一版**」的原则更正：
> ① `algorithm_identity.csv` 的 **PC-SBL / `v3_pc_arm`** 行：`2c304097cd7f…`（8956 B）
>    → **`895508aba148…`**（8955 B，磁盘上的 b = 0.01 主控版）；**登记表新增第 7 列 `note`**，
>    在该行写明 11-15/11-16 的历史与撤回理由（**45 行仍为 45 行**，其余 44 行未动）；
> ② `protocol/source_sha256.csv` 的 `v3_pc_arm.m` 行同上；`tsr_probe_pc2.m` 行改为
>    `c56bd5ea7e42da4d…`（6882 B）——该脚本 2026-11-16 12:15 被改，交付的 `pc_repair_probe.csv`
>    由 12:16 的那次运行产出，登记必须指向**产出交付物的那一版**；
> ③ 现两张表对磁盘**逐位一致**（45/45 与 290/290）。
> **撤回的那一版是什么**：`2c304097cd7f…` = 磁盘版**插入恰好一个空行**（逐位重建可复现）
> ⇒ 与执行版**行为完全相同**；产出七臂 EXT 表的 `paper_rel` 实现是**另一个文件**
> `tsr_pc_arm_repair.m`（`44da4a593ae4d0b…`，仍在盘上），**从来就没有登记在这一行**。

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

## ALG-MD-EXP001-P1-v1.0 — MD-EXP-001 先验层证书（被审轮的实现）

### algorithm_name

MD-EXP-001 先验层证书：在 4×4 开边界四邻域图上，用**精确枚举**给出 MRF 先验的逐节点边际、邻接统计量、
参数化往返、**全局双射**的数值证书与**约束耦合梯度**的中心差分证书。**没有观测模型、没有估计器、没有 NMSE。**

### version

`ALG-MD-EXP001-P1-v1.0`（2026-11-27 执行）。**该轮于 2026-11-27 执行但当日未登记**
（其 `card.md:201` 明确不写 `INDEX.json`），登记日期 2026-11-28。

### research_problem

在**保持先验非零概率不变**的条件下，耦合能否独立改变支撑的空间相关性；以及「把外场换成边际」
是否只是同一概率分布族的重参数化。
**不适用**：任何需要估计性能（NMSE、BER）的结论、任何信道族、任何 SNR、任何非 4×4 的网格。

### system_model

| # | 假设 | 出处 |
|---|---|---|
| H1 | 图是 4×4 开边界四邻域，Q=16，24 边（12 ν + 12 τ），度直方图 {2:4, 3:8, 4:4} | `src/md_grid.m:23-30` |
| H2 | 先验是 ±1 Ising：`p(s) ∝ exp[−η Σ_i s_i + Σ_{e∈E_ν} κ_ν s_i s_j + Σ_{e∈E_τ} κ_τ s_i s_j]` | `src/md_prior.m:8-13`；`src/v3_mrf_bp.m:42,125` |
| H3 | 0/1 换算：`h_i = 2a_i − 2·d_i^κ`，`b_d = 4κ_d`，`Z_01 = Z_±1`（差一个常数） | `src/md_prior.m:15-18`；`tests/t_conv_factor.m` |
| H4 | 方向命名 ν/τ **只是命名**，不声称与生产网格几何等价 | `src/md_grid.m:4-8` |
| H5 | 全部先验统计量用**精确枚举**（2¹⁶ 态全枚举）求得，不用 BP 近似 | `src/md_moments.m` |
| H6 | 耦合只允许非负（与生产的 `beta_box=[0,0.6]` 同侧） | `00_research/runs/EXP-20261126-NTN-MRF-ATTRIB/src/attr_config.m` |

### io_definitions

| 符号 | 含义 | 维度/形状 | 量纲 | 备注 |
|---|---|---|---|---|
| `t` | 支撑的 0/1 自旋 | Q=16 | 1 | `t_i=1` ⇔ 该格非零 |
| `s` | ±1 自旋，`s=2t−1` | Q=16 | 1 | Ising 刻度 |
| `h` | 0/1 场 | Q×1 | 1 | 0/1 刻度 |
| `b_ν, b_τ` | 0/1 刻度的方向耦合 | 2×1 | 1 | `b_d = 4κ_d` |
| `η` | Ising 外场（**所有节点相同**） | 标量 | 1 | `a_i = −η` |
| `κ_ν, κ_τ` | Ising 刻度的方向耦合 | 2×1 | 1 | 生产刻度（`beta_box=[0,0.6]`） |
| `π_0` | 目标逐节点非零概率 | 标量 | 1 | 本轮 0.1 |
| `C` | `Cov_p(t,t)` | 16×16 | 1 | 恒正定（满支撑 + 16 个坐标函数线性无关） |
| `c_d` | `Cov_p(t, T_d)` | 16×2 | 1 | `T_d = Σ_{e∈E_d} t_i t_j` |
| `g_d` | 约束耦合梯度 | 2×1 | 1 | 见 `update_equations` |

### initialization

| 参数 | 初值 | 来源 | 是否可学习 |
|---|---|---|---|
| `η`（A₂/C 臂） | `−½·logit(π_0) = 1.0986122886681098` | 本轮（`π_0=0.1` ⇒ 零耦合时逐节点边际恰为 `π_0`） | 否 |
| `h`（D 臂） | `logit(π_0)` 逐节点 | 本轮 | **是（由约束解出，非手设）** |
| `κ_ν, κ_τ` | 扫描点 | 本轮（生产刻度 8 点） | 否 |
| `h`（B-vector MLE） | `logit(π̂)` | 本轮 | **是（MLE）** |
| `η, κ_ν, κ_τ`（B-scalar MLE） | `η=0.4, κ_ν=0.2, κ_τ=0.35` 附近 | 本轮（真值即各向异性） | **是（MLE）** |
| `π_0` | 0.1 | 本轮（**不是**生产工作点） | 否 |
| 耦合扫描 | `κ ∈ {0,0.05,0.10,0.15,0.20,0.30,0.45,0.60}` | 本轮（覆盖生产盒 `[0,0.6]` 与工作点 0.3） | 否 |
| E4 真值 | `η=0.40, κ_ν=0.20, κ_τ=0.35` | 本轮（**各向异性**，使 ν/τ 互换可见） | 否 |
| E4 样本量 | `N ∈ {10³,10⁴,10⁵}`，每档 200 次 | 本轮 | 否 |
| BP 参数 | `damping 0.1, maxit 30, tol 1e-6` | **生产登记值**（`00_research/PARAMETER_REGISTRY.yaml`） | 否 |

### update_equations

| # | 公式 | 出处 |
|---|---|---|
| U1 | 0/1 先验：`p(t) ∝ exp[Σ_i h_i t_i + b_ν T_ν(t) + b_τ T_τ(t)]` | `src/md_prior.m:4-6` |
| U2 | Ising 先验：`p(s) ∝ exp[Σ_i a_i s_i + Σ_e κ_e s_i s_j]`，`a_i = (logLR_i+h0_i)/2` | `src/v3_mrf_bp.m:42,125` |
| U3 | 换算：`h_i = 2a_i − 2(d_ν,i κ_ν + d_τ,i κ_τ)`，`b_d = 4κ_d` | `src/md_prior.m:15-18` |
| U4 | 边际匹配（双射目标）：`Ψ(h) = logZ(h) − hᵀπ`，`∇Ψ = E_p[t] − π`，`∇²Ψ = C` | `src/md_match.m:8-11` |
| U5 | 阻尼 Newton：`h ← h + s·C⁻¹(π − E_p[t])`，线搜索下降 `Ψ` | `src/md_match.m` |
| U6 | 约束耦合梯度：`g_d = E_q[T_d] − E_p[T_d] − c_dᵀ C⁻¹ (E_q[t] − π_0)` | `src/md_grad.m:43-48` |
| U7 | MLE：`θ̂ = argmax_θ Σ_m log p_θ(t^(m))`，`ℓ(θ) = θᵀq − N logZ(θ)` | `src/md_mle.m` |
| U8 | 精确抽样：全 65536 态 pmf 的累积分布 + 均匀偏差的**二分下界搜索**（无 MCMC） | `src/md_sample_exact.m` |
| U9 | 解析标准误：`SE = sqrt(diag((N·J)⁻¹))`，`J = Cov_p(t,t)`（B-vector）或 `A Cov Aᵀ`（B-scalar） | `src/md_mle.m:310-313` |

### iteration_order

**D 臂（边际匹配）**：① 用当前的 `h` 算 `C` 与 `E_p[t]`；② 解 `C δ = (π − E_p[t])`（**线性求解，不显式求逆**）；
③ 用线搜索找 `s ∈ (0,1]` 使 `Ψ(h+sδ)` 下降；④ 接受或回退；⑤ 残差 ≤ 容差则停。

**E4（B-vector MLE）**：① 抽精确样本 → 充分统计量 `q`；② 算 `C`、`E_p[t]`；③ 得分 `s = N(E_p[t] − q/N)`；
④ Newton 步 `δ = −C⁻¹s`（**线性求解**），步长**封顶 2**；⑤ 线搜索（**目标必须显著下降或残差下降 10 %** 才接受）；
⑥ 残差 ≤ 容差则停；⑦ 精确重算得分与协方差。

### stopping_criteria

| 判据 | 阈值 | 出处 |
|---|---|---|
| D 臂的边际残差 | `1e-14`（停滞地板 `1e-11`） | `src/md_config.m:79-80` |
| E3 的 `h*` 重解残差 | `1e-12` | `src/md_grad_fd.m:26` |
| MLE 的均值单位残差 `max|m − q/N|` | `1e-11` | `src/md_config.m:83` |
| BP | `tol 1e-6`，`maxit 30` | 生产登记值 |
| 最大迭代 | D 臂 200（线搜索 60）；MLE 30 | `src/md_match.m`、`src/md_mle.m` |

### parameter_learning

| 参数 | 可学？ | 更新式 | 约束 |
|---|---|---|---|
| `η`（B-scalar MLE） | **是** | Newton（U7），`J = A Cov Aᵀ` | `eta_box=[-3,3]` |
| `κ_ν, κ_τ`（B-scalar MLE） | **是** | 同上 | `beta_box=[0,0.6]` |
| `h`（B-vector MLE） | **是** | Newton（U7），`J = Cov_p(t,t)` | 逐节点，无盒 |
| `h`（D 臂） | **是（但由约束决定，不是自由参数）** | 阻尼 Newton 解 `E_p[t]=π_0` | — |
| `π_0` | **否** | 冻结 0.1 | — |
| 耦合扫描点 | **否** | 冻结 | — |
| 幅度、噪声、观测 | **不适用** | 本轮无观测模型 | — |

### numerical_safeguards

| 措施 | 说明 | 出处 |
|---|---|---|
| log-sum-exp | 先减去最大对数项再指数化 | `src/md_moments.m` |
| **不显式求逆** | `C` 只做**线性求解**（`chol` 优先，失败回退 `mldivide`），并记录方法 | `src/md_solve.m` |
| 条件数记录 | 每次求解记录 `cond(C)` | `src/md_solve.m:37-40` |
| 步长封顶 | Newton 步的 ∞ 范数封顶 2，避免病态协方差下的巨步 | `src/md_mle.m:219-221` |
| 目标下降判据 | 目标下降或残差下降 10 % 才接受（近最优时目标分辨率不足） | `src/md_mle.m:257-259` |
| 精度地板 | 停滞但残差已在地板下时接受并记录；否则判 `line_search_failed` | `src/md_mle.m:274-286` |
| 近退化模型的岭正则 | 目标边际逼近 0/1 时协方差数值奇异 ⇒ 岭正则（仍是线性求解）并记录 | `src/md_match.m:40-45` |
| 失败不吞 | 失败写成 FAILED 行，`nfail>0 ⇒ all_pass=false` | `src/md_checks.m` |

### complexity

| 项 | 复杂度 | 备注 |
|---|---|---|
| 状态枚举 | `O(2^Q·(Q+|E|))` | Q=16 ⇒ 65536 态 |
| 矩计算 | `O(2^Q·Q²)` | 协方差是主导项 |
| Newton 每次迭代 | 1 次矩计算 + 1 次 16×16 线性求解 | 二次收敛，3–4 次迭代 |
| 条带转移矩阵（交叉核对） | `O(2^L·2^L·Q)` | 另一套算法 |
| E4（1200 拟合） | 每拟合 `O(iters·2^Q·Q²)` | 合计约 8 分钟 |
| 内存 | 状态矩阵 8 MB + 权重 0.5 MB + 中间量 | **被测轮实测 MATLAB 进程常驻约 2.16 GB**（见 `report/PROTOCOL_DEVIATIONS.md` D-06） |

### claims_to_verify

| # | 论断 | 判据 |
|---|---|---|
| C1 | 固定 Ising 外场时，耦合**单调压低**平均先验边际 | 8 个扫描点严格递减 |
| C2 | 固定 0/1 外场时，耦合**单调抬高**平均先验边际（与 C1 相反 ⇒ 口径必须写明固定量） | 8 个扫描点严格递增 |
| C3 | 固定 Ising 外场时，τ 方向邻接协方差**非单调**（内部峰值） | 存在 1<j<8 使前 j 点严格升、其余严格降 |
| C4 | 生产 BP 与精确先验边际之差**不随耦合单调增大** | 方向门 |
| C5 | 自由边际参数化与 `(h,β)` 参数化给出**同一联合分布** | `max_t |p*(t)−p(t)| ≤ 1e-12` |
| C6 | 固定 π 的模型族是自由边际族的**严格子族**（2 自由参数 vs 18） | 见证的边际偏离 > 1e-3 |
| C7 | 约束耦合梯度与中心差分一致 | 每个 `(q,κ,方向,ε)` 相对误差 < 1e-5 |
| C8 | 边际恰为 π_0 的 q 使修正项**恒为零**，而普通梯度**不为零** | `‖λ‖∞<1e-10` 且 `max|g_plain|>1e-6` |
| C9 | q=p 时约束耦合梯度**恒为零** | `max|g|<1e-9` |
| C10 | 精确 MLE 在已知支撑样本上无偏，RMSE/SE 收敛到 1 | `|bias|/SE<3`；`RMSE/SE∈[0.9,1.2]` |
| C11 | 打乱标签后 MLE **不能**复现真参数 | 中位 `max|dev|/SE > 3` |

### code_mapping

| 公式 | 实现（文件:行） |
|---|---|
| U1/U2/U3 | `src/md_prior.m:36-50`；`src/v3_mrf_bp.m:42,69-75,125` |
| U4/U5 | `src/md_match.m:8-11,95-115,181-200`；`src/md_solve.m:28-35` |
| U6 | `src/md_grad.m:43-48`；`src/md_grad_fd.m:40-80` |
| U7/U9 | `src/md_mle.m:133-181,310-330` |
| U8 | `src/md_sample_exact.m:24-49` |
| 网格与边 | `src/md_grid.m:40-64`；`src/md_grid_check.m` |
| 精确矩 | `src/md_moments.m`；交叉核对 `src/md_stripe.m`、`src/md_ref_enum.m` |
| BP（生产同源） | `src/md_bp_ref.m`（vendor `tud_bp.m`） |
| 验收 | `src/md_checks.m`（**整改轮把它拆成原判据/诊断/汇总三份**） |

---

## ALG-MD-EXP001-REPAIR-v1.0 — MD-EXP-001 先验层证书（整改轮的实现）

### algorithm_name

与 `ALG-MD-EXP001-P1-v1.0` **同一模型、同一判据口径**的整改实现：按 P0 审核的**原判据**逐条判决，
并新增**全局双射证书**、**逐扰动重解记录**、**逐拟合记录**、**非最优点梯度检查**与**错误打分负控**。
**没有观测模型、没有估计器、没有 NMSE。**

### version

`ALG-MD-EXP001-REPAIR-v1.0`（2026-11-28）。

### research_problem

把 MD-EXP-001 的 P1 从「自报 59/59 全绿」改造成「**按原判据逐条、可复算、独立可判**」的整改轮；
并补上工程内**未做**的部分。
**不适用**：任何估计性能结论、任何信道族、任何 SNR、任何非 4×4 的网格（V2 的 17×20 只做先验边际）。

### system_model

与 `ALG-MD-EXP001-P1-v1.0` 的 H1–H6 **逐条相同**（同一模型、同一图、同一换算）。
**新增一条实现纪律**：

| # | 假设 | 出处 |
|---|---|---|
| H7 | 交付 CSV 的数值字段按 **`%.17g`** 写出（被审轮写 `%.12g`，**静默丢掉约 5 位有效数字**） | `src/md_write_csv.m:45-73` |
| H8 | 身份**必须**覆盖配置、参数表、验收协议、种子清单、实际输入与**所有参与执行/验收的脚本**（含 Python/PowerShell） | `src/md_identity.m:5-20,60-75` |
| H9 | 身份分组按「**是否会改变数值输出**」判定：**E1–E4 的驱动属于 EST**（被审轮把它们归入 ORCH，**是错的**） | `src/md_identity.m:118-135` |

### io_definitions

与 `ALG-MD-EXP001-P1-v1.0` 相同，另加：

| 符号 | 含义 | 维度/形状 | 量纲 | 备注 |
|---|---|---|---|---|
| `fit_id` | 一次 E4 拟合的**稳定标识** | 字符串 | — | `bvector_N1000_rep001` |
| `raw score` | `‖∇ℓ‖∞`（**原 E4-G2 的被测对象**） | 标量 | 1 | 随 N 线性增长 ⇒ 绝对阈值非标度不变 |
| `mean residual` | `max\|m − q/N\|`（标度无关） | 标量 | 1 | 被审轮用它当门，**替换了原判据** |
| `cond_J` | 最终 Jacobian 的条件数 | 标量 | 1 | 每次拟合记录 |
| `norm_err` | 最后一次 Newton 修正的 ∞ 范数 | 标量 | 1 | 每次拟合记录 |
| `success` | 收敛 **且** 残差有限 **且** 达标 | 0/1 | — | 与 `stop_rule` 分开记录 |

### initialization

与 `ALG-MD-EXP001-P1-v1.0` 相同。**新增**：

| 参数 | 初值 | 来源 | 是否可学习 |
|---|---|---|---|
| `maxNumCompThreads` | **1**（**设置后再查询**；设置器返回的是**旧值**） | 本轮 `src/md_run_all.m:60-68` | 否 |
| E2 双射证书的目标向量 | 8 个非恒定向量，种子 `261627002` | 本轮（**新块**，已做登记区间交集核验） | 否 |

### update_equations

与 `ALG-MD-EXP001-P1-v1.0` 的 U1–U9 **逐条相同**。
**新增**：

| # | 公式 | 出处 |
|---|---|---|
| U10 | 全局双射的**证书**：对每个目标 `π`，从**三个不同初值**解 `Ψ`，验证收敛到同一 `h*`；`Cov_p(t,t)` 的最小特征值 > 0；`logZ` 的**随机方向二阶方向导数** > 0；往返 `E_p[h*] → h**` 复原 | `src/md_e2_bijection.m` |
| U11 | 逐扰动的重解记录：每个 `(方向, ε, 符号)` 的**重解状态、约束残差、迭代数、条件数**与基点/扰动参数 | `src/md_grad_fd.m:33-42,60-90`；`src/md_e3.m` |

### iteration_order

与 `ALG-MD-EXP001-P1-v1.0` 相同。**新增**：正式执行的顺序是
**协议 → 代码 → 小样本测试 → 冻结身份 → 正式执行 → 只读重验**（`src/md_run_all.m` 产出结果，
`src/md_checks.m` 独立复算判决；**判决与执行分离**）。

### stopping_criteria

与 `ALG-MD-EXP001-P1-v1.0` 相同。**新增两条资源门**：

| 判据 | 阈值 | 出处 |
|---|---|---|
| 单核 | `maxNumCompThreads` **实际**为 1 | `src/md_run_all.m:60-68` |
| 进程内存 | MATLAB **进程**峰值 working set < 300 MB（**不得**用自有数据结构代替） | `tools/md_mem_monitor.ps1` |

### parameter_learning

与 `ALG-MD-EXP001-P1-v1.0` 相同（**没有新增可学参数**）。
新增的 `261627002` 只用于**抽取**目标向量，**不是**可学参数。

### numerical_safeguards

与 `ALG-MD-EXP001-P1-v1.0` 相同，**另加**：

| 措施 | 说明 | 出处 |
|---|---|---|
| 精度 | 交付表写 `%.17g` | `src/md_write_csv.m:45-73` |
| 混合类型列 | 列的格式**逐列扫全部行**决定（只看第一行会把混合列整列写成 `%s`，数字的**原始字节**会变成 NUL ⇒ 「合法但内容错误的 CSV」） | `src/md_write_csv.m:45-73` |
| 门不崩 | 数据不全时**记 FAIL**（`E3-TABLE-COMPLETE`），**不**中止 | `src/md_checks.m` |
| 静态预检 | 连续字符串（缺方括号）、`for x = cell` 迭代到**单元**、`invperm` 只接受矩阵、`maxNumCompThreads` 返回**旧值** | `tools/md_matlab_syntax_check.py` + `tools/md_matlab_preflight.m`（MATLAB 自己的 `checkcode`） |
| 变异测试 | 四类篡改（配置/种子/脚本/交付结果）+ 验收协议类必须**被检出**，合格正控必须**被接受** | `tools/r4_mutation_test.py` |
| 第二套实现 | 独立的 Python 参考实现（自己的网格/枚举/条带/Newton）重算原判据 | `tools/md_py_ref.py`、`tools/r1_checks_python.py` |

### complexity

与 `ALG-MD-EXP001-P1-v1.0` 相同。**新增**：

| 项 | 复杂度 | 备注 |
|---|---|---|
| V2 的精确先验边际（17×20 生产图） | `O(2^17 · 17 · 20)` 每三元组 | **stripe 必须取时延列**（宽度 17）；取多普勒行则需 2²⁰ 态、转移矩阵不可构造 |
| 条带间因子 | Kronecker 结构 ⇒ `O(K·2^K)` 每步 | **不构造 2^K×2^K 矩阵** |
| 三方自检 | 4×4 上与平铺枚举、vendor 条带矩阵比对 | 强制（`assert`） |

### claims_to_verify

与 `ALG-MD-EXP001-P1-v1.0` 的 C1–C11 相同，**外加**：

| # | 论断 | 判据 |
|---|---|---|
| C12 | `h ↦ E_p[t]` 在固定 β 下是 `(0,1)^16` 上的**双射** | 多初值唯一（≤1e-9）+ 往返（≤1e-9）+ `Cov_p(t,t)` 正定 + 随机方向二阶导为正 |
| C13 | 超出原 1e-5 容差的那两条是**二阶中心差分的 O(ε²) 截断**，**不是**重解失败 | ε² 区间的对数-对数斜率 ≈ 2 **且** 每次重解都收敛、残差 ≤ 1e-12 |
| C14 | E4-G1 的检查在**非最优点**上仍有鉴别力（能抓到漏掉因子 N 的打分） | 错误打分的相对误差在每个分量上 **≥ 1e-5** |
| C15 | BP 先验边际与精确边际之差在生产图上被量化 | 17×20 图上逐行给出（`results/learned_parameter_prior.csv`） |

### code_mapping

| 公式 | 实现（文件:行） |
|---|---|
| U1–U9 | 与 `ALG-MD-EXP001-P1-v1.0` 相同（`src/` 逐行 vendor，见 `protocol/VENDOR_SOURCES.csv`） |
| U10 | `src/md_e2_bijection.m`（本轮新增） |
| U11 | `src/md_grad_fd.m`、`src/md_e3.m`（本轮改动） |
| 逐拟合记录 | `src/md_mle.m`（新增 `cond_J`/`norm_err`/`nonfinite_count`/`success`）、`src/md_e4.m`（新增 `e4_fit_records.csv`） |
| 非最优点检查与错误打分负控 | `src/md_e4.m`（新增两张表） |
| 身份与分组 | `src/md_identity.m`（本轮重写：覆盖配置/参数表/验收协议/种子/输入/工具脚本；E1–E4 驱动归 EST） |
| 验收（原判据/诊断/汇总） | `src/md_checks.m`（本轮重写为三份输出） |
| V2 的精确先验边际 | `tools/md_v2_learned_prior.m`（本轮新增；三方自检） |
| 独立 Python 判决 | `tools/r1_checks_python.py`、`tools/md_py_ref.py` |
| 变异测试 | `tools/r4_mutation_test.py` |
| 内存监测 | `tools/md_mem_monitor.ps1` |

---

## 变更记录

算法表的任何变更在此登记并同步 `00_research/CHANGELOG.md`：
**新旧差异 / 修改理由 / 受影响实验 / 需重新验证的结果**。
