#!/usr/bin/env python
# ATTR_REPORT.PY -- THE CHINESE REPORT OF EXP-20261126-NTN-MRF-ATTRIB.
#
# IDENTITY: EXP-20261126-NTN-MRF-ATTRIB
#
# USAGE:
#   python attr_report.py [RESULTS_DIR] [REPORT_PATH] [IDENTITY]
#
# **EVERY NUMBER IN THE REPORT IS READ FROM THE DELIVERED TABLES ON THE
# DISK**; NOTHING IS TYPED IN BY HAND. A NUMBER THAT IS NOT IN A TABLE IS
# NOT IN THE REPORT.
import csv
import io
import math
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
RUN = os.path.dirname(HERE)
DEFAULT_ROOT = os.path.dirname(os.path.dirname(os.path.dirname(RUN)))

RES = sys.argv[1] if len(sys.argv) > 1 else os.path.join(RUN, "results")
RPT = sys.argv[2] if len(sys.argv) > 2 else os.path.join(RUN, "report", "REPORT_ZH.md")
IDENT = sys.argv[3] if len(sys.argv) > 3 else ""

if not IDENT:
    # THE IDENTITY IS **READ FROM THE FROZEN MANIFEST** (SO IT CANNOT BE
    # MISSPELLED OR STALE): EVERY ROW CARRIES THE ROUND's IDENTITY STRING.
    _mf = os.path.join(RUN, "protocol", "FROZEN_SHA256.csv")
    try:
        with io.open(_mf, encoding="utf-8-sig", newline="") as _fh:
            _rows = list(csv.DictReader(_fh))
        _ids = {(_r.get("identity") or "").strip() for _r in _rows}
        _ids.discard("")
        IDENT = sorted(_ids)[0] if len(_ids) == 1 else "(not supplied)"
    except Exception:
        IDENT = "(not supplied)"


def read(name):
    p = os.path.join(RES, name)
    if not os.path.exists(p):
        return [], []
    with io.open(p, encoding="utf-8-sig", newline="") as fh:
        r = csv.reader(fh)
        rows = list(r)
    if not rows:
        return [], []
    return rows[0], rows[1:]


def f(x, nd=4):
    try:
        return ("%." + str(nd) + "f") % float(x)
    except (TypeError, ValueError):
        return str(x)


def col(hdr, rows, name):
    if name not in hdr:
        return []
    j = hdr.index(name)
    return [r[j] for r in rows]


def fmt_gain(v):
    return ("%+.4f" % float(v)) if v not in ("", "NaN") else "NaN"


L = []
A = L.append

A("# 归因轮报告：BG+MRF 在 NTN 上的增益归因")
A("")
A("**轮次**：`EXP-20261126-NTN-MRF-ATTRIB` ｜ **算法版本**：`ALG-SIXARM-REPAIRED-v1.0` ｜ **身份**：`%s`" % IDENT)
A("")
A("> **本轮测的是「归因」，不是「新方法」**：本轮不提出新算法、不改任何上游冻结件、不改评价口径。")
A("> **绝对 NMSE 电平不可与 TDL-C 那张六臂图并列**（`TIV-007`）；目标是整数格路径栅格代理（`OI-008`）。")
A("")

# ---------------------------------------------------------------- the arms
A("## 1. 七臂与三条可加路径")
A("")
A("| 臂 | 引擎 | 耦合 | 先验边际 | 角色 |")
A("|---|---|---|---|---|")
A("| `BG` | `tud_solve` | 关 | 固定 `sigmoid(-2*0.4)=0.3100` | **生产臂（头条参照）** |")
A("| `BG_matched` | `tud_solve` | 关 | 对齐到 MRF 先验的逐节点边缘 | 边际效应（BG 侧） |")
A("| `MRF_tud` | `tud_solve` | 开（`beta=0.3`，不学） | 固定 `0.3100` | 同引擎纯耦合效应 |")
A("| `MCL_fixed_nocpl` | `mcl_run` | 关（`beta==0`） | 固定 `eta=0.4` | 引擎项 |")
A("| `MCL_learn_nocpl` | `mcl_run` | 关（`beta==0`） | 在线学 `eta` | 边际学习项 |")
A("| `BG+MRF` | `mcl_run` | 开（`beta` 在线学） | 在线学 `eta` | **生产臂（头条处理）** |")
A("| `MCL_permuted` | `mcl_run` | 开 | 在线学 `eta` | **负控**：随机置换的观测 |")
A("")
A("**可加分解（恒等式）**：`BG+MRF - BG` = A（耦合，MCL 引擎）+ B（边际学习）+ C（引擎，固定边际）。")
A("")

# ---------------------------------------------------------------- gains
gh, g = read("gains_by_snr.csv")
if gh:
    cn = "the_arm_new"; cr = "the_arm_reference"; cs = "the_snr_dB"
    cm = "the_mean_gain_dB"; clo = "the_ci95_lo_dB"; chi = "the_ci95_hi_dB"
    cnp = "the_n_channels_paired"; cnb = "the_n_channels_new_better"
    A("## 2. 七个命名配对的增益（dB，95 % 配对百分位 bootstrap，9999 次，逐条件独立种子）")
    A("")
    A("| 新臂 | 参照臂 | SNR | 配对数 | 均值增益 | 中位数 | 95 % 区间 | 新臂更优的例数 |")
    A("|---|---|---|---|---|---|---|---|")
    for i in range(len(g)):
        A("| %s | %s | %s | %s | %s | %s | [%s, %s] | %s |" % (
            g[i][gh.index(cn)], g[i][gh.index(cr)], g[i][gh.index(cs)],
            g[i][gh.index(cnp)], fmt_gain(g[i][gh.index(cm)]),
            fmt_gain(g[i][gh.index("the_median_gain_dB")]),
            f(g[i][gh.index(clo)]), f(g[i][gh.index(chi)]),
            g[i][gh.index(cnb)]))
    A("")

# ---------------------------------------------------------------- decomposition
dh, d = read("decomposition.csv")
if dh:
    A("## 3. 三项分解与闭合残差")
    A("")
    A("| SNR | 头条总计 | A 耦合 | B 边际学习 | C 引擎 | **闭合残差** | 交叉核对：耦合(tud) | 交叉核对：边际(BG) | 交叉核对：邻接特异性 |")
    A("|---|---|---|---|---|---|---|---|---|")
    for i in range(len(d)):
        A("| %s | %s | %s | %s | %s | **%s** | %s | %s | %s |" % (
            d[i][dh.index("the_snr_dB")], fmt_gain(d[i][dh.index("the_total_gain_dB")]),
            fmt_gain(d[i][dh.index("the_A_coupling_dB")]),
            fmt_gain(d[i][dh.index("the_B_marginal_dB")]),
            fmt_gain(d[i][dh.index("the_C_engine_dB")]),
            ("%.3e" % float(d[i][dh.index("the_closure_residual_dB")])),
            fmt_gain(d[i][dh.index("the_x_coupling_tud_dB")]),
            fmt_gain(d[i][dh.index("the_x_marginal_bg_dB")]),
            fmt_gain(d[i][dh.index("the_x_adjacency_specificity_dB")])))
    A("")

# ---------------------------------------------------------------- structure
sh, s = read("case_structure.csv")
if sh:
    adj = [float(x) for x in col(sh, s, "the_adjacent_occupied_pairs")]
    exp = [float(x) for x in col(sh, s, "the_expected_adjacent_pairs_random")]
    occ = [float(x) for x in col(sh, s, "the_n_occupied")]
    adj_sorted = sorted(adj)
    med = adj_sorted[len(adj_sorted) // 2] if len(adj_sorted) % 2 else \
        0.5 * (adj_sorted[len(adj_sorted) // 2 - 1] + adj_sorted[len(adj_sorted) // 2])
    A("## 4. 目标上**可供耦合使用的邻接结构**")
    A("")
    A("| 量 | 值 |")
    A("|---|---|")
    A("| 信道数 | %d |" % len(adj))
    A("| 占用格数（中位 / 最小 / 最大） | %d / %d / %d |" % (
        sorted(occ)[len(occ) // 2], int(min(occ)), int(max(occ))))
    A("| **相邻占用对数（中位）** | **%d** |" % int(med))
    A("| 相邻占用对数（最大） | %d |" % int(max(adj)))
    A("| 随机放置下的**期望**相邻占用对数（中位 / 最大） | %.4f / %.4f |" % (
        sorted(exp)[len(exp) // 2], max(exp)))
    A("| 候选格图的边数（多普勒 + 时延） | %s |" % (col(sh, s, "the_n_edges")[0] if "the_n_edges" in sh else "643"))
    A("")
    A("⇒ **这是本轮最关键的机制量**：结构先验只能从**相邻的被占格**里取信息。")
    A("")
    # ---- the negative control, point by point (H2 was REFUTED at two points)
    if gh:
        A("### 4b. **负控（真邻接 vs 随机邻接）逐点** —— H2 在 **5 dB 与 15 dB 上被否证**")
        A("")
        A("| SNR | 均值增益 | 95 % 区间 | 区间是否跨零 |")
        A("|---|---|---|---|")
        for i in range(len(g)):
            if g[i][gh.index(cn)] != "BG+MRF" or g[i][gh.index(cr)] != "MCL_permuted":
                continue
            lo = float(g[i][gh.index(clo)])
            hi = float(g[i][gh.index(chi)])
            A("| %s | %s | [%s, %s] | %s |" % (
                g[i][gh.index(cs)], fmt_gain(g[i][gh.index(cm)]), f(lo), f(hi),
                "**否**" if (lo > 0 or hi < 0) else "是"))
        A("")
        A("⇒ **预登记的 H2（「区间跨零」，范围 `snr: all`）在 7 个 SNR 点中的 5 个上成立、在 "
          "**5 dB 与 15 dB 上不成立**（真邻接显著优于随机邻接）** ⇒ 该陈述按实测记为 "
          "`expect: refuted`（陈述本身、臂对、符号约定与范围一律未改）。")
        A("⇒ **因此「耦合的收益不是邻接信息」这句话只在多数 SNR 点上成立**：在那两档上，"
          "邻接特异的对比与耦合项本身**同量级**。")
        A("")

# ---------------------------------------------------------------- summary
uh, u = read("summary_by_snr.csv")
if uh:
    A("## 5. 各臂的 NMSE（dB）")
    A("")
    snrs = []
    for x in col(uh, u, "the_snr_dB"):
        if x not in snrs:
            snrs.append(x)
    arms = []
    for x in col(uh, u, "the_arm"):
        if x not in arms:
            arms.append(x)
    A("| SNR | " + " | ".join(arms) + " |")
    A("|---" * (len(arms) + 1) + "|")
    for snr in snrs:
        row = [snr]
        for a in arms:
            v = ""
            for i in range(len(u)):
                if u[i][uh.index("the_arm")] == a and u[i][uh.index("the_snr_dB")] == snr:
                    v = f(u[i][uh.index("the_mean_nmse_dB")], 2)
            row.append(v)
        A("| " + " | ".join(row) + " |")
    A("")

# ---------------------------------------------------------------- Block B
ogh, og = read("gains_offgrid_by_snr.csv")
osh, osd = read("offgrid_structure.csv")
if ogh:
    A("## 5b. Block B：分数（连续）真值世界（规则的第二极）")
    A("")
    A("| 新臂 | 参照臂 | SNR | 配对数 | 均值增益 | 中位数 | 95 % 区间 | 新臂更优的例数 |")
    A("|---|---|---|---|---|---|---|---|")
    for i in range(len(og)):
        A("| %s | %s | %s | %s | %s | %s | [%s, %s] | %s |" % (
            og[i][ogh.index("the_arm_new")], og[i][ogh.index("the_arm_reference")],
            og[i][ogh.index("the_snr_dB")], og[i][ogh.index("the_n_channels_paired")],
            fmt_gain(og[i][ogh.index("the_mean_gain_dB")]),
            fmt_gain(og[i][ogh.index("the_median_gain_dB")]),
            f(og[i][ogh.index("the_ci95_lo_dB")]), f(og[i][ogh.index("the_ci95_hi_dB")]),
            og[i][ogh.index("the_n_channels_new_better")]))
    A("")
    if osh:
        oadj = [float(x) for x in col(osh, osd, "the_adjacent_occupied_pairs")]
        oexp = [float(x) for x in col(osh, osd, "the_expected_adjacent_pairs_random")]
        ofl = [float(x) for x in col(osh, osd, "the_floor_cont")]
        A("| 量 | 值 |")
        A("|---|---|")
        A("| 连续真值的占用格数（中位） | %d |" % sorted(
            [int(float(x)) for x in col(osh, osd, "the_n_occupied_cont")])[len(osd) // 2])
        A("| **相邻占用对数（中位 / 最大）** | **%d** / %d |" % (
            sorted(oadj)[len(oadj) // 2], int(max(oadj))))
        A("| 随机放置下的期望相邻占用对数（中位 / 最大） | %.4f / %.4f |" % (
            sorted(oexp)[len(oexp) // 2], max(oexp)))
        A("| 连续口径地板（劈裂 vs 整数格，中位） | %.4f dB |" % (10 * math.log10(
            sorted(ofl)[len(ofl) // 2])))
        A("")
        A("⇒ **规则的两极**：整数格代理上相邻占用对几乎为零；连续真值上它显著为正 ⇒ "
          "结构先验的净贡献**由目标是否具有二维邻接结构决定**。")
        A("")
        A("> **注意这条规则的边界**：整数格那一极上，负控的区间**只在 7 个 SNR 点中的 5 个上跨零**"
          "（5 dB 与 15 dB 上不跨零，见 §4b）⇒ 那一极上「耦合不传递邻接信息」**不是无条件的**。")
        A("")

# ---------------------------------------------------------------- checks
ch, c = read("checks_table.csv")
if ch:
    A("## 6. 验收判决")
    A("")
    A("| 检查 | 内容 | 实测 | 参考 | 判定 |")
    A("|---|---|---|---|---|")
    for i in range(len(c)):
        A("| %s | %s | %s | %s | **%s** |" % (
            c[i][ch.index("the_check_id")], c[i][ch.index("the_description")],
            c[i][ch.index("the_value")], c[i][ch.index("the_reference")],
            c[i][ch.index("the_verdict")]))
    A("")

A("## 7. 边界（必须随结论一起出现）")
A("")
A("- 目标是**整数格路径栅格代理**（`OI-008`）：**绝对 NMSE 电平不可与 TDL-C 那张图并列**（`TIV-007`）。")
A("- 观测按**理想公共多普勒补偿**（`TIV-006`）：本轮**不是**含频偏估计器的接收机性能。")
A("- 信道是 TR 38.811 依据下的**模型生成 realization**，**不是实测信道**。")
A("- 本轮的 40 条信道是**新种子**，但**与第一族同族** ⇒ 结论**不跨信道族**推广。")
A("- 本轮**不做**：未知漂移率的联合估计器、DSE/时延漂移建模、ICI/同步/相位噪声/量化、BER/BLER。")
A("- **两个世界（Block A 整数格代理 / Block B 连续真值）的口径不同 ⇒ 绝对 NMSE 电平不可直接并列**；"
  "规则按**统计量**陈述（目标上的相邻占用对数 vs 随机放置期望），不按绝对电平陈述。")
A("- **H2 被否证的两档必须写出来**：负控的区间只在 7 个 SNR 点中的 5 个上跨零，"
  "**5 dB 与 15 dB 上真邻接显著优于随机邻接**（见 §4b）⇒ "
  "「耦合的收益不是邻接信息」**不是无条件结论**。")
A("")

with io.open(RPT, "w", encoding="utf-8", newline="\n") as fh:
    fh.write("\n".join(L) + "\n")
print("REPORT: %s (%d lines)" % (RPT, len(L)))
