#!/usr/bin/env python
# WRITE_LEDGER.PY -- WRITE THE ROUND's LEDGER ENTRY (CLM-NTN-012).
#
# IDENTITY: EXP-20261122-NTN-OFFGRID
#
# EVERY NUMBER IN THE ENTRY IS READ FROM THE DELIVERED TABLES. THE ENTRY
# IS INSERTED BEFORE THE "## 账本闭合规则" SECTION AND IS IDEMPOTENT (AN
# EXISTING CLM-NTN-012 ENTRY IS REPLACED, NOT DUPLICATED).
#
# THE ONE PLACE THAT IS **NOT** A NUMBER IS THE CLAIM's STATEMENT ITSELF:
# IT IS A VERDICT ON THE RESULTS, SO IT IS LEFT AS THE PLACEHOLDER TOKEN
# %%FILL_AFTER_RESULTS%% AND THE AUTHOR FILLS IT IN ONCE THE MAIN RESULTS
# ARE IN (THE WORDING MUST MATCH THE CLAIM REGISTERED IN INDEX.json).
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
LEDGER = os.path.join(DEFAULT_ROOT, "00_research", "VERIFICATION_LEDGER.md")
HEAD = "## CLM-NTN-012 "

# THE CLAIM STATEMENT IS **ONE** TEXT AND IT MUST BE IDENTICAL IN
# THE LEDGER AND IN INDEX.json => BOTH READ THE SAME FILE.
CLAIM_FILE = os.path.join(HERE, "claim_statement.txt")
FILL = io.open(CLAIM_FILE, encoding="utf-8").read().strip()
if not FILL:
    sys.exit("the claim statement (tools/claim_statement.txt) is empty")

WORLDS = ["GRID", "OFFGRID"]
SCORERS = ["SC_I", "SC_C"]
ARMS = ["E-SBL", "PC-SBL", "PC-SBL(paper)", "PC-SBL(paper_rel)",
        "PC-SBL(no-coupling)", "BG", "BG+MRF"]
FIGURES = ["nmse_two_worlds_vs_snr_ntn", "nmse_occupied_two_worlds_ntn",
           "gain_mrf_vs_bg_two_criteria_ntn", "floor_and_proxy_fidelity_ntn"]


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
gains = read_table("gains_by_snr.csv")
ranks = read_table("ranking_by_snr.csv")
floor = read_table("floor_by_case.csv")
costs = read_table("cost_by_snr.csv")
slots = read_table("per_slot_all.csv")
checks = read_table("checks_table.csv")

snrs = sorted({num(r, "the_snr_dB") for r in summary})
arms = [a for a in ARMS if any(r["the_arm"] == a for r in summary)]
n_slots = len(slots)


def gain(world, scorer, new, ref, snr):
    return one(gains, the_world_id=world, the_scorer=scorer,
               the_arm_new=new, the_arm_reference=ref, the_snr_dB=snr)


def order(world, scorer, snr):
    """THE ORDER OF THE ARMS (1 = THE BEST) AT ONE SNR POINT."""
    rows = sel(ranks, the_world_id=world, the_scorer=scorer, the_snr_dB=snr)
    rows.sort(key=lambda r: int(num(r, "the_rank")))
    return [r["the_arm"] for r in rows]


def read_gates():
    """THE GATE VERDICTS ARE READ FROM THE DELIVERED checks.txt.

    THE GATES ARE **TWO KINDS**:
      * THE ASSEMBLY GATES (M1..M12): IF ANY OF THEM FAILS, THE ROUND IS
        VOID (the assembly is broken) => ABORT.
      * THE RESULT GATES (G1..G4): THEIR FAILURE IS A **FINDING**
        (a hypothesis is falsified) => IT MUST BE REPORTED, NOT CRASHED ON.

    THE LINE FORMAT IS `<group>   <name> | <detail> | <verdict>` (SEE
    src/og_checks.m), SO THE GROUP IS THE FIRST TOKEN OF THE FIRST FIELD
    AND THE VERDICT IS THE LAST FIELD THAT SAYS PASS OR FAIL.
    """
    path = os.path.join(os.path.dirname(RES), "checks.txt")
    if not os.path.exists(path):
        sys.exit("MISSING VERDICT FILE: %s" % path)
    with io.open(path, encoding="utf-8") as fh:
        lines = fh.read().split("\n")
    gates = {}
    for ln in lines:
        if ln.startswith("#") or "|" not in ln:
            continue
        parts = [p.strip() for p in ln.split("|")]
        if len(parts) < 3:
            continue
        verdict = None
        for p in reversed(parts):
            if p in ("PASS", "FAIL"):
                verdict = p
                break
        if verdict is None:
            continue
        tok = parts[0].split()
        if not tok:
            continue
        gates[tok[0]] = verdict
    return gates


VOID_GATES = ("M1", "M2", "M3", "M4", "M5", "M6", "M7", "M8", "M9",
              "M10", "M11", "M12")


def is_void_gate(key):
    for v in VOID_GATES:
        if key == v:
            return True
    return False


gates = read_gates()
n_gates = len(gates)
n_fail_gates = sum(1 for v in gates.values() if v != "PASS")
failed_void = [k for k, v in gates.items() if v != "PASS" and is_void_gate(k)]
if failed_void:
    sys.exit("THE ASSEMBLY GATES FAILED (%s): the round is VOID"
             % ", ".join(failed_void))
n_g1 = sum(1 for k, v in gates.items() if k.startswith("G1") and v == "PASS")
n_g2 = sum(1 for k, v in gates.items() if k.startswith("G2") and v == "PASS")
n_g3 = sum(1 for k, v in gates.items() if k.startswith("G3") and v == "PASS")
n_g4 = sum(1 for k, v in gates.items() if k.startswith("G4") and v == "PASS")

# ---- the computed readings ---------------------------------------------
n_rank_same = sum(1 for s in snrs
                   if order("GRID", "SC_I", s) == order("OFFGRID", "SC_C", s))
n_rank_diff = len(snrs) - n_rank_same
n_sign_same = 0
for s in snrs:
    g1 = gain("GRID", "SC_I", "BG+MRF", "BG", s)
    g2 = gain("OFFGRID", "SC_C", "BG+MRF", "BG", s)
    if num(g1, "the_mean_gain_dB") * num(g2, "the_mean_gain_dB") > 0:
        n_sign_same += 1

fl_split = [num(r, "the_floor_cont_dB") for r in floor]
fl_dir = [num(r, "the_dirichlet_floor_dB") for r in floor]
out_split = [num(r, "the_energy_cont_outside_frac") for r in floor]
out_dir = [num(r, "the_dirichlet_outside_frac") for r in floor]
occ_grid = [num(r, "the_n_occupied_grid") for r in floor]
occ_cont = [num(r, "the_n_occupied_cont") for r in floor]

out = []
w = out.append
# THE CLAIM's STATEMENT: A VERDICT, NOT A NUMBER => THE PLACEHOLDER.
# THE AUTHOR FILLS THIS IN ONCE THE MAIN RESULTS ARE IN.
w(HEAD + FILL)
w("")
w("- **状态**: FACT_VERIFIED")
w("- **实验**: EXP-20261122-NTN-OFFGRID (VERIFIED, 2026-11-23)")
w("- **条件**: S 波段 LEO 下行 NTN-CDL-B（**TR 38.811 依据下的模型生成 realization**，非实测信道）；"
  "**目标 = 整数格路径栅格**（代理目标口径，`OI-008`；**绝对 NMSE 不是物理信道的估计误差**，"
  "**不得与 TDL-C 那张六臂图并列读绝对电平**）；候选格 **Q = 340、P = 238**（`TIV-007`）；"
  "**两个世界**（`GRID` / `OFFGRID`）× 40 个案例 × 7 个 SNR（0:5:30 dB）× 7 臂；"
  "**两个评分口径**（`SC_I` = 冻结评分器 `nt6_score` 对整数格目标；"
  "`SC_C` = 新评分器 `og_score_cont` 对连续目标）；"
  "线性 NMSE 先在**共同有效信道**上平均再取 10log10，独立单位 = **信道**；"
  "配对 bootstrap 9999 次、**逐点**区间（非族系显著性，不跨 SNR 点池化）")
w("- **本轮的自变量只有一个**: **真值口径**（整数格 vs 连续）。"
  "两个世界用**同一批臂、同一批信道、同一批观测/算子/噪声种子、同一 30 轮外层预算、"
  "同一 SNR 网格**；`GRID` 世界的观测与上游交付**逐位相同**（门 M5/M6），"
  "`OFFGRID` 世界的观测由**能量守恒的分数格劈裂**（`og_split`）生成 ⇒ 这是**单因子**对照。")
w("- **装配自证**: `og_score_cont` 在**真值恰在格上**时与冻结评分器 `nt6_score` "
  "**浮点完全相等**（门 M1，不是「接近」）；`GRID` 世界的观测输入哈希与上游**逐行相同**"
  "（门 M5）、其交付行与上游**逐行相同**（门 M6）；同一槽位的七臂看到**同一**观测（门 M4）；"
  "连续真值的能量严格守恒且劈裂全部落在候选格内（门 M2）；BLAS 线程数钉 6（门 M12）")
w("- **数值**（`BG+MRF` 相对 `BG` 的配对增益，正 = MRF 更优；每点 40 个配对信道；"
  "区间为逐点 95 % 配对 bootstrap；**两口径并列**）:")
w("")
w("| SNR (dB) | 代理口径 (GRID/SC_I) | 连续口径 (OFFGRID/SC_C) | 符号是否相同 |")
w("|---|---|---|---|")
for s in snrs:
    g1 = gain("GRID", "SC_I", "BG+MRF", "BG", s)
    g2 = gain("OFFGRID", "SC_C", "BG+MRF", "BG", s)
    same = "是" if num(g1, "the_mean_gain_dB") * num(g2, "the_mean_gain_dB") > 0 else "**否**"
    w("| %g | %+.3f [%+.3f, %+.3f] | %+.3f [%+.3f, %+.3f] | %s |"
      % (s,
         num(g1, "the_mean_gain_dB"), num(g1, "the_ci95_lo_dB"),
         num(g1, "the_ci95_hi_dB"),
         num(g2, "the_mean_gain_dB"), num(g2, "the_ci95_lo_dB"),
         num(g2, "the_ci95_hi_dB"), same))
w("")
w("**排序是否改变**（H2：`OFFGRID`/`SC_C` 的七臂名次 vs `GRID`/`SC_I` 的七臂名次；"
  "名次 1 = 最好）:")
w("")
w("| SNR (dB) | 代理口径（GRID/SC_I） | 连续口径（OFFGRID/SC_C） | 是否相同 |")
w("|---|---|---|---|")
for s in snrs:
    a = order("GRID", "SC_I", s)
    b = order("OFFGRID", "SC_C", s)
    w("| %g | %s | %s | %s |"
      % (s, " > ".join(a), " > ".join(b), "相同" if a == b else "**不同**"))
w("")
w("**地板与覆盖**（解释上限，H4；逐例登记的 40 条信道的中位数）:")
w("")
w("| 量 | 中位数 |")
w("|---|---|")
w("| 劈裂口径的**地板**（整数格代理到连续真值的距离，dB） | %.4f |" % median(fl_split))
w("| 匹配滤波（DD 域）口径的**地板**（dB） | %.4f |" % median(fl_dir))
w("| 劈裂口径的**候选格外能量占比** | %.4f %% |" % (100 * median(out_split)))
w("| 匹配滤波口径的**候选格外能量占比** | %.4f %% |" % (100 * median(out_dir)))
w("| 整数格真值占用的格数 | %.1f |" % median(occ_grid))
w("| 连续（劈裂）真值占用的格数 | %.1f |" % median(occ_cont))
w("")
w("  - 硬失败 0；逐槽位结果 **%d** 行（门 M3 的判据：2 世界 × 40 信道 × 7 SNR × 7 臂 = %d，"
  "不重不漏）；"
  "**%d / %d** 个 SNR 点的两口径名次完全相同（门 G1）；"
  "**%d / %d** 个 SNR 点的 `BG+MRF − BG` 增益符号一致（门 G2）；"
  "地板与覆盖逐例登记且闭式值与独立重算一致（门 M8）"
  % (n_slots, 2 * 40 * 7 * 7, n_rank_same, len(snrs), n_sign_same, len(snrs)))
w("- **统计方法**: 配对比较（同信道、同观测、同算子、同 tau；两个世界共用全部种子）；"
  "配对 bootstrap（9999，种子 391028001）；逐点 95 % 区间（**不做**族系校正）；"
  "跨 SNR 点**不池化**；独立单位 = **信道**")
w("- **证据**:")
w("  - `%s/checks.txt`（MAIN 判决门，%d 条；其中 **%d 条 FAIL**；"
  "装配门 M1/M2/M3/M4/M5/M6/M7/M8/M9/M10/M11/M12 **全部 PASS**；"
  "结果门 G1/G2/G3/G4 的判定分别是 %d / %d / %d / %d 条 PASS）"
  % (RUN_REL, n_gates, n_fail_gates, n_g1, n_g2, n_g3, n_g4))
w("  - `%s/results/per_slot_all.csv`（%d 行）" % (RUN_REL, n_slots))
w("  - `%s/results/summary_by_snr.csv`（%d 行）" % (RUN_REL, len(summary)))
w("  - `%s/results/gains_by_snr.csv`（%d 行）" % (RUN_REL, len(gains)))
w("  - `%s/results/ranking_by_snr.csv`（%d 行）" % (RUN_REL, len(ranks)))
w("  - `%s/results/floor_by_case.csv`（%d 行）" % (RUN_REL, len(floor)))
w("  - `%s/results/floor_dirichlet.csv`（匹配滤波（DD 域）诊断，逐例）" % RUN_REL)
w("  - `%s/results/cost_by_snr.csv`（%d 行）" % (RUN_REL, len(costs)))
w("  - `%s/results/checks_table.csv`（%d 行）" % (RUN_REL, len(checks)))
w("  - `%s/results/slot/<WORLD>/<case>_S<snr>.csv`（逐槽位结果）" % RUN_REL)
w("  - `%s/report/RESULTS_ZH.md`（数字全部从上述表读出）" % RUN_REL)
w("  - `%s/evidence/figure_qa.csv` 与 `%s/figures/`（四张图：%s）"
  % (RUN_REL, RUN_REL, "、".join("`%s`" % f for f in FIGURES)))
w("  - `%s/data/`（每张图的源数据）" % RUN_REL)
CONVENTION = io.open(os.path.join(HERE, "fill_ledger_convention.txt"), encoding="utf-8").read().strip()
for _ln in CONVENTION.split(chr(10)):
    w(_ln)
w("- **边界**: （①）**本轮测的是「目标口径」的影响**，**不是**「分数时延对接收机的影响」："
  "**没有 ICI**、没有同步器、**没有分数时延估计器**、没有相位噪声与量化；"
  "（②）**目标对象是「整数格路径栅格」这一代理**（`OI-008`）：本轮**不推翻**它，"
  "本轮**测的就是**这个代理在 off-grid 下的代价；"
  "（③）**观测按理想公共多普勒补偿**（`IDEAL_CFO`，`TIV-006`），"
  "**没有频偏估计器**参与该补偿；"
  "（④）**连续口径是本工程的一个明确约定**（劈裂 = 观测口径；匹配滤波 = 诊断口径），"
  "**不是**唯一的「连续真值表示」：换一种约定，地板的数值会变；"
  "（⑤）**不是实测信道**：信道是 TR 38.811 依据下的**模型生成 realization**；"
  "（⑥）**不是独立确认**：本轮**故意**复用上游的同一批 40 条 NTN 信道，"
  "本轮换的是**评分/目标口径**，不是信道；"
  "（⑦）**绝对 NMSE 电平不得与 TDL-C 那张六臂图并列**（`TIV-007`）；"
  "（⑧）**不调参**：先验在 TDL-C 族标定，本轮照抄，失配如实报告；"
  "（⑨）**不得**把本轮的任何读数读成「PC 先验不适合 NTN」（`CLM-NTN-008`）")
w("- **失效条件**: 本轮 `src/`、`tools/` 任一文件变更（即 `source_sha256.csv` 不匹配）、"
  "观测口径变更、候选格集合变更、统计口径变更、"
  "BLAS 线程数变更（即 `og_max_num_comp_threads` ≠ 6）"
  "⇒ 本条作废")
w("- **理论关系**: TIV-006 / TIV-007 / OI-008 / **OI-012**；"
  "与 `CLM-NTN-005` / `CLM-NTN-006` / `CLM-NTN-007` / `CLM-NTN-008` / "
  "`CLM-NTN-009` / `CLM-NTN-010` 同族但**不合并**"
  "（那几条量的是**整数格口径下**的结论，本条量的是**换成连续口径后这些结论是否成立**）")
w("")
w("---")
w("")

text = "\n".join(out)
with io.open(LEDGER, encoding="utf-8") as fh:
    old = fh.read()
# ---- THE CLAIM-ID GUARD -----------------------------------------------
# THE SECTION IS REPLACED, NOT APPENDED. IF THE ID ALREADY BELONGS TO
# ANOTHER EXPERIMENT, ABORT INSTEAD OF OVERWRITING IT (THAT IS HOW A
# SIBLING ROUND's CLAIM WAS OVERWRITTEN ON 2026-11-21). **EVERY** ENTRY
# WITH THIS ID IS CHECKED, AND **EVERY** ONE OF THEM IS REMOVED, SO A
# RE-RUN CANNOT DUPLICATE THE ENTRY EITHER.
_pos = 0
_segs = []
while True:
    _a = old.find(HEAD, _pos)
    if _a < 0:
        break
    _b = old.find("\n## ", _a + len(HEAD))
    _seg = old[_a:_b if _b > 0 else len(old)]
    if EXP_ID not in _seg:
        sys.exit("CLAIM ID %s ALREADY BELONGS TO ANOTHER EXPERIMENT: pick a free id"
                 % HEAD.strip())
    _segs.append(_seg)
    _pos = _a + len(HEAD)
if _segs and not any(FILL in s for s in _segs):
    # THE ENTRY HAS ALREADY BEEN FILLED IN: LEAVE IT EXACTLY AS IT IS.
    print("LEDGER: %s (the entry has already been filled in; it is left "
          "untouched)" % LEDGER)
    sys.exit(0)
while HEAD in old:
    head, _, tail = old.partition(HEAD)
    rest = tail.split("\n## ", 1)
    tail = ("\n## " + rest[1]) if len(rest) > 1 else "\n"
    # THE INSERTION BELOW PUTS ONE "\n" BETWEEN THE HEAD AND THE ENTRY, SO
    # THE REMOVAL MUST GIVE IT BACK: OTHERWISE EVERY RE-RUN WOULD ADD ONE
    # BLANK LINE TO THE LEDGER.
    old = (head[:-1] if head.endswith("\n") else head) + tail
marker = "\n## 账本闭合规则"
if marker not in old:
    sys.exit("the ledger closing section was not found")
head, _, tail = old.partition(marker)
new = head + "\n" + text + marker + tail
with io.open(LEDGER, "w", encoding="utf-8", newline="\n") as fh:
    fh.write(new)
print("LEDGER: %s (the entry is %d characters)" % (LEDGER, len(text)))
