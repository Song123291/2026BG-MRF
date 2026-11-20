# 实验任务卡：NTN-CDL-B 真实场景信道实现与参数落地

| 项 | 值 |
|---|---|
| experiment_id | `EXP-20261112-NTN-SCENARIO` |
| algorithm_version | `ALG-NTN-CDL-B-CHANNEL-v1.0` |
| 原始轮次目录 | `项目迁移/experiments/NTN_SCENARIO_CHANNEL_IMPLEMENTATION_20261112` |
| 研究者指令 | `07_documents/真实场景_NTN信道与参数落地执行指令_20261112.md`（SHA256 `878e7339…`） |
| 日期 | 2026-11-12 |
| 授权级别 | CONFIRM（研究者直接下达的完整执行指令） |
| 当前状态 | **VERIFIED** |

> **登记说明**：本条目为 2026-11-13 初始化时**回溯登记**。原始轮次在 2026-11-12 独立执行，
> 其自身的验收协议 `protocol/ACCEPTANCE.md` 在批量运行**之前**冻结。
> 本档案登记的是**事后**的索引与状态归类，不修改原始轮次任何文件。

## 1. research_purpose

为算法实验提供**有真实场景依据**的 NTN 信道与参数设计（S 波段 LEO 下行、密集城区 NLOS 条件参考场景），
本轮**不**开展六算法性能比较，**不**修改 BG/MRF 先验，**不**以算法排名或二维簇视觉效果选参数。

## 2. algorithm_version

`ALG-NTN-CDL-B-CHANNEL-v1.0` — 见 `00_research/ALGORITHM_BASELINE.md`。

## 3. hypothesis

生成的簇/射线/多普勒/DD 响应满足 TR 38.811 V15.4.0 表 6.9.1-2 的逐项规定，
且缩放后的 RMS DS / ASA / ZSA 命中 TR 38.811 表 6.7.2-2a 的场景中位数。

## 4. baselines

| 对照 | 身份 | 配置来源 |
|---|---|---|
| TR 38.811 表 6.9.1-2（NTN-CDL-B 剖面） | 异源（标准） | `standard/38811-f40.pdf` SHA256 `BE9E45BB…` |
| TR 38.811 表 6.7.2-2a（场景 DS/ASA/ZSA） | 异源（标准） | 同上 PDF |

## 5. controlled_variables

| 变量 | 取值 | 固定/变动 |
|---|---|---|
| 部署 | D3，LEO 下行 | 固定 |
| 载频 | 2 GHz | 固定 |
| 高度 / 轨道速度 | 600 km / 7562.2 m/s | 固定 |
| 仰角 | 50° | 固定 |
| 终端速度 | 300 km/h（主），120 / 500 km/h（敏感点） | **变动**（3 点） |
| 簇数 × 每簇射线 | 4 × 20 | 固定 |

## 6. parameters

见 `config_snapshot.yaml`（`parameters` 段）与原始 `protocol/CONFIG.json`（每个数值带未舍入 `expr`）。

## 7. metrics

| 指标 | 定义 | 单位 | 正方向 | 归一化基准 |
|---|---|---|---|---|
| RMS DS | 簇功率加权 RMS 时延扩展 | s | — | 场景中位数 10^-7.34 s |
| RMS ASA / ZSA | 实现射线的角度 RMS 扩展 | deg | — | 10^1.48° / 10^1.44° |
| 逐簇功率偏差 | 512 条短记录上的簇功率均值偏差 | dB | 越接近 0 越好 | 表 6.9.1-2 |
| 捕获能量 | 全格能量占比 | 1 | 越大越好 | — |

## 8. statistics

- 逐项比较（表值逐值、容差见 `protocol/ACCEPTANCE.md`）；
- PDP 统计：512 条短记录；
- 独立复核器**使用与生产代码不同的表述**（RMS 用逆序求和、原始功率用逐路径求和），以免生产缺陷一路存活到交付。

## 9. expected_output

- 交付类型：`results/*.csv`（11 张表）、`figures/*.fig|pdf|png`（6 张）、`data/cases/*.mat`、`logs/*`；
- 数量由 `protocol/ACCEPTANCE.md` 冻结。

## 10. completion_criteria（可机检）

- [ ] `checks.txt` 全部编号检查 verdict = PASS（实际 40 项编号检查、55 条 PASS 记录）；
- [ ] `results/identity_tests.csv` 全部通过；
- [ ] `results/fault_probes.csv` 6 个故障夹具**全部被检出**（负控制必须失败）；
- [ ] `protocol/FROZEN_SHA256.csv` 37 行身份清单与当前 `src/` 一致；
- [ ] `protocol/SEED_REGISTRY_CHECK.csv` 显示本轮种子与既有登记**零重叠**。

## 11. risks

| 风险 | 类型 | 影响 | 缓解 |
|---|---|---|---|
| TR 38.811 §6.9.1 正文「ZODs equal to 190°」与式 (6.9-1) 及表 140° 矛盾 | 理论 | 采用值需说明 | 本轮采用 **140**（式与表一致），矛盾记入 `docs/SOURCES.md` |
| 原生 `NTN-CDL-*` 选项自 R2026a 起提供，本机 R2023b 无此接口 | 代码 | 无法直接调用 | 用 `Custom` 接口或等价逐射线实现；**不冒称**原选项复现 |
| 车体穿透损耗未隐含加入 | 物理 | 车厢内用户结论不成立 | 室外/车顶终端与车厢内用户区分声明 |

## 12. impact_on_existing

- 不作废任何既有 claim（本轮是新增信道资产）。
- 为后续 NTN 上的算法实验提供信道基线。

## 13. dependencies

- TR 38.811 V15.4.0 PDF（`experiments/BGMRF_LEO_NTN_OTFS_20261109/standard/38811-f40.pdf`）。

## 14. scope_limits

- 适用：S 波段 LEO 下行、密集城区 NLOS 条件参考场景、300 km/h 主设计点（120/500 km/h 为敏感点）。
- 不适用：车厢内用户、整段铁路 NLOS、120/500 km/h 之外的移动性设计。

## 15. authorization

- 级别：CONFIRM
- 依据：研究者指令 `07_documents/真实场景_NTN信道与参数落地执行指令_20261112.md` §1（"请直接实施本指令"）。
- 边界：指令明确"本轮先完成这件事；不开展六算法性能比较，不修改 BG/MRF 先验"。

---

## 执行记录

| 日期 | 状态 | 说明 |
|---|---|---|
| 2026-11-12 | PLANNED→…→EXECUTED | 原始轮次执行；协议先于结果冻结 |
| 2026-11-13 | EXECUTED→VERIFIED | 初始化回溯登记：核对 55/55 PASS、40 项编号检查、证据文件可打开、身份清单 37 行、种子零重叠 |

### 登记时的判定依据（可复核）

| 项 | 观察 |
|---|---|
| `checks.txt` | 55 条 `verdict : PASS`，0 条 FAIL；40 项编号检查 C01…C40 |
| 证据文件可达性 | checks.txt 引用的证据路径经逐条核对**全部存在**（`results/channel_parameters.csv`、`results/pdp_statistics.csv`、`data/cases/MAIN01.mat`、`src/ns_profile_cdl_b.m` 等） |
| 身份清单 | `protocol/FROZEN_SHA256.csv` 37 行（表头 + 36 个文件），分组 EST/STAT/XCHK/PRES/ORCH |
| 种子登记 | `protocol/SEEDS.csv` 本轮 3 条登记（612012001–16 / 612013001–512 / 612014001–4）；`SEED_REGISTRY_CHECK.csv` 对 12 条既有区间核对重叠数 0 |
| 负控制 | `faultfixtures/` 6 个故障夹具（符号错、丢路径、NaN、km/h 当 m/s、未去 CP、交换轴） |
| 环境 | MATLAB 23.2.0.2365128 (R2023b)，win64 |

### 未在本档案中复跑的部分（诚实声明）

- 本档案**未**重新执行 MATLAB 复核器 `tests/ns_recompute_checks.m`；
- VERIFIED 判定依据的是**原始轮次落盘的机器判决记录**及其证据可达性，而非本次重跑；
- 若需更强的保证，应按本协议重跑 L1–L5 并登记为新的实验 ID。
