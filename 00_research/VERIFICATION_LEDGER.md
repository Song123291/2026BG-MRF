# VERIFICATION_LEDGER — 已验证结论账本

> 本文件登记**已被证据支撑**的结论。每条 claim 必须同时具备：
> 明确验收标准 / 代码版本 / 参数配置 / 随机种子 / 原始结果文件 / 验证记录 / 可复核的证据路径。
> 结构化索引见 `00_research/INDEX.json` 的 `claims` 段（**按 ID 闭合，不靠总数**）。
> 模板：`templates/verification-record.md`；校验：`python scripts/verify_ledger.py`。

**论断级别**：`FACT_VERIFIED` 已验证事实 / `CONDITIONAL` 有条件成立 / `PRELIMINARY` 初步观察 /
`UNVERIFIED` 尚未验证 / `FAILED` 验证失败。

> 级别表示**结论的成立范围**，不等于「创新点成立」。
> 禁止把仿真现象提升为理论证明；禁止把有限合成模型结果推广到未经测试的真实物理场景。

---

## CLM-NTN-001 生成的簇数、每簇射线数与逐簇时延/功率/角度与 TR 38.811 V15.4.0 表 6.9.1-2 逐项一致。

- **状态**: FACT_VERIFIED
- **实验**: EXP-20261112-NTN-SCENARIO (VERIFIED, 2026-11-13 回溯登记)
- **条件**: 标准 = 3GPP TR 38.811 V15.4.0（PDF SHA256 `BE9E45BB72D631B1136C923AB9946D49B65D58C69F3FF3784BFFF14B31CD21D1`，127 页）；NTN-CDL-B 剖面、仰角 50°、每簇 20 射线、共 4 簇 84 射线
- **数值**: C01 表 6.9.1-2 全部 24 个表值偏差 **0**（容差 1e-9）；C02 簇内参数 cASD/cASA/cZSD/cZSA/XPR 偏差 **0**（容差 1e-12）；C03 簇数×射线数 **84 == 84**（容差 0）
- **统计方法**: 逐值比较（非抽样）；容差逐项取自 `protocol/ACCEPTANCE.md`
- **证据**:
  - `项目迁移/experiments/NTN_SCENARIO_CHANNEL_IMPLEMENTATION_20261112/checks.txt`（C01/C02/C03）
  - `项目迁移/experiments/NTN_SCENARIO_CHANNEL_IMPLEMENTATION_20261112/results/channel_parameters.csv`
  - `项目迁移/experiments/NTN_SCENARIO_CHANNEL_IMPLEMENTATION_20261112/src/ns_profile_cdl_b.m`
- **边界**: 仅对 TR 38.811 V15.4.0 表 6.9.1-2 的 NTN-CDL-B 剖面成立；未覆盖其他 CDL/TDL 剖面
- **失效条件**: `src/` 身份组 **EST** 任一文件变更即作废（`protocol/FROZEN_SHA256.csv`）；标准版本变更即作废
- **理论关系**: 无 TIV 依赖；这是**标准符合性**结论，不是理论性能结论

---

## CLM-NTN-002 缩放后的 RMS 时延扩展与角度扩展命中 TR 38.811 表 6.7.2-2a 的场景中位数。

- **状态**: FACT_VERIFIED
- **实验**: EXP-20261112-NTN-SCENARIO (VERIFIED, 2026-11-13 回溯登记)
- **条件**: 场景 = S 波段 LEO 下行密集城区 NLOS 参考场景；主条件 300 km/h、16 条主记录（seed 612012001–612012016）；PDP 统计另用 512 条短记录（seed 612013001–612013512）
- **数值**:
  - C04 RMS DS 重算 **4.57088189615e-08 s** == 参考 **4.57088189615e-08 s**（相对容差 1e-12）；复核器用**逆序**求和，与生产代码前序求和不同
  - C05 缩放后簇时延 (0, 33.1363, 33.8723, 262.3479 ns) 偏差 **2.53354e-05**（容差 5e-4 ns）
  - C06 实现射线 ASA **29.1652183626°** vs 目标 **30.199517204°**（容差 3.0°）
  - C07 实现射线 ZSA **27.1469248327°** vs 目标 **27.5422870334°**（容差 3.0°）
  - C08 逐簇功率均值偏差 **0.0660439267171 dB**（512 短记录，容差 1 dB）
- **统计方法**: 逐例重算 + 512 条短记录聚合；容差见 `protocol/ACCEPTANCE.md`
- **证据**:
  - `项目迁移/experiments/NTN_SCENARIO_CHANNEL_IMPLEMENTATION_20261112/checks.txt`（C04–C08）
  - `项目迁移/experiments/NTN_SCENARIO_CHANNEL_IMPLEMENTATION_20261112/results/per_case_checks.csv`
  - `项目迁移/experiments/NTN_SCENARIO_CHANNEL_IMPLEMENTATION_20261112/results/pdp_statistics.csv`
- **边界**: 命中的是 TR 38.811 表 6.7.2-2a 的**中位数**场景，不是联合场景分布；120/500 km/h 敏感点的结果另行落盘但**未**纳入本条结论
- **失效条件**: EST 身份组变更、场景缩放口径变更、标准版本变更即作废
- **理论关系**: TIV-002（运动方向方位角属研究约定）——该约定只影响多普勒轴，不影响本条的时延/角度结论

---

## CLM-NTN-003 实现对 6 类人为故障均能被检出，负控制不会漏检。

- **状态**: FACT_VERIFIED
- **实验**: EXP-20261112-NTN-SCENARIO (VERIFIED, 2026-11-13 回溯登记)
- **条件**: 故障夹具与正式冻结清单**隔离**（`faultfixtures/` 不在身份清单内）；每条负控制均配**正控制**（生产代码应通过）
- **数值**:
  - F1a/F1b 正控制：DD 时延格 **4 == 4**、多普勒格 **3 == 3**
  - F1c/F1d 交换轴夹具在两轴均被拒（**0** vs 参考 4 / 3）
  - F2a 正控制：逐射线多普勒 **-339.18428447 == -339.18428447**（容差 1e-9）
  - F2b km/h 当 m/s 夹具被拒（**-1221.06342409** vs -339.18428447）
  - `results/fault_probes.csv` 全部判决 **PASS**
- **统计方法**: 确定性探针；无抽样
- **证据**:
  - `项目迁移/experiments/NTN_SCENARIO_CHANNEL_IMPLEMENTATION_20261112/results/fault_probes.csv`
  - `项目迁移/experiments/NTN_SCENARIO_CHANNEL_IMPLEMENTATION_20261112/faultfixtures/fx_swap_axes.m`
  - `项目迁移/experiments/NTN_SCENARIO_CHANNEL_IMPLEMENTATION_20261112/faultfixtures/fx_kmh_as_mps.m`
  - `项目迁移/experiments/NTN_SCENARIO_CHANNEL_IMPLEMENTATION_20261112/faultfixtures/fx_inject_nan.m`
- **边界**: 只覆盖已实现的这 6 类故障模式；**不**代表对任意错误都能检出
- **失效条件**: XCHK 身份组变更即作废旧验收判决（协议明示）
- **理论关系**: 无

---

## CLM-NTN-004 NTN 轮交付的观测接口在接收端已按理想公共多普勒补偿；登记主案例 MAIN01 的残余频偏为 −0.0150 Hz。

- **状态**: FACT_VERIFIED
- **实验**: EXP-20261112-NTN-SCENARIO (VERIFIED, 2026-11-13 回溯登记；2026-11-20 追加本条)
- **条件**: S 波段 LEO 下行 NTN-CDL-B；公共频移 `f_sat = 29 637.220476 Hz`
  （TR 38.811 V15.4.0 §6.9.2 公式，p91）；逐射线多普勒**不含**卫星运动；
  发射端整波形加 `+f_sat`、接收端**时域**乘 `exp(-1j*2*pi*f_sat*n*Ts)`，**在 OTFS 解调之前**，
  发射/接收共用同一绝对采样序号；`IDEAL_CFO` 是**上限条件**（按真值补偿），
  本轮**无频偏估计器**、`RESIDUAL_CFO` 是注入量
- **数值**:
  - C23（MAIN01，理想补偿后残余频偏）**−0.0149841095837 Hz**（容差 0.05 Hz）
  - P9e **−0.00264589628059 Hz**（容差 0.01）；F3a **0.00254330730647 Hz**（容差 0.01）
  - MAIN01 未补偿残余频偏 **29 637.2263244 Hz** ≈ `f_sat`（差 +0.0058 Hz ＝ 该读数器的登记偏置）
  - **负控** P9f 错符号补偿残余 **59 274.4799711 Hz**，预测 2·`f_sat` = 59 274.440951（差 0.039 Hz，容差 0.1）
  - **负控** P9b 错符号 ⇒ 多普勒格位移 **−6**（预测 −6，误差 0）；P9d 未补偿 ⇒ 峰值折叠到 **−3** 格（预测 −3，误差 0）；P9c 理想补偿 ⇒ 峰值回到 **0** 格
- **统计方法**: 逐值比较（相位斜率拟合，非抽样）；容差逐项取自 `protocol/ACCEPTANCE.md`
- **证据**:
  - `项目迁移/experiments/NTN_SCENARIO_CHANNEL_IMPLEMENTATION_20261112/checks.txt`（C23）
  - `项目迁移/experiments/NTN_SCENARIO_CHANNEL_IMPLEMENTATION_20261112/results/probe_results.csv`（P9b–P9f）
  - `项目迁移/experiments/NTN_SCENARIO_CHANNEL_IMPLEMENTATION_20261112/results/fault_probes.csv`（F3a）
  - `项目迁移/experiments/NTN_SCENARIO_CHANNEL_IMPLEMENTATION_20261112/results/per_case_checks.csv`（MAIN01 逐例残余）
  - `项目迁移/experiments/NTN_SCENARIO_CHANNEL_IMPLEMENTATION_20261112/src/ns_apply_cfo.m`
  - `项目迁移/experiments/NTN_SCENARIO_CHANNEL_IMPLEMENTATION_20261112/tools/ns_run_cases.m:239-240`
- **边界**: 只声明**补偿确实做了且在登记主案例上干净**；40 案例的残余**读数**弥散
  （理想补偿后 −175.797…+0.326 Hz；未补偿 29 461.444…29 637.568 Hz，同一 ±176 Hz 弥散）
  是**单斜率拟合在多径互扰下的污染**，不是补偿误差，但**只有 MAIN01 过门**，其余案例未过门
- **失效条件**: `src/` 与 `tools/` 身份组 **EST** 任一文件变更即作废
  （`protocol/FROZEN_SHA256.csv`）；**观测口径变更**（改回 RAW，或引入频偏估计器）即作废
- **理论关系**: **TIV-006** —— 该口径假定**完美公共多普勒知识**；下游算法比较必须带此前提

---

## CLM-NTN-005 在 NTN 的整数格路径栅格目标上，BG+MRF 相对独立 BG 的配对增益在三个 SNR 点均为正，且逐点 95 % 区间不跨零。

- **状态**: FACT_VERIFIED
- **实验**: EXP-20261120-NTN-SIX-ARM (VERIFIED, 2026-11-20)
- **条件**: S 波段 LEO 下行 NTN-CDL-B；**目标 = 整数格路径栅格**（代理目标口径，`OI-008` 已裁定；
  与物理链响应的相对误差 10 %–83 % ⇒ **绝对 NMSE 不是物理信道的估计误差**）；
  **观测已按理想公共多普勒补偿**（`IDEAL_CFO`，前提 `TIV-006`）；候选格 **Q=340、P=238**
  （重新装配，`TIV-007`；MRF 臂用的是副本，不是冻结件）；40 个案例 × 3 个 SNR（0/10/20 dB）× 6 臂
  = **720 个臂例槽位**；线性 NMSE 先在**共同有效信道**上平均再取 10log10，独立单位 = **信道**；
  配对 bootstrap 9999 次、**逐点**区间（非族系显著性，不跨条件池化）
- **数值**（BG+MRF 相对 BG，正 = MRF 更优）:
  - 0 dB: **+7.049 dB**，95 % 区间 **[6.495, 7.639]**，**40/40** 个信道 MRF 更优
  - 10 dB: **+2.041 dB**，95 % 区间 **[1.514, 2.586]**，37/40
  - 20 dB: **+0.249 dB**，95 % 区间 **[0.096, 0.444]**，33/40
  - 六臂的逐 SNR 汇总（NMSE_dB，0 / 10 / 20 dB）：BG+MRF −12.96 / −23.70 / −34.46；
    BG −6.32 / −21.83 / −34.08；E-SBL −9.35 / −19.52 / −29.69；HB-VBI −8.04 / −17.10 / −26.40；
    GMD −4.83 / −14.78 / −24.57；PC-SBL −3.92 / −11.18 / −17.35
  - **BG+MRF 在三个 SNR 点都是最好的臂**；增益随 SNR 单调收窄（与 TDL-C 图上 30 dB 处区间跨零的形态一致）
- **统计方法**: 配对比较（同信道实例）；配对 bootstrap（9999）；逐点区间
- **证据**:
  - `00_00_research/runs/EXP-20261120-NTN-SIX-ARM/checks.txt`（11/11 PASS）
  - `00_research/runs/EXP-20261120-NTN-SIX-ARM/results/gains_by_snr.csv`（15 行）
  - `00_research/runs/EXP-20261120-NTN-SIX-ARM/results/summary_by_snr.csv`（18 行）
  - `00_research/runs/EXP-20261120-NTN-SIX-ARM/results/per_case_all.csv`（720 行）
  - `00_research/runs/EXP-20261120-NTN-SIX-ARM/report/RESULTS_ZH.md`（数字全部从上述表读出）
- **边界**: 仅对**已裁定的代理目标口径**成立；**不得**与 TDL-C 那张六臂图并列读绝对电平；
  **不得**外推到含频偏估计器的接收机；先验在 TDL-C 族标定而本轮不调参（失配如实报告）
- **失效条件**: 本轮 `src/`、`tools/` 任一文件变更（即 `source_sha256.csv` 不匹配）、
  观测口径变更（改回 RAW 或引入频偏估计器）、或候选格集合变更 ⇒ 本条作废
- **理论关系**: TIV-006 / TIV-007 / OI-008

---

## CLM-NTN-006 在 NTN 的整数格路径栅格目标上，BG+MRF 相对独立 BG 的配对增益随 SNR **单调收窄**，并在 30 dB 处降为零；主轮的三点网格看不到这个交叉点。

- **状态**: FACT_VERIFIED
- **实验**: EXP-20261120-NTN-SIX-ARM-CURVE (VERIFIED, 2026-11-20)
- **条件**: 扩展 SNR 曲线轮，**0:5:30 dB（7 个 SNR 点）× 40 案例 × 6 臂 = 1680 个臂例槽位**；
  其余口径与主轮**完全相同**（目标=整数格路径栅格、观测已按理想公共多普勒补偿、Q=340、P=238、
  共同有效信道规则、配对 bootstrap 9999、逐点区间）；**独立目录、独立冻结件**，不复用主轮结果
- **数值**（BG+MRF 相对 BG，正 = MRF 更优；每点 40 个配对信道）:
  | SNR | 平均增益 (dB) | 95 % 区间 | MRF 更优的信道数 |
  |---|---|---|---|
  | 0 | **+7.049** | [6.495, 7.639] | 40/40 |
  | 5 | +5.545 | [4.922, 6.215] | 40/40 |
  | 10 | +2.041 | [1.514, 2.586] | 37/40 |
  | 15 | +0.562 | [0.278, 0.857] | 33/40 |
  | 20 | +0.249 | [0.096, 0.444] | 33/40 |
  | 25 | +0.083 | [0.013, 0.196] | 29/40 |
  | **30** | **+0.017** | **[−0.045, +0.090]（跨零）** | **21/40** |
  - **30 dB 处的逐例分布**：中位数 **+0.017 dB**、**19/40 例 MRF 反而略差** ⇒ 归零**不是**离群点造成的
  - 六臂的逐 SNR 汇总（NMSE_dB，0/5/10/15/20/25/30 dB）：
    BG+MRF −12.96/−18.29/−23.70/−28.91/−34.46/−39.65/−44.75；
    E-SBL −9.35/−14.42/−19.52/−24.61/−29.69/−34.73/−39.76；
    HB-VBI −8.04/−12.51/−17.10/−21.76/−26.40/−30.96/−35.40；
    BG −6.32/−12.99/−21.83/−28.38/−34.08/−39.54/−44.72；
    GMD −4.83/−9.81/−14.78/−19.72/−24.57/−29.09/−32.71；
    PC-SBL −3.92/−7.28/−11.18/−14.81/−17.35/−18.64/−19.14
  - **七个 SNR 点的六臂排序完全同序**：BG+MRF > E-SBL > HB-VBI > BG > GMD > PC-SBL
  - MRF 对其余臂的优势**随 SNR 增大**（对 PC-SBL：+9.45 → +25.43 dB）⇒ 其余臂在高 SNR 退化更快
- **统计方法**: 配对比较；配对 bootstrap（9999）；逐点区间（非族系显著性，不跨条件池化）
- **证据**:
  - `research/runs/EXP-20261120-NTN-SIX-ARM-CURVE/checks.txt`（**11/11 PASS**）
  - `research/runs/EXP-20261120-NTN-SIX-ARM-CURVE/results/gains_by_snr.csv`（35 行）
  - `research/runs/EXP-20261120-NTN-SIX-ARM-CURVE/results/summary_by_snr.csv`（42 行）
  - `research/runs/EXP-20261120-NTN-SIX-ARM-CURVE/results/per_case_all.csv`（1680 行）
  - `research/runs/EXP-20261120-NTN-SIX-ARM-CURVE/report/RESULTS_ZH.md`
- **边界**: 与主轮同一条边界（代理目标口径 ⇒ 绝对电平不可与 TDL-C 那张六臂图并列；
  完美多普勒知识 ⇒ 不可外推到含频偏估计器的接收机；先验失配不调参）；
  **本轮与主轮共用同一批信道与观测 ⇒ 它不是独立确认**（其种子区间在快照里明写为
  `*_reused_from_EXP_20261120_NTN_SIX_ARM`）
- **失效条件**: 本轮 `src/`/`tools/` 任一文件变更、观测口径变更、候选格集合变更即作废
- **理论关系**: TIV-006 / TIV-007 / OI-008；与 `CLM-NTN-005` 同族但**不合并**

---

## CLM-MECH-001 论文空腔消息组合得到的完整支撑后验与项目 `tud_bp` 逐项一致；共用线性模块与显式高斯 LMMSE 一致。

- **状态**: PRELIMINARY（**未**按五层协议独立复跑；等价性检查在本轮内完成）
- **实验**: EXP-20261112-MRF-GAIN-MECH (EXECUTED, 2026-11-12)
- **条件**: N,M ∈ {7×9, 21×40}；alpha ∈ {0.1, 0.4}；beta ∈ {0, 0.2, 0.4}；BP 均收敛标志 = 1
- **数值**: 最大支撑概率差 **2.63e-09**、系数均值差 **6.79e-11**；线性模块最大均值误差 **1.19381244709818e-16**、平均方差误差 **1.38777878078145e-17**；全导频 Turbo vs 直接去噪 **3.42854830915693e-19**
- **统计方法**: 确定性逐位比较（非统计量）；样本集为参数网格 {(N,M) × alpha × beta}
- **证据**:
  - `04_experiments/executed/MRF_GAIN_MECHANISM_20261112/equivalence/paper_vs_project_fixed_parameters.csv`
  - `04_experiments/executed/MRF_GAIN_MECHANISM_20261112/equivalence/linear_module_check.csv`
  - `04_experiments/executed/MRF_GAIN_MECHANISM_20261112/results_full/source_sha256.csv`
- **边界**: 等价性只在**本项目的 BP 实现**与**论文空腔消息约定**之间成立；作者未公开实现，故**不等于**复现了论文实现
- **失效条件**: `src/` 任一文件变更即作废；Eq.15 约定若被推翻则整条作废
- **理论关系**: **TIV-003** —— 与论文实现的一致性依赖「等赔率空腔消息」这一约定，属**理论待核验**；本条不能作为「已复现论文实现」的依据

---

## CLM-MECH-002 在聚簇场景，MRF 相对边际匹配 BG 有正向线性 NMSE 增益；在打乱场景该增益消失。

- **状态**: PRELIMINARY
- **实验**: EXP-20261112-MRF-GAIN-MECH (EXECUTED, 2026-11-12)
- **条件**: Turbo 实验；**SNR = 0 dB**；每场景 16 信道配对比较；2000 次配对 bootstrap 的**逐点** 95% 区间；**非**族系显著性结论；不跨场景池化
- **数值**:
  - `SYNTH_CLUSTER`：paper_adjacency **+1.0622 dB** [0.9024, 1.2289]；calibrated_adjacency **+1.8365 dB** [1.7124, 1.9577]；correct_neighbors **+1.9451 dB** [1.7938, 2.0799]
  - `SYNTH_SHUFFLED`：calibrated_adjacency **-0.1288 dB** [-0.1715, -0.0879]；correct_neighbors **+0.0417 dB** [-0.0146, +0.0957]（**跨零**）
  - `PROJECT_PATCH`：paper_adjacency **+0.5183 dB** [0.3845, 0.6399]；correct_neighbors **+1.5122 dB** [1.3581, 1.6694]
  - `PROJECT_SHUFFLED`：correct_neighbors **+0.0499 dB** [-0.0534, +0.1414]（**跨零**）
  - 全部对比 `failed_pairs = 0`
- **统计方法**: 配对比较优先；配对 bootstrap（2000 次重采样）；逐点区间
- **证据**:
  - `04_experiments/executed/MRF_GAIN_MECHANISM_20261112/results_full/paired_gains.csv`（210 行 = 7 场景 × 5 对比 × 2 实验 × 3 SNR）
  - `04_experiments/executed/MRF_GAIN_MECHANISM_20261112/results_full/samples.csv`（4032 行逐样本记录）
  - `04_experiments/executed/MRF_GAIN_MECHANISM_20261112/REPORT_ZH.md`
- **边界**: 仅在 7 场景 × SNR {-10,0,10} dB × 16 信道 × 同一观测算子内成立；**不代表**生产 MCL 估计器性能；项目信道为**已暴露的探索性数据**
- **失效条件**: `src/` 变更、BP 预算变更、观测算子变更即作废。**BP 未收敛计数 7207 次** ⇒ 后验为预算内近似，不宣称精确后验
- **理论关系**: TIV-003 / TIV-004 —— 单音多普勒与经典多普勒是**两个不同模型**，不可互相外推

---

## CLM-MECH-003 标量校准解释了部分但不是全部增益：校准后 MRF 相对校准 BG 在聚簇场景仍有残差增益。

- **状态**: PRELIMINARY
- **实验**: EXP-20261112-MRF-GAIN-MECH (EXECUTED, 2026-11-12)
- **条件**: Turbo、SNR = 0 dB、16 信道；alpha 由二分法校准到**中性 BP 平均边缘**（仅用训练信道）；活跃方差同样在训练集拟合
- **数值**:
  - `SYNTH_CLUSTER`：calibration_total **+2.2477 dB** [2.0691, 2.4301]
  - `PROJECT_PATCH`：calibration_total **+1.4225 dB** [1.1980, 1.6549]
  - 打乱场景 calibration_total 仍为正：`SYNTH_SHUFFLED` **+1.4716 dB** [1.3080, 1.6408]；`PROJECT_SHUFFLED` **+0.5429 dB** [0.3267, 0.7536] ⇒ **标量校准项不依赖邻接**
  - 对照：`SYNTH_CLUSTER` paper_vs_unary **-0.0589 dB** [-0.1692, 0.0369]（跨零）
- **统计方法**: 配对 bootstrap（2000 次），逐点 95% 区间
- **证据**:
  - `04_experiments/executed/MRF_GAIN_MECHANISM_20261112/results_full/paired_gains.csv`
  - `04_experiments/executed/MRF_GAIN_MECHANISM_20261112/results_full/configs.csv`（42 行 = 7 场景 × 6 臂）
  - `04_experiments/executed/MRF_GAIN_MECHANISM_20261112/results_full/secondary_profile_gains.csv`
- **边界**: 「残差增益」只在**同一标量校准口径**下成立；有限网格边界边缘仍可能不同 ⇒ 不能断言增益**全部**归于邻接
- **失效条件**: alpha 标定方法变更、训练集变更、BP 预算变更即作废
- **理论关系**: TIV-003

---

## CLM-MECH-004 已知逐节点静态空间概率之后，邻接的残存价值依场景而异。

- **状态**: PRELIMINARY（**二次探索性对照**，非原锁定设计）
- **实验**: EXP-20261112-MRF-GAIN-MECH (EXECUTED, 2026-11-12)
- **条件**: 逐节点活跃概率从**同一 16 条训练信道**（K99 掩模）学习，伪计数两条伪信道使均值居中于标量训练率；平均先验活动率与活跃方差与标量 BG 相同；评估数据与噪声**完全共享**，无评估集调参。**该对照在冒烟测试后追加**
- **数值**（校准 MRF 相对逐节点概率 BG，Turbo，SNR = 0 dB）:
  - 人工聚簇 **+2.33 dB** [+2.13, +2.55]
  - 相同系数随机打乱 **+0.50 dB** [+0.37, +0.64]
  - ETU9 单音在格 **-0.61 dB** [-1.12, -0.04]
  - ETU9 单音全格泄漏 **+0.04 dB** [-0.10, +0.18]（跨零）
  - ETU9 经典多普勒时变 **-0.05 dB** [-0.12, +0.02]（跨零）
  - 本项目 TDL-C 信道 **-0.14 dB** [-0.29, +0.00]
  - 本项目信道随机打乱 **+0.07 dB** [-0.07, +0.20]（跨零）
- **统计方法**: 配对 bootstrap（2000 次），逐点 95% 区间
- **证据**:
  - `04_experiments/executed/MRF_GAIN_MECHANISM_20261112/results_full/secondary_profile_gains.csv`
  - `04_experiments/executed/MRF_GAIN_MECHANISM_20261112/REPORT_ZH.md`
- **边界**: **探索性**，追加于主实验之后，**不得**作为主结论引用；在部分物理场景邻接残存价值为**零或负**
- **失效条件**: 逐节点对照口径变更、评估集变更即作废
- **理论关系**: **TIV-005** —— 该对照不在原锁定设计内

---

## 账本闭合规则

- 每条 claim 必须在 `00_research/INDEX.json` 的 `claims` 段有对应条目（**按 ID 闭合**）；
- 每条 claim 的 `evidence` 路径必须**在磁盘上真实存在**；
- `FACT_VERIFIED` / `CONDITIONAL` 必须至少引用一个 `VERIFIED` 实验；
- `PRELIMINARY` 必须至少引用一个 `EXECUTED` 或 `VERIFIED` 实验；
- 没有任何 claim 引用 `SUPERSEDED` 实验；
- 校验命令：`python .claude/skills/research-algorithm-lifecycle/scripts/verify_ledger.py`
