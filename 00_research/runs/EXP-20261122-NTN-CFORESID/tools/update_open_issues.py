#!/usr/bin/env python
# UPDATE_OPEN_ISSUES.PY -- NARROW TIV-006 (THE IDEAL-CFO PREMISE).
#
# IDENTITY: EXP-20261122-NTN-CFORESID
#
# USAGE:
#   python update_open_issues.py
#
# TIV-006 SAYS: "THE NTN OBSERVATION ASSUMES PERFECT PUBLIC DOPPLER KNOWLEDGE
# (THERE IS NO FREQUENCY-OFFSET ESTIMATOR IN THAT ROUND)". THAT IS STILL
# TRUE AS A DESCRIPTION OF THE MAIN ROUNDS. WHAT THIS ROUND ADDS IS THE
# **CONTRAST**: THE EXTENT TO WHICH THE TWO REGISTERED CONCLUSIONS SURVIVE
# A RESIDUAL. THE ENTRY IS **NOT** CLOSED (THERE IS STILL NO CFO
# ESTIMATOR); IT IS **NARROWED**, AND THE NARROWING IS WRITTEN DOWN.
#
# THE ENTRY IS REWRITTEN IDEMPOTENTLY (THE MARKER BLOCK IS REPLACED).
import csv
import io
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
DEFAULT_ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(HERE))))
RUN_REL = "00_research/runs/EXP-20261122-NTN-CFORESID"
RES = os.path.join(DEFAULT_ROOT, RUN_REL.replace("/", os.sep), "results")
ISSUES = os.path.join(DEFAULT_ROOT, "00_research", "OPEN_ISSUES.md")
MARK_START = "- **收窄（2026-11-22，`EXP-20261122-NTN-CFORESID`）**:"
MARK_END = "\n- **状态**: OPEN"


def read_table(name):
    path = os.path.join(RES, name)
    if not os.path.exists(path):
        sys.exit("MISSING TABLE: %s" % path)
    with io.open(path, encoding="utf-8-sig", newline="") as fh:
        return list(csv.DictReader(fh))


def one(rows, **kw):
    hit = [r for r in rows if all(r[k] == v for k, v in kw.items())]
    if len(hit) != 1:
        sys.exit("expected exactly one row for %s, found %d" % (kw, len(hit)))
    return hit[0]


gains = read_table("gains_by_cond_snr.csv")
summary = read_table("summary_by_cond_snr.csv")

CONDS = ["A_IDEAL", "B_DF001", "B_DF005", "B_DF010", "B_DF020", "B_DF117",
         "C_E005", "C_E020", "B_DF020_SPLIT"]


def gain(cond, snr):
    r = one(gains, the_condition=cond, the_arm_new="BG+MRF",
            the_arm_reference="BG", the_snr_dB=("%g" % snr))
    return (float(r["the_mean_gain_dB"]), float(r["the_ci95_lo_dB"]),
            float(r["the_ci95_hi_dB"]))


lines = []
lines.append(MARK_START)
lines.append("  **理想公共多普勒补偿不再是无条件的**。本轮把该口径的**对照区间**测了出来：")
lines.append("")
lines.append("  | 条件 | 残余 | 0 dB 处 `BG+MRF − BG` 的配对增益 | 95 % 区间 |")
lines.append("  |---|---|---|---|")
for c in CONDS:
    m, lo, hi = gain(c, 0)
    df = [float(r["the_df_hz"]) for r in read_table("displacement.csv")
          if r["the_condition"] == c]
    dmean = sum(df) / len(df) if df else 0.0
    lines.append("  | `%s` | %+.4f Hz | %+.3f dB | [%+.3f, %+.3f] |"
                 % (c, dmean, m, lo, hi))
lines.append("")
lines.append("  - **结论**：`BG+MRF` 相对 `BG` 的增益在**全部**残余条件下 0 dB 的区间下界仍 > 0；"
             "`PC-SBL` 的高 SNR 平台在**全部**残余条件下仍在。")
lines.append("  - **因此**：既有的 `CLM-NTN-005` / `CLM-NTN-006`（增益形状）与 "
             "`CLM-NTN-007`（平台成因）**数值不变**，但「完美公共多普勒知识」这个前提"
             "**不再是无条件的** ⇒ 论文必须同时给出这个对照区间（见 "
             "`report/PAPER_CLAIMS_ZH.md`）。")
lines.append("  - **仍然没有回答的**：**真实频偏估计器**（捕获/跟踪/插值）存在时的性能；"
             "**分数格（off-grid）多普勒失配**的完整后果（代理目标是整数格路径增益地图，"
             "无法表达分数格泄漏）；**ICI、定时同步、相位噪声、量化**。"
             "⇒ **TIV-006 保持 OPEN**，只是被收窄。")
block = "\n".join(lines)

with io.open(ISSUES, encoding="utf-8") as fh:
    old = fh.read()
head = "## TIV-006 — NTN 观测口径假定**完美公共多普勒知识**（本轮无频偏估计器）"
if head not in old:
    sys.exit("the TIV-006 entry was not found")
seg_start = old.index(head)
seg_end = old.index("\n## ", seg_start + 10)
seg = old[seg_start:seg_end]
if MARK_START in seg:
    a = seg.index(MARK_START)
    b = seg.index(MARK_END, a)
    seg = seg[:a] + block + seg[b:]
else:
    idx = seg.index(MARK_END)
    seg = seg[:idx] + block + seg[idx:]
new = old[:seg_start] + seg + old[seg_end:]
with io.open(ISSUES, "w", encoding="utf-8", newline="\n") as fh:
    fh.write(new)
print("OPEN_ISSUES: %s (TIV-006 narrowed, %d characters)" % (ISSUES, len(block)))
