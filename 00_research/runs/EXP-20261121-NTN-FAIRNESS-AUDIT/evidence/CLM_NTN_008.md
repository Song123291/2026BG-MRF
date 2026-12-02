
## CLM-NTN-008 PC-SBL 与 E-SBL 的性能差异**不能**归因于「PC 先验不适合 NTN」：两臂只共享观测、似然与评分器，其余（先验族、结构假设、可学习量、内层更新、数值策略）全部不同；实测 PC 的 α 与有效精度在**支撑外高于支撑内**，而其**结构邻接与 NTN 支撑的实测邻接高度吻合** ⇒ 平台的主因是**速率正则化的标度**，不是结构失配。

- **状态**: FACT_VERIFIED
- **实验**: EXP-20261121-NTN-FAIRNESS-AUDIT (VERIFIED, 2026-11-21)
- **条件**: 审计轮，**不产生新的性能比较**；在**同一份** NTN 已补偿观测上重跑两个被审计的臂（40 案例 × 7 SNR × 2 臂 = **560 槽位**，墙钟 116.8 s，0 硬失败），**逐位复现** `EXP-20261120-NTN-SIX-ARM-CURVE` 的交付 NMSE（FA1 max 差 8.3e-17、FA2 2.2e-16）；**输入哈希 560/560 与交付轮相同**（FA3 ⇒ 同一份 `A`/`y`/`tau`）；估计器源码（**先剥注释行**再扫）与调用点**不含真值/支撑/物理路径参数**（FA4a/FA4b）；覆盖与逐轮轨迹齐备（FA5 2800/2800）；闭式逐轮 NMSE 与独立评分器 `nt6_score` 一致（FA7 2.2e-16）
- **逐字段公平性（23 行，`results/field_table.csv`）**: 两臂**只共享**「观测 `A`/`y`/`tau`」「UAMP 似然消息 `uamp_likelihood_paper_local`」「同一个评分器 `nt6_score`」三项；**不同**的有：先验（PC 的成对耦合 vs NIG 两层）、结构假设（PC 沿**多普勒轴**的一维链（`eta` 耦合 `q ↔ q+nD`），**延迟轴不耦合**；E-SBL **完全无结构**）、可学习量（PC 只有 `alpha`；E-SBL 有 `alpha` **与** `tau` ⇒ 每格多一个自由度）、内层更新（PC 是完整数据目标上的**精确 MAP M 步**（循环坐标上升 + safeguarded Newton，≤200 sweeps，tol 1e-13）；E-SBL **没有 M 步**）、数值策略（PC 有括区/二分回退；E-SBL 只有 `kappa*tau_eff` 地板）、以及 `b`/`beta`/`nD`/`a` 与 `nu`/`theta`/`kappa` 这两组互不相干的固定常数
- **机制实测（`results/per_round_all.csv`，30 dB，40 案例平均）**:

| 量 | PC-SBL | 读法 |
|---|---|---|
| α 支撑内均值 | 48.2 | 真实路径上的精度 |
| α 支撑外均值 | **168.3** | **空格子上的精度比真实格高 3.5 倍 ⇒ 先验在压制真实路径** |
| 有效精度 `eta` 支撑内 / 支撑外 | 114.5 / **326.4** | 加上邻接耦合后更严重 |
| α 触碰 `(a+1)/b = 200` 标度的格比例 | 0.0060（0 dB 时 0.0000） | 随 SNR 上升 |
| 估计活跃格数（`|mu| >= 1e-3 max`） | **329.4 / 340** | PC **几乎从不产生稀疏估计**；E-SBL 同条件下收缩到约 149 |
| 逐轮 NMSE_dB（0 dB） | r1 −1.66 → r5 −3.24 → r20 −3.93 → r30 −3.93 | PC 在约 20 轮后**不再改善**，30 轮预算被耗尽 |

- **结构假设 vs 实际几何（`results/geometry.csv`，40 案例）**: 被占格平均 **8.0** 个；**97.1 % 的支撑能量**位于「至少有一个 PC 耦合邻居」的格上；38.4 % 的被占格**只有**多普勒方向的邻居（无延迟邻居），9.2 % 两个方向都没有 ⇒ **PC 的结构邻接与 NTN 的实际 DD 几何基本吻合** ⇒ **「结构失配」不是主因**
- **证据**:
  - `00_research/runs/EXP-20261121-NTN-FAIRNESS-AUDIT/results/checks.txt`（**8/8 PASS**）
  - `00_research/runs/EXP-20261121-NTN-FAIRNESS-AUDIT/results/field_table.csv`（23 行逐字段表，含 `file:line`）
  - `00_research/runs/EXP-20261121-NTN-FAIRNESS-AUDIT/results/per_slot_all.csv`（560 行）与 `results/per_round_all.csv`（16,800 行）
  - `00_research/runs/EXP-20261121-NTN-FAIRNESS-AUDIT/results/geometry.csv`（40 行）与 `results/executed_files.csv`（7 个被执行文件的逐位身份）
  - `00_research/runs/EXP-20261121-NTN-FAIRNESS-AUDIT/report/RESULTS_ZH.md`
- **边界**: （①）本条是**审计**结论，**不是**性能结论：它说明「当前 PC-SBL 曲线不能被读成『PC 先验不适合 NTN』」，**不**说明「PC 先验在修好之后有多好」——那要靠 `CLM-NTN-007`（`paper_rel` 对照）；（②）**未回答**：把 `b = 1e-4` 与**绝对**速率分开（`PC-paper`）、以及 `beta = 0` 的**去耦合**对照（`PC-no-coupling`）——这两支是**后续轮次**；（③）信道表述：**「a standards-based conditional NTN channel realization」**——**不得**写成实测信道 / 真实铁路信道 / 实际卫星链路（标准层：TR 38.811 的簇/射线/角度/公共多普勒公式；场景层：S 波段、LEO、600 km、50°、密集城区 NLOS；研究层：300 km/h、UE 方位角、OTFS 栅格、Q = 340、P = 238、整数格代理目标）；（④）前提：理想公共多普勒补偿（`TIV-006`）、整数格代理目标（`OI-008`）、绝对电平不可与 TDL-C 那张六臂图并列（`TIV-007`）、先验在 TDL-C 族标定而本轮不调参
- **失效条件**: 本轮 `src/` 任一文件变更（即 `source_sha256.csv` 不匹配）、被审计的两个臂的实现变更、观测口径变更、候选格集合变更 ⇒ 本条作废
- **理论关系**: TIV-001 / TIV-006 / TIV-007 / OI-008 / OI-010；与 `CLM-NTN-007` 同族但**不合并**（一条是**对照实验**，一条是**实现审计**）
