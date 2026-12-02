# EXP-20261128-MD-EXP001-REPAIR

**MD-EXP-001 的 P1 整改收口轮。** 状态：`PLANNED` → （正式执行后更新）。

## 这一轮是什么

`EXP-20261127-MD-EXP001`（被审轮，只读）自报 **59 项检查 59 PASS、all_pass = true**。
本轮按 **P0 审核报告自己的原判据**重新判决，结果是 **29 PASS / 6 FAIL / 2 NOT_DISCHARGED**
（`evidence/legacy_strict_verdict.txt`，37 项）。失分**全部**集中在四类：
**判据被替换**、**阈值非标度不变**、**身份分组错误**、**资源门被重新定义范围**。

被审轮的**数值工作本身不受影响**：它的 E1/E2 门、E4 的统计门与拟合台账的完整性仍然成立
（1200 个独立拟合、0 缺失键、0 元数错、0 重复参数名、0 非有限值、0 未收敛）。

## 这一轮的产出

| 类别 | 产物 |
|---|---|
| 复核 | `evidence/legacy_strict_verdict.txt`（按原判据复判旧轮）、`report/PROTOCOL_DEVIATIONS.md`（14 条偏离） |
| 协议 | `protocol/ACCEPTANCE_ORIGINAL.md`（P0 原判据，**机器逐字提取**）、`protocol/ACCEPTANCE_PROPOSED_v1.md`（版本化修订，状态 PROPOSED，**不回溯**） |
| 执行 | `results/`（E1–E4 + V2）、`logs/`（计时与资源原始采样）、`evidence/checks_python.txt`（**独立 Python 实现的判决**） |
| 判决 | `checks_original.txt`（原判据）、`checks_diagnostic.txt`（诊断与辅助，**不替代原门**）、`checks.txt`（汇总） |
| 销项 | `report/V1_V8_CLOSEOUT.md`、`report/CLAIM_EVIDENCE.csv`、`report/REPORT_ZH.md`、`report/P2_DECISION.md` |

## 不做什么（与卡的 `scope_limits` 一致）

**不**启动 MD-EXP-002；**不**运行任何信道/NMSE 试验；**不**产生任何 NMSE 声明；
**不**修改被审轮、`项目迁移/**` 或 `01_algorithms/bgmrf_package/current_program_r2/**` 的任何文件；
**不**外推到任何信道族、任何 SNR、任何其他网格。

## 与被审轮的关系

被审轮**故意不写入** `00_research/INDEX.json`（`card.md:201`），因此它**没有留下任何档案痕迹**。
本轮的登记与归档见 `report/REPORT_ZH.md` 的"档案更新"一节。

## 读法

1. `report/PROTOCOL_DEVIATIONS.md` —— 先看 §0 的结论表，再看 14 条偏离；
2. `protocol/ACCEPTANCE_ORIGINAL.md` —— 原判据（机器提取，不是重打）；
3. `checks_original.txt` / `checks_diagnostic.txt` / `checks.txt` —— 三份分开，**原门失败不能被辅助证据抵消**；
4. `evidence/checks_python.txt` —— 第二套实现的独立判决；
5. `report/REPORT_ZH.md` —— 成立 / 不成立 / 未验证的结论，与 `report/P2_DECISION.md`。

## 复算

```powershell
$PY="<WORKTREE>/.btsgm_venv/Scripts/python.exe"
$REPAIR="<WORKTREE>/00_research/runs/EXP-20261128-MD-EXP001-REPAIR"
"$PY" "$REPAIR/tools/r1_freeze_identity.py"      # the manifest + the recipe calibration
"$PY" "$REPAIR/tools/r1_checks_python.py"        # the independent Python verdict
"<MATLAB>/bin/matlab" -batch "addpath('$REPAIR/src'); addpath('$REPAIR/tools'); md_checks"
```

> **本机提示**：MATLAB 控制台是 GBK，中文输出会丢字符或重复。**数值结论一律从文件读**，
> 控制台只作提示（工程记忆 `bgmrf-matlab-traps`）。

## 上游（全部只读）

| 来源 | 用途 | 保全 |
|---|---|---|
| `00_research/runs/EXP-20261127-MD-EXP001/` | 被审轮的源码、结果、冻结清单、快照 | `protocol/UPSTREAM_SHA256.csv`（136 文件） |
| `项目迁移/experiments/PRIOR_MATCH_DIAG_20261015/src/{dex_exact,pmed_prior_marginals}.m` | 枚举器与条带转移矩阵（已 vendor） | `protocol/VENDOR_SOURCES.csv` |
| `项目迁移/experiments/BGMRF_TDLC_UAMP_BP_EM_DIAG_20261029/src/tud_bp.m` | 生产 BP（已 vendor 为 `md_bp_ref`） | 同上 |
| `00_research/runs/EXP-20261126-NTN-MRF-ATTRIB/results/diag_slot/*.csv` | V2 的 1960 条记录 | 只读；本轮不写回 |

---

*整改轮。判据、参数、种子与假设在 `config_snapshot.yaml`（`config_hash` 用项目的规范算法封）与
`parameters.csv` 中冻结；身份、验收判决与正式执行三者绑定报告。*
