# 本轮的规范来源（页码为印刷页码；PDF 页与印刷页一致，已逐页核对）

## ETSI TR 38.811 V15.4.0 (2020-09)

- 只读 PDF：`<WORKTREE>/项目迁移/experiments/BGMRF_LEO_NTN_OTFS_20261109/standard/38811-f40.pdf`
- 正文抽取：`38811-f40_paragraphs.txt`（同目录），表格抽取：`38811-f40_tables.txt`
- 只读参考实现：`src/wv_ntn_config.m`（几何与公共频移）、`src/wv_ntn_compensate.m`（补偿）、
  `src/wv_ntn_propagate.m`（公共频移的施加点）

| 用到的内容 | 条款 | 印刷页 | 原文要点 |
|---|---|---|---|
| 参考 NTN 部署场景表 | §5.1 表 5.1-1 | 24 | **D3 = "Non-GEO down to 600 km"、载波 "Around 2 GHz for both DL and UL (S band)"；D4 = "Non-GEO down to 600 km"、载波 "Around 20 GHz for DL / Around 30 GHz for UL (Ka band)"；D1 = GEO at 35 786 km（Ka 波段，但它是 GEO）** |
| NTN 终端速度 | §5.2 "NTN terminal Speed" | 24 | "For evaluation purposes, the selected maximum values are: 1000 km/h (e.g. aircraft); **500 km/h (e.g. high speed trains)**" |
| 多普勒评估方法与轨道速度 | §5.3.4.3 | 34–35 | "For all Non GSO cases, the satellite speeds are the following: **At 600 km : V = 7.5622 km.s-1**"；同条款另有 "the speed of the satellite in circular orbit is 7.5622 km.s-1"；§5.3.4.3.1 "Case at 2 GHz"、§5.3.4.3.2 "Case in Ka band: Downlink at 20 GHz"（后者用 1000 km/h 的 UE 评估） |
| 地球半径 6371 km | §6.5 | 24 前后 | "The Earth is approximated as a true sphere with radius of 6371 km" |
| **公共卫星多普勒** | **§6.9.2 "TDL models"** | **91** | `f_d,shift = (v_sat/c) × ( R/(R+h) × cos α_model ) × f_c`；"This additional Doppler shift should be applied to **all taps** of the TDL model"；"The satellite speed, satellite elevation angle and UE speed should be considered to be constant during the simulation duration, if limited to few TTIs" |

**公式的原文形式**（TR 38.811 V15.4.0, §6.9.2, page 91，PDF 第 91 页，已光栅化逐字核对）：

```
f_{d,shift} = (v_sat / c) × ( R/(R+h) · cos α_model ) × f_c
```

## ETSI TR 38.901 V18.0.0 (2024-05)

- 只读 PDF：`<WORKTREE>/项目迁移/experiments/BGMRF_COMPRESSED_CLUSTER_STUDY_20261027/protocol/refs/tr_138901v180000p.pdf`
- PDF SHA-256：`983c5c4028f64fc41012ce4c8d20db91184e3cb80962f07d3b56615c9de7daaa`
- 抽取的表（本轮只读引用）：
  `<WORKTREE>/channel_tdlc_physical_expansion_20261010/tables`（见该目录 PROVENANCE.md）

| 表/条款 | 内容 | 印刷页（PDF 页 = 印刷页 + 1） |
|---|---|---|
| 表 7.5-3 | 簇内射线角偏移（10 个幅度，各取正负） | 见 PROVENANCE.md |
| 表 7.7.1-3 | CDL-C 的 24 个簇：归一化时延、功率、AOD/AOA/ZOD/ZOA、cASA=15°、cZSA=7°、XPR | 同上 |
| 表 7.7.2-3 | TDL-C 的 24 项抽头：归一化时延与功率 | 同上 |
| §7.7.1 Step 1，式 (7.7-0a) | α_{n,m,AOA} = α_{n,AOA} + cASA·α_m | 同上 |
| §7.7.1 Step 2 | 簇内射线角度随机配对 | 同上 |
| §7.7.1 Step 4 | 簇按 weaker cluster 处理，**无簇内时延展宽** | 同上 |
| §7.7.3 式 (7.7-1) | 时延缩放 τ_scaled = τ_model · DS | 同上 |
| §7.5 式 (7.5-22)/(7.5-23)/(7.5-25)、Step 10 | 每射线功率、r^rx、逐径多普勒、初相位 | 同上 |
| §7.7.5.1 注 / §7.5 式 (7.5-18) 后 | 方位角 wrap 到 [−180,180)；天顶角反射 360−θ | 同上 |

**本轮新查到的关键点**：表 7.7.1-3 的 CDL-C 是 **24 个簇**，其归一化时延与功率
**与表 7.7.2-3 的 24 个 TDL-C 抽头逐项完全一致** ⇒ 簇 n ↔ 抽头 n 一一对应，
角度直接挂在同索引的抽头上（核验器逐项比对，最大差 0）。
