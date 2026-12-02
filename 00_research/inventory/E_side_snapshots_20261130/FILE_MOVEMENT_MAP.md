# FILE_MOVEMENT_MAP — 目录重整的文件迁移映射（2026-11-19）

本表是 2026-11-19 目录重整的**逐文件**迁移记录，由执行脚本直接导出，
与实际 `Move-Item` 操作一一对应。

- 方式：PowerShell `Move-Item`（**未使用任何永久删除**）
- 结果：**planned = 98，moved_ok = 98，failed = 0**
- 迁移前后文件总数均为 **159**（0 删除、0 丢失）
- 反向映射：本表 `旧路径 → 新路径` 逐条反向即可回退

## 未移动的文件（61 个，路径不变）

| 路径 | 数量 | 原因 |
|---|---|---|
| `src/+ntn/**` | 52 | 生产代码，第一阶段保持原路径（包命名空间不可拆） |
| `tools/**` | 7 | 工具与审计脚本，第一阶段保持原路径（兼容性要求） |
| `run_all.m` | 1 | 唯一入口脚本，**2026-11-30 按用户授权真实迁移至 `tools/run_all.m`**；上表为第一阶段历史记录，保留不改 |
| `README.md` | 1 | 项目总说明，保持根路径（内容已更新） |

## 迁移明细

| # | 旧路径 | 新路径 | 状态 |
| 1 | `first.txt` | `archive/duplicates/first.txt` | MOVED |
| 2 | `second.txt` | `archive/duplicates/second.txt` | MOVED |
| 3 | `docs/00_dd_research_idea.md` | `01_constraints/00_dd_research_idea.md` | MOVED |
| 4 | `docs/01_conventions.md` | `01_constraints/01_conventions.md` | MOVED |
| 5 | `docs/04_interface_contract.md` | `01_constraints/04_interface_contract.md` | MOVED |
| 6 | `docs/02_waveform_candidates.md` | `02_research/observation_design/02_waveform_candidates.md` | MOVED |
| 7 | `docs/03_guard_and_overhead.md` | `02_research/observation_design/03_guard_and_overhead.md` | MOVED |
| 8 | `docs/05_validation_plan.md` | `04_experiments/plans/05_validation_plan.md` | MOVED |
| 9 | `docs/06_observation_audit.md` | `06_results/audits/06_observation_audit.md` | MOVED |
| 10 | `docs/07_dd_uamp_bgm_plan.md` | `02_research/plans/07_dd_uamp_bgm_plan.md` | MOVED |
| 11 | `docs/08_dd_uamp_bgm_full_derivation.md` | `02_research/theory/08_dd_uamp_bgm_full_derivation.md` | MOVED |
| 12 | `docs/09_dd_uamp_bgm_derivation_audit.md` | `02_research/theory_audits/09_dd_uamp_bgm_derivation_audit.md` | MOVED |
| 13 | `docs/11_baseline_a_uamp_bgm_bp_mf.md` | `02_research/algorithms/11_baseline_a_uamp_bgm_bp_mf.md` | MOVED |
| 14 | `docs/12_dd_idea_restructuring_report.md` | `08_decisions/12_dd_idea_restructuring_report.md` | MOVED |
| 15 | `docs/README.md` | `archive/superseded/docs_README.md` | MOVED |
| 16 | `docs/ref/README.md` | `03_literature/README.md` | MOVED |
| 17 | `docs/ref/00_overview.md` | `03_literature/synthesis/00_overview.md` | MOVED |
| 18 | `docs/ref/01_ouchikh2022_otfs_sparse_ce.md` | `03_literature/notes/01_ouchikh2022_otfs_sparse_ce.md` | MOVED |
| 19 | `docs/ref/02_srivastava_otfs_rg_bl.md` | `03_literature/notes/02_srivastava_otfs_rg_bl.md` | MOVED |
| 20 | `docs/ref/03_song2023_hmp_b_tsgm.md` | `03_literature/notes/03_song2023_hmp_b_tsgm.md` | MOVED |
| 21 | `docs/ref/04_yang2025_bif_uamp.md` | `03_literature/notes/04_yang2025_bif_uamp.md` | MOVED |
| 22 | `docs/ref/05_project_dd_structure_measurement.md` | `03_literature/project_analysis/05_project_dd_structure_measurement.md` | MOVED |
| 23 | `docs/ref/10_cross_synthesis.md` | `03_literature/synthesis/10_cross_synthesis.md` | MOVED |
| 24 | `docs/ref/20_actionable_for_project.md` | `03_literature/project_mapping/20_actionable_for_project.md` | MOVED |
| 25 | `docs/ref/30_related_work_map.md` | `03_literature/synthesis/30_related_work_map.md` | MOVED |
| 26 | `docs/ref/probe_row_prior.m` | `03_literature/project_analysis/probe_row_prior.m` | MOVED |
| 27 | `docs/ref/probe_row_prior_output.log` | `04_experiments/runs/probe_row_prior_output.log` | MOVED |
| 28 | `docs/ref/bib/references.bib` | `03_literature/bibliography/references.bib` | MOVED |
| 29 | `docs/ref/raw/final_paper.txt` | `03_literature/raw_text/final_paper.txt` | MOVED |
| 30 | `docs/ref/raw/ouchikh_otfs.txt` | `03_literature/raw_text/ouchikh_otfs.txt` | MOVED |
| 31 | `docs/ref/raw/song2023_hmp_b_tsgm.txt` | `03_literature/raw_text/song2023_hmp_b_tsgm.txt` | MOVED |
| 32 | `docs/ref/raw/yang2025_bif_uamp.txt` | `03_literature/raw_text/yang2025_bif_uamp.txt` | MOVED |
| 33 | `data/NTN-TDL-A_integer_dd_seed1001.mat` | `05_data/main/NTN-TDL-A_integer_dd_seed1001.mat` | MOVED |
| 34 | `data/NTN-TDL-A_time_varying_reference_seed1001.mat` | `05_data/main/NTN-TDL-A_time_varying_reference_seed1001.mat` | MOVED |
| 35 | `data/baseline_numsin128/NTN-TDL-A_integer_dd_seed1001.mat` | `05_data/baselines/numsin128/NTN-TDL-A_integer_dd_seed1001.mat` | MOVED |
| 36 | `data/baseline_numsin128/NTN-TDL-A_time_varying_reference_seed1001.mat` | `05_data/baselines/numsin128/NTN-TDL-A_time_varying_reference_seed1001.mat` | MOVED |
| 37 | `data/NTN-TDL-B_integer_dd_seed1001.mat` | `05_data/main/NTN-TDL-B_integer_dd_seed1001.mat` | MOVED |
| 38 | `data/NTN-TDL-B_time_varying_reference_seed1001.mat` | `05_data/main/NTN-TDL-B_time_varying_reference_seed1001.mat` | MOVED |
| 39 | `data/baseline_numsin128/NTN-TDL-B_integer_dd_seed1001.mat` | `05_data/baselines/numsin128/NTN-TDL-B_integer_dd_seed1001.mat` | MOVED |
| 40 | `data/baseline_numsin128/NTN-TDL-B_time_varying_reference_seed1001.mat` | `05_data/baselines/numsin128/NTN-TDL-B_time_varying_reference_seed1001.mat` | MOVED |
| 41 | `data/NTN-TDL-C_integer_dd_seed1001.mat` | `05_data/main/NTN-TDL-C_integer_dd_seed1001.mat` | MOVED |
| 42 | `data/NTN-TDL-C_time_varying_reference_seed1001.mat` | `05_data/main/NTN-TDL-C_time_varying_reference_seed1001.mat` | MOVED |
| 43 | `data/baseline_numsin128/NTN-TDL-C_integer_dd_seed1001.mat` | `05_data/baselines/numsin128/NTN-TDL-C_integer_dd_seed1001.mat` | MOVED |
| 44 | `data/baseline_numsin128/NTN-TDL-C_time_varying_reference_seed1001.mat` | `05_data/baselines/numsin128/NTN-TDL-C_time_varying_reference_seed1001.mat` | MOVED |
| 45 | `data/NTN-TDL-D_integer_dd_seed1001.mat` | `05_data/main/NTN-TDL-D_integer_dd_seed1001.mat` | MOVED |
| 46 | `data/NTN-TDL-D_time_varying_reference_seed1001.mat` | `05_data/main/NTN-TDL-D_time_varying_reference_seed1001.mat` | MOVED |
| 47 | `data/baseline_numsin128/NTN-TDL-D_integer_dd_seed1001.mat` | `05_data/baselines/numsin128/NTN-TDL-D_integer_dd_seed1001.mat` | MOVED |
| 48 | `data/baseline_numsin128/NTN-TDL-D_time_varying_reference_seed1001.mat` | `05_data/baselines/numsin128/NTN-TDL-D_time_varying_reference_seed1001.mat` | MOVED |
| 49 | `reports/validation_results.mat` | `06_results/metrics/validation_results.mat` | MOVED |
| 50 | `reports/numsin_bootstrap_audited.mat` | `06_results/metrics/numsin_bootstrap_audited.mat` | MOVED |
| 51 | `reports/validation_report.md` | `06_results/reports/validation_report.md` | MOVED |
| 52 | `reports/model_audit.md` | `06_results/audits/model_audit.md` | MOVED |
| 53 | `reports/baseline_numsin48_validation_report.md` | `06_results/baselines/baseline_numsin48_validation_report.md` | MOVED |
| 54 | `reports/baseline_numsin128_validation_report.md` | `06_results/baselines/baseline_numsin128_validation_report.md` | MOVED |
| 55 | `figures/fig01_power_delay_profiles.png` | `07_figures/final/fig01_power_delay_profiles.png` | MOVED |
| 56 | `figures/fig02_dd_power_heatmaps.png` | `07_figures/final/fig02_dd_power_heatmaps.png` | MOVED |
| 57 | `figures/fig03_delay_row_energy.png` | `07_figures/final/fig03_delay_row_energy.png` | MOVED |
| 58 | `figures/fig04_doppler_spectrum_comparison.png` | `07_figures/final/fig04_doppler_spectrum_comparison.png` | MOVED |
| 59 | `figures/fig05_temporal_correlation_check.png` | `07_figures/final/fig05_temporal_correlation_check.png` | MOVED |
| 60 | `figures/fig06_discretisation_error.png` | `07_figures/final/fig06_discretisation_error.png` | MOVED |
| 61 | `logs/audit_figure_qa.log` | `04_experiments/runs/audit_figure_qa.log` | MOVED |
| 62 | `logs/audit_final.log` | `04_experiments/runs/audit_final.log` | MOVED |
| 63 | `logs/audit_regression.log` | `04_experiments/runs/audit_regression.log` | MOVED |
| 64 | `logs/audit_release.log` | `04_experiments/runs/audit_release.log` | MOVED |
| 65 | `logs/audit_run.log` | `04_experiments/runs/audit_run.log` | MOVED |
| 66 | `logs/baseline_numsin128_run_all.log` | `04_experiments/runs/baseline_numsin128_run_all.log` | MOVED |
| 67 | `logs/baseline_numsin48_run_all.log` | `04_experiments/runs/baseline_numsin48_run_all.log` | MOVED |
| 68 | `logs/compare_numsin.log` | `archive/superseded/compare_numsin.log` | MOVED |
| 69 | `logs/dbg_acc.log` | `archive/debug/dbg_acc.log` | MOVED |
| 70 | `logs/dbg_acc2.log` | `archive/debug/dbg_acc2.log` | MOVED |
| 71 | `logs/dbg_acc3.log` | `archive/debug/dbg_acc3.log` | MOVED |
| 72 | `logs/dbg_adj.log` | `archive/debug/dbg_adj.log` | MOVED |
| 73 | `logs/dbg_adj2.log` | `archive/debug/dbg_adj2.log` | MOVED |
| 74 | `logs/dbg_ch.log` | `archive/debug/dbg_ch.log` | MOVED |
| 75 | `logs/dbg_ch2.log` | `archive/debug/dbg_ch2.log` | MOVED |
| 76 | `logs/dbg_ch3.log` | `archive/debug/dbg_ch3.log` | MOVED |
| 77 | `logs/dbg_chain.log` | `archive/debug/dbg_chain.log` | MOVED |
| 78 | `logs/dbg_obsop.log` | `archive/debug/dbg_obsop.log` | MOVED |
| 79 | `logs/dbg_phys.log` | `archive/debug/dbg_phys.log` | MOVED |
| 80 | `logs/dbg_ref.log` | `archive/debug/dbg_ref.log` | MOVED |
| 81 | `logs/dbg_ref2.log` | `archive/debug/dbg_ref2.log` | MOVED |
| 82 | `logs/dbg_seed.log` | `archive/debug/dbg_seed.log` | MOVED |
| 83 | `logs/dbg_seed2.log` | `archive/debug/dbg_seed2.log` | MOVED |
| 84 | `logs/dbg_single.log` | `archive/debug/dbg_single.log` | MOVED |
| 85 | `logs/dbg_single2.log` | `archive/debug/dbg_single2.log` | MOVED |
| 86 | `logs/dbg_step.log` | `archive/debug/dbg_step.log` | MOVED |
| 87 | `logs/dbg_syn.log` | `archive/debug/dbg_syn.log` | MOVED |
| 88 | `logs/dbg_syn2.log` | `archive/debug/dbg_syn2.log` | MOVED |
| 89 | `logs/dbg_syn3.log` | `archive/debug/dbg_syn3.log` | MOVED |
| 90 | `logs/dbg_sz.log` | `archive/debug/dbg_sz.log` | MOVED |
| 91 | `logs/lint.log` | `04_experiments/runs/lint.log` | MOVED |
| 92 | `logs/regen_all_samples.log` | `04_experiments/runs/regen_all_samples.log` | MOVED |
| 93 | `logs/regen_reference_samples.log` | `04_experiments/runs/regen_reference_samples.log` | MOVED |
| 94 | `logs/report_guard.log` | `04_experiments/runs/report_guard.log` | MOVED |
| 95 | `logs/report_support.log` | `04_experiments/runs/report_support.log` | MOVED |
| 96 | `logs/run_all.log` | `04_experiments/runs/run_all.log` | MOVED |
| 97 | `logs/verify_repro.log` | `04_experiments/runs/verify_repro.log` | MOVED |
| 98 | `logs/verify_setting.log` | `04_experiments/runs/verify_setting.log` | MOVED |

## 参考

- 变更说明与决策：[`CHANGELOG.md`](CHANGELOG.md)、[`DECISIONS.md`](DECISIONS.md)
- 移动前全量 SHA256 基线：`<USER>\AppData\Local\Temp\bgm_reorg\pre_move_sha256.txt`（项目外）

---

## 第二批移动（验证阶段，为保留历史日志而改名）

为避免重跑验证时覆盖 2026-11-15 的历史日志，先把 5 个日志改名，再让新运行写入规范名：

| # | 旧路径 | 新路径 | 状态 |
|---|---|---|---|
| 99 | `04_experiments/runs/run_all.log` | `04_experiments/runs/run_all_20261115.log` | RENAMED |
| 100 | `04_experiments/runs/lint.log` | `04_experiments/runs/lint_20261115.log` | RENAMED |
| 101 | `04_experiments/runs/verify_repro.log` | `04_experiments/runs/verify_repro_20261115.log` | RENAMED |
| 102 | `04_experiments/runs/audit_regression.log` | `04_experiments/runs/audit_regression_20261115.log` | RENAMED |
| 103 | `04_experiments/runs/audit_figure_qa.log` | `04_experiments/runs/audit_figure_qa_20261115.log` | RENAMED |

随后由验证命令重新生成同名日志：`run_all.log`、`lint.log`、`verify_repro.log`、
`audit_regression.log`、`audit_figure_qa.log`。

## 清理的空目录（迁移后为空，非文件删除）

以下目录在迁移完成后**已确认为空**（0 个文件、0 个子项），随后删除，
以免与新结构形成双重目录。删除的是**空目录**，不含任何文件，可随时重建：

| 目录 |
|---|
| `docs/ref/raw/`、`docs/ref/bib/`、`docs/ref/`、`docs/` |
| `data/baseline_numsin128/`、`data/` |
| `figures/`、`logs/`、`reports/` |


## 第三批移动（修正 `run_all` 输出位置后归档的多余副本）

| # | 旧路径 | 新路径 | 状态 |
|---|---|---|---|
| 104 | `06_results/reports/validation_results.mat` | `archive/duplicates/validation_results.stray_20261119.mat` | MOVED |

原因：`run_all.m` 沿用旧的 `reportDir` 把 `validation_results.mat` 写进了
`06_results/reports/`，与映射表规定的 `06_results/metrics/` 不符。
已修正 `run_all.m`（新增 `metricsDir` 变量）并重跑；该副本经逐项比对确认与正本
**逻辑完全相同**（`results.status` / `results.name` / `cfg` / `plotData.*`
全部 `isequal` = 1），故归档而不删除。
