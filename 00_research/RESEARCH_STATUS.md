<!-- generated: 940620e8be28ace18a7ee10c5ee44ccaa15f9c45ba866acf30db0168af28c041 -->
<!-- source: 00_research/INDEX.json - do not edit by hand; run report_status.py -->

# 研究进度总览（RESEARCH_STATUS）

本文件由 `00_research/INDEX.json` 生成，是研究档案的**派生视图**。
所有状态以实验与关键论断为单位列出；**不使用完成百分比**。

- 档案版本: `1`
- 索引更新日期: `2026-11-27`

## 1. 算法基线

| 算法版本 | 名称 | 状态 | 理论待核验 | 取代关系 |
|---|---|---|---|---|
| `ALG-BGMRF-UAMP5-v1.0` | BG+MRF 五臂统一 UAMP 链（生产推荐入口） | ACTIVE | TIV-001 | — |
| `ALG-NTN-CDL-B-CHANNEL-v1.0` | NTN-CDL-B 真实场景信道实现（LEO 下行 / S 波段 NLOS） | ACTIVE | TIV-002, TIV-006 | — |
| `ALG-MRF-GAIN-MECH-v1.0` | MRF 收益机制受控对照实验（六臂） | ACTIVE | TIV-003, TIV-004, TIV-005 | — |
| `ALG-SIXARM-REPAIRED-v1.0` | 六臂修复版集合（BG+MRF 闭环修复 / BG / HB-VBI / E-SBL / PC-SBL / GMD-GAMP-SBL） | ACTIVE | TIV-001, TIV-007 | — |

## 2. 实验状态

| 实验编号 | 标题 | 状态 | 算法版本 | 授权 | 关联论断 |
|---|---|---|---|---|---|
| `EXP-20261112-NTN-SCENARIO` | NTN-CDL-B 真实场景信道实现与参数落地 | **VERIFIED** | `ALG-NTN-CDL-B-CHANNEL-v1.0` | CONFIRM | CLM-NTN-001, CLM-NTN-002, CLM-NTN-003, CLM-NTN-004 |
| `EXP-20261112-MRF-GAIN-MECH` | MRF 收益机制受控对照实验（六臂） | **EXECUTED** | `ALG-MRF-GAIN-MECH-v1.0` | CONFIRM | CLM-MECH-001, CLM-MECH-002, CLM-MECH-003, CLM-MECH-004 |
| `EXP-20261120-NTN-SIX-ARM` | NTN 真实场景信道上的六臂先验比较（已补偿观测口径） | **VERIFIED** | `ALG-SIXARM-REPAIRED-v1.0` | CONFIRM | CLM-NTN-005 |
| `EXP-20261120-NTN-SIX-ARM-CURVE` | NTN 真实场景信道上的六臂先验比较（扩展 SNR 曲线 0:5:30 dB） | **VERIFIED** | `ALG-SIXARM-REPAIRED-v1.0` | CONFIRM | CLM-NTN-006 |
| `EXP-20261122-NTN-PCREL` | NTN 整数格路径栅格上的 PC-SBL 尺度相对速率版对照（paper_rel vs b=0.01 vs BG+MRF） | **VERIFIED** | `ALG-SIXARM-REPAIRED-v1.0` | CONFIRM | CLM-NTN-007 |
| `EXP-20261121-NTN-FAIRNESS-AUDIT` | PC-SBL 与 E-SBL 的身份与实现公平性审计（论文前审计第一阶段） | **VERIFIED** | `ALG-SIXARM-REPAIRED-v1.0` | AUTO | CLM-NTN-008 |
| `EXP-20261122-NTN-PCVARIANTS` | NTN 整数格路径栅格上的 PC 变体消融轮：速率标度 / 速率口径 / 先验耦合三因子分离（七臂 · 八图） | **VERIFIED** | `ALG-SIXARM-REPAIRED-v1.0` | CONFIRM | CLM-NTN-009 |
| `EXP-20261122-NTN-CFORESID` | NTN 六臂先验比较在残余公共多普勒补偿误差下的稳健性轮（理想补偿上限 vs 现实补偿条件） | **VERIFIED** | `ALG-SIXARM-REPAIRED-v1.0` | CONFIRM | CLM-NTN-010 |
| `EXP-20261122-NTN-SECOND-FAMILY` | NTN 第二个信道族（TR 38.811 城区 NLOS / S 波段 / 30°）上的九臂复现：关闭 OI-011（第一个风险：结论不再只落在一个信道族上），并补齐 OI-013 的两行 no-coupling 配对 | **VERIFIED** | `ALG-SIXARM-REPAIRED-v1.0` | CONFIRM | CLM-NTN-011 |
| `EXP-20261122-NTN-OFFGRID` | NTN 整数格路径栅格代理的 off-grid / 分数时延失配对照轮（两个世界 × 两个评分口径 × 七臂） | **VERIFIED** | `ALG-SIXARM-REPAIRED-v1.0` | CONFIRM | CLM-NTN-012 |
| `EXP-20261125-NTN-DELAY-DRIFT` | 帧内时延漂移的模型验证与影响量化（NTN-CDL-B 族，Urban NLOS @30°） | **VERIFIED** | `ALG-NTN-CDL-B-CHANNEL-v1.0` | CONFIRM | CLM-NTN-013, CLM-NTN-014, CLM-NTN-015 |
| `EXP-20261126-NTN-MRF-ATTRIB` | BG+MRF 在 NTN 上的增益归因：邻接耦合 / 边际先验 / 推断引擎的三因子可加分解 | **VERIFIED** | `ALG-SIXARM-REPAIRED-v1.0` | CONFIRM | CLM-NTN-016 |
| `EXP-20261128-MD-EXP001-REPAIR` | MD-EXP-001 的 P1 整改收口：按原判据重判旧轮 + 修复实现 + 单核正式执行 | **EXECUTED** | `ALG-MD-EXP001-REPAIR-v1.0` | CONFIRM | — |

### 状态分布

- `PLANNED`: 0
- `IN_PROGRESS`: 0
- `IMPLEMENTED`: 0
- `EXECUTED`: 2
- `VERIFIED`: 11
- `FAILED`: 0
- `BLOCKED`: 0
- `SUPERSEDED`: 0

## 3. 关键论断

| 论断编号 | 级别 | 结论 | 支撑实验 | 证据条数 |
|---|---|---|---|---|
| `CLM-NTN-001` | FACT_VERIFIED | 生成的簇数、每簇射线数与逐簇时延/功率/角度与 TR 38.811 V15.4.0 表 6.9.1-2 逐项一致。 | EXP-20261112-NTN-SCENARIO | 3 |
| `CLM-NTN-002` | FACT_VERIFIED | 缩放后的 RMS 时延扩展与角度扩展命中 TR 38.811 表 6.7.2-2a 的场景中位数（DS 10^-7.34 s、ASA 10^1.48°、ZSA 10^1.44°）。 | EXP-20261112-NTN-SCENARIO | 3 |
| `CLM-NTN-003` | FACT_VERIFIED | 实现对 6 类人为故障（DD 轴交换、km/h 当 m/s、注入 NaN、丢路径、CFO 符号错、未去 CP）均能被检出，负控制不会漏检。 | EXP-20261112-NTN-SCENARIO | 4 |
| `CLM-NTN-005` | FACT_VERIFIED | 在 NTN 的整数格路径栅格目标上（Q=340、P=238、已补偿观测），BG+MRF 相对独立 BG 的配对增益在三个 SNR 点均为正，且逐点 95% 区间不跨零（0 dB +7.049 dB [6.495, 7.639] 40/40；10 dB +2.041 dB [1.514, 2.586] 37/40；20 dB +0.249 dB [0.096, 0.444] 33/40）；BG+MRF 在三个 SNR 点都是最好的臂。 | EXP-20261120-NTN-SIX-ARM | 5 |
| `CLM-NTN-004` | FACT_VERIFIED | NTN 轮交付的观测接口（obs_deploy / obs_phys）在接收端已按理想公共多普勒 f_sat = 29637.220476 Hz 补偿；登记主案例 MAIN01 的残余频偏为 -0.0150 Hz（容差 0.05 Hz）。 | EXP-20261112-NTN-SCENARIO | 6 |
| `CLM-MECH-001` | PRELIMINARY | 论文空腔消息组合得到的完整支撑后验与项目 tud_bp 逐项一致；共用线性模块与显式高斯 LMMSE 一致。 | EXP-20261112-MRF-GAIN-MECH | 3 |
| `CLM-MECH-002` | PRELIMINARY | 在聚簇场景，MRF 相对边际匹配 BG 有正向线性 NMSE 增益；在打乱场景该增益消失（正确邻接 vs 置换邻接的区间跨零）。 | EXP-20261112-MRF-GAIN-MECH | 3 |
| `CLM-MECH-003` | PRELIMINARY | 标量校准（活动率与幅度）解释了部分但不是全部增益：校准后 MRF 相对校准 BG 在聚簇场景仍有残差增益。 | EXP-20261112-MRF-GAIN-MECH | 3 |
| `CLM-MECH-004` | PRELIMINARY | 已知逐节点静态空间概率之后，邻接的残存价值依场景而异：人工聚簇仍显著为正，部分物理场景为负。 | EXP-20261112-MRF-GAIN-MECH | 2 |
| `CLM-NTN-006` | FACT_VERIFIED | 在 NTN 的整数格路径栅格目标上（0:5:30 dB 的 7 点网格），BG+MRF 相对独立 BG 的配对增益随 SNR 单调收窄，并在 30 dB 处降为零（+0.017 dB，95% 区间 [-0.045,+0.090]，21/40 个信道 MRF 反而略差）；主轮的三点网格 {0,10,20} 看不到这个交叉点。 | EXP-20261120-NTN-SIX-ARM-CURVE | 5 |
| `CLM-NTN-007` | FACT_VERIFIED | 在 NTN 整数格路径栅格目标上，PC-SBL 的 30 dB 平台是继承来的速率正则化缺陷（b = 0.01 使先验对真实格紧约 90 倍），而不是该先验族本身的能力上限；把速率改成尺度相对（b = 1e-4、b_rel = 1）后，PC-SBL 的高 SNR 表现显著改善。 | EXP-20261122-NTN-PCREL | 6 |
| `CLM-NTN-008` | FACT_VERIFIED | PC-SBL 与 E-SBL 的性能差异**不能**归因于「PC 先验不适合 NTN」：两臂只共享观测、似然与评分器，其余（先验族、结构假设、可学习量、内层更新、数值策略）全部不同；实测 PC 的 α 与有效精度在**支撑外高于支撑内**，而其**结构邻接与 NTN 支撑的实测邻接高度吻合** ⇒ 平台的主因是**速率正则化的标度**，不是结构失配。 | EXP-20261121-NTN-FAIRNESS-AUDIT | 1 |
| `CLM-NTN-010` | FACT_VERIFIED | 在 NTN-CDL-B 条件信道（TR 38.811 依据下的模型生成 realization）的整数格路径栅格目标上，残余公共多普勒补偿误差（固定残差 0–20 Hz、逐信道 U(-5,+5)/U(-20,+20) Hz 的估计误差、以及分数格 split 量化模型）**不改变**既有的主结论：低到中等观测 SNR 区间 BG+MRF 相对 BG 的配对增益区间仍不跨零；**但稳健性有界**——残余达到**一个多普勒格**（Δν = 117.1875 Hz）时该判据不再成立。残余频偏造成的绝对 NMSE 劣化**主要来自信道相对估计栅格的位移（几何效应）**，而不是估计器本身变差；该几何地板使**所有臂**的高 SNR 改善被吃掉，因而**「PC-SBL 的高 SNR 平台」这一判据在残余条件下不再可分辨**（**平台本身并未消失**，其成因仍由 CLM-NTN-007 独立确立）。 | EXP-20261122-NTN-CFORESID | 6 |
| `CLM-NTN-009` | FACT_VERIFIED | 在 NTN 整数格路径栅格目标上，PC-SBL 家族的高 SNR 表现由**速率正则化的绝对标度** b 决定（把 b 从 0.01 改成 1e-4 的绝对速率版，配对 NMSE 增益为正且逐点区间不跨零），而不是该先验族的能力上限；先验耦合 beta 在这张图上是**正贡献**（beta = 0 的配对增益不为正）。 | EXP-20261122-NTN-PCVARIANTS | 6 |
| `CLM-NTN-011` | FACT_VERIFIED | 在**第二个信道族**（TR 38.811 Table 6.7.2-4a：城区 NLOS / S 波段 / 30°，种子与第一族完全不重叠、候选格与第一族同为 Q=340 / P=238）上，BG+MRF 相对 BG 的配对增益**随 SNR 的形状与第一族同向**：低 SNR 处为正且逐点 95 % 区间不跨零 ⇒ `OI-011` 关闭——结论不再只落在一个信道族上；并且 `no-coupling` 相对**耦合**的配对增益在**三档速率**（b = 0.01 绝对、b = 1e-4 绝对、b = 1e-4 尺度相对）上都不为正 ⇒ 先验耦合在修正后的速率版本上仍是净正贡献，`OI-013` 的「是否只是相对一个坏基线」被排除。 | EXP-20261122-NTN-SECOND-FAMILY | 7 |
| `CLM-NTN-012` | FACT_VERIFIED | 在 NTN-CDL-B 条件信道（TR 38.811 依据下的模型生成 realization，非实测信道）的**整数格路径栅格**代理目标上，**off-grid / 分数时延失配对臂间排序的影响第一次被量化**（`OI-012`）：把真值保留在**连续的** (delay, Doppler) 上（用能量守恒的分数格劈裂表示），并用一个与冻结评分器 `nt6_score` **在真值恰在格上时逐位一致**的新连续口径评分器 `og_score_cont` 重新打分，两个世界（`GRID` = 整数格真值、**逐位就是上游程序**；`OFFGRID` = 连续真值）用**同一批臂、同一批信道、同一批种子、同一 30 轮预算**。结论是：**严格名次并不完全不变**——7 个 SNR 点中有 4 个至少有一对臂的相对名次发生交换，**但每一次交换都发生在代理口径下 NMSE 相差不超过 0.53 dB 的近并列臂之间**（相差更大的臂之间次序不变）；**`BG+MRF` 相对 `BG` 的配对增益在 7 个 SNR 点上全部保持符号**（0 dB 处由 +7.05 dB 缩到 +5.94 dB，30 dB 处由 +0.017 dB 变为 +0.042 dB），**但 20 dB 处连续口径的 95 % 区间跨零而代理口径下不跨零**（代理 [0.096, 0.444] dB，连续 [−0.132, 0.287] dB）⇒ 该点的显著性在 off-grid 下**不再成立**；**连续口径把七臂的极差压缩了 1.2–2.7 dB**。同时登记了此前从未量化的量：**整数格代理自身对连续真值的失配（地板）中位数为 −0.25 dB（劈裂口径）与 +0.88 dB（匹配滤波 DD 域口径），在全部 7 个 SNR 点上都高于各臂上报的 NMSE** ⇒ **本程序的 NMSE 电平是「对代理」的精度，不是「对物理信道」的精度**，论文必须把这一点写进 limit。 | EXP-20261122-NTN-OFFGRID | 7 |
| `CLM-NTN-013` | FACT_VERIFIED | 在本工程冻结的 NTN-CDL-B 配置（TR 38.811 依据、Urban NLOS @30°、fc = 2 GHz、600 km、M = 1024 / N = 128 / Δf = 15 kHz、整帧 8.533 ms）下，**帧内公共传播时延变化 170.4 ns = 2.617 个时延格**，等效于**带内 306.7 Hz = 2.617 个多普勒格**的 Doppler Squint；按 arXiv:2310.07200 自带的显著度判据 (N+2)M/τ̇/，公共项为 **2.658 > 1（显著）**、逐径项为 **0.037 ≪ 1（不显著）**。上游的生产传播算子把**包络冻结在参考时刻**而把**载波相位**按总多普勒旋转 ⇒ 二者**不同源**；本轮用同源模型（包络与载波相位都由同一条 τ_p(t) = τ_p(0) + τ̇_p t 导出）量化其后果：**在主设计点（无公共补偿 O0）静态模型的接收波形归一化误差中位数为 1.2828（≈ 1.08 dB），即使允许静态参数在评价窗上重新拟合（最有利情形），残差中位数仍为 0.8550（≈ -0.68 dB）⇒ **在本配置下帧内时延漂移不可被任何静态模型吸收**。 | EXP-20261125-NTN-DELAY-DRIFT | 7 |
| `CLM-NTN-014` | FACT_VERIFIED | 在本工程同一冻结配置下，**理想公共频偏补偿（O1）不能减少帧内时延漂移造成的模型误差**：O1 与 O0 下静态模型 A 的归一化波形误差**逐位相同**（O0 = 1.2828，O1 = 1.2828，配对增益 0.0000 dB），⇒ **「完美公共多普勒知识」不是一个充分的接收端假设**（对 `TIV-006` 的强化）；只有**理想公共时间变化补偿（O2）**把公共项完全还原后，残差才降到逐径（差分）漂移的量级（O2 = 0.0358，配对增益 15.4721 dB），⇒ **公共项是错差的主要来源**，剩下的是逐径差分漂移（本配置下为 0.0358，约 -14.46 dB） | EXP-20261125-NTN-DELAY-DRIFT | 5 |
| `CLM-NTN-015` | FACT_VERIFIED | 帧内时延漂移的**同源模型**（包络与载波相位由同一条 τ_p(t) 导出）在本轮的五套验收中**全部通过**（39 项 0 FAIL）：① 单音闭式逐位吻合（1e−13 量级）；② **用多音梳直接测出的多普勒弥散斜率 = −τ̇**（相对 4.2e−04），即文献所说的 DSE 在本工程被**独立测量**而不是假设；③ 「弥散格数 == 时延漂移 η 格数」的恒等式成立；④ 零漂移时本轮静态模型与上游 `ns_propagate` **逐位一致**（1.4e−16）；⑤ 三个**故障注入**（关包络漂移／反转符号／重复加入多普勒）**全部被对应检查抓到**；⑥ 独立复算（重读磁盘文件、统计量用另一套算法重算）全 PASS | EXP-20261125-NTN-DELAY-DRIFT | 9 |
| `CLM-NTN-016` | FACT_VERIFIED | 在 **NTN 整数格路径栅格代理**上（TR 38.811 Table 6.7.2-4a 城区 NLOS / S 波段 / 30°，**新种子**的 40 条信道；Q = 340 / P = 238；外层预算 30；SNR 0:5:30 dB；配对 bootstrap 9999 次、**逐条件独立种子**、逐点区间、不做族系校正），NTN 六臂的头条增益「`BG+MRF` 相对 `BG`」（0 dB 处 +11.4910 dB，30 dB 处 -0.0046 dB）**第一次被分解**为三条**可加**路径：**A 邻接耦合**（同引擎、同边际学习机制下关掉耦合的对照臂）= +0.7866 dB（0 dB）/ -0.0047 dB（30 dB）；**B 边际先验学习** = +10.6386 dB（0 dB）；**C 推断引擎**（同固定边际、同无耦合）= +0.0658 dB（0 dB）；三项之和与头条的**闭合残差 ≤ 1.8e-15 dB**（恒等式的机检）。两个对照：**边际对齐臂**（把 BG 的固定边际 0.3100 换成 MRF 先验的逐节点边缘）相对 BG = +8.6124 [+7.6732, +9.6583] dB（0 dB）；**随机置换观测的负控**（`BG+MRF` 相对 `MCL_permuted`，**正 = 真邻接更好**）= +0.0225 [-0.3997, +0.3960] dB（0 dB）。机制量：目标上的**相邻占用对数**中位 **1**（最大 2），随机放置下的**期望**相邻占用对数中位 **0.0501**（最大 0.0890），而占用格只有 2–4 个⇒ **该代理目标上几乎没有可供耦合使用的二维邻接结构**，**结构先验的净贡献必须与边际先验、推断引擎的贡献分开陈述**。**负控必须逐点读**：真邻接相对随机邻接的 95 % 区间在 **7 个 SNR 点中的 5 个**上跨零（0 dB 处 +0.0225，区间 [-0.3997, +0.3960]），**但在 5 dB（+0.3369，区间 [+0.0838, +0.6394]）与 15 dB（+0.2545，区间 [+0.0123, +0.5500]）上不跨零**。**在分数（连续）真值世界（同一批信道、劈裂表示、连续口径评分）上结论相反**：耦合的净贡献 = +0.9979 dB（0 dB，95 % 区间 [+0.7174, +1.2849]，**不跨零**），而**真邻接相对随机邻接** = +0.9351 dB（0 dB，95 % 区间 [+0.6310, +1.2623]，**不跨零**）（该目标的占用格 6–12 个、相邻占用对中位 10，随机放置期望中位 0.356）⇒ **耦合是否传递邻接信息，取决于目标上是否真的存在相邻占用对**：整数格代理上（相邻占用对的随机期望中位 0.050、最大 0.0890）它**在多数 SNR 点上不传递、但在 5 dB 与 15 dB 上确实传递**；连续真值世界上它**在全部 7 个 SNR 点上都传递**。（失败槽位 0；1960 行逐例表（Block A）＋1120 行（Block B）。） | EXP-20261126-NTN-MRF-ATTRIB | 9 |

### 论断级别分布

- `FACT_VERIFIED`: 16
- `CONDITIONAL`: 0
- `PRELIMINARY`: 4
- `UNVERIFIED`: 0
- `FAILED`: 0

> `FACT_VERIFIED` / `CONDITIONAL` 级别的论断必须有 `VERIFIED` 实验支撑，
> 其证据路径在 `00_research/VERIFICATION_LEDGER.md` 中可逐条打开。
> 论断级别表示**结论的成立范围**，不等于「创新点成立」。

## 4. 未决问题索引

- `OPEN_ISSUES.md` 登记条目: 22
- 明细见 `00_research/OPEN_ISSUES.md`

## 5. 阅读顺序

1. `00_research/ALGORITHM_BASELINE.md` — 当前正式算法表
2. `00_research/EXPERIMENT_REGISTRY.md` — 实验任务、状态、依赖
3. `00_research/VERIFICATION_LEDGER.md` — 已验证结论与证据路径
4. `00_research/OPEN_ISSUES.md` — 未解决问题与下一步
5. `00_research/CHANGELOG.md` — 算法/代码/参数/协议变更
