# PROVENANCE — 逐参数来源分层表（`EXP-20261122-NTN-SECOND-FAMILY`）

> 本表登记本轮**每一个**参数的出处、标准号/版本、条款与页码、身份类别与判断。
> 身份类别沿用冻结生成器的五类：`standard_reference` / `formula_derived` /
> `system_design` / `research_assumption` / `external_reference`。

## 0. 标准文件

| 文件 | 标准 | 版本 | 页数 | SHA-256 |
|---|---|---|---|---|
| `项目迁移/experiments/BGMRF_LEO_NTN_OTFS_20261109/standard/38811-f40.pdf` | 3GPP TR 38.811 | V15.4.0 (2020-09) | 127 | `BE9E45BB72D631B1136C923AB9946D49B65D58C69F3FF3784BFFF14B31CD21D1` |
| `项目迁移/experiments/BGMRF_LEO_NTN_OTFS_20261109/standard/38901-e00.pdf` | 3GPP TR 38.901 | V14.0.0 (Release 14) | — | 见 `项目迁移/experiments/NTN_SCENARIO_CHANNEL_IMPLEMENTATION_20261112/protocol/ENVIRONMENT.json` |

- **页码约定**：两份 PDF 的 **PDF 页序号 == 印刷页码**（第一族已核对 p19/p20/p44/p48/p49/p64/p89/p125 等）。
- **核对方法**：先用 PDF 文本层定位，**再用 `tools/render_pdf_pages_range.ps1`（WinRT，必须 `-STA`，
  输出文件必须先存在）逐页光栅化到 2400 px**，最后**目视读图**确认表格。
  **表格值一律不从 `.txt` 抽表读**（第一族已实测本机 `.txt` 抽表错位）。
- **本轮的页面证据**：`docs/std_pages/38811-f40_p71.png`（Table 6.7.2-4a）、
  `p72.png`（同表的续页 + Table 6.7.2-4b）、`p82.png` / `p83.png`（Table 6.7.2-8a，备查）、
  `p89.png`（Table 6.9.1-2）、`p64.png`（Table 6.7.2-2a，第一族对照）、`p49.png` / `p50.png`（Table 6.6.2-1/2）。

## 1. **新场景点**（本轮唯一的标准变化）

| 参数 | 取值 | 类别 | 出处（标准 / 版本 / 条款 / 页码） | 判断 |
|---|---|---|---|---|
| 频段 | S | `standard_reference` | TR 38.811 V15.4.0 §6.7.2，表标题「at S band」（p71） | **已目视核对** |
| 环境场景 | **Urban NLOS** | `standard_reference` | §6.7.2 **Table 6.7.2-4a**（p71） | **已目视核对** |
| 仰角列 | **30°** | `standard_reference` | 同表的仰角列（p71，列头 10°…90°） | **已目视核对** |
| μ_lgDS | **−7.75** | `standard_reference` | Table 6.7.2-4a, p71，30° 列 | **已目视核对** |
| σ_lgDS | **0.84** | `standard_reference` | 同上 | **已目视核对** |
| μ_lgASA | **0.52** | `standard_reference` | 同上 | **已目视核对** |
| σ_lgASA | **2.71** | `standard_reference` | 同上 | **已目视核对** |
| μ_lgZSA | **1.03** | `standard_reference` | 同上 | **已目视核对** |
| σ_lgZSA | **1.29** | `standard_reference` | 同上 | **已目视核对** |
| DS 目标（中位数） | 10^(−7.75) s | `formula_derived` | §6.9.1 + TR 38.901 §7.7.3（缩放到目标 DS） | 由上式求值 |
| DS 设计点（10 % / 90 %） | 10^(μ ∓ σ·norminv(p)) | `formula_derived` | 同上（第一族同规则） | 由上式求值 |
| ASA 目标 | 10^0.52 ° | `formula_derived` | §6.9.1 + TR 38.901 §7.7.5.1 | 由上式求值 |
| ZSA 目标 | 10^1.03 ° | `formula_derived` | §6.9.1 式 (6.9-2) + TR 38.901 §7.7.5.1 | 由上式求值 |
| 仰角 | 30° | `standard_reference` | §6.7.2 Table 6.7.2-4a（p71）；亦是剖面表 Table 6.9.1-2 的**参考仰角列**之一 | **已目视核对** |

## 2. 剖面（**不变**，继承第一族）

| 参数 | 取值 | 类别 | 出处 | 判断 |
|---|---|---|---|---|
| 剖面 | NTN-CDL-B | `standard_reference` | §6.9.1 **Table 6.9.1-2**（p89） | 第一族已核对，本轮**未改** |
| 归一化簇时延 | 0 / 0.7249 / 0.7410 / 5.7392 | `standard_reference` | 同上 | 同上 |
| 簇功率 | 0 / −1.973 / −4.332 / −11.914 dB | `standard_reference` | 同上 | 同上 |
| 每簇 c_ASA / c_ZSA / c_ASD / c_ZSD / XPR | 15 / 7 / 0 / 0 / 10 dB | `standard_reference` | 同上 | 同上 |
| 簇内无时延扩展 | — | `standard_reference` | TR 38.901 §7.7.1 Step 4 | 第一族已核对 |
| 射线数 / 簇 | 20 / 4 | `standard_reference` | §6.7.2（链路级模型 20 射线/簇）+ Table 6.9.1-2（4 簇） | 同上 |

## 3. 几何与波形（**不变**，除仰角）

| 参数 | 取值 | 类别 | 出处 | 判断 |
|---|---|---|---|---|
| 部署 | D3 | `standard_reference` | §5.1 Table 5.1-1（p24） | 第一族已核对 |
| 高度 | 600 000 m | `standard_reference` | 同上 | 同上 |
| fc | 2.0 GHz | `standard_reference` | 同上（「around 2 GHz」）+ §5.3.4.3.1 | 同上 |
| 卫星轨道速度 | 7562.2 m/s | `standard_reference` | §5.3.4.3（p35） | 同上 |
| 地球半径 | 6 371 000 m | `standard_reference` | Annex B（p111）/ §6.3 | 同上 |
| 斜距 | 1 075 088.017 m（α=30°） | `formula_derived` | §6.6.2 式 (6.6-3)（p48） | 仰角代入 |
| FSPL | 159.0995 dB | `formula_derived` | §6.6.2 式 (6.6-2)（p48） | 仰角代入 |
| 公共多普勒 f_sat | 39 930.119129 Hz | `formula_derived` | §6.9.2（p91）；§5.3.4.3（p34–35） | 仰角代入 |
| 簇 ZOD | 90° + α = 120° | `formula_derived` | §6.9.1 式 (6.9-1)（p88） | 仰角代入 |
| M / N / df / dnu / dtau | 1024 / 128 / 15 kHz / 117.1875 Hz / 65.104167 ns | `system_design` | 波形为研究设计（第一族已登记） | **未改** |
| 分数时延 FIR | F = 49，Kaiser，β = 8 | `system_design` | 冻结生成器 `protocol/ACCEPTANCE.md` §7 | **未改** |

## 4. 链路预算（随场景更新；**不参与任何估计**）

| 参数 | 取值 | 类别 | 出处 | 判断 |
|---|---|---|---|---|
| CL（城区 NLOS，S 波段，30°） | **29.0 dB** | `standard_reference` | §6.6.2 **Table 6.6.2-2**（p50） | **已目视核对** |
| σ_SF（城区 NLOS，S 波段，30°） | **6 dB** | `standard_reference` | 同上 | **已目视核对** |
| σ_SF（城区 LOS，S 波段，30°） | **4 dB** | `standard_reference` | 同上 | **已目视核对** |
| LOS 概率（城区，30°） | **0.493** | `standard_reference` | §6.6.1 Table 6.6.1-1（p48） | **已目视核对** |
| G/T、NF、天线温度 | −36.6 dB/K（等效）、9 dB、290 K | `standard_reference` | §4.4 Table 4.4-1（p20） | 第一族已核对，**未改** |
| N0 | −174 dBm/Hz | `external_reference` | ITU-R kT0（**不是** 3GPP 的数） | 未改 |

> **键名遗留说明**：冻结生成器的 `ns_config.m` 按**固定键名** `los_probability_dense_urban_50deg`
> 读取该项；改键名会改动生成器的身份（从而作废门 G1 的逐位复现），
> 因此**键名保留、值更新为城区 30° 的 0.493**，并在 `CONFIG.json` 的 `_key_name_legacy_note` 里写明。

## 5. 估计口径与统计（**全部照抄**，不调参）

| 参数 | 取值 | 类别 | 出处 | 判断 |
|---|---|---|---|---|
| 候选格 `Q` | 340 | `formula_derived` | 由登记常数重算：17 多普勒行 × 20 时延列 | 门 G4 |
| 观测数 `P` | 238 | `formula_derived` | `round(0.7·Q)` | 门 G4 |
| 候选格速度包络 | 500 km/h | `standard_reference` | §5.2（p25）的评估速度上限之一 | 第一族已核对 |
| 外层预算 | 30 | `system_design` | 上游轮次 | 未改 |
| PC 速率 `b` | 0.01 / 1e-4 | `standard_reference` | 论文 Eq (26) / 上游轮次 | 未改 |
| PC 速率口径 `b_rel` | 0 / 1 | `research_assumption` | 上游轮次（**单位约定，不是调参**） | 未改 |
| PC 耦合 `beta` | 0.5 / 0 | `standard_reference` | 论文 Eq (26) / 上游轮次 | 未改 |
| `a` / `estep` / `mstep` | 1 / uamp / exact | `system_design` | 上游轮次 | 未改 |
| 初始化 | `alpha = ones(Q,1)` | `system_design` | 生产初始化 | 未改 |
| 评分器 | 全网格 NMSE（`nt6_score`） | `formula_derived` | 独立于任何估计器 | 未改 |
| 噪声方差 `tau` | **已知**（由信号能量导出） | `research_assumption` | 上游轮次（已登记的继承约定） | 未改 |
| 聚合口径 | 先在线性 NMSE 上平均，再 10log10 | `formula_derived` | 上游轮次 | 未改 |
| bootstrap | 9999 次、种子 391028001、逐点、无族系校正 | `system_design` | 项目登记值 | 未改 |

## 6. 种子（**全部换新**，与任何已登记区间零交集）

| 键 | 区间 | 类别 | 判断 |
|---|---|---|---|
| 信道（主） | 612022001–612022016 | `system_design` | 新前缀；与 `612012xxx`/`612013xxx`/`612014xxx`/`612614xxx` 零交集 |
| 信道（短记录） | 612023001–612023512 | `system_design` | 新前缀 |
| 信道（噪声诊断） | 612024001–612024004 | `system_design` | 新前缀 |
| 观测噪声 | 612624001 + 1000·case_index | `system_design` | 新前缀；**不复用**第一族的 612614001 |
| 观测算子 | 612624101 | `system_design` | 新前缀；**不复用**第一族的 612614101 |
| bootstrap | 391028001 | `system_design` | 项目登记的同一个值（键名带轮次后缀） |

> 交集核验：`channel_gen/protocol/SEED_REGISTRY_CHECK.csv`（冻结生成器自带的种子重叠检查）与本轮门 G13b。

## 7. **降级为「研究选择」/「解读」**的项（**继承第一族，不新增**）

| 项 | 身份 | 出处 | 说明 |
|---|---|---|---|
| UE 运动方位角 = 0° | `research_assumption` | 声明式约定 | 先于任何结果声明 |
| `μ_desired = μ_model`（方位与俯仰） | `research_assumption` | §6.9.1 式 (6.9-2) 的取值选择 | 第一族已登记 |
| 簇内射线偏移的符号分配 | `research_assumption` | TR 38.901 Table 7.5-3 未规定符号 | 第一族已登记 |
| 极化约简（圆极化发射 + 垂直线极化接收） | `research_assumption` | Table 4.4-1 NOTE 2 + NOTE 1 | 第一族已登记 |
| 逐射线多普勒投影 | `research_assumption`（**不挂标准号**） | TR 38.901 式 (7.5-25) 未逐字核实 | 第一族的降级，原样继承 |
| CDL 射线生成「遵循 38.901 §7.8」 | `research_assumption` | 38.811 全文无对 7.8 的委托 | 第一族的降级，原样继承 |
| 公共多普勒标量式用于 CDL 剖面 | **解读** | §6.9.2 的公式挂在 TDL 子条款下；§6.9.1 指向 §6.8.1 的矢量形式 | 第一族的解读，原样继承 |
| 链路预算不参与估计 | `research_assumption` | — | 本轮**不交付**链路预算表；`CONFIG.json` 里的链路预算项只为配置自洽 |

## 8. 本轮**新增**的判读（不是参数）

| 判读 | 性质 | 说明 |
|---|---|---|
| 第二族 = (S 波段, 城区 NLOS, 30°) | **标准明文的场景点** | §6.9.1（p88）给出族的定义方式；Table 6.7.2-4a（p71）给出该点的参数 |
| 第二族的 `Q`/`P` 与第一族相同 | **公式算出的结果** | 由登记常数重算（门 G4），不是抄来的 |
| 生成器套件里三条不过的检查 | **族一专属的硬编码参照** | `results/generator_checks_reconciliation.csv` 逐条重新推导 |
