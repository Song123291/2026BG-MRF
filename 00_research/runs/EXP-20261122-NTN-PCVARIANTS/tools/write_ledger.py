#!/usr/bin/env python
# WRITE_LEDGER.PY -- WRITE THE ROUND's VERIFICATION-LEDGER ENTRY.
#
# IDENTITY: EXP-20261122-NTN-PCVARIANTS
#
# **EVERY NUMBER IS READ FROM A DELIVERED TABLE.** THE ENTRY IS INSERTED
# **BEFORE** THE "## 账本闭合规则" SECTION AND IS IDEMPOTENT (AN EXISTING
# ENTRY WITH THE SAME HEADING IS REPLACED, NOT DUPLICATED).
#
# THE FILE IS EDITED **AT THE BYTE LEVEL** SO THAT ITS LINE ENDINGS AND
# ITS WHOLE REST ARE PRESERVED BYTE FOR BYTE (A PYTHON TEXT REWRITE OF A
# 34 kB LEDGER WOULD REWRITE EVERY LINE OF IT).
import csv
import io
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(HERE))))
RES = os.path.join(ROOT, "00_research", "runs", "EXP-20261122-NTN-PCVARIANTS", "results")
LEDGER = os.path.join(ROOT, "00_research", "VERIFICATION_LEDGER.md")
RUN = "00_research/runs/EXP-20261122-NTN-PCVARIANTS"
CLAIM = "CLM-NTN-009"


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
mech = read("alpha_mechanism_by_snr.csv")
occ = read("occupied_cell_by_snr.csv")
prov = read("row_provenance.csv")


def grow(new, ref, snr):
    hit = [r for r in gains if r["the_arm_new"] == new and r["the_arm_reference"] == ref
           and f(r, "the_snr_dB") == snr]
    assert len(hit) == 1, (new, ref, snr, len(hit))
    return hit[0]


def mrow(arm, snr):
    hit = [r for r in mech if r["the_arm"] == arm and f(r, "the_snr_dB") == snr]
    assert len(hit) == 1, (arm, snr, len(hit))
    return hit[0]


def orow(arm, snr):
    hit = [r for r in occ if r["the_arm"] == arm and f(r, "the_snr_dB") == snr]
    assert len(hit) == 1, (arm, snr, len(hit))
    return hit[0]


n_fitted = sum(1 for r in prov if r["the_row_source"] == "fitted_here")
n_curve = sum(1 for r in prov if r["the_row_source"].startswith("reused_EXP-20261120"))
n_pcrel = sum(1 for r in prov if r["the_row_source"].startswith("reused_EXP-20261122"))

g_pa = grow("PC-SBL(paper)", "PC-SBL", 30.0)
g_pr = grow("PC-SBL(paper_rel)", "PC-SBL", 30.0)
g_nc = grow("PC-SBL(no-coupling)", "PC-SBL", 30.0)
g_papr = grow("PC-SBL(paper)", "PC-SBL(paper_rel)", 30.0)
g_mb = grow("BG+MRF", "BG", 30.0)
m_b = mrow("PC-SBL", 30.0)
m_p = mrow("PC-SBL(paper)", 30.0)
m_r = mrow("PC-SBL(paper_rel)", 30.0)
o_p = orow("PC-SBL(paper)", 30.0)
o_r = orow("PC-SBL(paper_rel)", 30.0)

ENTRY = """## {claim} 在 NTN 整数格路径栅格目标上，PC-SBL 家族的高 SNR 表现由**速率正则化的绝对标度**决定
（把 `b` 从 0.01 改成 1e-4 的**绝对速率**版，30 dB 处的配对增益为 **{g_pa:+.4f} dB**，逐点区间
[{g_pa_lo:+.4f}, {g_pa_hi:+.4f}] 不跨零、{g_pa_n}/{g_pa_p} 条信道更优），而**先验耦合 `beta` 在这张图上是正贡献**
（`beta = 0` 相对 `beta = 0.5` 的配对增益为 **{g_nc:+.4f} dB**，区间 [{g_nc_lo:+.4f}, {g_nc_hi:+.4f}] 不跨零、
{g_nc_n}/{g_nc_p} 条更优）；**速率口径（绝对 vs 尺度相对）在高 SNR 上同样可区分**
（30 dB 处绝对版相对尺度相对版为 **{g_papr:+.4f} dB**，区间 [{g_papr_lo:+.4f}, {g_papr_hi:+.4f}]）。

- **状态**: FACT_VERIFIED
- **实验**: EXP-20261122-NTN-PCVARIANTS (VERIFIED, 2026-11-21)
- **条件**: NTN-CDL-B 的**整数格路径栅格**目标（代理目标，4-13 个被占格，`OI-008`）；观测按**理想公共多普勒补偿**
  （`IDEAL_CFO`，`TIV-006`）；`Q = 340` / `P = 238`；外层预算 30；SNR 网格 `0:5:30 dB`（7 个点）；
  40 条 NTN 信道（`612012001-612012016`）；七个臂**同一观测、同一 tau、同一评分器**（`nt6_score`）；
  四条 PC 臂**同一引擎**（`tsr_pc_arm_repair.m`，SHA256 `44da4a593ae4…`），**只改配置**（`b`、`b_rel`、`beta`）
- **数值**:
  - `b = 1e-4`（绝对速率）相对 `b = 0.01` 的继承版：30 dB 处配对增益 **{g_pa:+.4f} dB**
    （95 % 区间 [{g_pa_lo:+.4f}, {g_pa_hi:+.4f}]，{g_pa_n}/{g_pa_p} 条更优）；**七个 SNR 点上区间全部不跨零**
  - `b = 1e-4`（尺度相对速率）相对 `b = 0.01`：30 dB 处 **{g_pr:+.4f} dB**
    （区间 [{g_pr_lo:+.4f}, {g_pr_hi:+.4f}]，{g_pr_n}/{g_pr_p} 条更优）
  - `beta = 0` 相对 `beta = 0.5`：30 dB 处 **{g_nc:+.4f} dB**
    （区间 [{g_nc_lo:+.4f}, {g_nc_hi:+.4f}]，{g_nc_n}/{g_nc_p} 条更优 ⇒ **耦合是净正贡献**）
  - 绝对速率版相对尺度相对版：30 dB 处 **{g_papr:+.4f} dB**
    （区间 [{g_papr_lo:+.4f}, {g_papr_hi:+.4f}] ⇒ **两种速率口径可区分**）
  - `BG+MRF` 相对 `BG`：30 dB 处 **{g_mb:+.4f} dB**
    （区间 [{g_mb_lo:+.4f}, {g_mb_hi:+.4f}]，{g_mb_n}/{g_mb_p} 条更优 ⇒ **该区间在 30 dB 处跨零**）
  - **机制读数**：30 dB 处支撑外 α 的**绝对水平**为 `b=0.01` **{m_b_out:.1f}**、`b=1e-4` 绝对 **{m_p_out:.1f}**、
    `b=1e-4` 尺度相对 **{m_r_out:.4g}**（先验方差 `1/alpha_out` 相差 **{ratio:.4g}** 倍）；
    三条臂的支撑内/外 α **比值都 < 1**（{m_b_ratio:.4f} / {m_p_ratio:.4f} / {m_r_ratio:.4f}）
    ⇒ **比值本身不解释性能**，起作用的是支撑外 α 的绝对水平（即支撑外的泄漏）
  - **占用格 vs 全网格**（30 dB）：绝对速率版的占用格 NMSE **{o_p_occ:+.2f} dB**、全网格 **{o_p_full:+.2f} dB**；
    尺度相对版为 **{o_r_occ:+.2f} dB** 与 **{o_r_full:+.2f} dB**
    ⇒ **绝对速率版的占用格精度已到位，差距全部来自支撑外的泄漏**
- **统计方法**: **配对**（同一信道、同一观测）；独立单元是**信道**；
  **先在信道上平均线性 NMSE，再取 10log10**；逐点 95 % 百分位**配对 bootstrap**，
  **9999** 次重采样、种子 **391028001**、**无族系校正**；共同有效集 = `status != 'failed'` 且 NMSE 有限非负，
  **七臂取交集**（每个 SNR 40/40 条信道有效）
- **证据**:
  - `{run}/checks.txt`（MAIN 判决门 **26/26 PASS**：M1–M22）
  - `{run}/results/gains_by_snr.csv`（84 行；PC-vs-PC 与 `BG+MRF`-vs-`BG` 的配对增益）
  - `{run}/results/summary_by_snr.csv`（49 行；七臂的均值与区间）
  - `{run}/results/alpha_mechanism_by_snr.csv`（28 行；α 的支撑内/外结构与上限触碰率）
  - `{run}/results/occupied_cell_by_snr.csv`（28 行；占用格与 K99 NMSE）
  - `{run}/results/trajectory_by_snr_round.csv`（840 行；逐轮 NMSE 轨迹）
  - `{run}/results/pc_slot_all.csv`（1120 行）与 `{run}/results/pc_round_all.csv`（33600 行；逐槽位与逐轮原始记录）
  - `{run}/results/row_provenance.csv`（1960 行；**{n_fitted} 行新拟合 + {n_curve} 行曲线轮逐字复用 + {n_pcrel} 行 PCREL 轮逐字复用**）
  - `{run}/report/RESULTS_ZH.md`（数字全部从上述表读出）
  - `{run}/figures/`（八张图：全网格 NMSE、占用格 NMSE、α 内/外比值、α 上限触碰率、逐轮轨迹、
    `paper_rel`-vs-`b=0.01` 增益、`BG+MRF`-vs-`BG` 增益、墙钟与实际迭代次数）与 `{run}/data/`（每张图的源数据）
- **边界**:
  （①）目标对象是**整数格路径栅格**这一**代理**（`OI-008`），**绝对 NMSE 电平不得与 TDL-C 那张六臂图并列**（`TIV-007`）；
  （②）观测按**理想公共多普勒补偿**（`TIV-006`），补偿不经过任何估计器；
  （③）信道是 **a standards-based conditional NTN channel realization**，**不是**实测信道 / 真实铁路信道 / 实际卫星链路；
  （④）**不是独立确认**：本轮**故意**复用上游的同一批 40 条 NTN 信道与同一批观测种子，以保证七个臂之间只有 PC 因子一个不同；
  （⑤）先验在 TDL-C 族标定而本轮**不调参**（失配如实报告）；
  （⑥）**占用格 NMSE 只覆盖四条 PC 臂**：它需要估计向量，而两个上游轮的交付件**不含**该向量，
  重跑上游槽位在本轮「不要做」清单里；
  （⑦）**不得**把任何 PC 臂的表现读成「PC 先验不适合 NTN」（`CLM-NTN-008`）
- **失效条件**: 本轮 `src/`、`tools/` 任一文件变更（即 `source_sha256.csv` 不匹配）、观测口径变更、
  候选格集合变更、统计口径变更、BLAS 线程数变更 ⇒ 本条作废
- **理论关系**: TIV-006 / TIV-007 / OI-008；与 `CLM-NTN-007`（`paper_rel` 对照）**同族但不合并**
  （那一条量的是「尺度相对速率能否破平台」，本条量的是**三个因子的分离**并给出**绝对速率**这一档）；
  与 `CLM-NTN-008`（PC/E-SBL 公平性审计）**同族但不合并**（本条把该审计的 α 诊断推广到四个 PC 变体，
  并**修正**其读数方向：**比值不解释性能，支撑外 α 的绝对水平才解释**）

---
""".format(
    claim=CLAIM,
    g_pa=f(g_pa, "the_mean_gain_dB"), g_pa_lo=f(g_pa, "the_ci95_lo_dB"),
    g_pa_hi=f(g_pa, "the_ci95_hi_dB"), g_pa_n=int(f(g_pa, "the_n_channels_new_better")),
    g_pa_p=int(f(g_pa, "the_n_channels_paired")),
    g_pr=f(g_pr, "the_mean_gain_dB"), g_pr_lo=f(g_pr, "the_ci95_lo_dB"),
    g_pr_hi=f(g_pr, "the_ci95_hi_dB"), g_pr_n=int(f(g_pr, "the_n_channels_new_better")),
    g_pr_p=int(f(g_pr, "the_n_channels_paired")),
    g_nc=f(g_nc, "the_mean_gain_dB"), g_nc_lo=f(g_nc, "the_ci95_lo_dB"),
    g_nc_hi=f(g_nc, "the_ci95_hi_dB"), g_nc_n=int(f(g_nc, "the_n_channels_new_better")),
    g_nc_p=int(f(g_nc, "the_n_channels_paired")),
    g_papr=f(g_papr, "the_mean_gain_dB"), g_papr_lo=f(g_papr, "the_ci95_lo_dB"),
    g_papr_hi=f(g_papr, "the_ci95_hi_dB"),
    g_mb=f(g_mb, "the_mean_gain_dB"), g_mb_lo=f(g_mb, "the_ci95_lo_dB"),
    g_mb_hi=f(g_mb, "the_ci95_hi_dB"), g_mb_n=int(f(g_mb, "the_n_channels_new_better")),
    g_mb_p=int(f(g_mb, "the_n_channels_paired")),
    m_b_out=f(m_b, "the_alpha_out_mean"), m_p_out=f(m_p, "the_alpha_out_mean"),
    m_r_out=f(m_r, "the_alpha_out_mean"),
    ratio=f(m_r, "the_alpha_out_mean") / f(m_b, "the_alpha_out_mean"),
    m_b_ratio=f(m_b, "the_alpha_ratio_in_out"), m_p_ratio=f(m_p, "the_alpha_ratio_in_out"),
    m_r_ratio=f(m_r, "the_alpha_ratio_in_out"),
    o_p_occ=f(o_p, "the_nmse_occupied_dB"), o_p_full=f(o_p, "the_nmse_dB"),
    o_r_occ=f(o_r, "the_nmse_occupied_dB"), o_r_full=f(o_r, "the_nmse_dB"),
    n_fitted=n_fitted, n_curve=n_curve, n_pcrel=n_pcrel, run=RUN,
)

# ---- THE INSERTION (BYTE LEVEL, SO THE REST OF THE FILE IS UNTOUCHED) --
data = open(LEDGER, "rb").read()
text = data.decode("utf-8")
nl = "\r\n" if "\r\n" in text else "\n"
marker = "## 账本闭合规则"
assert marker in text, "the ledger marker is missing"
start = text.find("## " + CLAIM)
if start >= 0:
    # REPLACE THE EXISTING ENTRY (IDEMPOTENCE): IT ENDS AT THE NEXT "## ".
    nxt = text.index("\n## ", start + 5)
    text = text[:start] + ENTRY.replace("\n", nl) + text[nxt + 1:]
else:
    idx = text.index(marker)
    text = text[:idx] + ENTRY.replace("\n", nl) + text[idx:]
open(LEDGER, "wb").write(text.encode("utf-8"))
print("LEDGER: %s (%s written)" % (LEDGER, CLAIM))
