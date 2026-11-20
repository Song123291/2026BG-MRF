<!-- generated: e9df0ca2aad6f0069616f4be350a791f2a4ed4cd9a0beb5cd98b7f563717a3e4 -->
<!-- source: 00_research/INDEX.json - do not edit by hand; run report_status.py -->

# 研究进度总览（RESEARCH_STATUS）

本文件由 `00_research/INDEX.json` 生成，是研究档案的**派生视图**。
所有状态以实验与关键论断为单位列出；**不使用完成百分比**。

- 档案版本: `1`
- 索引更新日期: `2026-11-20`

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

### 状态分布

- `PLANNED`: 0
- `IN_PROGRESS`: 0
- `IMPLEMENTED`: 0
- `EXECUTED`: 1
- `VERIFIED`: 3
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

### 论断级别分布

- `FACT_VERIFIED`: 6
- `CONDITIONAL`: 0
- `PRELIMINARY`: 4
- `UNVERIFIED`: 0
- `FAILED`: 0

> `FACT_VERIFIED` / `CONDITIONAL` 级别的论断必须有 `VERIFIED` 实验支撑，
> 其证据路径在 `00_research/VERIFICATION_LEDGER.md` 中可逐条打开。
> 论断级别表示**结论的成立范围**，不等于「创新点成立」。

## 4. 未决问题索引

- `OPEN_ISSUES.md` 登记条目: 16
- 明细见 `00_research/OPEN_ISSUES.md`

## 5. 阅读顺序

1. `00_research/ALGORITHM_BASELINE.md` — 当前正式算法表
2. `00_research/EXPERIMENT_REGISTRY.md` — 实验任务、状态、依赖
3. `00_research/VERIFICATION_LEDGER.md` — 已验证结论与证据路径
4. `00_research/OPEN_ISSUES.md` — 未解决问题与下一步
5. `00_research/CHANGELOG.md` — 算法/代码/参数/协议变更
