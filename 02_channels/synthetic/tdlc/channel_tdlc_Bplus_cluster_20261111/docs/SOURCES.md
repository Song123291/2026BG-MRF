# 本轮的规范来源（页码为印刷页；PDF 页 = 印刷页 + 1）

## ETSI TR 38.901 V18.0.0 (2024-05)

- 只读 PDF：`<WORKTREE>/项目迁移/experiments/BGMRF_COMPRESSED_CLUSTER_STUDY_20261027/protocol/refs/tr_138901v180000p.pdf`
- SHA-256：`983c5c4028f64fc41012ce4c8d20db91184e3cb80962f07d3b56615c9de7daaa`
- 抽取的表（只读引用）：`<WORKTREE>/channel_tdlc_physical_expansion_20261010/tables`
  （`ray_tdlc_table.csv`、`ray_cdlc_table.csv`、`ray_offset_table.csv`，见该目录 PROVENANCE.md）

| 表/条款 | 内容 | 印刷页（PDF 页 = 印刷页 + 1） |
|---|---|---|
| 表 7.5-3 | 簇内射线角偏移（10 个幅度，各取正负） | 37 |
| 表 7.5-6 Part-1 | UMi-Street-Canyon 与 UMa 的场景参数，含 **Cluster DS c_DS**：UMi NLOS = 11 ns；UMa NLOS = max(0.25, 6.5622 − 3.4084·log₁₀ fc) ns ⇒ **20 GHz 时取下限 0.25 ns** | 43 |
| §7.5.2 Step 8，式 (7.5-26) | **最强两个簇**的射线分成三个子簇，时延偏移 0 / 1.28 c_DS / 2.56 c_DS | 40 |
| 表 7.5-5 | 子簇的射线映射 R1={1..8,19,20}、R2={9..12,17,18}、R3={13..16}；功率 10/20、6/20、4/20；时延偏移 0、1.28 c_DS、2.56 c_DS | 40 |
| 同页正文 | "When intra-cluster delay spread is unspecified (i.e., N/A) the value **3.91 ns** is used" | 40 |
| 式 (7.5-25) | 逐径多普勒 ν = (r^rx·v)/λ，r^rx = [sinZOA·cosAOA; sinZOA·sinAOA; cosZOA] | 40 |
| **§7.6.2** | "Large bandwidth and large antenna array"，适用条件：**B > c/D Hz**（D 为最大天线孔径） | 48 |
| §7.6.2.2 | "Modelling of intra-cluster angular and delay spreads"：偏移角 unif(−2,2)（式 7.6-5，每簇每射线独立）；相对时延 unif(0, 2 c_DS) 且减去簇内最小值（**不用** (7.5-26) 的子簇映射）；射线功率按式 (7.6-6) 的**联合时延–角度权重**归一化 | 50 |
| 式 (7.6-8) | 每簇射线数 M = min{max(M_t, M_AOD, M_ZOD, 20), M_max}，M_t = 4 k c_DS B/(λ D_h)，k = 0.5 | 50 |
| 表 7.7.1-3 | CDL-C 的 24 个簇：归一化时延、功率、AOD/AOA/ZOD/ZOA、cASA=15°、cZSA=7°、XPR | 46 |
| 表 7.7.2-3 | TDL-C 的 24 项：归一化时延与功率 | 44 |
| **§7.7.3，式 (7.7-1)** | **Scaling of delays**：τ_scaled = τ_model · ( DS_desired / RMS(τ_model) )。**核实：表 7.7.2-3 的归一化时延的功率加权 RMS = 0.999995822 ≈ 1** ⇒ 分母为 1 ⇒ `τ_model × DS` 与 (7.7-1) 数值等价 | 76 |
| 表 7.7.3-2 | 场景特定的 RMS 时延扩展示例（"for information only"）：UMa 28 GHz normal-delay 266 ns、long-delay 841 ns | 77 |

## ETSI TR 38.811 V15.4.0 (2020-09)

- 只读 PDF：`<WORKTREE>/项目迁移/experiments/BGMRF_LEO_NTN_OTFS_20261109/standard/38811-f40.pdf`

| 用到的内容 | 条款 | 印刷页 | 原文要点 |
|---|---|---|---|
| 参考 NTN 部署场景表 | §5.1 表 5.1-1 | 24 | **D3 = "Non-GEO down to 600 km"、载波 "Around 2 GHz for both DL and UL (S band)"；D4 = "Non-GEO down to 600 km"、载波 "Around 20 GHz for DL / Around 30 GHz for UL (Ka band)"；D1 = GEO at 35 786 km + Ka 波段**（D1 是 GEO，不可与本轮的 600 km + 20 GHz 混用）** |
| NTN 终端速度 | §5.2 "NTN terminal Speed" | 24 | "For evaluation purposes, the selected maximum values are: 1000 km/h (e.g. aircraft); **500 km/h (e.g. high speed trains)**" |
| 轨道速度 | §5.3.4.3 | 35 | "For all Non GSO cases, the satellite speeds are the following: **At 600 km : V = 7.5622 km.s-1**"（同条款另有更粗的最坏情况 7.5 km/s） |
| 地球半径 | §6.5 | 24 前后 | "The Earth is approximated as a true sphere with radius of **6371 km**" |
| 公共卫星多普勒 | §6.9.2 | 91 | `f_d,shift = (v_sat/c) × ( R/(R+h)·cos α_model ) × f_c`；"This additional Doppler shift should be applied to **all taps** of the TDL model"；"The satellite speed, satellite elevation angle and UE speed should be considered to be constant during the simulation duration, if limited to few TTIs" |

## 只读参考实现（本轮只参考，不修改）

`项目迁移/experiments/BGMRF_LEO_NTN_OTFS_20261109/src/`：
`wv_ntn_config.m`（几何、公共频移）、`wv_ntn_compensate.m`（接收端补偿，按绝对时间、不按帧重置）、
`wv_ntn_propagate.m`（公共频移的施加点）。
