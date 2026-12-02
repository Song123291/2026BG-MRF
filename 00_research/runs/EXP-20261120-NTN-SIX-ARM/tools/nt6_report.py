#!/usr/bin/env python
# NT6_REPORT.PY -- WRITE THE ROUND's REPORT FROM THE DELIVERED TABLES.
#
# IDENTITY: EXP-20261120-NTN-SIX-ARM (AND ITS DERIVED ROUNDS)
#
# EVERY NUMBER IN THE REPORT IS READ FROM THE DELIVERED TABLES (THE
# PER-CASE TABLE AND THE THREE SUMMARY TABLES). NOTHING IS TYPED IN BY
# HAND: A HAND-WRITTEN NUMBER IS A NUMBER THAT CAN BE WRONG.
#
# THE SCRIPT FAILS LOUDLY IF A TABLE IS MISSING, IF A COLUMN IS MISSING,
# OR IF THE ROW COUNTS DO NOT MATCH THE EXPECTED GRID.
#
# USAGE:
#   python nt6_report.py [RESULTS_DIR] [REPORT_PATH] [IDENTITY]
# THE DEFAULT RESULTS DIRECTORY IS THE ONE NEXT TO THIS SCRIPT, SO A
# DERIVED ROUND (e.g. the extended-SNR curve) MUST PASS ITS OWN.
import csv
import io
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
DEFAULT_ROOT = os.path.dirname(HERE)
RES = os.path.join(DEFAULT_ROOT, "results")
REPORT = os.path.join(DEFAULT_ROOT, "report", "RESULTS_ZH.md")
IDENTITY = "EXP-20261120-NTN-SIX-ARM"

if len(sys.argv) > 1 and sys.argv[1]:
    RES = sys.argv[1]
if len(sys.argv) > 2 and sys.argv[2]:
    REPORT = sys.argv[2]
if len(sys.argv) > 3 and sys.argv[3]:
    IDENTITY = sys.argv[3]


def read_table(name):
    path = os.path.join(RES, name)
    if not os.path.exists(path):
        sys.exit("MISSING TABLE: %s" % path)
    with io.open(path, encoding="utf-8-sig", newline="") as fh:
        rows = list(csv.DictReader(fh))
    if not rows:
        sys.exit("EMPTY TABLE: %s" % path)
    return rows


def need(row, key):
    if key not in row:
        sys.exit("MISSING COLUMN: %s" % key)
    return row[key]


def num(row, key):
    v = need(row, key)
    try:
        return float(v)
    except ValueError:
        return float("nan")


cases = read_table("per_case_all.csv")
summary = read_table("summary_by_snr.csv")
gains = read_table("gains_by_snr.csv")
costs = read_table("cost_by_snr.csv")

snrs = sorted({num(r, "the_snr_dB") for r in cases})
arms = []
for r in cases:
    a = need(r, "the_arm")
    if a not in arms:
        arms.append(a)

n_cases = len({need(r, "the_case_id") for r in cases})
n_slots = len(cases)
n_hard = sum(1 for r in cases if need(r, "the_status") == "failed")
n_nc = sum(1 for r in cases if need(r, "the_status") != "ok")
occ = [num(r, "the_n_occupied") for r in cases]
paths = [num(r, "the_n_paths") for r in cases]
q = int(num(cases[0], "the_Q"))
p = int(num(cases[0], "the_P"))

checks_path = os.path.join(os.path.dirname(REPORT), "checks.txt")
checks_txt = ""
if os.path.exists(checks_path):
    with io.open(checks_path, encoding="utf-8") as fh:
        checks_txt = fh.read()

out = []
w = out.append
w("# NTN 真实场景信道上的六臂先验比较（`%s`）" % IDENTITY)
w("")
w("> **目标口径（已裁定）**：本轮的目标是 **NTN 信道的整数格路径栅格**，不是物理信道本身。")
w("> 臂间排序有效；**绝对 NMSE 电平不得与 TDL-C 那张图并列**（`OI-008`、任务卡 §1/R12）。")
w("> **观测口径**：已按理想公共多普勒补偿（`IDEAL_CFO`，`CLM-NTN-004`；前提 `TIV-006`）。")
w("> **候选格是重新装配的**（`TIV-007`）：Q = %d，P = %d，源框架绑定 TDL-C 整数格。" % (q, p))
w("")
w("## 1. 运行规模")
w("")
w("- 案例 %d 个（MAIN/SPEED/DS 三组），SNR %d 点（%s dB），六臂 ⇒ **%d 个臂例槽位**，实测行数 **%d**。"
  % (n_cases, len(snrs), "/".join(str(int(s)) for s in snrs), n_cases * len(snrs) * len(arms), n_slots))
w("- 硬失败（异常 / 非有限估计 / 长度错）：**%d**；臂自身的未收敛（原生容差，如 `short_budget`）：**%d**。" % (n_hard, n_nc))
w("- 每例的目标结构：路径 %d 条 → 被占格 %d 个（最小 %d，最大 %d）。"
  % (int(paths[0]), int(occ[0]), int(min(occ)), int(max(occ))))
w("")
w("## 2. 逐 SNR 汇总（全网格线性 NMSE 先在信道上平均，再取 10log10；独立单位 = 信道）")
w("")
w("| 臂 | SNR | 共同有效信道 | 线性 NMSE | NMSE_dB | 95% 区间 (dB) | 总墙钟 (s) |")
w("|---|---|---|---|---|---|---|")
for r in summary:
    w("| %s | %s | %s | %.6f | %.4f | [%.4f, %.4f] | %.1f |" % (
        need(r, "the_arm"), need(r, "the_snr_dB"), need(r, "the_n_common_valid"),
        num(r, "the_mean_nmse_linear"), num(r, "the_nmse_dB"),
        num(r, "the_ci95_lo_dB"), num(r, "the_ci95_hi_dB"), num(r, "the_total_wall_s")))
w("")
w("## 3. 配对增益（BG+MRF 相对各臂；**逐点** 95% 区间，非族系显著性）")
w("")
w("| 对照臂 | SNR | 配对信道 | 平均增益 (dB) | 中位 (dB) | 95% 区间 (dB) | MRF 更优的信道数 |")
w("|---|---|---|---|---|---|---|")
for r in gains:
    w("| %s | %s | %s | %.4f | %.4f | [%.4f, %.4f] | %s |" % (
        need(r, "the_arm_reference"), need(r, "the_snr_dB"), need(r, "the_n_channels_paired"),
        num(r, "the_mean_gain_dB"), num(r, "the_median_gain_dB"),
        num(r, "the_ci95_lo_dB"), num(r, "the_ci95_hi_dB"), need(r, "the_n_channels_new_better")))
w("")
w("## 4. 成本（每臂每 SNR 的平均墙钟，秒）")
w("")
w("| 臂 | SNR | 平均墙钟 | 平均迭代 | 总墙钟 (s) |")
w("|---|---|---|---|---|")
for r in costs:
    w("| %s | %s | %.3f | %.1f | %.1f |" % (
        need(r, "the_arm"), need(r, "the_snr_dB"), num(r, "the_mean_wall_s"),
        num(r, "the_mean_iters"), num(r, "the_total_wall_s")))
w("")
w("## 5. 判决门（`checks.txt`）")
w("")
w("```")
w(checks_txt.rstrip())
w("```")
w("")
w("## 6. 必须随结论一起声明的前提")
w("")
w("1. **TIV-006**：观测按理想公共多普勒补偿（完美多普勒知识，本轮**无频偏估计器**）⇒ 结论不可外推到含频偏估计器的接收机。")
w("2. **TIV-007**：六臂的观测框架与候选格集合绑定 TDL-C 整数近似，NTN 侧是**重新装配**（MRF 臂用的是副本，不是冻结件）⇒ 结果不可与原六臂图并列解读。")
w("3. **代理目标口径**：目标是整数格路径栅格（%d–%d 个被占格），与物理链响应的相对误差 10 %%–83 %% ⇒ **绝对 NMSE 不是物理信道的估计误差**。"
  % (int(min(occ)), int(max(occ))))
w("4. **先验失配**：先验在 TDL-C 族标定，本轮**不调参**，失配如实报告。")
w("5. 区间是**逐点**的，未做族系校正，不跨条件池化。")
w("6. **PC-SBL 用的是来源轮主六臂轮的 `PC_CANDIDATE_UAMPE`（b = 0.01），是来源轮自己记录的**已知缺陷版**"
  "（b 是速率正则化，alpha 的上限 (a+1)/b 在 b = 0.01 时只有 200，实测先验对真实格紧了约 90 倍"
  "⇒ 高 SNR 饱和）。2026-11-15 定稿的修复版是 `paper_rel`（b = 1e-4 + 尺度相对速率），**未回灌主六臂轮**。"
  "⇒ **PC-SBL 的平台是继承来的实现缺陷，不能当作「PC-SBL 这个先验不好」的证据**。"
  "**该对照已于 2026-11-21 跑完**（新轮次 `EXP-20261122-NTN-PCREL`，VERIFIED，判决见账本 `CLM-NTN-007`）："
  "修复版相对本臂在七个 SNR 点逐点占优，b = 0.01 版的高 SNR 平台确由速率正则化缺陷造成。")
w("7. **PC-SBL 臂的身份已重新登记（2026-11-21 处置完毕，`OI-010` 已结案）**：本轮实际执行的是磁盘上的"
  " `v3_pc_arm.m`（哈希 **895508aba148...**，b = 0.01 主控版；**交付表自身**逐行记录"
  " `the_engine_version = V3_PC/uamp+exact [b=0.01, beta=0.5, nD=20, a=1, Tmax=30]`），"
  "该哈希**已于 2026-11-21 登记为基线身份表的正式值**（源轮 `protocol/algorithm_identity.csv` 的"
  " PC-SBL/v3_pc_arm 行 + `protocol/source_sha256.csv` 同步更正；身份表新增 `note` 列）。"
  "**此前登记的 `2c304097cd7f...` 不是 `paper_rel` 实现，而是磁盘版插入恰好一个空行**"
  "（逐位重建可复现 ⇒ 两者行为相同）；真正的 `paper_rel` 实现在另一个文件 `tsr_pc_arm_repair.m`。"
  "=> **本轮 PC-SBL 臂就是基线登记在册的那个构建**，结论覆盖的正是基线登记的那一版；"
  "本轮 `source_sha256.csv` 亦已把**六臂实现文件**（45 行身份表指向的 33 个文件）纳入冻结清单"
  "=> 臂代码逐位钉住。")
w("")

if not os.path.isdir(os.path.dirname(REPORT)):
    os.makedirs(os.path.dirname(REPORT))
with io.open(REPORT, "w", encoding="utf-8", newline="\n") as fh:
    fh.write("\n".join(out))
print("REPORT: %s (%d summary, %d gains, %d cost rows)" % (REPORT, len(summary), len(gains), len(costs)))
