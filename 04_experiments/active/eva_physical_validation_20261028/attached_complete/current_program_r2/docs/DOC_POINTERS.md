# DOC_POINTERS — 文档指针（不搬内容，只登记路径 + SHA-256）

> **GAMP 改版提示（2026-10-09）**：下表的调用图、依赖清单、复制映射等均描述
> **改版前（UAMP 臂 1）**的链，构成改版前的历史证据，只读保留。改版后的身份表、
> 契约分层与改动清单见包内 `README_GMDGAMP_R3.md` 与
> `results/GMD_GAMP_UPGRADE/CHANGE_LIST_R3.md`。**依赖清单已因臂 1 换引擎而失效**
> （臂 1 由 `fun1_gmdprior_uamp_v2` + `uamp_likelihood_paper_local` 改为
> `fun1_gmd_gamp_sbl_v2` + `gmd_decomp_v5361`/`gmd_two_module_v5361`/`validate_inputs`）。

本包 docs/ 只放指针。原件在 results/ 下只读保留；如需内容，打开原路径并核对 SHA。

| 文档 | 原件路径（相对项目根） | SHA-256 | 内容说明 |
|---|---|---|---|
| 调用图 CALL_GRAPH | `results/CODE_AUDIT_R1/CALL_GRAPH.md` | `0cfbeb176f3cd7c7695e33589b7df60e355a58ae8a12fbe9a61123675f389697` | 链 U 27 边（25 调用+2 数据）、BP 内嵌结论、入口清单 |
| 依赖清单 | `results/CODE_LAYOUT_R1/CURRENT_DEPENDENCIES.md` | `ed76b16af20053f29499b0b7ba8859517ac68bfcd6a480a955dd52e6825aaac4` | 11 运行时节点 + 4 数据资产、addpath 解析、资产加载链 |
| 复制映射 | `results/CODE_LAYOUT_R1/COPY_MAP.csv` | `07c0ac962b6e1f2a5420f494252775c1bfd71b814d0de432872ddd8b31efdd62` | 16 行 orig↔target + orig_sha256 + needs_adaptation |
| 适配风险清单 | `results/CODE_LAYOUT_R1/ADAPTATION_NOTES.md` | `42121c3d919e25c3b124cb03dc2d13e2c1ceee38bebb11bad75fc78292bdb55d` | A-01..A-12 逐 file:line、§3 路径隔离、§4 验收 |
| 历史索引 | `results/CODE_LAYOUT_R1/HISTORY_INDEX.md` | `f2aecea4433746ec82f80280c17715ded62d720993d1246a82e98c5a64730464` | 历史轮次文件分类（不入本包者及原因） |
| 审计终判 | `results/CODE_AUDIT_R1/DEFECT_REVIEW_MASTER.csv` | 见其所在 MANIFEST | 41 条缺陷终判（KNOWN_ISSUES.md 的上游） |

本包自身的施工产物（SHA 映射/适配 diff/自检日志/构建记录）：
- `results/CODE_LAYOUT_R1/B_COPY_RESULT.csv`（16/16 bytecopy 证据）
- `results/CODE_LAYOUT_R1/B_ADAPTATION_DIFF.md`（4 件 diff + 逐行决策）
- `results/CODE_LAYOUT_R1/B_path_check_log.txt`（路径隔离自检日志）
- `results/CODE_LAYOUT_R1/B_BUILD_NOTES.md`（步骤执行记录与偏差）

已知未修问题：本目录 `KNOWN_ISSUES.md`。
