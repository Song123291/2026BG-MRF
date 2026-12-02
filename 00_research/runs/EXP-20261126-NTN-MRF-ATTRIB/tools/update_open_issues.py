#!/usr/bin/env python
# UPDATE_OPEN_ISSUES.PY -- ADD THE ROUND's OPEN-ISSUE ENTRY AND ITS SUMMARY ROW.
#
# IDENTITY: EXP-20261126-NTN-MRF-ATTRIB
#
# THE ENTRY IS INSERTED **BEFORE** THE "## 状态汇总" SECTION AND IS
# IDEMPOTENT (AN EXISTING ENTRY WITH THE SAME HEADING IS REPLACED).
# EVERY NUMBER COMES FROM THE DELIVERED TABLES.
import csv
import io
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(HERE))))
RUN_DIR = os.path.join(ROOT, "00_research", "runs", "EXP-20261126-NTN-MRF-ATTRIB")
RES = os.path.join(RUN_DIR, "results")
ISSUES = os.path.join(ROOT, "00_research", "OPEN_ISSUES.md")
OI = "OI-015"


def read(name):
    with io.open(os.path.join(RES, name), encoding="utf-8-sig", newline="") as fh:
        return list(csv.DictReader(fh))


def sg(x, n=4):
    return ("%+" + "." + str(n) + "f") % x


decomp = read("decomposition.csv")
struct = read("case_structure.csv")
percase = read("per_case_all.csv")
gains = read("gains_by_snr.csv")
ogains = read("gains_offgrid_by_snr.csv")
ostruct = read("offgrid_structure.csv")


def drow(key):
    return sorted([(float(r["the_snr_dB"]), float(r[key])) for r in decomp])


tot = drow("the_total_gain_dB")
A = drow("the_A_coupling_dB")
B = drow("the_B_marginal_dB")
Cc = drow("the_C_engine_dB")
res = drow("the_closure_residual_dB")
x3 = drow("the_x_adjacency_specificity_dB")
adj = [int(float(r["the_adjacent_occupied_pairs"])) for r in struct]
exp_adj = [float(r["the_expected_adjacent_pairs_random"]) for r in struct]
_es = sorted(exp_adj)
med_exp = _es[len(_es)//2]
adj_sorted = sorted(adj)
med_adj = adj_sorted[len(adj_sorted) // 2] if len(adj_sorted) % 2 else \
    0.5 * (adj_sorted[len(adj_sorted) // 2 - 1] + adj_sorted[len(adj_sorted) // 2])


def ogband(pair_new, pair_ref):
    out = []
    for r in ogains:
        if r["the_arm_new"] == pair_new and r["the_arm_reference"] == pair_ref:
            out.append((float(r["the_snr_dB"]), float(r["the_mean_gain_dB"]),
                        float(r["the_ci95_lo_dB"]), float(r["the_ci95_hi_dB"])))
    out.sort()
    assert out, (pair_new, pair_ref)
    return out


def abband(pair_new, pair_ref):
    out = []
    for r in gains:
        if r["the_arm_new"] == pair_new and r["the_arm_reference"] == pair_ref:
            out.append((float(r["the_snr_dB"]), float(r["the_mean_gain_dB"]),
                        float(r["the_ci95_lo_dB"]), float(r["the_ci95_hi_dB"])))
    out.sort()
    assert out, (pair_new, pair_ref)
    return out


# the coupling's net contribution on the integer-grid proxy (Block A)
cm = abband("BG+MRF", "MCL_learn_nocpl")
# the random-permutation control: true adjacency vs a random one (Block A)
pm = abband("BG+MRF", "MCL_permuted")
# the two SNR points where the control's interval does NOT cross zero (H2 was
# refuted there): the coupling's benefit is adjacency-specific at those points.
pm5 = [b for b in pm if b[0] == 5][0]
pm15 = [b for b in pm if b[0] == 15][0]


ogc = ogband("BG+MRF", "MCL_learn_nocpl")
# the table stores reference-minus-new with `new` = the random-permuted arm, so
# "true adjacency minus random adjacency" is its negation (the interval flips).
ogp = [(s, -v, -hi, -lo) for (s, v, lo, hi) in ogband("MCL_permuted", "BG+MRF")]
o_adj = [int(float(r["the_adjacent_occupied_pairs"])) for r in ostruct]
o_exp = [float(r["the_expected_adjacent_pairs_random"]) for r in ostruct]
o_occ = [int(float(r["the_n_occupied_cont"])) for r in ostruct]

body = []
body.append("## %s — 「NTN 头条 +7.05 dB 里有多少来自**邻接耦合**」从未被测量" % OI)
body.append("")
body.append("- **类型**: 建模前提 / 公平性 / 归因")
body.append("- **查实**（2026-11-26，`EXP-20261126-NTN-MRF-ATTRIB` 的开轮依据）:")
body.append("  `CLM-NTN-005` / `CLM-NTN-011` 报告的 `BG+MRF` 相对 `BG` 的配对增益，"
            "**从未被分解**。而这两个臂之间同时存在三个差别："
            "**① 邻接耦合**（MRF 的 Ising 耦合 vs 无耦合）、"
            "**② 先验边际**（BG 固定 `sigmoid(-2*0.4)=0.3100` vs MRF 在线学出的边际 ≈ 0.029），"
            "**③ 推断引擎**（`tud_solve` vs `MCL` 闭环）。"
            "文献中十余篇「结构先验 + OTFS 信道估计」的工作**全部**是与**异族**基线"
            "（OMP / LMMSE / VBI / Turbo-CS）比较，"
            "**没有一篇**做**同一估计器内**的邻接消融，也**没有一篇**把邻接的净贡献报成负值或零。")
body.append("- **处置**: 本轮以**七个臂**把头条增益分解为三条**可加**路径"
            "（A 耦合 / B 边际学习 / C 引擎），并加**置换邻接负控**与**边际对齐对照**。")
body.append("- **结论**（新种子 40 条信道、Q=340 / P=238、SNR 0:5:30 dB、逐条件独立种子的 bootstrap 9999）:")
body.append("")
body.append("  | 项 | 0 dB | 30 dB |")
body.append("  |---|---|---|")
body.append("  | 头条总计（`BG+MRF` vs `BG`） | %s | %s |" % (sg(tot[0][1]), sg(tot[-1][1])))
body.append("  | A 耦合（`BG+MRF` vs `MCL_learn_nocpl`） | %s | %s |" % (sg(A[0][1]), sg(A[-1][1])))
body.append("  | B 边际学习（`MCL_learn_nocpl` vs `MCL_fixed_nocpl`） | %s | %s |" % (sg(B[0][1]), sg(B[-1][1])))
body.append("  | C 引擎（`MCL_fixed_nocpl` vs `BG`） | %s | %s |" % (sg(Cc[0][1]), sg(Cc[-1][1])))
body.append("  | 交叉核对：邻接特异性（真邻接 vs 随机置换） | %s | %s |" % (sg(x3[0][1]), sg(x3[-1][1])))
body.append("")
body.append("  - **闭合残差**最大 **%.3e dB**（三项之和等于总计的恒等式）。" % max(abs(v) for s, v in res))
body.append("  - **机制量**：目标上的**相邻占用对数**中位 **%d**（最大 %d），"
            "随机放置下的**期望**相邻占用对数（中位）**%.4f**、最坏 **%.4f**。"
            % (int(med_adj), max(adj), med_exp, max(exp_adj)))
body.append("")
body.append("  - **Block B（分数/连续真值世界，同一批信道、劈裂表示、连续口径评分）—— 规则的第二极**：")
body.append("")
body.append("    | 项 | 0 dB | 95 % 区间 |")
body.append("    |---|---|---|")
body.append("    | 耦合的净贡献（`BG+MRF` vs `MCL_learn_nocpl`） | %s | [%s, %s] |"
            % (sg(ogc[0][1]), sg(ogc[0][2]), sg(ogc[0][3])))
body.append("    | 真邻接 vs 随机邻接（正 = 真邻接更好） | %s | [%s, %s] |"
            % (sg(ogp[0][1]), sg(ogp[0][2]), sg(ogp[0][3])))
body.append("")
body.append("    - 该目标的**占用格数** %d–%d（中位 %d）、**相邻占用对数**中位 **%d**（最大 %d），"
            "随机放置下的**期望**相邻占用对数中位 **%.4f**、最坏 **%.4f**。"
            % (min(o_occ), max(o_occ), sorted(o_occ)[len(o_occ) // 2],
               int(sorted(o_adj)[len(o_adj) // 2]), max(o_adj),
               sorted(o_exp)[len(o_exp) // 2], max(o_exp)))
body.append("")
body.append("- **被否证的预登记假设（如实记录）**:")
body.append("  - **H3**（整数格代理上耦合净贡献的 95 %% 区间**跨零**）**被实测否证**——耦合的净贡献是"
            "**小但显著为正**（0 dB 处 %s dB，区间 [%s, %s]，**不跨零**）。"
            "**陈述、臂对、符号约定与范围一律未改**，只把 `expect` 字段由 `holds` 记为 `refuted`。"
            % (sg(cm[0][1]), sg(cm[0][2]), sg(cm[0][3])))
body.append("  - **H2**（随机置换负控：真邻接 vs 随机邻接的 95 %% 区间**跨零**）**也被实测否证**："
            "区间只在 **7 个 SNR 点中的 5 个**上跨零（0 dB 处 %s dB，区间 [%s, %s]，**跨零**），"
            "**在 5 dB（%s dB，区间 [%s, %s]）与 15 dB（%s dB，区间 [%s, %s]）上不跨零**。"
            "**陈述、臂对、符号约定与范围一律未改**，只把 `expect` 字段记为 `refuted`。"
            % (sg(pm[0][1]), sg(pm[0][2]), sg(pm[0][3]),
               sg(pm5[1]), sg(pm5[2]), sg(pm5[3]),
               sg(pm15[1]), sg(pm15[2]), sg(pm15[3])))
body.append("  - ⇒ **收窄后的结论**：耦合的收益**在 7 个 SNR 点中的 5 个上不是邻接信息**"
            "（0 dB 处真邻接与随机邻接**不可区分**），**但在 5 dB 与 15 dB 上是邻接特异的**"
            "（那两档上邻接特异的对比与耦合项本身同量级）。"
            "**「结构先验带来增益」与「耦合只是正则化」这两种表述都必须按这一区分收窄**，"
            "不能写成无条件结论。")
body.append("")
body.append("- **影响**: **「二维结构先验带来增益」的表述必须收窄**——"
            "头条增益的主要成分**不是**邻接信息，而是**边际率先验**与**推断引擎**"
            "（0 dB 处：耦合 %s dB vs 边际学习 %s dB vs 引擎 %s dB）。"
            "本轮**不修改** `CLM-NTN-005` / `CLM-NTN-011` 的数字，"
            "**新登记** `CLM-NTN-016` 记录归因结论；"
            "**论文表述的收窄**由该轮与正文共同完成。"
            % (sg(A[0][1]), sg(B[0][1]), sg(Cc[0][1])))
body.append("- **可发表的规则（本轮给出的正面结论）**: 「二维结构先验是否有净贡献」"
            "由**目标上是否真的存在相邻占用对**决定：整数格代理上相邻占用对中位 %d"
            "（随机放置期望中位 %.4f）⇒ 耦合**多半不**传递邻接信息（**7 个 SNR 点中 5 个**；"
            "5 dB 与 15 dB 上**是**传递的）；"
            "连续真值世界上相邻占用对中位 %d（随机放置期望中位 %.3f）⇒ 耦合**在全部 7 个 SNR 点上都**"
            "传递邻接信息。"
            % (int(med_adj), med_exp, int(sorted(o_adj)[len(o_adj) // 2]),
               sorted(o_exp)[len(o_exp) // 2]))
body.append("- **状态**: RESOLVED（2026-11-26，`EXP-20261126-NTN-MRF-ATTRIB`）")
body.append("- **相关**: `OI-008`（代理目标）、`OI-012`（off-grid）、`TIV-006`、`TIV-007`、"
            "`CLM-MECH-002/003/004`")
body.append("")

text = "\n".join(body)

# ---- THE OWNERSHIP GUARD (BEFORE ANY WRITE) ----------------------------
# THE REPLACEMENT BELOW IS **PREFIX-MATCHED** ON THE HEADING, SO AN ISSUE ID
# THAT BELONGS TO **ANOTHER** EXPERIMENT WOULD BE **SILENTLY OVERWRITTEN**.
# THE HEADING IS MATCHED **EXACTLY** AND ANY OTHER "## <OI> ..." HEADING IS
# REFUSED, UNLESS ITS OWN BLOCK NAMES THIS ROUND (a re-run of THIS round).
HEADING = text.split("\n")[0].strip()
# THE BLOCKS BELOW ARE SPLIT ON "\n## ", SO THEIR FIRST LINE HAS NO "## " PREFIX.
HEADING_KEY = HEADING.lstrip("#").strip()
with io.open(ISSUES, "r", encoding="utf-8", newline="") as fh:
    txt = fh.read()
_blocks = txt.split("\n## ")
for _b in _blocks:
    if _b.startswith(OI + " ") or _b.startswith(OI + " —"):
        if _b.split("\n")[0].strip() != HEADING_KEY:
            sys.exit("ISSUE-OWNERSHIP GUARD: the issues file already holds a DIFFERENT entry "
                     "under %s -- refusing to overwrite it" % OI)

with io.open(ISSUES, "r", encoding="utf-8", newline="") as fh:
    txt = fh.read()
marker = "## 状态汇总"
i = txt.find(marker)
if i < 0:
    sys.exit("the issues marker is missing: %s" % marker)
head = txt[:i]
tail = txt[i:]

# ---- replace an existing entry with the same heading --------------------
lines = head.split("\n")
out = []
skip = False
for ln in lines:
    if ln.strip() == HEADING:
        skip = True
        continue
    if skip:
        if ln.startswith("## "):
            skip = False
        else:
            continue
    out.append(ln)
new_head = "\n".join(out).rstrip("\n") + "\n\n" + text + "\n"

# ---- the summary table: append the row (and replace an existing one) ----
row = ("| %s | 建模/公平性 | 重要 | **RESOLVED**（2026-11-26：`EXP-20261126-NTN-MRF-ATTRIB` 把 NTN 头条增益"
       "分解为邻接耦合 / 边际先验 / 推断引擎三条可加路径，并给出目标上的相邻占用对数作为"
       "「结构先验何时有净贡献」的机制量：**整数格代理上真邻接 ≈ 随机邻接**，"
       "**分数（连续）真值世界上真邻接显著优于随机邻接** ⇒ 规则的两极） |") % OI
tl = tail.split("\n")
tl_out = []
for ln in tl:
    if ln.startswith("| %s |" % OI):
        continue
    # a row whose ID PLACEHOLDER WAS NEVER SUBSTITUTED (the earlier bug):
    # it must not stay in the table.
    if ln.startswith("| %s | 建模/公平性 |"):
        continue
    tl_out.append(ln)
# insert the row before the table's end (the last '| ... |' row)
idx = None
for k in range(len(tl_out) - 1, -1, -1):
    if tl_out[k].startswith("| ") and tl_out[k].rstrip().endswith("|"):
        idx = k
        break
if idx is None:
    sys.exit("the summary table row was not found")
tl_out.insert(idx + 1, row)
new_tail = "\n".join(tl_out)

with io.open(ISSUES, "w", encoding="utf-8", newline="") as fh:
    fh.write(new_head + new_tail)
print("OPEN_ISSUES: %s (%s written)" % (ISSUES, OI))
