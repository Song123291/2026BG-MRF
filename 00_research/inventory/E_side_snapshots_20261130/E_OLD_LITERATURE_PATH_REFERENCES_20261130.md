# E 侧旧文献库路径引用清单（只读，未改任何文件）

> 日期：2026-11-30。触发：D 侧把文献库重构为中文直观目录/文件名并同步到 E 侧后，
> 请求只读核对 E 项目内是否仍有指向旧英文路径 (`papers/`、`notes/`、`README.md`、
> `SHARED_LIBRARY_MASTER_PLAN.md`、`LITERATURE_INDEX.csv` 等) 的引用。
> 本报告只列清单；**未修改**任何文件，等 E 会话用户授权。

## 0. 当前结构（实测）

`03_literature/` 现有：`00_中文整理台账/`、`01_论文原文/`、`02_逐篇精读笔记/`、
`03_横向综合/`、`04_项目启发与映射/`、`05_项目实测分析/`、`06_文献元数据/`、
`07_抽取文本_辅助/`，另有 D 侧台账快照 `D_*`。旧的英文目录 `papers/`、`notes/`、
`raw_text/`、`bibliography/`、`synthesis/`、`project_mapping/`、`project_analysis/`
**均已不存在**；旧根文件 `README.md`、`SHARED_LIBRARY_MASTER_PLAN.md`、
`LITERATURE_INDEX.csv` 及各 `_LEDGER_*.csv` **均已不在根目录**（机器台账迁入
`00_中文整理台账/机器台账/`）。

## 1. 总览

扫描范围：`<PRIOR_ROOT>` 全树（排除 `.git`、`tmp`、`__pycache__`；文本文件扩展名），
匹配 15 类旧路径模式。**53 个文件**含旧路径引用。按目录分布：

|位置|文件数|
|---|---|
|`02_research/`|7|
|`03_literature/` 内部（含已迁到新目录的笔记/台账）|22|
|`04_experiments/`|6|
|`05_data/`|1|
|`06_results/`|5|
|`08_decisions/`|7|
|根目录（`REPRODUCE.md`）、`archive/`、`tests/`、`tools/`|5|

## 2. 完整文件清单

### 2.1 `02_research/`（7）

- `02_research/observation_design/03_guard_and_overhead.md`
- `02_research/observation_design/15_embedded_pilot_candidate_derivation.md`
- `02_research/observation_design/16_dense_doppler_pilot_complete_design.md`
- `02_research/observation_design/17_single_pilot_complete_design.md`
- `02_research/observation_design/18_ep_second_round_math_audit.md`
- `02_research/theory/08_dd_uamp_bgm_full_derivation.md`
- `02_research/theory/19_uamp_bgm_bp_mf_formal_record.md`

### 2.2 `03_literature/` 内部（22）

- `03_literature/00_中文整理台账/机器台账/LITERATURE_INDEX.csv`（路径列仍是旧相对路径）
- `03_literature/02_逐篇精读笔记/` 下 13 个笔记：
  `01_ouchikh2022_otfs_sparse_ce.md`、`02_srivastava_otfs_rg_bl.md`、
  `03_song2023_hmp_b_tsgm.md`、`04_yang2025_bif_uamp.md`、
  `06_raviteja2019_ep_otfs.md`、`07_ding2023_turbo_vbi_offgrid.md`、
  `08_raviteja2018_ic_iterative_detection.md`、`09_raviteja2019_pulse_shaping.md`、
  `10_yin2008_pf_path_tracking.md`、`11_gehlot2026_gmm_sbl.md`、
  `12_liu2021_otfs_mp_thesis.md`、`13_project_formula_spec_uamp_bgm_bp_mf.md`
- `03_literature/03_横向综合/`：`00_overview.md`、`10_cross_synthesis.md`、
  `30_related_work_map.md`
- `03_literature/04_项目启发与映射/`：`20_actionable_for_project.md`、
  `contributions_innovations_reflections.md`
- `03_literature/05_项目实测分析/05_project_dd_structure_measurement.md`
- `03_literature/06_文献元数据/full_init32_sources_20261130.json`
- 本会话的历史文档 `layout_move_plan_20261130.md`、`shared_library_plan_20261130.md`

### 2.3 `04_experiments/`（6）

- `04_experiments/manifests/runs.csv`
- `04_experiments/plans/17_embedded_pilot_comparison_plan.md`
- `04_experiments/plans/22_strict_mf_next_step_from_literature.md`
- `04_experiments/plans/24_strict_mf_p1_minimal_reference_plan.md`
- `04_experiments/plans/31_physical_bgm_collapse_literature_diagnosis.md`
- `04_experiments/plans/32_full_bgm_center_width_execution_plan.md`

### 2.4 其余（18）

- `05_data/README.md`
- `06_results/audits/32_full_init_design_validation.json`
- `06_results/reports/ep_pilot_research_20261124.md`
- `06_results/reports/strict_mf_implementation_20261125.md`
- `06_results/reports/strict_mf_p0_audit_20261127.md`
- `06_results/reports/uamp_bgm_experiment_report.md`
- `08_decisions/CHANGELOG.md`
- `08_decisions/DECISIONS.md`
- `08_decisions/FILE_MOVEMENT_MAP.md`
- `08_decisions/LAYOUT_MATERIALIZATION_LEDGER_20261130.csv`
- `08_decisions/LAYOUT_REF_UPDATE_LEDGER_20261130.csv`
- `08_decisions/LAYOUT_RENAME_RECEIPT_20261130.md`
- `08_decisions/OPEN_ISSUES.md`
- `REPRODUCE.md`
- `archive/duplicates/README.md`
- `tests/README.md`
- `tools/ep_research_archive.py`
- `tools/ep_research_index.py`

## 3. 判读

- **活跃引用（需要修）**：`02_research/**`、`04_experiments/plans/**`、`05_data/README.md`、
  `tests/README.md`、`tools/ep_research_index.py` 中作为 markdown 链接或索引路径出现的
  `../../03_literature/notes/...`、`papers/...` 等——现在**目标文件已迁新目录，链接失效**。
- **机器台账**：`00_中文整理台账/机器台账/LITERATURE_INDEX.csv` 的 `path` 列仍是旧相对路径。
  这是共享索引的权威表，若修需与 D 侧同步（单方改会造成 D/E diff）。
- **历史记录（建议保留）**：`08_decisions/CHANGELOG.md`、`DECISIONS.md`、
  `FILE_MOVEMENT_MAP.md`、各 `_LEDGER_*.csv`、`06_results/reports/*`、
  `REPRODUCE.md` 等里的旧路径多为"当时事实"的时点记录；按项目惯例不回改历史，
  可在新文档里注明"旧路径见历史记录"。
- **`tools/ep_research_archive.py` / `ep_research_index.py`**：含 `03_literature/papers` 等
  路径常量，重跑会按旧目录写文件；若 D/E 已删除旧目录，需要修脚本或明确禁用。

## 4. 本侧未做

未修改任何文件、未提交 git。上面 53 个文件仅按引用模式列出，未逐条判定"活跃链接 vs 历史记录"的
行级语义；如需实际修复，建议先由用户确认：①修哪些类别（活跃链接/索引/脚本/全部）；
②是否允许单方改 `LITERATURE_INDEX.csv`（否则需 D 侧同步）；③历史台账是否保留。
