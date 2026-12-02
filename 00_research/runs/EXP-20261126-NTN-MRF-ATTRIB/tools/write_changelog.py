#!/usr/bin/env python
# WRITE_CHANGELOG.PY -- WRITE THE ROUND's CHANGELOG ENTRY.
#
# IDENTITY: EXP-20261126-NTN-MRF-ATTRIB
#
# THE ENTRY USES THE PROJECT's FOUR-ELEMENT TEMPLATE (变更内容 / 新旧差异 /
# 修改理由 / 受影响实验 / 需重新验证的结果) AND IS INSERTED **BEFORE** THE
# TEMPLATE SECTION, IDEMPOTENTLY (AN EXISTING ENTRY WITH THE SAME HEADING IS
# REPLACED). EVERY NUMBER COMES FROM THE DELIVERED TABLES.
import csv
import io
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(HERE))))
RUN_DIR = os.path.join(ROOT, "00_research", "runs", "EXP-20261126-NTN-MRF-ATTRIB")
RES = os.path.join(RUN_DIR, "results")
CHANGELOG = os.path.join(ROOT, "00_research", "CHANGELOG.md")
# THE CHANGELOG IS DATED BY **WHEN THE ENTRY WAS WRITTEN** (THE PROJECT's
# CONVENTION: THE DELAY-DRIFT ROUND `EXP-20261125-...` IS DATED 2026-11-26),
# NOT BY THE ROUND ID's DATE.
HEADING = "## 2026-11-27 — 归因轮：NTN 头条增益的三因子可加分解（邻接耦合 / 边际先验 / 推断引擎）"
# THE PREVIOUS HEADING OF THIS ROUND's ENTRY (DATED WITH THE ROUND ID): IT IS
# PURGED TOO, SO THAT A RE-RUN **REPLACES** THE ENTRY INSTEAD OF DUPLICATING IT.
OLD_HEADINGS = [
    "## 2026-11-26 — 归因轮：NTN 头条增益的三因子可加分解（邻接耦合 / 边际先验 / 推断引擎）",
]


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
adj = [int(float(r["the_adjacent_occupied_pairs"])) for r in struct]
exp_adj = [float(r["the_expected_adjacent_pairs_random"]) for r in struct]
_es = sorted(exp_adj)
med_exp = _es[len(_es)//2]
adj_sorted = sorted(adj)
med_adj = adj_sorted[len(adj_sorted) // 2] if len(adj_sorted) % 2 else \
    0.5 * (adj_sorted[len(adj_sorted) // 2 - 1] + adj_sorted[len(adj_sorted) // 2])
n_fail = sum(1 for r in percase if r["the_status"] == "failed")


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


# the random-permutation control (the negative control): the two SNR points
# where its interval does NOT cross zero (H2 was refuted there)
pm = abband("BG+MRF", "MCL_permuted")
pm5 = [b for b in pm if b[0] == 5][0]
pm15 = [b for b in pm if b[0] == 15][0]
# the coupling's net contribution on the integer-grid proxy (Block A)
cm = abband("BG+MRF", "MCL_learn_nocpl")


ogc = ogband("BG+MRF", "MCL_learn_nocpl")
# the table stores reference-minus-new with `new` = the random-permuted arm, so
# "true adjacency minus random adjacency" is its negation (the interval flips).
ogp = [(s, -v, -hi, -lo) for (s, v, lo, hi) in ogband("MCL_permuted", "BG+MRF")]
o_adj = [int(float(r["the_adjacent_occupied_pairs"])) for r in ostruct]
o_exp = [float(r["the_expected_adjacent_pairs_random"]) for r in ostruct]
o_occ = [int(float(r["the_n_occupied_cont"])) for r in ostruct]

L = []
A_ = L.append
A_(HEADING)
A_("")
A_("### 变更内容")
A_("")
A_("- **算法表**: 无变更（`ALG-SIXARM-REPAIRED-v1.0` 的臂实现一字未动；本轮只**新增**三个配置化的臂实例）。")
A_("- **代码**: 新增轮次 `00_research/runs/EXP-20261126-NTN-MRF-ATTRIB/`（本轮自己的 `src/`、`tests/`、`tools/`）；"
   "**两个本地 MCL 副本**（`attr_mcl_run.m`、`attr_mcl_step.m`）相对上游的**唯一**差别是"
   "**两个新的学习策略**（`freeze_coupling_always`、`learn_nothing_always`）与**两行调用点**；"
   "逐行 diff 落盘在 `evidence/mcl_copy_diff.csv`。")
A_("- **参数**: 新增本轮的**七臂配置**、**种子前缀**（信道 612026xxx / 612028xxx / 612029xxx、"
   "观测 612027001、算子 612027101、置换 612027201、bootstrap 612027301）与**逐条件独立**的 bootstrap 种子规则。")
A_("- **协议**: 新增 `EXP-20261126-NTN-MRF-ATTRIB`（七件套证据、状态机、七段式卡）。")
A_("- **信道**: 本轮**自带**一个信道生成器副本（第二族生成器的**逐字节副本**，只换种子；"
   "**512 条短记录**这一段由**纯配置**关闭，因为它**不是**本轮臂的输入）。")
A_("")
A_("### 新旧差异")
A_("")
A_("- 头条增益 `BG+MRF − BG`（0 dB：**%s** dB）被分解为：**A 耦合 %s**、**B 边际学习 %s**、"
   "**C 引擎 %s**（0 dB 处；闭合残差最大 %.3e dB）"
   % (sg(tot[0][1]), sg(A[0][1]), sg(B[0][1]), sg(Cc[0][1]), max(abs(v) for s, v in res)))
A_("- 目标上的**相邻占用对数**中位 **%d**（最大 %d），随机放置下的**期望**相邻占用对数（中位）**%.4f**、最坏 **%.4f**。"
   % (int(med_adj), max(adj), med_exp, max(exp_adj)))
A_("- 逐例表 %d 行、失败 %d 行。" % (len(percase), n_fail))
A_("- **Block B（分数/连续真值世界，同一批信道、劈裂表示、连续口径评分）**：耦合的净贡献 %s dB"
   "（0 dB，区间 [%s, %s]，**不跨零**），**真邻接 vs 随机邻接** %s dB（区间 [%s, %s]，**不跨零**）；"
   "该目标的占用格 %d–%d（中位 %d）、相邻占用对中位 **%d**（最大 %d），随机放置期望中位 %.3f。"
   % (sg(ogc[0][1]), sg(ogc[0][2]), sg(ogc[0][3]),
      sg(ogp[0][1]), sg(ogp[0][2]), sg(ogp[0][3]),
      min(o_occ), max(o_occ), sorted(o_occ)[len(o_occ) // 2],
      int(sorted(o_adj)[len(o_adj) // 2]), max(o_adj),
      sorted(o_exp)[len(o_exp) // 2]))
A_("")
A_("### 五处**更正**（前两处在冻结之前写入任务卡与冻结快照；第三处是归档时的**登记号改号**；"
   "第四处是**常设方向门**判出的假设否证；第五处是**封存工具**的缺陷）")
A_("")
A_("1. **H3 的 `expect` 由 `holds` 改为 `refuted`**：实测显示耦合在整数格代理上的净贡献是"
   "**小但显著为正**（0 dB 处 %s dB，区间 [%s, %s]，**不跨零**）⇒ **预登记的陈述为假**。"
   "**陈述本身、臂对、符号约定与范围一律未改**，只把 `expect` 字段记为实测。"
   % (sg(A[0][1]), sg(cm[0][2]), sg(cm[0][3])))
A_("2. **Q5 的期望值按「定义」更正**：原写的「占用 14–20 格」取自 `CLM-NTN-012` 的**另一种度量口径**，"
   "本轮自己的口径实测为 **%d–%d 格（中位 %d）**；判据本身（连续目标的**相邻占用对显著高于随机放置期望**）"
   "**未变**，且它正是必要条件 ②。"
   % (min(o_occ), max(o_occ), sorted(o_occ)[len(o_occ) // 2]))
A_("3. **登记号改号（本轮 claim 与 open issue）**：任务卡 §12 原写的 `CLM-NTN-013` 与 `OI-014` "
   "**已被 `EXP-20261125-NTN-DELAY-DRIFT` 占用**（该轮的三个 claim 是 `CLM-NTN-013/014/015`，"
   "其未决条目是 `OI-014`）⇒ 本轮改用 **`CLM-NTN-016`** 与 **`OI-015`**。"
   "**这是登记号的改号，不是判据的改动**：claim 的内容、臂对、统计口径与范围一律未动。"
   "该冲突是在归档时被 `register_round.py` 的 **claim-id 守卫**拦下的——"
   "若没有这道守卫，`write_ledger.py` / `update_open_issues.py` 的**幂等替换**会"
   "**覆盖**时延漂移轮的那两条既有条目。")
A_("4. **H2 的 `expect` 由 `holds` 改为 `refuted`**：常设方向门 `verify_hypothesis_direction.py` "
   "判定**随机置换负控**的 95 %% 区间只在 **7 个 SNR 点中的 5 个**上跨零——"
   "**5 dB（%s dB，区间 [%s, %s]）与 15 dB（%s dB，区间 [%s, %s]）上不跨零**，"
   "即那两档上**真邻接显著优于随机邻接**。**陈述、臂对、符号约定与范围一律未改**，"
   "只把 `expect` 字段记为实测。**这条更正收窄了本轮的核心表述**："
   "「耦合的收益不是邻接信息」只在 **7 个 SNR 点中的 5 个**上成立。"
   % (sg(pm5[1]), sg(pm5[2]), sg(pm5[3]), sg(pm15[1]), sg(pm15[2]), sg(pm15[3])))
A_("5. **封存口径改为项目规范算法**（工具缺陷，不是判据改动）：本轮自己的 `tools/attr_freeze.m` "
   "原先把配置哈希封成**快照文本**的 SHA-256，而项目审计门 `audit_parameters.py` 重算的是"
   "**技能库自己的 `ralib.snapshot_config_hash`**（**解析后**的快照、排除 `config_hash` 字段）⇒ "
   "审计门报 `recorded 580b8213… != recomputed da5c9533…`。修法：MATLAB 冻结器**不再**写快照，"
   "改由 `tools/attr_seal_config_hash.py` 用**同一个**规范函数封（幂等），收尾链在两次冻结后调用它两次。"
   "**冻结清单、身份、逐例结果、统计口径一律未动。**")
A_("")
A_("### 修改理由")
A_("")
A_("- **谁提出**: 研究者 2026-11-26 的指令「**先做归因这一轮**」，并选定范围（Block A+B+C）与七臂；"
   "依据是本轮开卡前查到的三条事实："
   "① `CLM-NTN-005` / `CLM-NTN-011` 的头条增益**从未被分解**；"
   "② 文献中十余篇结构先验 + OTFS 信道估计的工作**全部**与**异族**基线比较，"
   "**无一**做同族内的邻接消融；"
   "③ 本项目的先例轮 `CLM-MECH-004` 已测得**邻接的残存价值在物理信道上约为零**（−0.14 dB），"
   "而 NTN 头条却报 **+7.05 dB** ⇒ 两者必须对上。")
A_("- **依据**: `OI-008`（代理目标与先验失配）、`CLM-MECH-001…004`（先例轮的六臂与负控机械）、"
   "`EXP-20261122-NTN-SECOND-FAMILY`（九臂与配对机械）、`EXP-20261122-NTN-OFFGRID`（分数真值世界）。")
A_("")
A_("### 受影响实验")
A_("")
A_("- **无既有轮次的数字被改动**：`EXP-20261120-NTN-SIX-ARM{,-CURVE}`、"
   "`EXP-20261122-NTN-SECOND-FAMILY`、`EXP-20261122-NTN-OFFGRID` 等一律未触碰"
   "（本轮只**只读**它们的交付表与上游实现）。")
A_("- `EXP-20261112-NTN-SCENARIO`（通道）与 `EXP-20261125-NTN-DELAY-DRIFT`（时延漂移轮）**未触碰**。")
A_("")
A_("### 需重新验证的结果")
A_("")
A_("- **既有 claim 的数字全部保留**：`CLM-NTN-005` / `CLM-NTN-006` / `CLM-NTN-011` 的数值不变。")
A_("- **表述必须收窄**（**不在本条内改**，由正文与新 claim 共同完成）："
   "A（耦合）项 %s dB 只占头条 %s dB 的 **%.1f%%**，而 B（边际学习）占 **%.1f%%** ⇒ "
   "「**二维结构先验带来增益**」的表述必须改为「**边际先验 + 推断引擎**带来的增益」，"
   "并把「结构先验在什么目标上才有净贡献」作为**另一个**（更窄的）问题陈述。"
   % (sg(A[0][1]), sg(tot[0][1]), 100.0 * A[0][1] / tot[0][1],
      100.0 * B[0][1] / tot[0][1]))
A_("- **「耦合只是正则化、不是邻接信息」这一表述也必须收窄**："
   "负控的区间只在 **7 个 SNR 点中的 5 个**上跨零（5 dB 与 15 dB 上不跨零）⇒ "
   "**那两档上耦合的收益是邻接特异的**。正文必须写成「**多数 SNR 点上**」而不是无条件断言。")
A_("- 新登记 `CLM-NTN-016`（本轮的归因结论，**含两个世界**：整数格代理与分数真值世界）"
   "与 `OI-015`（该问题的收口）。")
A_("")

text = "\n".join(L)

with io.open(CHANGELOG, "r", encoding="utf-8", newline="") as fh:
    txt = fh.read()
marker = "## 变更模板"
i = txt.find(marker)
if i < 0:
    sys.exit("the changelog marker is missing: %s" % marker)
head = txt[:i]
tail = txt[i:]
lines = head.split("\n")
out = []
skip = False
for ln in lines:
    if ln.startswith(HEADING) or any(ln.startswith(h) for h in OLD_HEADINGS):
        skip = True
        continue
    if skip:
        if ln.startswith("## "):
            skip = False
        else:
            continue
    out.append(ln)
new_head = "\n".join(out).rstrip("\n") + "\n\n" + text + "\n"
with io.open(CHANGELOG, "w", encoding="utf-8", newline="") as fh:
    fh.write(new_head + tail)
print("CHANGELOG: %s (entry written)" % CHANGELOG)
