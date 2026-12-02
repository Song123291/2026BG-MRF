#!/usr/bin/env python
# UPDATE_OPEN_ISSUES.PY -- CLOSE OI-012 (THE OFF-GRID / FRACTIONAL-DELAY
# MISMATCH WAS NEVER QUANTIFIED).
#
# IDENTITY: EXP-20261122-NTN-OFFGRID
#
# USAGE:
#   python update_open_issues.py
#
# OI-012 SAYS: "THE OFF-GRID / FRACTIONAL-DELAY MISMATCH'S INFLUENCE ON THE
# CONCLUSIONS WAS NEVER QUANTIFIED". THIS ROUND QUANTIFIES IT: THE SAME
# SEVEN ARMS ARE RUN IN TWO WORLDS (GRID = THE INTEGER-GRID TRUTH, THE
# UPSTREAM's PROTOCOL BIT FOR BIT; OFFGRID = THE CONTINUOUS TRUTH, SPLIT
# OVER THE FRACTIONAL BINS WITH THE ENERGY PRESERVED) AND EVERY ESTIMATE IS
# SCORED UNDER TWO CRITERIA (SC_I = THE FROZEN nt6_score AGAINST THE
# INTEGER-GRID TRUTH; SC_C = THE NEW og_score_cont AGAINST THE CONTINUOUS
# TRUTH).
#
# TWO EDITS, BOTH **IDEMPOTENT** AND BOTH **LIMITED TO OI-012**:
#   (1) THE ENTRY: AN EXPLANATORY BLOCK IS INSERTED (OR REPLACED) AT THE
#       END OF THE OI-012 SECTION.
#   (2) THE STATUS CELL OF THE OI-012 ROW IN THE "## 状态汇总" TABLE.
# NO OTHER ISSUE IS TOUCHED.
#
# THE WORDING OF THE VERDICT IS **NOT** WRITTEN HERE: IT IS LEFT AS THE
# PLACEHOLDER TOKEN %%FILL_AFTER_RESULTS%% AND THE AUTHOR FILLS IT IN ONCE
# THE MAIN RESULTS ARE IN (THREE PLACES: THE BLOCK's HEADLINE, THE BLOCK's
# CONCLUSION AND THE TABLE's STATUS CELL). AN OI-012 ENTRY (OR A STATUS
# CELL) THAT HAS ALREADY BEEN FILLED IN IS LEFT AS IT IS.
import csv
import io
import os
import sys
from statistics import median

HERE = os.path.dirname(os.path.abspath(__file__))
DEFAULT_ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(HERE))))
EXP_ID = "EXP-20261122-NTN-OFFGRID"
RUN = "00_research/runs/" + EXP_ID
RUN_REL = RUN
RES = os.path.join(DEFAULT_ROOT, RUN.replace("/", os.sep), "results")
ISSUES = os.path.join(DEFAULT_ROOT, "00_research", "OPEN_ISSUES.md")
MARK_START = "- **收口（2026-11-21，`EXP-20261122-NTN-OFFGRID`）**:"
MARK_END = "\n- **状态**: RESOLVED（2026-11-21，`EXP-20261122-NTN-OFFGRID`）"
FILL_HEADLINE = io.open(os.path.join(HERE, "fill_headline.txt"), encoding="utf-8").read().strip()
if not FILL_HEADLINE:
    sys.exit("the text file tools/fill_headline.txt is empty)")
FILL_VERDICT = io.open(os.path.join(HERE, "fill_verdict.txt"), encoding="utf-8").read().strip()
if not FILL_VERDICT:
    sys.exit("the text file tools/fill_verdict.txt is empty)")
FILL_STATUS = io.open(os.path.join(HERE, "fill_status.txt"), encoding="utf-8").read().strip()
if not FILL_STATUS:
    sys.exit("the text file tools/fill_status.txt is empty)")
ALL_TOKENS = (FILL_HEADLINE, FILL_VERDICT, FILL_STATUS)
OLD_STATUS = "OPEN（off-grid/分数时延失配从未被量化）"
HEAD = "## OI-012 — **off-grid / 分数时延失配**对结论的影响从未被量化"


def read_table(name):
    path = os.path.join(RES, name)
    if not os.path.exists(path):
        sys.exit("MISSING TABLE: %s" % path)
    with io.open(path, encoding="utf-8-sig", newline="") as fh:
        return list(csv.DictReader(fh))


def num(row, key):
    return float(row[key])


def _eq(a, b):
    """THE VALUES ARE COMPARED NUMERICALLY WHEN BOTH SIDES PARSE AS A NUMBER
    (THE TABLES ARE WRITTEN WITH %.17g, SO 0 IS '0' AND 0.5 IS '0.5')."""
    try:
        return float(a) == float(b)
    except (TypeError, ValueError):
        return a == b


def one(rows, **kw):
    hit = [r for r in rows if all(_eq(r[k], v) for k, v in kw.items())]
    if len(hit) != 1:
        sys.exit("expected exactly one row for %s, found %d" % (kw, len(hit)))
    return hit[0]


def sel(rows, **kw):
    return [r for r in rows if all(_eq(r[k], v) for k, v in kw.items())]


summary = read_table("summary_by_snr.csv")
ranks = read_table("ranking_by_snr.csv")
floor = read_table("floor_by_case.csv")

snrs = sorted({num(r, "the_snr_dB") for r in summary})


def order(world, scorer, snr):
    """THE ORDER OF THE ARMS (1 = THE BEST) AT ONE SNR POINT."""
    rows = sel(ranks, the_world_id=world, the_scorer=scorer, the_snr_dB=snr)
    rows.sort(key=lambda r: int(num(r, "the_rank")))
    return [r["the_arm"] for r in rows]


n_rank_same = sum(1 for s in snrs
                   if order("GRID", "SC_I", s) == order("OFFGRID", "SC_C", s))

fl_split = [num(r, "the_floor_cont_dB") for r in floor]
fl_dir = [num(r, "the_dirichlet_floor_dB") for r in floor]
out_split = [num(r, "the_energy_cont_outside_frac") for r in floor]
out_dir = [num(r, "the_dirichlet_outside_frac") for r in floor]

lines = []
# %%FILL_AFTER_RESULTS%% -- THE AUTHOR FILLS THIS IN ONCE THE MAIN RESULTS
# ARE IN: THE ONE-LINE SUMMARY OF WHAT THE OFF-GRID COST DID.
lines.append(MARK_START + " " + FILL_HEADLINE)
lines.append("  **off-grid / 分数时延失配对结论的影响第一次被量化**（`OI-012`）。"
             "本轮把「真值被量化到整数格」这一步的代价**单独隔离出来**：")
lines.append("")
lines.append("  - 两个世界（`GRID` = 整数格真值，**逐位就是上游程序**；`OFFGRID` = 连续真值的"
             "能量守恒分数格劈裂）× 两个评分口径（`SC_I` = 冻结评分器 `nt6_score` 对整数格目标；"
             "`SC_C` = 新评分器 `og_score_cont` 对连续目标）；七臂、同一批信道、同一批种子、"
             "同一 30 轮外层预算、同一 SNR 网格 ⇒ **单因子**对照。")
lines.append("")
lines.append("  | 量 | 读数（40 条信道） |")
lines.append("  |---|---|")
lines.append("  | 劈裂口径的**地板**（整数格代理到连续真值的距离）的中位数 | %.4f dB |"
             % median(fl_split))
lines.append("  | 匹配滤波（DD 域）口径的**地板**的中位数 | %.4f dB |" % median(fl_dir))
lines.append("  | 劈裂口径的**候选格外能量占比**的中位数 | %.4f %% |"
             % (100 * median(out_split)))
lines.append("  | 匹配滤波口径的**候选格外能量占比**的中位数 | %.4f %% |"
             % (100 * median(out_dir)))
lines.append("  | 两口径的七臂名次**完全相同**的 SNR 点数 | %d / %d |"
             % (n_rank_same, len(snrs)))
lines.append("")
# %%FILL_AFTER_RESULTS%% -- THE AUTHOR FILLS THIS IN ONCE THE MAIN RESULTS
# ARE IN: THE VERDICT (WHAT THE OFF-GRID COST DID TO THE CONCLUSIONS, AND
# WHAT THE PAPER MUST THEREFORE SAY).
lines.append("  - **结论与因此**：" + FILL_VERDICT)
lines.append("  - **仍然没有回答的**：**真实分数时延估计器**存在时的性能、"
             "**ICI**、**定时同步**、**相位噪声**、**量化**；"
             "**连续口径是本工程的一个明确约定**（劈裂 = 观测口径、匹配滤波 = 诊断口径），"
             "**不是**唯一的「连续真值表示」；本轮**故意**复用同一批 40 条信道 ⇒ "
             "**不是独立确认**。")
lines.append(MARK_END)
block = "\n".join(lines)

with io.open(ISSUES, encoding="utf-8") as fh:
    old = fh.read()
if HEAD not in old:
    sys.exit("the OI-012 entry was not found")
seg_start = old.index(HEAD)
seg_end = old.index("\n## ", seg_start + 10)
seg = old[seg_start:seg_end]
entry_filled = False
if MARK_START in seg:
    a = seg.index(MARK_START)
    b = seg.index(MARK_END, a) + len(MARK_END)
    if not any(tok in seg[a:b] for tok in ALL_TOKENS):
        # THE ENTRY HAS ALREADY BEEN FILLED IN: LEAVE IT EXACTLY AS IT IS.
        entry_filled = True
    else:
        seg = seg[:a] + block + seg[b:]
else:
    seg = seg.rstrip("\n") + "\n\n" + block + "\n"
new = old[:seg_start] + seg + old[seg_end:]

# ---- THE STATUS CELL OF THE OI-012 ROW IN THE "## 状态汇总" TABLE -------
lines_all = new.split("\n")
hit = None
for i, ln in enumerate(lines_all):
    cells = [c.strip() for c in ln.split("|")]
    if len(cells) >= 4 and cells[1] == "OI-012":
        hit = i
        break
if hit is None:
    sys.exit("the OI-012 row was not found in the summary table")
cells = [c.strip() for c in lines_all[hit].split("|")]
trailing = (cells[-1] == "")
body = cells[1:-1] if trailing else cells[1:]
status = body[-1]
cell_filled = False
if not any(tok in status for tok in ALL_TOKENS) and status != OLD_STATUS:
    # THE CELL HAS ALREADY BEEN FILLED IN: LEAVE IT EXACTLY AS IT IS.
    cell_filled = True
else:
    # %%FILL_AFTER_RESULTS%% -- THE AUTHOR FILLS THIS IN ONCE THE MAIN
    # RESULTS ARE IN: THE STATUS WORDING (E.G. "RESOLVED（2026-11-21：...）").
    lines_all[hit] = "| " + " | ".join(body[:-1] + [FILL_STATUS]) + (" |" if trailing else "")
    new = "\n".join(lines_all)

if entry_filled and cell_filled:
    print("OPEN_ISSUES: %s (OI-012 has already been filled in; it is left "
          "untouched)" % ISSUES)
    sys.exit(0)

with io.open(ISSUES, "w", encoding="utf-8", newline="\n") as fh:
    fh.write(new)
print("OPEN_ISSUES: %s (OI-012 closed, %d characters; the entry was %s)"
      % (ISSUES, len(block), "kept as it is" if entry_filled else "rewritten"))
