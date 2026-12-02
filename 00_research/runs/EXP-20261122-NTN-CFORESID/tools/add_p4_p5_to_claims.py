#!/usr/bin/env python3
"""ADD THE REVIEW'S P-4/P-5 ITEMS TO THE PAPER-CLAIMS TEMPLATE.

IDENTITY: EXP-20261122-NTN-CFORESID

THE REVIEW (`00_research/METHODOLOGY_REVIEW_20261123.md`, items P-4/P-5)
FOUND THREE THINGS THE WORDING FILE DID NOT YET CARRY:

  * the off-grid result may be quoted as a **GAP**, never as a **RANKING**;
  * the gain comparisons are **pointwise**, with **no family-wise correction**;
  * 40 channels x 2 scenario points are **directional** evidence, **not** a
    power analysis.

THE TEMPLATE IS EDITED (NOT THE DELIVERABLE): THE DELIVERABLE IS REGENERATED
FROM IT BY `tools/fill_claims_numbers.py`, SO EVERY NUMBER IN IT COMES FROM
THE DELIVERED TABLES. THE THREE ADDITIONS BELOW CARRY **NO NUMBER** ON
PURPOSE (THEY POINT AT THE TABLES), SO NO NEW MARKER IS NEEDED.

THE TOOL IS **IDEMPOTENT**: RUNNING IT TWICE CHANGES NOTHING THE SECOND TIME.

USAGE:  python add_p4_p5_to_claims.py <ROUND_DIR>
"""
import io
import os
import sys

ROUND = sys.argv[1] if len(sys.argv) > 1 else "EXP-20261122-NTN-CFORESID"
TPL = os.path.join(ROUND, "report", "PAPER_CLAIMS_ZH.template.md")

MARK_14 = "| ⑭ |"
MARK_15 = "| ⑮ |"
LIMIT_4 = "4. **统计口径**"

s = io.open(TPL, encoding="utf-8").read()

if MARK_14 in s or MARK_15 in s or LIMIT_4 in s:
    print("the template already carries the P-4/P-5 rows (idempotent: nothing to do)")
    raise SystemExit(0)

lines = s.split("\n")
row13 = None
for i, l in enumerate(lines):
    if l.startswith("| ⑬"):
        row13 = i
        break
if row13 is None:
    sys.exit("the row 13 anchor was not found")

NEW_ROWS = [
    MARK_14 + " 「本文引用了 off-grid 情形下的**七臂名次**」 | 名次在 off-grid 下**不保证保持**（逐 SNR 点的名次一致性见 "
    "`EXP-20261122-NTN-OFFGRID/results/ranking_by_snr.csv`）；换位都发生在**代理口径下彼此接近的近并列臂之间** "
    "⇒ 只能引用**差距**，不能引用**名次** |",
    MARK_15 + " 「本文的增益比较经过**族系校正**，或本文对其做了**统计功效**论证」 | 区间是**逐点**的（配对 bootstrap，"
    "**无族系校正**）；40 条信道 × 2 个标准场景点提供的是**方向性**证据，**不是**功效论证 |",
]
lines = lines[:row13 + 1] + NEW_ROWS + lines[row13 + 1:]
s = "\n".join(lines)

OLD_LIMIT = "3. **模型生成**：信道是 TR 38.811 依据下的模型生成 realization，**不是实测记录**。"
if OLD_LIMIT not in s:
    sys.exit("the third limit anchor was not found")
s = s.replace(OLD_LIMIT, OLD_LIMIT + "\n"
              + LIMIT_4 + "：增益区间是**逐点**的（配对 bootstrap，**无族系校正**）；40 条信道 × 2 个标准场景点"
              "是**方向性**证据，**不是**功效论证 ⇒ 结论的强度限于「在本文所选场景与样本上观察到的方向」。", 1)
s = s.replace("### 2.2 本轮新暴露出来的五条（同样不得声称）",
              "### 2.2 本轮新暴露出来的七条（同样不得声称）")
s = s.replace("### 2.3 三条**必须同时出现**的限制（不能只写结论不写限制）",
              "### 2.3 四条**必须同时出现**的限制（不能只写结论不写限制）")

io.open(TPL, "w", encoding="utf-8", newline="\n").write(s)
print("the template now carries P-4/P-5: the off-grid ranking row, the family-wise-correction "
      "and power-analysis row, and the fourth limit (the statistics).")
