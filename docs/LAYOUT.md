﻿﻿﻿﻿﻿# 项目目录地图（LAYOUT）

> 生成日期：2026-11-20　|　治理规则见 [`.claude/skills/project-layout/SKILL.md`](.claude/skills/project-layout/SKILL.md)
> 本文件是**给人看的入口**；机器可读索引在各目录的 `*_index.csv`，台账在 [`00_research/layout/`](00_research/layout/)。

## 1. 树

```
<WORKTREE>\
├─ 00_research/        研究档案（唯一事实源）
│  ├─ INDEX.json       结构化索引（状态以它为准）
│  ├─ ALGORITHM_BASELINE.md / EXPERIMENT_REGISTRY.md / VERIFICATION_LEDGER.md
│  ├─ OPEN_ISSUES.md / CHANGELOG.md / PARAMETER_REGISTRY.yaml / RESEARCH_STATUS.md
│  ├─ runs/            已登记实验的证据（new_experiment.py 建）
│  ├─ inventory/       只读清单、引用关系表
│  └─ layout/          分类表、移动台账、联接台账、契约前后对照
├─ 01_algorithms/      算法包与版本　→ algorithm_index.csv
├─ 02_channels/        信道（按模型族）→ channel_index.csv
│  ├─ synthetic/{tdlc,integer_grid,fractional_grid,doppler}/
│  ├─ physical/ntn_cdl_b/　generators/　configs/　data/
│  └─ figures/　previews/　tools/
├─ 03_data/            数据主体　→ data_index.csv
│  ├─ raw/　processed/　fixtures/　seeds/
├─ 04_experiments/     未登记轮次，按状态分　→ experiment_index.csv
│  ├─ active/　executed/　verified/　superseded/
├─ 05_results/         对外结果　→ result_index.csv
│  ├─ topics/　figures/　previews/　tables/　reports/
├─ 06_references/      标准与文献　→ REFERENCE_INDEX.csv
│  ├─ papers/（PDF + extracted_text/）
│  ├─ standards/3gpp_tr38811_38901/（TR 38.811 f40 + TR 38.901 e00/e30 原文与抽取产物）
│  ├─ tables/　reading_notes/　reference_algorithms/　extracted_text/
├─ 07_documents/       开题报告、开题答辩 PPT、指令与研究建议
├─ 08_tools/           项目运维脚本（.ps1）
├─ 90_archive/         被取代版本与历史验证
├─ 99_quarantine/      待确认删除区（**只进不出，确认后才删**）
└─ 项目迁移/            锚定项，见 §4
```

## 2. 六种状态

`ACTIVE` 在用 ／ `REPRODUCIBLE` 可复现但非主线 ／ `REFERENCE_ONLY` 仅供查阅 ／
`SUPERSEDED` 已被取代（归档勿删） ／ `SCRATCH` 临时 ／ `UNKNOWN` 未判定（**禁止删除**）。

未按协议复核的历史轮次一律 `UNKNOWN`（见 `OPEN_ISSUES.md` OI-001）。

## 3. 兼容联接（48 条）

根目录下的**联接不是垃圾，是契约**。历史轮次的 `source_sha256.csv` 记的是绝对路径，
脚本里也写死了自己的目录；搬走目录而不留联接，等于推翻冻结哈希。

| 原件 | 联接方式 | 条数 |
|---|---|---|
| 目录 | Junction | 44 |
| 文件 | Hard Link | 4 |

全部清单：[`00_research/layout/junctions.csv`](00_research/layout/junctions.csv)。

**退役条件**：在 `OI-001` 的 176 个历史轮次退役前，**继续保留全部 48 条**。
等这些轮次处理完，再统一清理联接，并**重新建立新的全量契约基线**——
否则清理会掩盖「契约是否仍然成立」这个问题。

## 4. 锚定项（不移动、不改名）

| 路径 | 为什么不能动 |
|---|---|
| `项目迁移/` | ① `<USER>\Desktop\<WORKTREE>` 是指向它的 Junction（全项目约 8 万处硬编码 C 盘绝对路径靠它保命）；② `EXP-20261120-NTN-SIX-ARM` 的 `nt6_find_experiments` 按内容在名为 `experiments` 的目录里找依赖轮次；③ 冻结契约与生产件 `current_program_r2` 在其中 |
| `.btsgm_venv/` | 虚拟环境内含绝对路径，移动即失效 |
| `.claude/`、`.agents/` | Skill 与工装配置 |
| `_channel_summary_tools/` | 内含 site-packages 的 Python 环境 |
| `_c3750conv` | 指向 `项目迁移/experiments` 的既有联接 |

## 4b. 2026-11-30 真实移动与共享文献库

用户明确要求“真正的文件整理与移动，不能只建立软连接/指向连接”。本轮执行：

- 根目录真实散落目录 `_channel_summary_tools/`、`_lit_scratch_20261126/`、
  `_lit_tools_20261126/` 已**真实移动**到 `99_quarantine/` 对应同名目录；
  原根目录名保留为 Junction，仅作历史绝对路径兼容，不再承载实体文件。
- E 盘 `<PRIOR_ROOT>_literature/` 的 53 个既有文件已**真实复制**到
  `SHARED_LITERATURE/`，逐文件 SHA256 见
  `SHARED_LITERATURE/MOVE_LEDGER_E_TO_D_20261130.csv`。
- 新增/历史散落 PDF 已按统一编号真实入库到 `SHARED_LITERATURE/01_论文原文/`；
  同 SHA256 的重复副本已删除，见 `DEDUP_LOG_20261130.csv`。
- 两项目共享库总规划：`SHARED_LITERATURE/SHARED_LITERATURE/文献总规划_启发冲突融合.md`；
  索引：`SHARED_LITERATURE/LITERATURE_INDEX.csv`。
- 空目录不直接删除：已登记到 `00_research/layout/empty_directory_register_20261130.csv`，
  实验骨架/规划占位/缓存全部标 KEEP，避免破坏轮次目录结构或历史契约。


### 2026-11-30 共享库整理后的契约复验补记

本轮真实移动与共享库建立后复验 17,839 条历史契约：PASS 17,738、FAIL 101
（HASH_MISMATCH 87 + MISSING 14），与上一轮 103 条历史 FAIL 相比未新增真实失败。
期间曾因 C 盘 Desktop/2026BG+MRF 兼容 Junction 误指向 D 盘根而短暂出现
285 条 MISSING；已把该 Junction 重新指向 D 盘项目迁移目录，复验恢复。
结果文件：00_research/layout/contracts_after_shared_library_20261130.csv。


### 2026-11-30 Junction 全量实体化

用户明确要求“所有文件夹一定要是真实的，而不是软链接”。本轮把 D 盘项目内 49 个目录 Junction
全部替换为真实目录副本（先复制到临时目录，再删除 Junction，再重命名），台账见
`00_research/layout/junction_materialization_ledger_20261130.csv`。
核验：D 盘项目内 Junction 数量 = 0。

冻结契约复验：17,910 条，PASS 17,809、FAIL 101（仍为历史 HASH_MISMATCH 87 + MISSING 14），
未新增真实失败。结果见 `00_research/layout/contracts_after_junction_materialization_20261130.csv`。

例外：C 盘 Desktop 上的历史入口仍是 Junction，指向 D 盘项目迁移目录，
实体 81.8 GB / 319,362 文件，而 C 盘仅剩 73 GB，不能安全实体化；已登记为空间不足待决项。


### 2026-11-30 根目录二级真实归位

用户要求“把这些文件夹同类型继续整理下一级文件夹，文献库文件夹要在本项目根级，必须真实移动，不要快捷方式/软链接”。本轮已执行：

- 共享文献库真实移动：`SHARED_LITERATURE/` → `SHARED_LITERATURE/`（项目根级）。
- 根目录按类型/原实体目标真实合并到编号树：运行缓存/临时目录入 `99_quarantine/`，信道与实验目录入 `02_channels/`、`04_experiments/`，PPT/报告入 `07_documents/`，历史脚本入 `08_tools/`，标准/文献入 `06_references/`，重复实验副本入 `90_archive/`。
- 三个残余根目录 `_channel_summary_tools/`、`_ns_seed_scratch/`、`STCS2D_REPRO_20261111/` 已真实移动到隔离/归档目录，不保留链接。
- 全树 Junction 数量 = 0；未创建快捷方式或符号链接。
- 台账：`00_research/layout/root_tier2_move_ledger_20261130.csv`、`root_residual_move_ledger_20261130.csv`、`contract_path_alias_map.csv`。
- 历史冻结清单未改。真实移动后旧绝对路径通过 `contract_path_alias_map.csv` 由复验器解析到新真实路径。最终复验 17,839 条：PASS 17,738，FAIL 101（仍为历史 87 HASH_MISMATCH + 14 MISSING，无新增）。
- 最终契约结果：`00_research/layout/contracts_after_root_tier2_final_20261130.csv`。

## 5. 整理前后的完整性对账

### 最终判定口径

```text
目录整理审查：PASS
整理前后契约差异：0
当前研究档案校验：PASS
历史契约遗留问题：OPEN
```

### 契约对账（逐条判决转移）

记录集合在整理前后**完全相同**：17,839 条，`expected_sha256` 多重集一致
（71 条清单因搬迁而改了路径前缀，条目本身未变）。

| 判决转移 | 条数 | 含义 |
|---|---:|---|
| PASS → PASS | 17,377 | 整理未改变任何已通过的契约 |
| UNREADABLE → PASS | 288 | 旧复验器根本没在验这批行（见下） |
| UNREADABLE → HASH_MISMATCH | 2 | 同上，修复后露出**真实的历史源码漂移** |
| HASH_MISMATCH → HASH_MISMATCH | 87 | 历史漂移，前后一致 |
| MISSING → MISSING | 14 | 历史临时证据缺失，前后一致 |

**整理前 PASS 而整理后不 PASS 的记录数：0** ⇒ 整理前后契约差异为 0。

### 复验器的一个缺陷及其修复

`TDLC_SIX_ARM_REPAIRED_RERUN_20261111/protocol/source_sha256.csv` 的表头是
`directory,absolute_path,sha256,bytes`——旧复验器取「行内第一个绝对路径」，
落在 `directory` 列（**目录**）上，于是去哈希一个目录，
该清单 290 行全部报 `UNREADABLE`，**实际一条都没被真正检查**。

已修复为**按表头选路径列**（无表头时退化为「选指向现存文件的候选」），
并补了回归测试 `scripts/selftest_verify_contracts.py`：
14 项检查，含 `--against-old` 模式——把旧规则塞回去时**必须失败**，
否则测试不算在验东西。

### 修复后的契约现状

| | 条数 |
|---|---:|
| 清单记录总数 | 17,839 |
| PASS | 17,736 |
| FAIL | 103 |

103 条全部是**历史遗留**，登记而不修复（`OPEN_ISSUES.md` **OI-009**）：

| 类型 | 条数 | 判据 |
|---|---:|---|
| `historical_missing_evidence` | 14 | 目标位于 `%TEMP%\cnr_verify\...`，历史临时证据已随临时目录清理消失 |
| `historical_source_drift` | 89 | 历史轮次源码在清单冻结后发生过变化 |

其中 2 条（`tsr_probe_pc2.m`、`v3_pc_arm.m`）是修复解析器后才第一次被真正检查到的行；
它们的最后修改时间是 **2026-11-16**，早于 11-20 的整理四天 ⇒ 与本次整理无关。

**处置纪律**：不把 103 条改成 PASS；不删除或改写旧的 `source_sha256.csv`；
不为消除失败而补造临时文件。

### 其他对账

| 检查 | 整理前 | 整理后 | 结论 |
|---|---|---|---|
| 档案引用（`00_research` 内路径字面量） | 222 条／断链 0 | 226 条／断链 0 | 无断链 |
| 档案结构校验 `validate_structure.py` | 22/22 | 22/22 | 全过 |
| 验证账本 `verify_ledger.py` | 5/5 | 5/5 | 全过 |
| 状态机 `check_state_transitions.py` | 3/3 | 3/3 | 全过 |

对账数据：[`00_research/layout/contracts_before.csv`](00_research/layout/contracts_before.csv) ／
[`contracts_after.csv`](00_research/layout/contracts_after.csv) ／
[`contract_round_diff.csv`](00_research/layout/contract_round_diff.csv) ／
[`historical_contract_issues.csv`](00_research/layout/historical_contract_issues.csv) ／
[`00_research/inventory/reference_relation.csv`](00_research/inventory/reference_relation.csv)。

## 6. 每次跑完数据怎么放

1. **先看落位规则**（`SKILL.md` §3）：算法→`01_algorithms`、信道→`02_channels/<模型族>`、
   数据→`03_data`、未登记轮次→`04_experiments/<状态>`、对外结果→`05_results`、
   文献→`06_references`、指令→`07_documents`。
2. **登记**：在对应 `*_index.csv` 加一行（状态 / 来源路径 / SHA / 备注）。
   索引由 `update_indexes.py` 从磁盘实际状态重建，**不要手改生成物**。
3. **要改档案引用**：改 `00_research/INDEX.json`，然后重跑
   `report_status.py` 与三个校验器。
4. **移动既有目录**：先跑 `apply_layout.py scan` 看哪些旧路径被引用，
   移动后按 `SKILL.md` §4 留联接，再跑 `verify_contracts.py` 对账。

```powershell
# 重建全部索引
python .claude\skills\project-layout\scripts\update_indexes.py --root <WORKTREE>

# 复验冻结契约（应与整理前一致）
python .claude\skills\project-layout\scripts\verify_contracts.py --root <WORKTREE>

# 只读清单
python .claude\skills\project-layout\scripts\inventory.py --root <WORKTREE>
```

## 7. 清理策略

`99_quarantine/` 是**待确认区**，不是垃圾桶。本次只把 21 个临时目录／脚本、
1 个乱码迁移残骸、1 个迁移期隔离区移了进去。

**经研究者确认后已删除 897.5 MB / 221 个文件**（两轮）：

| 轮次 | 内容 | 文件数 | 字节 | 依据 |
|---|---|---:|---:|---|
| 1 | NS 轮检查点缓存 `_ns_{s1,s2,s3}_scratch/ckpt/*.mat` | 61 | 751.4 MB | 可再生中间产物；交付表在 `项目迁移/results/MRF_NS_ANISO_20261019/` 下，与检查点无关 |
| 2 | PDF 逐页 PNG 渲染（Walter2020、TR 38.811） | 155 | 86.1 MB | 原 PDF 在 `06_references/` 保留 |
| 2 | OTFS 预检计算产物（`.mat`、热力图 PNG、1 个空日志） | 5 | 60.0 MB | 生成脚本同目录保留，全树无外部引用 |

删除记录：[`00_research/layout/deletion_ledger.csv`](00_research/layout/deletion_ledger.csv)。

删除后：`ckpt/` 目录结构完整保留（文件为空），在用实验源码的绝对路径经联接照常可解析，
冻结契约复验：整理前 PASS 而整理后不 PASS 的记录数 = **0**（详见 §5），
档案三条校验器 22/22、5/5、3/3 全过。隔离区从 941.6 MB 降到 **44.0 MB**。

**保留未删**：token 转储（`TOKENS_*.txt`、`SEED_TOKENS_*.txt`，约 23 MB）——
它们是 `ns_diag.py` / `ns_select.py` / `ns_verify.py` 等脚本的输入证据集，
删掉会破坏那批脚本的可复现性；`migration_trash_20261010/`（12.5 MB）未逐项判过。
明细见 [`99_quarantine/README.md`](99_quarantine/README.md)。

## 8. 重复副本

全树共 **27,533** 个字节级重复组（`00_research/inventory/duplicates.csv`），
绝大部分在 `项目迁移/` 的历史轮次里（相同大小的中间产物）。**新树内 ≥200 KB 的重复只有 51 组、
75.6 MB**（`00_research/inventory/duplicate_report.csv`），且经核查**不是冗余存储**：

- `07_documents/开题报告/_work/revision_20261104/` 的 7 个渲染目录，是同一份文档演进各阶段的
  QA 证据，**没有两两完全相同**；
- `开题报告/开题报告答辩PPT_宋虹旻.pptx` 与 `开题答辩PPT/out.pptx` 相同，但它们分属
  两个不同的交付包（报告包与 PPT 包），各留一份是对的。

用户最初怀疑的"算法包重复副本"已解决：`BGMRF_ALGO_PACKAGE_20261113.zip` 与
`20261120.zip` 差 16 个文件且违反清单 3 项，前者已归 `90_archive/superseded_algorithms/`。
