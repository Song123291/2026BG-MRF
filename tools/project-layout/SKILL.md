---
name: project-layout
description: >-
  项目目录治理——内容分类落位、状态标记、索引维护、兼容联接纪律。
  Triggers: 新建目录、放到哪里、归档、归类、分类、索引、index、LAYOUT、
  目录整理、重整、搬家、迁移、落位、清理、隔离区、quarantine、
  重复文件、重复副本、哈希报告、引用关系、联接、junction、
  新轮次放哪、跑完的数据放哪、更新索引、status、ACTIVE、SUPERSEDED、SCRATCH。
allowed-tools: Read, Write, Edit, Glob, Grep, Bash
---

# 项目目录治理（落位 · 状态 · 索引）

## 0. 定位

本 Skill 管的是**东西放在哪里、算什么状态、索引怎么更新**。

它不判断科学结论，不改算法公式，不替研究者决定哪条结论成立——
那是 `research-algorithm-lifecycle` 的事。

> **可复现的证据优先于整洁的外观。**
> 移动一个目录之前，先问：谁按绝对路径引用它？契约记的是哪条路径？
> 答不上来，就先建联接，不要改源码。

## 1. 目录树（唯一权威落位表）

```
<WORKTREE>\
├─ 00_research/          研究档案（唯一事实源）
│  ├─ ALGORITHM_BASELINE.md / EXPERIMENT_REGISTRY.md
│  ├─ VERIFICATION_LEDGER.md / OPEN_ISSUES.md / INDEX.json
│  ├─ runs/<EXP-ID>/     每个实验一轮，七件套证据
│  ├─ inventory/         只读清单、重复哈希报告、引用关系表
│  └─ layout/            联接台账、分类表、迁移台账
├─ 01_algorithms/        算法：主包 + 版本 + 环境
├─ 02_channels/          信道：按模型族分，不按日期分
│  ├─ synthetic/{tdlc,integer_grid,fractional_grid,doppler}/
│  ├─ physical/ntn_cdl_b/
│  ├─ standards/ generators/ configs/ data/
│  ├─ figures/ previews/ tools/
│  └─ channel_index.csv
├─ 03_data/              数据主体：raw/processed/fixtures/seeds
├─ 04_experiments/       未登记轮次：active/executed/superseded/
├─ 05_results/           对外结果：topics/figures/previews/reports/tables
├─ 06_references/        标准原文 / 论文 / 抽取文本 / 阅读笔记
├─ 07_documents/         开题、指令、研究建议
├─ 08_tools/             项目运维脚本（.ps1）
├─ 90_archive/           被取代的版本与历史验证
├─ 99_quarantine/        待确认删除区（**只进不出，确认后才删**）
└─ 项目迁移/             锚定项，不移动、不改名（见 §4）
```

## 2. 六种状态（每个 bundle 必标其一）

| 状态 | 含义 | 可否删除 |
|---|---|---|
| `ACTIVE` | 当前在用 | 否 |
| `REPRODUCIBLE` | 能复现，但不在主线上 | 否 |
| `REFERENCE_ONLY` | 仅供查阅 | 否 |
| `SUPERSEDED` | 已被新版本取代 | 归档，勿删 |
| `SCRATCH` | 临时产物 | 可清，但先确认无引用 |
| `UNKNOWN` | 尚未判断 | **禁止删除** |

`UNKNOWN` 是默认值。**没查清楚就标 UNKNOWN，不要猜成 SCRATCH。**

## 3. 落位规则

| 产物 | 落位 |
|---|---|
| 算法实现 / 包 / 环境 | `01_algorithms/`（版本用目录名或 zip 名区分，**不留同名两份**） |
| 信道生成器 / 参数 / 图 | `02_channels/<模型族>/` |
| 原始与处理后数据、种子、夹具 | `03_data/` |
| 新实验轮次 | `04_experiments/<ROUND_ID>/` |
| 对外交付表、图、报告 | `05_results/` |
| 标准与论文 | `06_references/` |
| 指令、方案、说明文档 | `07_documents/` |
| 临时脚本、调试产物 | `99_quarantine/`（先归类，确认后再删） |

**落位之后必须做的三件事**：
1. 在对应的 `*_index.csv` 里登记一行（状态、来源路径、SHA）；
2. 若该 bundle 改变了自己的路径，回填档案 `research/INDEX.json` 的引用；
3. 新增路径若被既有代码用绝对路径引用 ⇒ 在旧位置建联接（§4）。

## 4. 兼容联接纪律（项目铁律）

历史轮次的 `source_sha256.csv` 记的是**绝对路径**，`checks.txt` 也按绝对路径取证。
直接搬目录 = 契约作废；批量改源码路径 = 推翻全部冻结值。

**因此：搬走 + 原地留联接，绝不改源码里的绝对路径。**

| 原件类型 | 联接方式 | 命令 |
|---|---|---|
| 目录 | Junction | `New-Item -ItemType Junction -Path <旧> -Target <新>` |
| 文件 | Hard Link | `New-Item -ItemType HardLink -Path <旧> -Target <新>` |

判定"要不要留联接"：全树扫描 `2026BG+MRF[/\\]<名字>`，命中即留。
扫描脚本：`scripts/apply_layout.py scan`（结果落在 `.reorg/refscan.json`）。

**联接是过渡态**：等引用它的历史轮次退役后，可连同旧路径一起删。
台账在 `00_research/layout/compat_junctions.csv`。

**退役条件**：`OI-001` 的 176 个历史轮次退役前**保留全部联接**；
之后统一清理，并**重新建立新的全量契约基线**。

## 4b. 契约复验的口径

整理一个树之后要回答的不是「失败能不能清零」，而是**「整理有没有改变任何契约」**。

判定口径固定为四行：

```text
目录整理审查：PASS
整理前后契约差异：0
当前研究档案校验：PASS
历史契约遗留问题：OPEN
```

**复验器必须按表头选路径列**，不能取「行内第一个绝对路径」：
像 `directory,absolute_path,sha256,bytes` 这种清单，第一列是**目录**，
按位置取列会去哈希一个目录，报出成百上千条假失败。
无表头时才退化为「选指向现存文件的候选」。
改复验器必须配回归测试，且测试要能证明它**对旧规则会失败**
（见 `scripts/selftest_verify_contracts.py --against-old`）。

**历史遗留问题登记而不修复**：
不把失败改成 PASS，不删除或改写旧的 `source_sha256.csv`，
不为消除失败而补造缺失文件。逐条明细登记在
`00_research/layout/historical_contract_issues.csv`，并在
`OPEN_ISSUES.md` 里立条目。

## 5. 索引与更新机制

五个索引由 `scripts/update_indexes.py` 从**磁盘实际状态**生成，不手写：

```powershell
python .claude\skills\project-layout\scripts\update_indexes.py --root <WORKTREE>
```

索引一行 = 一个 bundle（一轮、一个包、一篇论文），不是一行一个文件。
状态与备注在 `index_status.csv` 里人工维护，脚本只做合并与计量。

| 索引 | 内容 |
|---|---|
| `01_algorithms/algorithm_index.csv` | 算法包、算法入口、版本关系 |
| `02_channels/channel_index.csv` | 信道模型族与生成配置 |
| `03_data/data_index.csv` | 数据集、种子、夹具 |
| `04_experiments/experiment_index.csv` | 轮次与状态 |
| `05_results/result_index.csv` | 对外结果与图件 |
| `06_references/REFERENCE_INDEX.csv` | 标准、论文、抽取文本 |

每行字段：`id, name, class, path, files, bytes, status, entry_point,
source_path_before_reorg, manifest_sha256, notes, updated`。

`source_path_before_reorg` 取自移动台账，所以**任何 bundle 都不丢来历**。

## 6. 轮次落位（新数据往哪放）

项目里有**两类轮次**，落位不同：

| 轮次 | 落位 | 谁建 |
|---|---|---|
| **已登记实验**（有 EXP-ID、进了档案状态机） | `00_research/runs/<EXP-ID>/` | `new_experiment.py`（研究算法全生命周期 Skill） |
| **未登记的历史轮次** | `04_experiments/active/`（状态 UNKNOWN） | 手工 |
| 已登记且已执行 | `04_experiments/executed/` | 手工 |
| 已被新版取代 | `04_experiments/superseded/` | 手工 |
| 已登记且已验证 | `00_research/runs/`（不另存副本） | — |

`04_experiments/` 的子目录按**档案状态**分，不按日期分。
未按协议复核的历史轮次一律标 `UNKNOWN`（见 `OPEN_ISSUES.md` OI-001），
**不得**因为"看起来旧"就标 SUPERSEDED。

已登记轮次的目录结构（`new_experiment.py` 建）：

```
<EXP-ID>/
├─ card.md                任务卡（判据、指标、对照在此冻结）
├─ config_snapshot.yaml   本次到底跑的是什么
├─ source_sha256.csv      源文件身份
├─ raw/ processed/ results/ figures/ logs/
├─ src/ tools/ report/
└─ checks.txt             独立复核判决
```

**例外**：若新轮次将成为 `EXP-20261120-NTN-SIX-ARM` 的依赖，
`nt6_find_experiments` 是按内容在**名为 `experiments` 的目录**里找的，
它不会去 `04_experiments/` 找 —— 那类轮次必须落在 `项目迁移/experiments/<ROUND_ID>/`，
或先改 `nt6_find_experiments`。

## 7. 铁律

1. **不删未判定的**：`UNKNOWN` 一律禁止删除；`99_quarantine/` 是待确认区，不是垃圾桶。
2. **不改冻结源码路径**：要改位置就建联接（§4）。
3. **先登记后移动**：分类表（`layout_map.csv`）先行，移动台账（`move_ledger.csv`)留痕。
4. **保留证据链**：`checks.txt`、`source_sha256.csv`、`config_snapshot.yaml`、
   任务卡、结果表**一律不删**，哪怕轮次已 `SUPERSEDED`。
5. **锚定项不搬**：`项目迁移/`（C 盘联接目标 + 冻结件 + 六臂实验依赖）、
   `.btsgm_venv`（含绝对路径的虚拟环境）、`.claude/`、`.agents/` 保持原位。
6. **六种状态之外不新增**：需要第七种状态时，先改本 Skill，再改索引。

## 8. 常用命令

```powershell
# 只读清单（文件、大小、哈希、重复组、目录汇总）
python .claude\skills\project-layout\scripts\inventory.py --root <WORKTREE>

# 重复副本定位（按大小分组后只哈希候选）
python .claude\skills\project-layout\scripts\find_duplicates.py --root <WORKTREE> --csv 00_research\inventory\duplicate_report.csv

# 绝对路径引用扫描（决定联接点位）
python .claude\skills\project-layout\scripts\apply_layout.py --root <WORKTREE> --map .claude\skills\project-layout\layout_map.csv scan

# 档案引用关系表
python .claude\skills\project-layout\scripts\extract_refs.py --root <WORKTREE>

# 冻结契约复验（移动后必须与整理前一致）
python .claude\skills\project-layout\scripts\verify_contracts.py --root <WORKTREE>

# 复验器自测（含 --against-old：旧规则必须让测试失败）
python .claude\skills\project-layout\scripts\selftest_verify_contracts.py
python .claude\skills\project-layout\scripts\selftest_verify_contracts.py --against-old

# 整理前后契约逐条对账（"整理前后契约差异" 的证据）
python .claude\skills\project-layout\scripts\diff_contract_rounds.py --before 00_research\layout\contracts_before.csv --after 00_research\layout\contracts_after.csv

# 历史契约遗留问题登记（登记而不修复）
python .claude\skills\project-layout\scripts\build_issue_register.py --root <WORKTREE>

# 重建五个索引
python .claude\skills\project-layout\scripts\update_indexes.py --root <WORKTREE>

# 改写档案路径字面量（先 dry-run 看替换计数，再 --apply）
python .claude\skills\project-layout\scripts\update_refs.py --root <WORKTREE> --pairs .claude\skills\project-layout\ref_replacements.csv
```

目录地图见 [`LAYOUT.md`](../../LAYOUT.md)。

## 9. 相关

- `research-algorithm-lifecycle` —— 实验状态机、七件套证据、档案更新（**状态语义以它为准**）
- `round-protocol` —— 冻结清单、身份哈希、交付清单
- `numeric-claim` —— 数字的证据等级与口径
