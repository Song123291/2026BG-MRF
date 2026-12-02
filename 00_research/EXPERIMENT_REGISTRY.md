# EXPERIMENT_REGISTRY — 实验注册表

> 状态以 `00_research/INDEX.json` 的 `experiments` 段为准（**结构化索引是唯一事实源**）。
> 本文件是给人看的视图；两者不一致时以 `INDEX.json` 为准并重跑
> `python scripts/report_status.py`。
> 新实验用 `python scripts/new_experiment.py` 登记（自动追加到本文件末尾标记处）。

## 状态含义

`PLANNED` 已规划 → `IN_PROGRESS` 正在实施 → `IMPLEMENTED` 代码已实现（结果未验证）→
`EXECUTED` 已运行（证据未核验）→ `VERIFIED` 通过验收标准且证据齐备；
另有 `FAILED` / `BLOCKED` / `SUPERSEDED`。

**不得**把「计划开展」写成「正在开展」，把「代码写完」写成「实验完成」，
把「跑通」写成「已验证」，把「已验证」写成「创新点成立」。

---

## 1. 本协议管理的实验

| 实验编号 | 标题 | 状态 | 算法版本 | 授权 | 关联论断 | 任务卡 |
|---|---|---|---|---|---|---|
| `EXP-20261112-NTN-SCENARIO` | NTN-CDL-B 真实场景信道实现与参数落地 | **VERIFIED** | `ALG-NTN-CDL-B-CHANNEL-v1.0` | CONFIRM | CLM-NTN-001, CLM-NTN-002, CLM-NTN-003, CLM-NTN-004 | [card](runs/EXP-20261112-NTN-SCENARIO/card.md) |
| `EXP-20261112-MRF-GAIN-MECH` | MRF 收益机制受控对照实验（六臂） | **EXECUTED** | `ALG-MRF-GAIN-MECH-v1.0` | CONFIRM | CLM-MECH-001, CLM-MECH-002, CLM-MECH-003, CLM-MECH-004 | [card](runs/EXP-20261112-MRF-GAIN-MECH/card.md) |
| `EXP-20261120-NTN-SIX-ARM` | NTN 真实场景信道上的六臂先验比较（已补偿观测口径） | **VERIFIED** | `ALG-SIXARM-REPAIRED-v1.0` | CONFIRM | CLM-NTN-005 | [card](runs/EXP-20261120-NTN-SIX-ARM/card.md) |
| `EXP-20261120-NTN-SIX-ARM-CURVE` | NTN 真实场景信道上的六臂先验比较（**扩展 SNR 曲线 0:5:30 dB**） | **VERIFIED** | `ALG-SIXARM-REPAIRED-v1.0` | CONFIRM | CLM-NTN-006 | [card](runs/EXP-20261120-NTN-SIX-ARM-CURVE/card.md) |

### 依赖关系

| 实验 | 依赖 | 被依赖 |
|---|---|---|
| `EXP-20261112-NTN-SCENARIO` | TR 38.811 V15.4.0 / TR 38.901 V14.0.0 PDF | 无（后续 NTN 上的算法实验将依赖它） |
| `EXP-20261112-MRF-GAIN-MECH` | Zhang et al. ICCS 2018（动机）；项目 `tud_bp` | 无 |
| `EXP-20261120-NTN-SIX-ARM` | `EXP-20261112-NTN-SCENARIO`（VERIFIED）的 40 条信道与种子；`ALG-SIXARM-REPAIRED-v1.0` 的实现身份；TR 38.811 / 38.901（候选格集合上界） | 无（它是**扩展轮**的下游） |
| `EXP-20261120-NTN-SIX-ARM-CURVE` | `EXP-20261120-NTN-SIX-ARM`（代码、观测口径与冻结件）、`EXP-20261112-NTN-SCENARIO`（信道数据） | 无 |

### 结果索引

| 实验 | 原始结果 | 验证记录 | 统计输出 |
|---|---|---|---|
| `EXP-20261112-NTN-SCENARIO` | `项目迁移/experiments/NTN_SCENARIO_CHANNEL_IMPLEMENTATION_20261112/results/*.csv`（11 张表） | 同目录 `checks.txt`（40 项编号检查 / 55 条 PASS） | `results/pdp_statistics.csv`、`results/per_case_checks.csv` |
| `EXP-20261112-MRF-GAIN-MECH` | `04_experiments/executed/MRF_GAIN_MECHANISM_20261112/results_full/samples.csv`（4032 行）、`paired_gains.csv`（210 行） | **无独立复核判决文件**（见 OI-003） | `results_full/feature_summary.csv`、`secondary_profile_gains.csv` |
| `EXP-20261120-NTN-SIX-ARM` | `00_research/runs/EXP-20261120-NTN-SIX-ARM/results/per_case_all.csv`（720 行）、`summary_by_snr.csv`（18）、`gains_by_snr.csv`（15）、`cost_by_snr.csv`（18） | 同目录 `checks.txt`（**11/11 PASS**） | 同目录 `report/RESULTS_ZH.md`（数字全部从交付表读出） |
| `EXP-20261120-NTN-SIX-ARM-CURVE` | `00_research/runs/EXP-20261120-NTN-SIX-ARM-CURVE/results/per_case_all.csv`（1680 行）、`summary_by_snr.csv`（42）、`gains_by_snr.csv`（35）、`cost_by_snr.csv`（42） | 同目录 `checks.txt`（**11/11 PASS**） | 同目录 `report/RESULTS_ZH.md` |
| `EXP-20261120-NTN-SIX-ARM-CURVE`（图件） | 同目录 `figures/nmse_vs_snr_six_algorithms_ntn.png|pdf|fig`、`paired_gain_vs_snr_ntn.png|pdf|fig` | 同目录 `data/*_source.csv`（图的输入，可独立重算） | 2026-11-20 |

---

## 2. 历史轮次（**未**纳入本协议的状态机）

> 这些轮次在 2026-11-13 初始化时**尚未**按本协议登记。
> 按证据充分程度分类如下；**分类不等于**已验证 —— 它们的状态一律为「未按本协议验证」。

**统计口径**：`项目迁移/experiments/` 下 **176** 个轮次目录（不含 `_` 前缀的私有目录与 `results`）。
判据是**产物结构**，不是文档里的自述。

| 证据层级 | 结构特征 | 轮次数 | 可否在本协议下判定 |
|---|---|---:|---|
| **A** | `checks.txt` + `protocol/FROZEN_SHA256.csv` + `parameters.csv` + `src/` | **1** | 可以（`NTN_SCENARIO_CHANNEL_IMPLEMENTATION_20261112`，已登记为 VERIFIED） |
| **B** | `checks.txt` + `src/` + `results/`（无身份清单/参数表） | **1** | 需补身份清单与参数表才可判定（`JOINT_DD_SIX_ARM_20261111`） |
| **C** | `src/` + `results/`（无判决文件、无身份清单） | **97** | 不可：缺机器判决记录与冻结身份 |
| **D** | 仅 `results/` | **1** | 不可 |
| **E** | 无上述结构化产物（仅报告/日志/图件） | **76** | 不可：只能作为**历史叙述**，不作为证据 |

**结论**：176 个历史轮次中，只有 **1** 个具备本协议要求的完整证据结构。
其余轮次的结论目前**只有文档自述，没有可复核的证据链**，
因此**不得**在任何对外材料中把它们写成「已验证」。
迁移优先级见 `00_research/OPEN_ISSUES.md` 的 `OI-001`。

### 目录指引

| 用途 | 路径 |
|---|---|
| 生产权威程序 | `项目迁移/current_program_r2/` |
| 全部历史轮次 | `项目迁移/experiments/`（176 个） |
| 根目录独立轮次 | `04_experiments/executed/`（已执行）、`04_experiments/active/`（未按协议复核）、`04_experiments/superseded/`（已被取代） |
| 独立信道轮次 | `02_channels/synthetic/*/`（按模型族，不再按日期） |
| 研究档案 | `00_research/`（本目录） |

---

## 3. 登记规范

- 实验 ID：`EXP-YYYYMMDD-NN` 或 `EXP-<短名>`，全局唯一；
- 每次登记必须附：任务卡、配置快照（含 `config_hash`）、状态历史、证据路径；
- 状态推进必须合法（迁移表见 `references/state-machine.md`），
  由 `python scripts/check_state_transitions.py` 机检；
- 提升到 `VERIFIED` 必须具备七件套证据，缺一不可。

<!-- new-experiments -->
| `EXP-20261128-MD-EXP001-REPAIR` | MD-EXP-001 的 P1 整改收口：按原判据重判旧轮 + 修复实现 + 单核正式执行 | **EXECUTED** | `ALG-MD-EXP001-REPAIR-v1.0` | CONFIRM | （原判据 33 项中 31 项通过；E3-G1 与 E4-G2 与内存资源门如实记 FAIL） | [card](runs/EXP-20261128-MD-EXP001-REPAIR/card.md) |

| `EXP-20261126-NTN-MRF-ATTRIB` | BG+MRF 在 NTN 上的增益归因：邻接耦合 / 边际先验 / 推断引擎的三因子可加分解 | PLANNED | `ALG-SIXARM-REPAIRED-v1.0` | CONFIRM | 把 NTN 六臂头条 +7.05 dB 分解为邻接耦合、边际先验与推断引擎三条可加路径，并在分数真值世界上给出「结构先验何时有净贡献」的规则 |
| `EXP-20261125-NTN-DELAY-DRIFT` | 帧内时延漂移的模型验证与影响量化（NTN-CDL-B 族，Urban NLOS @30°） | **VERIFIED** | `ALG-NTN-CDL-B-CHANNEL-v1.0` | CONFIRM | CLM-NTN-013, CLM-NTN-014, CLM-NTN-015 | [card](runs/EXP-20261125-NTN-DELAY-DRIFT/card.md) |
| `EXP-20261120-NTN-SIX-ARM` | NTN 真实场景信道上的六臂先验比较（已补偿观测口径） | PLANNED | `ALG-SIXARM-REPAIRED-v1.0` | CONFIRM | 在真实场景 NTN-CDL-B 信道上（观测口径已锁定为已补偿），比较六种先验驱动的稀疏信道估计器，判定既有六臂排序在真实场景信道上是否成立 |
