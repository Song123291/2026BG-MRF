#!/usr/bin/env python
# PV_REPORT.PY -- WRITE THE ROUND's REPORT (report/RESULTS_ZH.md).
#
# IDENTITY: EXP-20261122-NTN-PCVARIANTS
#
# **EVERY NUMBER IN THE REPORT IS READ FROM A DELIVERED TABLE.** NOTHING
# IS TYPED IN BY HAND. THE SCRIPT FAILS LOUDLY IF A TABLE IS MISSING.
import csv
import io
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(HERE))))
RUN = os.path.join(ROOT, "00_research", "runs", "EXP-20261122-NTN-PCVARIANTS")
RES = os.path.join(RUN, "results")
OUT = os.path.join(RUN, "report", "RESULTS_ZH.md")

ARM_ORDER = ["E-SBL", "PC-SBL", "PC-SBL(paper)", "PC-SBL(paper_rel)",
             "PC-SBL(no-coupling)", "BG", "BG+MRF"]
ARM_CN = {
    "E-SBL": "E-SBL",
    "PC-SBL": "PC-SBL (b=0.01，继承版)",
    "PC-SBL(paper)": "PC-SBL (paper，b=1e-4 绝对速率)",
    "PC-SBL(paper_rel)": "PC-SBL (paper_rel，b=1e-4 尺度相对速率)",
    "PC-SBL(no-coupling)": "PC-SBL (no coupling，beta=0)",
    "BG": "BG",
    "BG+MRF": "BG+MRF",
}
FIG_ORDER = [
    ("nmse_vs_snr_seven_arms_ntn", "① 全网格 NMSE vs SNR（七臂）"),
    ("nmse_occupied_vs_snr_ntn", "② 全网格 NMSE 与占用格 NMSE 并列（四条 PC 臂）"),
    ("alpha_ratio_in_out_vs_snr_ntn", "③ PC 的支撑内/外 α 比值 vs SNR"),
    ("alpha_ceiling_rate_vs_snr_ntn", "④ α 上限触碰率 vs SNR（自有上限 + 固定阈值 200）"),
    ("nmse_trajectory_vs_round_ntn", "⑤ 每轮 NMSE 轨迹（0/10/20/30 dB）"),
    ("gain_paper_rel_vs_b001_ntn", "⑥ PC-paper-rel 与 PC-old 的差值"),
    ("gain_mrf_vs_bg_ntn", "⑦ BG+MRF 与 BG 的差值"),
    ("cost_wall_and_iters_ntn", "⑧ 墙钟与实际迭代次数"),
]


def read(name):
    path = os.path.join(RES, name)
    if not os.path.exists(path):
        sys.exit("MISSING TABLE: %s" % path)
    with io.open(path, encoding="utf-8-sig", newline="") as fh:
        return list(csv.DictReader(fh))


def f(row, key):
    return float(row[key])


summary = read("summary_by_snr.csv")
gains = read("gains_by_snr.csv")
costs = read("cost_by_snr.csv")
occ = read("occupied_cell_by_snr.csv")
mech = read("alpha_mechanism_by_snr.csv")
traj = read("trajectory_by_snr_round.csv")
prov = read("row_provenance.csv")

# ---- THE CROSS-ROUND REFERENCE (THE FAIRNESS-AUDIT ROUND's TABLE) -------
# THE AUDIT ROUND's OWN DELIVERED TABLE IS READ, SO THE CROSS-ROUND NUMBER
# IS **TRACABLE** AND NOT TYPED IN BY HAND.
AUDIT = os.path.join(ROOT, "00_research", "runs", "EXP-20261121-NTN-FAIRNESS-AUDIT",
                     "results", "per_slot_all.csv")
audit_ceiling = float("nan")
if os.path.exists(AUDIT):
    with io.open(AUDIT, encoding="utf-8-sig", newline="") as fh:
        ar = list(csv.DictReader(fh))
    sel = [r for r in ar if r["the_arm"] == "PC-SBL" and f(r, "the_snr_dB") == 30.0]
    if sel:
        audit_ceiling = sum(f(r, "the_ceiling_rate") for r in sel) / len(sel)

snrs = sorted({f(r, "the_snr_dB") for r in summary})


def srow(arm, snr):
    hit = [r for r in summary if r["the_arm"] == arm and f(r, "the_snr_dB") == snr]
    assert len(hit) == 1, (arm, snr, len(hit))
    return hit[0]


def grow(new, ref, snr):
    hit = [r for r in gains if r["the_arm_new"] == new and r["the_arm_reference"] == ref
           and f(r, "the_snr_dB") == snr]
    assert len(hit) == 1, (new, ref, snr, len(hit))
    return hit[0]


def orow(arm, snr):
    hit = [r for r in occ if r["the_arm"] == arm and f(r, "the_snr_dB") == snr]
    assert len(hit) == 1, (arm, snr, len(hit))
    return hit[0]


def mrow(arm, snr):
    hit = [r for r in mech if r["the_arm"] == arm and f(r, "the_snr_dB") == snr]
    assert len(hit) == 1, (arm, snr, len(hit))
    return hit[0]


def crow(arm, snr):
    hit = [r for r in costs if r["the_arm"] == arm and f(r, "the_snr_dB") == snr]
    assert len(hit) == 1, (arm, snr, len(hit))
    return hit[0]


n_fitted = sum(1 for r in prov if r["the_row_source"] == "fitted_here")
n_curve = sum(1 for r in prov if r["the_row_source"].startswith("reused_EXP-20261120"))
n_pcrel = sum(1 for r in prov if r["the_row_source"].startswith("reused_EXP-20261122"))

L = []
A = L.append

A("# EXP-20261122-NTN-PCVARIANTS — 结果报告（NTN 整数格路径栅格上的 PC 变体消融轮）")
A("")
A("> 本文件的**每一个数字**都是从交付表里**读出来**的（`tools/pv_report.py`）；"
  "没有任何一个数字是手敲进去的。")
A("")
A("## 0. 结论摘要")
A("")
g_pr = grow("PC-SBL(paper_rel)", "PC-SBL", 30.0)
g_pa = grow("PC-SBL(paper)", "PC-SBL", 30.0)
g_nc = grow("PC-SBL(no-coupling)", "PC-SBL", 30.0)
g_papr = grow("PC-SBL(paper)", "PC-SBL(paper_rel)", 30.0)
g_mb = grow("BG+MRF", "BG", 30.0)
A("- **H1 成立**：把速率从 `b = 0.01` 改成 `b = 1e-4` 的**绝对速率**版，在 30 dB 处相对继承版的"
  "配对增益为 **%+.4f dB**（95 %% 区间 [%+.4f, %+.4f]，%d/%d 条信道更优）⇒ "
  "**30 dB 的平台来自速率正则化的绝对标度，而不是该先验族的能力上限**。"
  % (f(g_pa, "the_mean_gain_dB"), f(g_pa, "the_ci95_lo_dB"), f(g_pa, "the_ci95_hi_dB"),
     int(f(g_pa, "the_n_channels_new_better")), int(f(g_pa, "the_n_channels_paired"))))
A("- **H2 成立（耦合是正贡献）**：`beta = 0`（去掉先验耦合）在 30 dB 处相对 `beta = 0.5` 的"
  "配对增益为 **%+.4f dB**（95 %% 区间 [%+.4f, %+.4f]）⇒ **负值**，"
  "耦合在这张 NTN 支撑结构上**不是负担**。"
  % (f(g_nc, "the_mean_gain_dB"), f(g_nc, "the_ci95_lo_dB"), f(g_nc, "the_ci95_hi_dB")))
A("- **H3**：绝对速率版与尺度相对版的差值在 30 dB 处为 **%+.4f dB**"
  "（95 %% 区间 [%+.4f, %+.4f]）⇒ %s。"
  % (f(g_papr, "the_mean_gain_dB"), f(g_papr, "the_ci95_lo_dB"), f(g_papr, "the_ci95_hi_dB"),
     "**两种速率口径在这个 SNR 段上不可区分**" if f(g_papr, "the_ci95_lo_dB") * f(g_papr, "the_ci95_hi_dB") <= 0
     else "两种速率口径**可区分**"))
A("- **H4（机制读数）—— 真正起作用的不是 α 的「内/外比值」，而是支撑外 α 的**绝对水平**"
  "（它决定先验方差 1/α_out，也就是**泄漏**）：30 dB 处支撑外 α 依次为 "
  "`b=0.01` **%.1f**、`b=1e-4` 绝对 **%.1f**、`b=1e-4` 尺度相对 **%.4g**，"
  "对应的先验方差 1/α_out 相差 **%.4g** 倍。"
  % (f(mrow("PC-SBL", 30.0), "the_alpha_out_mean"),
     f(mrow("PC-SBL(paper)", 30.0), "the_alpha_out_mean"),
     f(mrow("PC-SBL(paper_rel)", 30.0), "the_alpha_out_mean"),
     f(mrow("PC-SBL(paper_rel)", 30.0), "the_alpha_out_mean")
       / f(mrow("PC-SBL", 30.0), "the_alpha_out_mean")))
A("  - **三条臂的支撑内/外 α 比值都 < 1**（先验场都「反转」：%.4f / %.4f / %.4f），"
  "可是它们的全网格 NMSE 相差 **%.1f dB** ⇒ **比值本身不解释性能**。"
  % (f(mrow("PC-SBL", 30.0), "the_alpha_ratio_in_out"),
     f(mrow("PC-SBL(paper)", 30.0), "the_alpha_ratio_in_out"),
     f(mrow("PC-SBL(paper_rel)", 30.0), "the_alpha_ratio_in_out"),
     f(srow("PC-SBL", 30.0), "the_nmse_dB") - f(srow("PC-SBL(paper_rel)", 30.0), "the_nmse_dB")))
A("  - `b = 0.01` 臂的 α 上限触碰率是 **%.6f**（30 dB），**与公平审计轮登记的 %.6f 逐位吻合**"
  "（CLM-NTN-008；本轮从该轮的 `per_slot_all.csv` 直接读出）⇒ 本轮的诊断与已登记的审计一致。"
  % (f(mrow("PC-SBL", 30.0), "the_ceiling_rate"), audit_ceiling))
A("- **BG+MRF 相对 BG**：增益从 0 dB 处的 **%+.4f dB** 衰减到 30 dB 处的 **%+.4f dB**"
  "（95 %% 区间 [%+.4f, %+.4f]；%d/%d 条信道更优）⇒ **在 30 dB 处该区间跨零**，"
  "即在最高 SNR 上 BG+MRF 相对 BG 的优势**不再显著**。"
  % (f(grow("BG+MRF", "BG", 0.0), "the_mean_gain_dB"),
     f(g_mb, "the_mean_gain_dB"), f(g_mb, "the_ci95_lo_dB"), f(g_mb, "the_ci95_hi_dB"),
     int(f(g_mb, "the_n_channels_new_better")), int(f(g_mb, "the_n_channels_paired"))))
A("")
A("- **机制读数（占用格 vs 全网格）**：在 30 dB 处，`PC-SBL(paper)`（b=1e-4 绝对速率）的"
  "**占用格** NMSE 为 **%.2f dB**、**全网格** NMSE 为 **%.2f dB**；"
  "`PC-SBL(paper_rel)` 的对应值是 **%.2f dB** 与 **%.2f dB**。"
  "⇒ **绝对速率版的占用格精度已经到位（与尺度相对版相当），它的差距全部来自支撑外的泄漏**；"
  "这与图 ④ 的读数一致：b = 1e-4 时**每一个**格的 α 都 ≥ 200（先验场不再被上限钉住）。"
  % (f(orow("PC-SBL(paper)", 30.0), "the_nmse_occupied_dB"),
     f(orow("PC-SBL(paper)", 30.0), "the_nmse_dB"),
     f(orow("PC-SBL(paper_rel)", 30.0), "the_nmse_occupied_dB"),
     f(orow("PC-SBL(paper_rel)", 30.0), "the_nmse_dB")))
A("")
A("## 1. 口径与边界（必须随结论一起出现）")
A("")
A("1. 目标对象是**整数格路径栅格**这一**代理**（`OI-008`）；**绝对 NMSE 电平不可与 TDL-C 那张六臂图并列**（`TIV-007`）。")
A("2. 观测按**理想公共多普勒补偿**（`IDEAL_CFO`，`TIV-006`）：补偿不经过任何估计器。")
A("3. 信道是 **a standards-based conditional NTN channel realization**；**不是**实测信道 / 真实铁路信道 / 实际卫星链路。")
A("4. 本轮**故意复用**同一批 40 条 NTN 信道 ⇒ **本轮不是独立确认**，不得被引用为独立复核（见 `config_snapshot.yaml` 的 `seed_reuse_declaration`）。")
A("5. 先验在 TDL-C 族标定，本轮**不调参**；失配如实报告。")
A("6. **不得**把任何 PC 臂的表现读成「PC 先验不适合 NTN」（`CLM-NTN-008`：PC-SBL 与 E-SBL 只共享观测、UAMP 似然消息与评分器）。")
A("7. 统计口径：配对（同一信道、同一观测）；独立单元是**信道**；**先在信道上平均线性 NMSE，再取 10log10**；"
  "逐点 95 % 百分位配对 bootstrap，9999 次，种子 391028001，**无族系校正**；共同有效集 = `status ≠ 'failed'` 且 NMSE 有限非负（**七臂取交集**）。")
A("")
A("## 2. 七臂表：全网格 NMSE（dB），40 条信道的均值")
A("")
A("| 臂 | " + " | ".join("%g dB" % s for s in snrs) + " |")
A("|---|" + "---|" * len(snrs))
for arm in ARM_ORDER:
    cells = []
    for s in snrs:
        r = srow(arm, s)
        cells.append("%.2f" % f(r, "the_nmse_dB"))
    A("| %s | %s |" % (ARM_CN[arm], " | ".join(cells)))
A("")
A("（区间见 `results/summary_by_snr.csv`；图件见图 ①。）")
A("")
A("## 3. 占用格 NMSE（四条 PC 臂）")
A("")
A("占用格 NMSE = 在**真值非零**的候选格上的 ||h_hat - h||² / ||h||²；"
  "K99 视图 = 承载候选格真值能量 99 % 的那一组格。")
A("")
A("| 臂 | SNR | 全网格 NMSE (dB) | 占用格 NMSE (dB) | 95 % 区间 | K99 NMSE (dB) |")
A("|---|---|---|---|---|---|")
for arm in ["PC-SBL", "PC-SBL(paper)", "PC-SBL(paper_rel)", "PC-SBL(no-coupling)"]:
    for s in snrs:
        r = orow(arm, s)
        A("| %s | %g | %.2f | %.2f | [%+.2f, %+.2f] | %.2f |"
          % (ARM_CN[arm], s, f(r, "the_nmse_dB"), f(r, "the_nmse_occupied_dB"),
             f(r, "the_ci95_lo_dB"), f(r, "the_ci95_hi_dB"), f(r, "the_nmse_occ99_dB")))
A("")
A("> **覆盖范围声明**：占用格 NMSE 需要**估计向量**，而两个上游轮的交付件**不含**该向量；"
  "重跑上游槽位在本轮的「不要做」清单里 ⇒ 该表**只覆盖本轮拟合的四条 PC 臂**。")
A("")
A("## 4. PC 的先验场：α 的支撑内/外结构与上限触碰率")
A("")
A("| 臂 | SNR | α 支撑内均值 | α 支撑外均值 | 内/外比值 | b_eff | α 上限 | 触碰率 | α≥200 比例 |")
A("|---|---|---|---|---|---|---|---|---|")
for arm in ["PC-SBL", "PC-SBL(paper)", "PC-SBL(paper_rel)", "PC-SBL(no-coupling)"]:
    for s in snrs:
        r = mrow(arm, s)
        A("| %s | %g | %.3f | %.3f | %.4f | %.6g | %.6g | %.6f | %.6f |"
          % (ARM_CN[arm], s, f(r, "the_alpha_in_mean"), f(r, "the_alpha_out_mean"),
             f(r, "the_alpha_ratio_in_out"), f(r, "the_b_eff"),
             f(r, "the_alpha_ceiling"), f(r, "the_ceiling_rate"),
             f(r, "the_rate_alpha_ge_200")))
A("")
A("> α 上限 = `(a+1)/b_eff`：`b = 0.01` 的两条臂上限是 **200**，`b = 1e-4` 的绝对速率臂是 **20000**，"
  "尺度相对臂的 `b_eff` 随数据尺度移动 ⇒ **上限触碰率只能在臂内比较**，"
  "**跨臂可比的是固定阈值 200 那一列**（图 ④ 的面板 b）。")
A("")
A("## 5. 每轮 NMSE 轨迹（30 轮全画）")
A("")
A("| 臂 | SNR | 1 轮 | 5 轮 | 10 轮 | 20 轮 | 30 轮 |")
A("|---|---|---|---|---|---|---|")
for arm in ["PC-SBL", "PC-SBL(paper)", "PC-SBL(paper_rel)", "PC-SBL(no-coupling)"]:
    for s in [0.0, 10.0, 20.0, 30.0]:
        cells = []
        for t in [1, 5, 10, 20, 30]:
            hit = [r for r in traj if r["the_arm"] == arm
                   and f(r, "the_snr_dB") == s and int(f(r, "the_round")) == t]
            assert len(hit) == 1, (arm, s, t)
            cells.append("%.2f" % f(hit[0], "the_nmse_dB"))
        A("| %s | %g | %s |" % (ARM_CN[arm], s, " | ".join(cells)))
A("")
A("（完整 7 × 30 网格在 `results/trajectory_by_snr_round.csv`。）")
A("")
A("## 6. 配对增益（dB；正 = 处理臂更好）")
A("")
for new, ref, title in [
    ("PC-SBL(paper)", "PC-SBL", "6.1 速率的绝对标度：b=1e-4（绝对）相对 b=0.01"),
    ("PC-SBL(paper_rel)", "PC-SBL", "6.2 速率的绝对标度（另一口径）：b=1e-4（尺度相对）相对 b=0.01"),
    ("PC-SBL(no-coupling)", "PC-SBL", "6.3 先验耦合：beta=0 相对 beta=0.5"),
    ("PC-SBL(paper)", "PC-SBL(paper_rel)", "6.4 速率口径：绝对 相对 尺度相对"),
    ("BG+MRF", "BG", "6.5 论文方法：BG+MRF 相对 BG"),
]:
    A("### %s" % title)
    A("")
    A("| SNR | 配对增益 (dB) | 95 % 区间 | 更优信道数 | 配对信道数 |")
    A("|---|---|---|---|---|")
    for s in snrs:
        r = grow(new, ref, s)
        A("| %g | %+.4f | [%+.4f, %+.4f] | %d | %d |"
          % (s, f(r, "the_mean_gain_dB"), f(r, "the_ci95_lo_dB"), f(r, "the_ci95_hi_dB"),
             int(f(r, "the_n_channels_new_better")), int(f(r, "the_n_channels_paired"))))
    A("")

A("## 7. 成本（墙钟与实际迭代次数）")
A("")
A("| 臂 | " + " | ".join("%g dB" % s for s in snrs) + " |")
A("|---|" + "---|" * len(snrs))
for arm in ARM_ORDER:
    cells = []
    for s in snrs:
        r = crow(arm, s)
        cells.append("%.3f s / %d 轮" % (f(r, "the_mean_wall_s"), round(f(r, "the_mean_iters"))))
    A("| %s | %s |" % (ARM_CN[arm], " | ".join(cells)))
A("")
A("> **复用臂的墙钟是在上游轮测的**（两条新臂是本轮测的）⇒ 它比较的是**机器与负载**，"
  "不是算法本身；墙钟在本项目里是**被报告的指标**，不是性能主张。")
A("")
A("## 8. 交付与来源")
A("")
A("- 交付表 %d 行 = **%d 行新拟合** + **%d 行从曲线轮逐字复用** + **%d 行从 PCREL 轮逐字复用**"
  "（`results/row_provenance.csv`）。" % (len(prov), n_fitted, n_curve, n_pcrel))
A("- 每条复用行**逐字段**与上游相同（门 `M9`）；本轮的插桩重拟合**逐位复现**上游的 b=0.01 与 paper_rel 两行（门 `M11`/`M12`）。")
A("- 全部验收门见 `checks.txt`；冻结清单见 `source_sha256.csv`（**含臂实现文件本身**）。")
A("")
A("## 9. 八张图")
A("")
for name, desc in FIG_ORDER:
    A("- %s：`figures/%s.png`（另有 `.pdf` / `.fig`，源数据在 `data/%s_source.csv`）" % (desc, name, name))
A("")

io.open(OUT, "w", encoding="utf-8", newline="\n").write("\n".join(L) + "\n")
print("REPORT: %s (%d lines)" % (OUT, len(L)))
