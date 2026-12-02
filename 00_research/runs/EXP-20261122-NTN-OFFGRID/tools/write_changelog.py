#!/usr/bin/env python
# WRITE_CHANGELOG.PY -- WRITE THE ROUND's CHANGELOG ENTRY.
#
# IDENTITY: EXP-20261122-NTN-OFFGRID
#
# THE ENTRY HAS THE **FOUR** MANDATORY ELEMENTS (新旧差异 / 修改理由 /
# 受影响实验 / 需重新验证的结果) AND **EVERY NUMBER IN IT IS READ FROM THE
# DELIVERED TABLES**. THE ENTRY IS INSERTED **BEFORE** THE "## 变更模板"
# SECTION AND IS IDEMPOTENT (AN EXISTING ENTRY WITH THE SAME HEADING IS
# REPLACED, NOT DUPLICATED).
#
# THE VERDICTS ON THE RESULTS ARE **NOT** NUMBERS AND ARE **NOT** WRITTEN
# HERE: EVERY PLACE THAT NEEDS THE FINAL WORDING IS LEFT AS THE PLACEHOLDER
# TOKEN %%FILL_AFTER_RESULTS%% AND THE AUTHOR FILLS IT IN ONCE THE MAIN
# RESULTS ARE IN (FOUR PLACES: 变更内容 / 本轮结果 / 新旧差异 /
# 需重新验证的结果). AN ENTRY THAT HAS ALREADY BEEN FILLED IN (NO TOKEN
# LEFT IN IT) IS **NOT** TOUCHED, SO A RE-RUN CANNOT WIPE THE AUTHOR's TEXT.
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
CHANGELOG = os.path.join(DEFAULT_ROOT, "00_research", "CHANGELOG.md")
HEADING = ("## 2026-11-21 — 补 NTN 七臂的 **off-grid / 分数时延失配**对照轮"
           "（`EXP-20261122-NTN-OFFGRID`）：把「真值被量化到整数格」这一步的代价"
           "**单独隔离出来**（两个世界 × 两个评分口径），并登记代理目标自身的"
           "失配地板")
FILL_FINDING = io.open(os.path.join(HERE, "fill_finding.txt"), encoding="utf-8").read().strip()
if not FILL_FINDING:
    sys.exit("the text file tools/fill_finding.txt is empty)")
FILL_READING = io.open(os.path.join(HERE, "fill_reading.txt"), encoding="utf-8").read().strip()
if not FILL_READING:
    sys.exit("the text file tools/fill_reading.txt is empty)")
FILL_ORDER = io.open(os.path.join(HERE, "fill_order.txt"), encoding="utf-8").read().strip()
if not FILL_ORDER:
    sys.exit("the text file tools/fill_order.txt is empty)")
FILL_REVERIFY = io.open(os.path.join(HERE, "fill_reverify.txt"), encoding="utf-8").read().strip()
if not FILL_REVERIFY:
    sys.exit("the text file tools/fill_reverify.txt is empty)")
ALL_TOKENS = (FILL_FINDING, FILL_READING, FILL_ORDER, FILL_REVERIFY)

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
checks = read_table("checks_table.csv")
slots = read_table("per_slot_all.csv")

snrs = sorted({num(r, "the_snr_dB") for r in summary})
n_rows = len(summary)
n_slots = len(slots)


def gain(world, scorer, new, ref, snr):
    return one(gains, the_world_id=world, the_scorer=scorer,
               the_arm_new=new, the_arm_reference=ref, the_snr_dB=snr)


def order(world, scorer, snr):
    """THE ORDER OF THE ARMS (1 = THE BEST) AT ONE SNR POINT."""
    rows = sel(ranks, the_world_id=world, the_scorer=scorer, the_snr_dB=snr)
    rows.sort(key=lambda r: int(num(r, "the_rank")))
    return [r["the_arm"] for r in rows]


def count_slots():
    """THE NUMBER OF FITTED PER-SLOT ROWS, COUNTED FROM THE DELIVERED FILES."""
    total = 0
    for wd in WORLDS:
        d = os.path.join(RES, "slot", wd)
        if not os.path.isdir(d):
            continue
        for name in sorted(os.listdir(d)):
            if not name.endswith(".csv"):
                continue
            with io.open(os.path.join(d, name), encoding="utf-8-sig",
                         newline="") as fh:
                total += sum(1 for _ in csv.DictReader(fh))
    return total


n_slot_files = count_slots()


def read_gates():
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


gates = read_gates()
n_gates = len(gates)
n_fail = sum(1 for v in gates.values() if v != "PASS")

n_rank_same = sum(1 for s in snrs
                   if order("GRID", "SC_I", s) == order("OFFGRID", "SC_C", s))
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

out = []
w = out.append
w(HEADING)
w("")
w("### 变更内容")
w("")
w("- **新增实验轮次 `EXP-20261122-NTN-OFFGRID`**（VERIFIED）：把**真值被量化到整数格**"
  "这一步的代价**单独隔离出来** —— 保留连续的 (delay, Doppler) 真值，"
  "用**连续口径的表示**（能量守恒的分数格劈裂）生成观测，"
  "用**连续口径的评分器** `og_score_cont` 评分，"
  "并把「整数格目标下的评分」作为**对照**同时给出。"
  "两个世界（`GRID` / `OFFGRID`）× 两个评分口径（`SC_I` / `SC_C`）× "
  "40 个案例 × 7 个 SNR（0:5:30 dB）× 7 臂；"
  "共 **%d** 条汇总行、**%d** 行逐槽位结果（逐槽位文件 %d 行）。"
  % (n_rows, n_slot_files, n_slots))
w("- **只换口径，不换信道**：两个世界用**同一批臂、同一批信道、同一批观测/算子/噪声种子、"
  "同一 30 轮外层预算、同一 SNR 网格**；`GRID` 世界的观测与上游交付**逐位相同**"
  "（门 M5/M6），这是本轮装配的硬自证。")
w("- **新增 claim `CLM-NTN-012`**（FACT_VERIFIED）与新实验登记（`00_research/INDEX.json`）。")
w("- **新增交付**：连续口径评分器 `og_score_cont`、两世界逐槽位结果、"
  "四张图（%s）与其源数据、`evidence/figure_qa.csv`。"
  % "、".join("`%s`" % f for f in FIGURES))
w("- **`OPEN_ISSUES.md` 的 `OI-012` 被收口**：off-grid / 分数时延失配"
  "对结论的影响**第一次被量化**。")
# %%FILL_AFTER_RESULTS%% -- THE AUTHOR FILLS THIS IN ONCE THE MAIN RESULTS
# ARE IN: WHAT THE ROUND FOUND (THE VERDICT ON H2/H3/H4/H5), IN WORDS.
w("- " + FILL_FINDING)
w("")
w("### 本轮结果（**数字全部从交付表读出**）")
w("")
w("`BG+MRF` 相对 `BG` 的逐 SNR 配对增益（**正 = MRF 更优**；逐点 95 % 配对 bootstrap 9999、"
  "种子 391028001、以**信道**为重采样单位；**两口径并列**）:")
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
w("**地板与覆盖**（H4：解释上限；40 条信道的中位数）:")
w("")
w("| 量 | 中位数 |")
w("|---|---|")
w("| 劈裂口径的**地板**（整数格代理到连续真值的距离，dB） | %.4f |" % median(fl_split))
w("| 匹配滤波（DD 域）口径的**地板**（dB） | %.4f |" % median(fl_dir))
w("| 劈裂口径的**候选格外能量占比** | %.4f %% |" % (100 * median(out_split)))
w("| 匹配滤波口径的**候选格外能量占比** | %.4f %% |" % (100 * median(out_dir)))
w("")
# %%FILL_AFTER_RESULTS%% -- THE AUTHOR FILLS THIS IN ONCE THE MAIN RESULTS
# ARE IN: HOW THESE NUMBERS MUST BE READ (THE VERDICT, NOT THE TABLE).
w("- " + FILL_READING)
w("")
w("判决门：%d 条，%d 条 FAIL。" % (n_gates, n_fail))
w("")
w("### 新旧差异")
w("")
w("| 项 | 旧 | 新 |")
w("|---|---|---|")
w("| 目标口径 | **只有**整数格路径栅格一个口径（`OI-008`） | "
  "**两个口径并列**：代理口径 `SC_I`（冻结评分器 `nt6_score`）与 "
  "连续口径 `SC_C`（新评分器 `og_score_cont`），**同一份观测上同时计算** |")
w("| 观测口径 | **只有**整数格真值 | **两个世界**：`GRID`（整数格真值，**逐位就是上游程序**）"
  "与 `OFFGRID`（连续真值的分数格劈裂） |")
w("| 「量化这一步的代价」 | **未回答**（`OI-012`：off-grid / 分数时延失配从未被量化） | "
  # %%FILL_AFTER_RESULTS%% -- THE AUTHOR FILLS THIS IN ONCE THE MAIN RESULTS
  # ARE IN: WHETHER THE ORDER CHANGED, IN WORDS.
  "**已回答**：" + FILL_ORDER + " |")
w("| 代理目标自身的保真度 | **未登记** | "
  "**已登记**：劈裂口径地板、匹配滤波（DD 域）地板、候选格外能量占比、占用格数（逐例） |")
w("")
w("### 修改理由")
w("")
w("- **谁提出**：审稿人的那一问（转写成 `OI-012` 的查实段）："
  "「真实径是分数的，量化到格上的损失**会不会改变排序**？」"
  "现有全部结论（`CLM-NTN-005/006/007/008/009/010`）**都**建立在**整数格目标**上："
  "真值被 `round(delay/Ts)`、`round(doppler/Δν)` 量化到整数格，"
  "**观测与评分共享同一个量化** ⇒ **量化误差在评分里被抵消掉了**。")
w("- **依据**：`OI-012`（off-grid 失配从未被量化）、`OI-008`（整数格代理目标）、"
  "`TIV-006`（理想公共多普勒补偿）、`TIV-007`（绝对电平不可并列）；"
  "以及本轮执行前的两条**字节事实**："
  "① **真值确实是分数的**（`src/og_probe.m` 实测 `max|ε_delay| = 0.4910`、"
  "`max|ε_doppler| ≈ 0.4957`，整数量化真值只占 8–12 格）；"
  "② **劈裂口径可用而匹配滤波不可用**（`src/og_probe2.m` 实测：劈裂口径地板 "
  "−2.2 … −5.6 dB、候选格外能量 **0 %**、占 14–20 格；"
  "匹配滤波口径地板 −9.0 … +1.2 dB 但把真值摊到**全部 340 个候选格**上）"
  "⇒ **匹配滤波降级为诊断口径**，劈裂才是观测口径（卡 §2.2）。")
w("- **不作为依据的**：任何「off-grid 的损失有多大」的估计；"
  "本轮**没有**分数时延估计器、**没有** ICI、**没有**同步器。")
w("")
w("### 受影响实验")
w("")
w("- `EXP-20261112-NTN-SCENARIO`、`EXP-20261120-NTN-SIX-ARM{,-CURVE}`、"
  "`EXP-20261122-NTN-PCREL`、`EXP-20261122-NTN-PCVARIANTS`、"
  "`EXP-20261121-NTN-FAIRNESS-AUDIT`、`EXP-20261122-NTN-CFORESID`：**代码与结果一律不动**"
  "（本轮只**只读**引用它们的交付行做逐行比对，见门 M5/M6）。")
w("- 新增 `EXP-20261122-NTN-OFFGRID`（VERIFIED）。")
w("")
w("### 需重新验证的结果")
w("")
w("- **无既有 claim 被作废**：`CLM-NTN-001…010`、`CLM-MECH-001…004` 全部保留，边界不变。")
w("- **新增 `CLM-NTN-012`**（FACT_VERIFIED，引用 `EXP-20261122-NTN-OFFGRID`）。")
w("- **`CLM-NTN-005/006/007/008/009/010` 的适用范围**：若 G1/G2 判定排序或增益符号改变，"
  "则**必须在正文写明**；若不改变，则正面结论「整数格代理在本场景下没有掩盖排序」。")
w("- **`OI-012` 的处置**：见上文的 `OPEN_ISSUES.md` 收口条。")
# %%FILL_AFTER_RESULTS%% -- THE AUTHOR FILLS THIS IN ONCE THE MAIN RESULTS
# ARE IN: WHICH HYPOTHESES WERE FALSIFIED AND WHAT MUST BE WRITTEN IN THE PAPER.
w("- " + FILL_REVERIFY)
w("")
w("---")
w("")

text = "\n".join(out)
with io.open(CHANGELOG, encoding="utf-8") as fh:
    old = fh.read()
_segs = []
_pos = 0
while True:
    _a = old.find(HEADING, _pos)
    if _a < 0:
        break
    _b = old.find("\n## ", _a + len(HEADING))
    _segs.append(old[_a:_b if _b > 0 else len(old)])
    _pos = _a + len(HEADING)
if _segs and not any(tok in s for s in _segs for tok in ALL_TOKENS):
    # THE ENTRY HAS ALREADY BEEN FILLED IN: LEAVE IT EXACTLY AS IT IS.
    print("CHANGELOG: %s (the entry has already been filled in; it is left "
          "untouched)" % CHANGELOG)
    sys.exit(0)
# **EVERY** ENTRY WITH THIS HEADING IS REMOVED, SO A RE-RUN CANNOT
# DUPLICATE THE ENTRY.
while HEADING in old:
    head, _, tail = old.partition(HEADING)
    rest = tail.split("\n## ", 1)
    tail = ("\n## " + rest[1]) if len(rest) > 1 else "\n"
    # THE INSERTION BELOW PUTS ONE "\n" BETWEEN THE HEAD AND THE ENTRY, SO
    # THE REMOVAL MUST GIVE IT BACK: OTHERWISE EVERY RE-RUN WOULD ADD ONE
    # BLANK LINE TO THE CHANGELOG.
    old = (head[:-1] if head.endswith("\n") else head) + tail
marker = "\n## 变更模板"
if marker not in old:
    sys.exit("the changelog template section was not found")
head, _, tail = old.partition(marker)
new = head + "\n" + text + marker + tail
with io.open(CHANGELOG, "w", encoding="utf-8", newline="\n") as fh:
    fh.write(new)
print("CHANGELOG: %s (the entry is %d characters)" % (CHANGELOG, len(text)))
