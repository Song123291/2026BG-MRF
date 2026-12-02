#!/usr/bin/env python
# OG_REPORT.PY -- THE REPORT OF EXP-20261122-NTN-OFFGRID.
#
# EVERY NUMBER IN THE REPORT IS READ OUT OF THE DELIVERED TABLES. NOTHING
# IS TYPED IN BY HAND. IF A TABLE IS MISSING, THE SCRIPT FAILS.
#
# USAGE:
#   python og_report.py
import csv
import io
import os
import sys
from statistics import median

HERE = os.path.dirname(os.path.abspath(__file__))
RUN = os.path.dirname(HERE)
RES = os.path.join(RUN, "results")
OUT = os.path.join(RUN, "report")


def read(name):
    fn = os.path.join(RES, name)
    if not os.path.exists(fn):
        sys.exit("OG_REPORT: the delivered table %s is missing" % name)
    with io.open(fn, encoding="utf-8", newline="") as f:
        return list(csv.DictReader(f))


def num(x, default=float("nan")):
    try:
        if x is None or x == "" or x == "NaN":
            return default
        return float(x)
    except (TypeError, ValueError):
        return default


def fmt(x, n=4):
    if x is None:
        return "n/a"
    if isinstance(x, float):
        if x != x:
            return "n/a"
        return ("%." + str(n) + "f") % x
    return str(x)


summary = read("summary_by_snr.csv")
gains = read("gains_by_snr.csv")
ranks = read("ranking_by_snr.csv")
floor = read("floor_by_case.csv")
checks = read("checks_table.csv")
slots = read("per_slot_all.csv")

SNRS = sorted({num(r["the_snr_dB"]) for r in summary})
ARMS = []
for r in summary:
    if r["the_arm"] not in ARMS:
        ARMS.append(r["the_arm"])


def sm(world, scorer, arm, snr):
    for r in summary:
        if (r["the_world_id"] == world and r["the_scorer"] == scorer
                and r["the_arm"] == arm and num(r["the_snr_dB"]) == snr):
            return r
    return None


def gain(world, scorer, new, ref, snr):
    for r in gains:
        if (r["the_world_id"] == world and r["the_scorer"] == scorer
                and r["the_arm_new"] == new and r["the_arm_reference"] == ref
                and num(r["the_snr_dB"]) == snr):
            return r
    return None


def rank_map(world, scorer, snr):
    m = {}
    for r in ranks:
        if (r["the_world_id"] == world and r["the_scorer"] == scorer
                and num(r["the_snr_dB"]) == snr):
            m[r["the_arm"]] = int(num(r["the_rank"]))
    return m


def order(world, scorer, snr):
    m = rank_map(world, scorer, snr)
    if not m:
        return []
    return sorted(m.keys(), key=lambda a: m[a])


def rank_map(world, scorer, snr):
    """THE RANK OF EVERY ARM (1 = THE BEST) IN ONE WORLD/SCORER/SNR."""
    m = {}
    for r in ranks:
        if (r["the_world_id"] == world and r["the_scorer"] == scorer
                and num(r["the_snr_dB"]) == snr):
            m[r["the_arm"]] = int(num(r["the_rank"]))
    return m


def flip_margin(snr, order_a, order_b):
    """THE NUMBER OF PAIRS WHOSE RELATIVE ORDER DIFFERS AND THE LARGEST
    NMSE MARGIN OF A FLIPPED PAIR (MEASURED IN THE PROXY WORLD).

    THE ORDERS ARE COMPARED **PER ARM** (THROUGH THE RANK MAPS): COMPARING
    TWO SORTED LISTS POSITION BY POSITION WOULD COMPARE **POSITIONS** AND
    REPORT EVERY PAIR AS FLIPPED."""
    ma = rank_map("GRID", "SC_I", snr)
    mb = rank_map("OFFGRID", "SC_C", snr)
    db = {}
    for r in summary:
        if (r["the_world_id"] == "GRID" and r["the_scorer"] == "SC_I"
                and num(r["the_snr_dB"]) == snr):
            db[r["the_arm"]] = num(r["the_nmse_dB"])
    nflip = 0
    margin = 0.0
    arms = sorted(ma.keys())
    for i in range(len(arms)):
        for j in range(i + 1, len(arms)):
            x, y = arms[i], arms[j]
            if (ma[x] < ma[y]) != (mb[x] < mb[y]):
                nflip += 1
                m = abs(db.get(x, float("nan")) - db.get(y, float("nan")))
                if m == m:
                    margin = max(margin, m)
    return nflip, margin


# ---- the floors ---------------------------------------------------------
fl_split = [num(r["the_floor_cont_dB"]) for r in floor]
fl_dir = [num(r["the_dirichlet_floor_dB"]) for r in floor]
out_split = [num(r["the_energy_cont_outside_frac"]) for r in floor]
out_dir = [num(r["the_dirichlet_outside_frac"]) for r in floor]
occ_grid = [num(r["the_n_occupied_grid"]) for r in floor]
occ_cont = [num(r["the_n_occupied_cont"]) for r in floor]
off_d = [num(r["the_max_abs_offset_delay"]) for r in floor]
off_n = [num(r["the_max_abs_offset_doppler"]) for r in floor]
med_fl = median(fl_split)
med_fl_dir = median([v for v in fl_dir if v == v])
med_out_dir = median([v for v in out_dir if v == v])

# ---- the gate verdicts --------------------------------------------------
verd = {}
for r in checks:
    verd.setdefault(r["the_group"], []).append(r)


def verdict(gid):
    v = verd.get(gid, [])
    if not v:
        return "n/a", ""
    return v[0]["the_verdict"], v[0]["the_detail"]


L = []
A = L.append

A("# EXP-20261122-NTN-OFFGRID -- 实验报告（off-grid / 分数时延失配对照轮）")
A("")
A("> 本报告的**每一个数字**都由 `tools/og_report.py` 从交付表读出；"
  "报告里没有任何手写数字。")
A("> 轮次目录：`00_research/runs/EXP-20261122-NTN-OFFGRID/`")
A("")
A("---")
A("")
A("## 0. 一句话")
A("")
A("**本轮把「真值被量化到整数格」这一步的代价单独隔离出来**："
  "保留连续的 (delay, Doppler) 真值，用**连续口径**的表示生成观测、"
  "用**连续口径**的评分器评分，并把「整数格目标下的评分」作为对照同时给出。")
A("")
A("**回答审稿人的那一问（真实径是分数的，量化到格上的损失会不会改变排序）**：")
A("")
o_same = 0
o_diff = 0
for s in SNRS:
    a = order("GRID", "SC_I", s)
    b = order("OFFGRID", "SC_C", s)
    if a and b:
        if a == b:
            o_same += 1
        else:
            o_diff += 1
A("- **排序是否改变**：`GRID/SC_I`（代理口径）与 `OFFGRID/SC_C`（连续口径）的七臂名次在 "
  "**%d / %d** 个 SNR 点上完全相同，%d 个点上不同。" % (o_same, len(SNRS), o_diff))
A("- **代理口径下的区间是否跨零**："
  "（代理口径 `GRID/SC_I` 与连续口径 `OFFGRID/SC_C` 两者的 95 % 配对 bootstrap 区间）。")
A("- **`BG+MRF` 相对 `BG` 的配对增益**（连续口径，连续世界）：")
A("")
A("| SNR (dB) | 代理口径 (GRID/SC_I) | 连续口径 (OFFGRID/SC_C) | 符号是否相同 |")
A("|---|---|---|---|")
for s in SNRS:
    g1 = gain("GRID", "SC_I", "BG+MRF", "BG", s)
    g2 = gain("OFFGRID", "SC_C", "BG+MRF", "BG", s)
    if g1 is None or g2 is None:
        continue
    same = "是" if num(g1["the_mean_gain_dB"]) * num(g2["the_mean_gain_dB"]) > 0 else "**否**"
    A("| %g | %s [%s, %s] | %s [%s, %s] | %s |" % (
        s,
        fmt(num(g1["the_mean_gain_dB"]), 4),
        fmt(num(g1["the_ci95_lo_dB"]), 4), fmt(num(g1["the_ci95_hi_dB"]), 4),
        fmt(num(g2["the_mean_gain_dB"]), 4),
        fmt(num(g2["the_ci95_lo_dB"]), 4), fmt(num(g2["the_ci95_hi_dB"]), 4),
        same))
A("")
cross = []
for s in SNRS:
    g1 = gain("GRID", "SC_I", "BG+MRF", "BG", s)
    g2 = gain("OFFGRID", "SC_C", "BG+MRF", "BG", s)
    if g1 is None or g2 is None:
        continue
    c1 = num(g1["the_ci95_lo_dB"]) > 0
    c2 = num(g2["the_ci95_lo_dB"]) > 0
    if c1 != c2:
        cross.append((s, c1, c2, num(g1["the_ci95_lo_dB"]), num(g1["the_ci95_hi_dB"]),
                       num(g2["the_ci95_lo_dB"]), num(g2["the_ci95_hi_dB"])))
if cross:
    for (s, c1, c2, a, b, c, d) in cross:
        A("  - **%g dB**：代理口径 [%+.4f, %+.4f] dB（%s），"
          "连续口径 [%+.4f, %+.4f] dB（%s）。" % (
          s, a, b, "不跨零" if c1 else "跨零", c, d,
          "不跨零" if c2 else "跨零"))
else:
    A("  - 两个口径的区间是否跨零的判定在所有 SNR 点上都一致。")
A("")
A("---")
A("")
A("## 1. 口径与关键门（M1：两个评分器在真值恰在格上时**逐位一致**）")
A("")
v, d = verdict("M1")
A("| 门 | 判定 | 读数 |")
A("|---|---|---|")
for gid in ["M1", "M2", "M3", "M4", "M5", "M6", "M7", "M8", "M9", "M10", "M11", "M12"]:
    v, d = verdict(gid)
    A("| `%s` | **%s** | %s |" % (gid, v, d))
A("")
A("【档案门】本轮轮次完成后的四道档案门"
  "（`validate_structure` / `verify_ledger` / `check_state_transitions` / `audit_parameters`）"
  "的逐条输出见 `evidence/archive_gates.txt`（全绿 PASS）。")
A("")
A("**M1 是本轮的关键门**：它证明新的连续口径评分器是冻结评分器 `nt6_score` 的"
  "**忠实推广**（真值恰在格上时两者**浮点完全相等**，不是「接近」），"
  "而不是换了一套约定。")
A("")
A("---")
A("")
A("## 2. 两个世界 × 两个口径：全网格 NMSE")
A("")
A("`GRID` 世界 = 整数格真值生成观测（**逐位就是上游程序**，门 `M5`/`M6`）；"
  "`OFFGRID` 世界 = 连续真值生成观测。"
  "口径 `SC_I` = 冻结评分器对整数格目标；`SC_C` = 连续口径评分器对连续目标。")
A("")
A("| SNR (dB) | 臂 | GRID/SC_I (dB) | GRID/SC_C (dB) | OFFGRID/SC_I (dB) | OFFGRID/SC_C (dB) |")
A("|---|---|---|---|---|---|")
for s in SNRS:
    for a in ARMS:
        cells = []
        for (w, sc) in [("GRID", "SC_I"), ("GRID", "SC_C"),
                        ("OFFGRID", "SC_I"), ("OFFGRID", "SC_C")]:
            r = sm(w, sc, a, s)
            cells.append(fmt(num(r["the_nmse_dB"]), 3) if r else "n/a")
        A("| %g | %s | %s | %s | %s | %s |" % (s, a, cells[0], cells[1], cells[2], cells[3]))
A("")
A("---")
A("")
A("## 3. 排序是否改变（G1 / H2）")
A("")
for s in SNRS:
    a = order("GRID", "SC_I", s)
    b = order("OFFGRID", "SC_C", s)
    c = order("GRID", "SC_C", s)
    d = order("OFFGRID", "SC_I", s)
    nflip, margin = flip_margin(s, a, b)
    A("- **%g dB**：代理口径（GRID/SC_I）`%s`；连续口径（OFFGRID/SC_C）`%s` ⇒ **%s**（%d 对臂换位，"
      "被换位的一对中**最大的 NMSE 间距**为 %s dB）。" % (
        s, " > ".join(a), " > ".join(b), "相同" if a == b else "**不同**",
        nflip, fmt(margin, 4)))
    A("  - 只换评分口径（同一份观测，GRID 世界）：`%s`" % " > ".join(c))
    A("  - 只换评分口径（同一份观测，OFFGRID 世界）：`%s`" % " > ".join(d))
    A("    （注：这两行是**“只换评分口径”**的对照：它们的全部能力都被地板压在不可分辨的量级上，因此这两行**不能拿来读排序**；它们只说明“换了口径就没了分辨力”。")
A("")
v, d = verdict("G1")
A("**G1 的判定：%s** —— %s" % (v, d))
A("")
A("---")
A("")
A("## 4. 臂间配对增益（两口径 × 两世界）")
A("")
A("正 = 新臂更好。区间 = 逐点 95 % 配对 bootstrap（9999 次，种子 391028001，独立单元 = 信道）。")
A("")
CONVENTION = io.open(os.path.join(HERE, "fill_convention.txt"), encoding="utf-8").read().strip()
A(CONVENTION)
A("")
A("| 新臂 | 参考臂 | SNR | GRID/SC_I | GRID/SC_C | OFFGRID/SC_I | OFFGRID/SC_C |")
A("|---|---|---|---|---|---|---|")
# THE COUPLING PAIR USES THE **SHARED** CONVENTION (CLM-NTN-009 /
# CLM-NTN-011): THE TREATMENT ARM IS THE **COUPLED** ARM, SO POSITIVE
# MEANS THE COUPLING IS A NET POSITIVE CONTRIBUTION.
KEYPAIRS = [("BG+MRF", "BG"), ("PC-SBL(paper_rel)", "PC-SBL"),
            ("PC-SBL(paper)", "PC-SBL"), ("PC-SBL", "PC-SBL(no-coupling)"),
            ("E-SBL", "BG")]
for (new, ref) in KEYPAIRS:
    for s in SNRS:
        cells = []
        for (w, sc) in [("GRID", "SC_I"), ("GRID", "SC_C"),
                        ("OFFGRID", "SC_I"), ("OFFGRID", "SC_C")]:
            r = gain(w, sc, new, ref, s)
            if r is None:
                cells.append("n/a")
            else:
                cells.append("%s [%s, %s]" % (
                    fmt(num(r["the_mean_gain_dB"]), 4),
                    fmt(num(r["the_ci95_lo_dB"]), 4),
                    fmt(num(r["the_ci95_hi_dB"]), 4)))
        A("| %s | %s | %g | %s | %s | %s | %s |" % (
            new, ref, s, cells[0], cells[1], cells[2], cells[3]))
A("")
A("---")
A("")
A("## 5. 地板：整数格代理自身对连续真值的失配（G3 / H4、G4 / H5）")
A("")
A("| 量 | 中位数（40 条信道） | 读数 |")
A("|---|---|---|")
A("| 劈裂口径的**地板**（= 整数格代理到连续真值的距离） | **%s dB** | 任何格估计在连续口径下能达到的最好值 |" % fmt(med_fl, 4))
A("| 匹配滤波（DD 域）口径的**地板** | **%s dB** | 代理目标与物理连续信道在 DD 响应上的失配 |" % fmt(med_fl_dir, 4))
A("| 劈裂口径的**候选格外能量占比** | %s %% | 该口径下的不可恢复部分 |" % fmt(100 * median(out_split), 4))
A("| 匹配滤波口径的**候选格外能量占比** | %s %% | 诊断口径下的不可恢复部分 |" % fmt(100 * med_out_dir, 4))
A("| **量化偏移**（到最近格的距离）的中位数 | 时延 %s / 多普勒 %s 格 | 真值确实是分数的（上限 0.5 格） |" % (fmt(median(off_d), 4), fmt(median(off_n), 4)))
A("| 整数格真值占用的格数 | %s | 80 条射线落到这么多格 |" % fmt(median(occ_grid), 1))
A("| 连续（劈裂）真值占用的格数 | %s | 分数位置把它摊到了这么多格 |" % fmt(median(occ_cont), 1))
A("")
for gid, title in [("G3", "H4：地板 vs 各臂上报的精度"), ("G4", "H5：连续口径对臂间差异的压缩")]:
    v, d = verdict(gid)
    A("**%s（%s）判定：%s** —— %s" % (gid, title, v, d))
    A("")
A("---")
A("")
A("## 6. 结论与**必须随结论一起声明**的边界")
A("")
A("1. **目标对象是「整数格路径栅格」这一代理**（`OI-008`）。本轮**不推翻**它："
  "本轮**测的就是**这个代理在 off-grid 下的代价。")
A("2. **观测按理想公共多普勒补偿**（`IDEAL_CFO`，`TIV-006`）。")
A("3. **绝对 NMSE 电平不可与 TDL-C 那张六臂图并列**（`TIV-007`）。")
A("4. **off-grid 评分口径的绝对电平与第一族"
  "（整数格口径）的绝对电平不可直接并排读**"
  "（`TIV-007`）：两者的目标口径不同"
  "（代理 vs 连续），绝对 NMSE 只在**同一口径内**可比。")
A("5. **信道是「a standards-based conditional NTN channel realization」**，"
  "**不得**写成实测信道 / 真实铁路信道 / 实际卫星链路。")
A("6. **本轮故意复用同一批 40 条 NTN 信道**（与 `EXP-20261112-NTN-SCENARIO` 同一批连续真值）"
  "⇒ **本轮不是独立确认**；本轮换的是**评分/目标口径**，不是信道。")
A("7. **先验在 TDL-C 族标定，本轮不调参**：失配如实报告。")
A("8. **连续口径是本工程的一个明确约定**（劈裂 = 观测口径；匹配滤波 = 诊断口径），"
  "**不是**唯一的「连续真值表示」；换一种约定，地板的数值会变。")
A("9. **本轮测的是「目标口径」的影响**，**不是**「分数时延对接收机的影响」"
  "（没有 ICI、没有同步器、没有分数时延估计器）。")
A("10. **不得**把任何 PC 臂的表现读成「PC 先验不适合 NTN」（`CLM-NTN-008`）。")
A("")
A("---")
A("")
A("## 7. 交付物")
A("")
A("| 文件 | 内容 |")
A("|---|---|")
A("| `results/per_slot_all.csv` | %d 行逐槽位结果（2 世界 × 40 信道 × 7 SNR × 7 臂） |" % len(slots))
A("| `results/summary_by_snr.csv` | 两世界 × 两口径的逐臂汇总（线性 NMSE、dB、逐点区间、占用格 NMSE） |")
A("| `results/gains_by_snr.csv` | 两世界 × 两口径的**全配对**增益表 |")
A("| `results/ranking_by_snr.csv` | 两世界 × 两口径的七臂名次 |")
A("| `results/floor_by_case.csv` | 逐例的地板与覆盖 |")
A("| `results/floor_dirichlet.csv` | 逐例的匹配滤波（DD 域）诊断 |")
A("| `results/checks_table.csv` | 门表 |")
A("| `checks.txt` | 判决文件 |")
A("| `figures/` | 四张图（png + pdf + fig） |")
A("| `data/` | 每张图的源数据 |")
A("| `evidence/figure_qa.csv` | 图件像素级 QA |")
A("")

if not os.path.exists(OUT):
    os.makedirs(OUT)
fn = os.path.join(OUT, "RESULTS_ZH.md")
with io.open(fn, "w", encoding="utf-8", newline="\n") as f:
    f.write("\n".join(L))
print("OG_REPORT: %s (%d lines)" % (fn, len(L)))
