# E 侧活跃文献库路径修复回执（2026-11-30）

> 授权：E 会话用户在本会话弹框选择"只修活跃链接和脚本（推荐）"。
> 本轮只改活跃文档链接与脚本路径常量；**未改**历史台账、`06_results` 报告、
> 共享机器索引 `LITERATURE_INDEX.csv`（需 D 侧同步）与 `03_literature` 内部笔记。

## 1. 修复范围（17 个文件 → 实际 17 个）

|类别|文件|
|---|---|
|`02_research/observation_design/`（5）|`03_guard_and_overhead.md`、`15_embedded_pilot_candidate_derivation.md`、`16_dense_doppler_pilot_complete_design.md`、`17_single_pilot_complete_design.md`、`18_ep_second_round_math_audit.md`|
|`02_research/theory/`（2）|`08_dd_uamp_bgm_full_derivation.md`、`19_uamp_bgm_bp_mf_formal_record.md`|
|`04_experiments/plans/`（6）|`17_embedded_pilot_comparison_plan.md`、`22_strict_mf_next_step_from_literature.md`、`24_strict_mf_p1_minimal_reference_plan.md`、`31_physical_bgm_collapse_literature_diagnosis.md`、`32_full_bgm_center_width_execution_plan.md`（其中 31 单独补一句中文结构说明）|
|根目录与说明（2）|`README.md`、`REPRODUCE.md`|
|数据/测试说明（2）|`05_data/README.md`、`tests/README.md`|
|脚本（2）|`tools/ep_research_archive.py`、`tools/ep_research_index.py`|

## 2. 路径映射

|旧|新|
|---|---|
|`03_literature/papers/`|`03_literature/01_论文原文/`|
|`03_literature/notes/`|`03_literature/02_逐篇精读笔记/`|
|`03_literature/synthesis/`|`03_literature/03_横向综合/`|
|`03_literature/project_mapping/`|`03_literature/04_项目启发与映射/`|
|`03_literature/project_analysis/`|`03_literature/05_项目实测分析/`|
|`03_literature/bibliography/`|`03_literature/06_文献元数据/`|
|`03_literature/raw_text/`|`03_literature/07_抽取文本_辅助/`|
|`03_literature/README.md`|`03_literature/从这里开始_中文说明.md`|
|`03_literature/SHARED_LIBRARY_MASTER_PLAN.md`|`03_literature/文献总规划_启发冲突融合.md`|
|`03_literature/LITERATURE_INDEX.csv`|`03_literature/00_中文整理台账/机器台账/LITERATURE_INDEX.csv`|

## 3. 脚本特别修正

- `tools/ep_research_archive.py`：输出 extraction 目录 `raw_text/ep_20261124` → `07_抽取文本_辅助/ep_20261124`；PDF 归档目标 `papers/` → `01_论文原文/`；`.git/info/exclude` 写入模式同步改为 `/03_literature/01_论文原文/…`。
- `tools/ep_research_index.py`：所有 `bibliography/`、`raw_text/`、`papers/SOURCES.md`、`notes/…`、`synthesis/`、`README.md` 的目标与正文引用改为中文结构；两处语法/py_compile 检查通过 ✓。

## 4. 保留不改（按用户选择）

- `08_decisions/CHANGELOG.md`、`DECISIONS.md`、`FILE_MOVEMENT_MAP.md`、各 `_LEDGER_*.csv`、`06_results/reports/*`、`REPRODUCE.md`（其中活动命令已改，历史说明文字保留）、`archive/duplicates/README.md` —— 均为历史时点记录。
- `03_literature/00_中文整理台账/机器台账/LITERATURE_INDEX.csv` —— 共享机器索引，需 D 侧同步，本侧不单方改。
- `04_experiments/manifests/runs.csv` —— 历史运行台账。
- `03_literature` 内部笔记（`02_逐篇精读笔记/*.md` 等）里的旧路径仍在（D 侧同步件），未改。
- `E_OLD_LITERATURE_PATH_REFERENCES_20261130.md` —— 修复前清单，保留为时点记录。

## 5. 校验

- 旧路径扫描：`E_OLD_LITERATURE_PATH_REFERENCES_20261130.md` 落盘时 53 个文件含旧路径；修复后 **38 个**，减少 **17 个**（另有 2 项合并计数差异），剩余全部为历史/台账/共享机器索引/D 侧同步笔记。
- 活跃范围（排除 `03_literature/`、`08_decisions/`、`06_results/`、`archive/`）只剩 `04_experiments/manifests/runs.csv`（历史运行台账，保留）。
- `py_compile` 两个脚本通过。
- Junction/符号链接仍为 0。
