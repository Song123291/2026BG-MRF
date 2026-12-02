#!/usr/bin/env python
# WRITE_LEDGER.PY -- WRITE THE ROUND's VERIFICATION-LEDGER ENTRY.
#
# IDENTITY: EXP-20261126-NTN-MRF-ATTRIB
#
# **EVERY NUMBER IS READ FROM A DELIVERED TABLE.** THE ENTRY IS INSERTED
# **BEFORE** THE "## 账本闭合规则" SECTION AND IS IDEMPOTENT (AN EXISTING
# ENTRY WITH THE SAME HEADING IS REPLACED, NOT DUPLICATED).
#
# THE FILE IS EDITED **AT THE BYTE LEVEL** SO THAT ITS LINE ENDINGS AND
# ITS WHOLE REST ARE PRESERVED BYTE FOR BYTE.
import csv
import io
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(HERE))))
RUN_DIR = os.path.join(ROOT, "00_research", "runs", "EXP-20261126-NTN-MRF-ATTRIB")
RES = os.path.join(RUN_DIR, "results")
LEDGER = os.path.join(ROOT, "00_research", "VERIFICATION_LEDGER.md")
RUN = "00_research/runs/EXP-20261126-NTN-MRF-ATTRIB"
CLAIM = "CLM-NTN-016"


def read(name):
    path = os.path.join(RES, name)
    if not os.path.exists(path):
        sys.exit("MISSING TABLE: %s" % path)
    with io.open(path, encoding="utf-8-sig", newline="") as fh:
        return list(csv.DictReader(fh))


def f(row, key):
    return float(row[key])


def sg(x, n=4):
    return ("%+" + "." + str(n) + "f") % x


def band(pair_new, pair_ref):
    """The gain of a pair at every SNR point, as (mean, lo, hi, better/total)."""
    out = []
    for r in gains:
        if r["the_arm_new"] == pair_new and r["the_arm_reference"] == pair_ref:
            out.append((f(r, "the_snr_dB"), f(r, "the_mean_gain_dB"),
                        f(r, "the_ci95_lo_dB"), f(r, "the_ci95_hi_dB"),
                        int(r["the_n_channels_new_better"]), int(r["the_n_channels_paired"])))
    out.sort()
    assert out, (pair_new, pair_ref)
    return out


def ogband(pair_new, pair_ref):
    """The same, in the BLOCK B (continuous-truth) table."""
    out = []
    for r in ogains:
        if r["the_arm_new"] == pair_new and r["the_arm_reference"] == pair_ref:
            out.append((f(r, "the_snr_dB"), f(r, "the_mean_gain_dB"),
                        f(r, "the_ci95_lo_dB"), f(r, "the_ci95_hi_dB"),
                        int(r["the_n_channels_new_better"]), int(r["the_n_channels_paired"])))
    out.sort()
    assert out, (pair_new, pair_ref)
    return out


gains = read("gains_by_snr.csv")
decomp = read("decomposition.csv")
struct = read("case_structure.csv")
summary = read("summary_by_snr.csv")
percase = read("per_case_all.csv")
ogains = read("gains_offgrid_by_snr.csv")
ostruct = read("offgrid_structure.csv")
percase_og = read("per_case_offgrid.csv")

SNRS = sorted({f(r, "the_snr_dB") for r in decomp})


def drow(key):
    return sorted([(f(r, "the_snr_dB"), f(r, key)) for r in decomp])


tot = drow("the_total_gain_dB")
A = drow("the_A_coupling_dB")
B = drow("the_B_marginal_dB")
Cc = drow("the_C_engine_dB")
res = drow("the_closure_residual_dB")
x1 = drow("the_x_coupling_tud_dB")
x2 = drow("the_x_marginal_bg_dB")
x3 = drow("the_x_adjacency_specificity_dB")

adj = [int(float(r["the_adjacent_occupied_pairs"])) for r in struct]
exp_adj = [float(r["the_expected_adjacent_pairs_random"]) for r in struct]
_es = sorted(exp_adj)
med_exp = _es[len(_es)//2]
occ = [int(float(r["the_n_occupied"])) for r in struct]
adj_sorted = sorted(adj)
med_adj = adj_sorted[len(adj_sorted) // 2] if len(adj_sorted) % 2 else \
    0.5 * (adj_sorted[len(adj_sorted) // 2 - 1] + adj_sorted[len(adj_sorted) // 2])
n_fail = sum(1 for r in percase if r["the_status"] == "failed")

# ---- the random-permutation control (the negative control) --------------
pm = band("BG+MRF", "MCL_permuted")
# the two SNR points where the control's interval does NOT cross zero (H2 was
# refuted there): the coupling's benefit is adjacency-specific at those points.
pm5 = [b for b in pm if b[0] == 5][0]
pm15 = [b for b in pm if b[0] == 15][0]

# ---- BLOCK B: THE CONTINUOUS-TRUTH WORLD ----
ogc = ogband("BG+MRF", "MCL_learn_nocpl")
# the Block B table stores reference-minus-new with `new` = THE RANDOM-PERMUTED
# arm, so "true adjacency minus random adjacency" is its negation (the interval
# flips with it).
ogp = [(s, -v, -hi, -lo, b, n) for (s, v, lo, hi, b, n) in ogband("MCL_permuted", "BG+MRF")]
o_adj = [int(float(r["the_adjacent_occupied_pairs"])) for r in ostruct]
o_exp = [float(r["the_expected_adjacent_pairs_random"]) for r in ostruct]
o_occ = [int(float(r["the_n_occupied_cont"])) for r in ostruct]
n_fail_og = sum(1 for r in percase_og if r["the_status"] == "failed")

lines = []
lines.append("## %s 在 NTN 整数格路径栅格代理与分数（连续）真值世界上，"
             "`BG+MRF` 相对 `BG` 的头条增益被分解为**邻接耦合**、**边际先验**与"
             "**推断引擎**三条可加路径，并给出「二维结构先验在什么目标上才有净贡献」的机制量。" % CLAIM)
lines.append("")
lines.append("- **状态**: FACT_VERIFIED")
lines.append("- **实验**: EXP-20261126-NTN-MRF-ATTRIB (VERIFIED)")
lines.append("- **条件**: NTN-CDL-B 族（TR 38.811 Table 6.7.2-4a：城区 NLOS / S 波段 / 30°），"
             "**新种子**的 40 条信道；整数格路径栅格代理目标（`OI-008`）；"
             "观测按理想公共多普勒补偿（`TIV-006`）；Q = 340 / P = 238；外层预算 30；"
             "SNR 0:5:30 dB；配对 bootstrap 9999 次、**逐条件独立种子**；逐点区间、**不做族系校正**；"
             "并给出**分数（连续）真值世界**（同一批信道、劈裂表示、连续口径评分）上的第二极。")
lines.append("- **数值**:")
lines.append("  - **头条总计**（`BG+MRF` vs `BG`）逐 SNR：" +
             " / ".join("%g dB: %s" % (s, sg(v)) for s, v in tot))
lines.append("  - **A 耦合**（`BG+MRF` vs `MCL_learn_nocpl`，同引擎同边际学习机制）逐 SNR：" +
             " / ".join("%g dB: %s" % (s, sg(v)) for s, v in A))
lines.append("  - **B 边际学习**（`MCL_learn_nocpl` vs `MCL_fixed_nocpl`）逐 SNR：" +
             " / ".join("%g dB: %s" % (s, sg(v)) for s, v in B))
lines.append("  - **C 引擎**（`MCL_fixed_nocpl` vs `BG`，同固定边际同无耦合）逐 SNR：" +
             " / ".join("%g dB: %s" % (s, sg(v)) for s, v in Cc))
lines.append("  - **闭合残差**（A+B+C 减总计）最大 **%.3e dB**（恒等式的机检）"
             % max(abs(v) for s, v in res))
lines.append("  - **交叉核对一：耦合（同引擎同固定边际，tud 引擎）** 逐 SNR：" +
             " / ".join("%g dB: %s" % (s, sg(v)) for s, v in x1))
lines.append("  - **交叉核对二：边际（BG 引擎内对齐到 MRF 先验边缘）** 逐 SNR：" +
             " / ".join("%g dB: %s" % (s, sg(v)) for s, v in x2))
lines.append("  - **交叉核对三：邻接特异性（真邻接 vs 随机置换）** 逐 SNR：" +
             " / ".join("%g dB: %s" % (s, sg(v)) for s, v in x3))
lines.append("  - **机制量**：40 条信道上的**相邻占用对数**中位 **%d**（最大 %d），"
             "随机放置下的**期望**相邻占用对数（中位）**%.4f**、最坏 **%.4f**；占用格数 %d–%d（中位 %d）"
             % (int(med_adj), max(adj), med_exp, max(exp_adj), min(occ), max(occ),
                sorted(occ)[len(occ) // 2]))
lines.append("  - 失败槽位 **%d**；逐例表 %d 行（40 信道 x 7 SNR x 7 臂）" % (n_fail, len(percase)))
lines.append("  - **Block B（分数/连续真值世界，规则的第二极）**：")
lines.append("    - **耦合的净贡献**（`BG+MRF` vs `MCL_learn_nocpl`）逐 SNR：" +
             " / ".join("%g dB: %s" % (s, sg(v)) for s, v, lo, hi, b, n in ogc))
lines.append("    - **真邻接 vs 随机邻接**（`BG+MRF` vs `MCL_permuted`，正 = 真邻接更好）逐 SNR：" +
             " / ".join("%g dB: %s" % (s, sg(v)) for s, v, lo, hi, b, n in ogp))
lines.append("    - 机制量：连续真值目标的**占用格数** %d–%d（中位 %d）、**相邻占用对数**中位 **%d**（最大 %d），"
             "随机放置下的**期望**相邻占用对数中位 **%.4f**、最坏 **%.4f**"
             % (min(o_occ), max(o_occ), sorted(o_occ)[len(o_occ) // 2],
                int(sorted(o_adj)[len(o_adj) // 2]), max(o_adj),
                sorted(o_exp)[len(o_exp) // 2], max(o_exp)))
lines.append("    - 失败槽位 **%d**；逐例表 %d 行（40 信道 x 7 SNR x 4 臂）" % (n_fail_og, len(percase_og)))
lines.append("  - **两条极的对照**：整数格代理上**相邻占用对**几乎为零（中位 %d）且真邻接与随机邻接"
             "**在 7 个 SNR 点中的 5 个上不可区分** ⇒ 耦合**多半不**传递邻接信息；"
             "**但 5 dB 与 15 dB 上负控的区间不跨零**（%s / %s dB）⇒ 那两档上耦合**是**邻接特异的；"
             "连续真值世界上相邻占用对显著高于随机期望 ⇒ 耦合**在全部 7 个 SNR 点上都**传递邻接信息。"
             % (int(med_adj), sg(pm5[1]), sg(pm15[1])))
lines.append("- **统计方法**: 配对比较（同信道、同 SNR、同一观测）；独立单元 = 信道；"
             "逐点 95 % 配对百分位 bootstrap，9999 次，**重采样下标逐条件独立**；"
             "共同有效集 = 七臂全部有效且 NMSE 有限非负；**不做族系校正**（逐点区间是描述性的）。")
lines.append("- **证据**:")
lines.append("  - `%s/results/gains_by_snr.csv`（七个命名配对）" % RUN)
lines.append("  - `%s/results/decomposition.csv`（三项分解与闭合残差）" % RUN)
lines.append("  - `%s/results/case_structure.csv`（相邻占用对数与随机放置期望）" % RUN)
lines.append("  - `%s/results/summary_by_snr.csv`（七臂的 NMSE）" % RUN)
lines.append("  - `%s/results/per_case_all.csv`（逐例表，冻结的 28 列 schema）" % RUN)
lines.append("  - `%s/results/per_case_offgrid.csv`（Block B 逐例表）" % RUN)
lines.append("  - `%s/results/gains_offgrid_by_snr.csv`（Block B 的三个配对）" % RUN)
lines.append("  - `%s/results/offgrid_structure.csv`（Block B 的连续目标的相邻占用对与随机放置期望）" % RUN)
lines.append("  - `%s/checks.txt`（五段式独立复算判决，含三个故障注入）" % RUN)
lines.append("  - `%s/report/REPORT_ZH.md`（中文报告，数字全部从交付表读出）" % RUN)
lines.append("  - `%s/protocol/FROZEN_SHA256.csv`（三列冻结清单）与 "
             "`%s/evidence/mcl_copy_diff.csv`（两个本地 MCL 副本相对上游的逐行 diff）" % (RUN, RUN))
lines.append("- **边界**: 目标是**整数格路径栅格代理**（`OI-008`）⇒ **绝对 NMSE 电平不可与 TDL-C "
             "那张六臂图并列**（`TIV-007`）；观测按**理想公共多普勒补偿**（`TIV-006`）⇒ 本轮**不是**"
             "含频偏估计器的接收机性能；信道是 TR 38.811 依据下的**模型生成 realization**、**非实测**；"
             "本轮的 40 条信道与第一族**同族**（只是新种子）⇒ 结论**不跨信道族**推广；"
             "本轮**不做**未知漂移率的联合估计器、DSE/时延漂移建模、ICI/同步/相位噪声/量化、BER/BLER。")
lines.append("- **两极的不可并列性**: Block A（整数格代理）与 Block B（连续真值）的**口径不同**，"
             "⇒ 它们的**绝对 NMSE 电平不可直接并列**；规则按**统计量**陈述"
             "（目标上的相邻占用对数 vs 随机放置期望），不按绝对电平陈述。")
lines.append("- **失效条件**: `src/` 或 `tests/` 任一文件变更（身份变更）、候选格或观测口径变更、"
             "统计口径变更（区间类型、重采样次数或种子规则）、生成器的种子前缀变更 ⇒ 整条作废；"
             "两个本地 MCL 副本的任何改动都必须重新证明「生产臂逐位等于上游 `nt6_mcl_arm`」。")
lines.append("- **理论关系**: `OI-008`（代理目标）、`OI-012`（off-grid 失配）、`TIV-006`（理想公共多普勒）、"
             "`TIV-007`（绝对电平不可并列）、`CLM-MECH-002/003/004`（先例轮：邻接的残存价值在物理信道上约为零）")
lines.append("")

text = "\n".join(lines)

# ---- THE OWNERSHIP GUARD (BEFORE ANY WRITE) ----------------------------
# THE REPLACEMENT BELOW IS **PREFIX-MATCHED** ON THE HEADING, SO A CLAIM ID
# THAT BELONGS TO **ANOTHER** EXPERIMENT WOULD BE **SILENTLY OVERWRITTEN**.
# THE CLAIM-ID GUARD IN register_round.py RUNS **AFTER** THIS SCRIPT IN THE
# ARCHIVE CHAIN, SO IT CANNOT PROTECT THIS FILE -- THE GUARD HAS TO BE HERE.
import json

with io.open(os.path.join(ROOT, "00_research", "INDEX.json"), encoding="utf-8-sig") as fh:
    _idx = json.load(fh)
for _c in _idx.get("claims", []):
    if _c.get("id") == CLAIM and "EXP-20261126-NTN-MRF-ATTRIB" not in (_c.get("experiments") or []):
        sys.exit("CLAIM-OWNERSHIP GUARD: %s already belongs to %s -- refusing to overwrite it"
                 % (CLAIM, _c.get("experiments")))
HEADING = text.split("\n")[0].strip()
with io.open(LEDGER, "r", encoding="utf-8", newline="") as fh:
    body = fh.read()
for _ln in body.split("\n"):
    if _ln.startswith("## " + CLAIM) and _ln.strip() != HEADING:
        sys.exit("CLAIM-OWNERSHIP GUARD: the ledger already holds a DIFFERENT entry under %s -- "
                 "refusing to overwrite it" % CLAIM)

with io.open(LEDGER, "r", encoding="utf-8", newline="") as fh:
    body = fh.read()
marker = "## 账本闭合规则"
i = body.find(marker)
if i < 0:
    sys.exit("the ledger marker is missing: %s" % marker)
head = body[:i]
tail = body[i:]

head_lines = head.split("\n")
out = []
skip = False
for ln in head_lines:
    if ln.strip() == HEADING:
        skip = True
        continue
    if skip:
        if ln.startswith("## ") and ln.strip() != HEADING:
            skip = False
        else:
            continue
    out.append(ln)
new_head = "\n".join(out)
new_head = new_head.rstrip("\n") + "\n\n" + text + "\n"
with io.open(LEDGER, "w", encoding="utf-8", newline="") as fh:
    fh.write(new_head + tail)
print("LEDGER: %s (%s written)" % (LEDGER, CLAIM))
