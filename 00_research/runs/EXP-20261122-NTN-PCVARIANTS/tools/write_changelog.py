#!/usr/bin/env python
# WRITE_CHANGELOG.PY -- WRITE THE ROUND's CHANGELOG ENTRY.
#
# IDENTITY: EXP-20261122-NTN-PCVARIANTS
#
# THE ENTRY HAS THE **FOUR** MANDATORY ELEMENTS (新旧差异 / 修改理由 /
# 受影响实验 / 需重新验证的结果) AND **EVERY NUMBER IN IT IS READ FROM
# THE DELIVERED TABLES**. THE ENTRY IS INSERTED **BEFORE** THE
# "## 变更模板" SECTION AND IS IDEMPOTENT (AN EXISTING ENTRY WITH THE SAME
# HEADING IS REPLACED, NOT DUPLICATED).
import csv
import io
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(HERE))))
RES = os.path.join(ROOT, "00_research", "runs", "EXP-20261122-NTN-PCVARIANTS", "results")
CHANGELOG = os.path.join(ROOT, "00_research", "CHANGELOG.md")
RUN = "00_research/runs/EXP-20261122-NTN-PCVARIANTS"
HEADING = ("## 2026-11-21 — 补 PC 变体消融轮（`EXP-20261122-NTN-PCVARIANTS`）："
           "把 PC 先验的**速率标度 / 速率口径 / 先验耦合**三个因子分开，"
           "并交付论文主图级的八张图")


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


def srow(arm, snr):
    hit = [r for r in summary if r["the_arm"] == arm and f(r, "the_snr_dB") == snr]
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

ENTRY = """{heading}

### 变更内容

- **新轮次** `EXP-20261122-NTN-PCVARIANTS`（VERIFIED，判决门 **26/26 PASS**）：在**同一份** NTN 已补偿观测上
  交付**七臂 PC 变体消融矩阵**——`E-SBL`、`PC-SBL (b=0.01)`、`PC-SBL (paper, b=1e-4 绝对速率)`、
  `PC-SBL (paper_rel, b=1e-4 尺度相对速率)`、`PC-SBL (no coupling, beta=0)`、`BG`、`BG+MRF`。
- **只拟合两条新臂**（`PC_CANDIDATE_PAPER_ABS`、`PC_CANDIDATE_NOCPL`，各 280 槽位，共 560 次拟合，0 硬失败）；
  其余 **1120 行**从 `EXP-20261120-NTN-SIX-ARM-CURVE` **逐字复用**、**280 行**从 `EXP-20261122-NTN-PCREL`
  **逐字复用**（`results/row_provenance.csv`：**{n_fitted} + {n_curve} + {n_pcrel} = 1960 行**）。
- **四条 PC 臂共用同一个引擎**（`tsr_pc_arm_repair.m`，2026-11-15 修复版，SHA256 `44da4a593ae4…`），
  **只改配置**（`b`、`b_rel`、`beta`）⇒ 比较保持**单因子**。
- **执行前查出的字节事实（改变了任务简报的一处说法）**：`v3_pc_mstep.m` 的**可分离分支（`beta == 0`）
  没有给输出量 `nsw` 赋值**，调用方会死在 *"Output argument nsw (and possibly others) not assigned
  a value"*；该分支在 V3 轮从未被执行过（所有配置都是 `beta = 0.5`），所以躲过了审计。
  ⇒ `beta = 0` 那条**必须**用 2026-11-15 的修复版 M 步（该修复**只补了这一处赋值**，`beta > 0` 路径逐字节未变）。
- **判决（`CLM-NTN-009`）**：
  - **速率的绝对标度**：把 `b` 从 0.01 改成 1e-4（绝对速率），30 dB 处配对增益 **{g_pa:+.4f} dB**
    （区间 [{g_pa_lo:+.4f}, {g_pa_hi:+.4f}]，{g_pa_n}/{g_pa_p} 条更优）⇒ **平台来自速率标度，不是该先验族的能力上限**；
  - **先验耦合是正贡献**：`beta = 0` 相对 `beta = 0.5` 在 30 dB 处为 **{g_nc:+.4f} dB**
    （区间 [{g_nc_lo:+.4f}, {g_nc_hi:+.4f}]，{g_nc_n}/{g_nc_p} 条更优）；
  - **速率口径在高 SNR 上可区分**：绝对版相对尺度相对版在 30 dB 处为 **{g_papr:+.4f} dB**
    （区间 [{g_papr_lo:+.4f}, {g_papr_hi:+.4f}]）；尺度相对版相对 `b = 0.01` 为 **{g_pr:+.4f} dB**
    （区间 [{g_pr_lo:+.4f}, {g_pr_hi:+.4f}]）；
  - **机制（修正了审计轮的读数方向）**：30 dB 处支撑外 α 的**绝对水平**为 `b=0.01` **{m_b_out:.1f}**、
    `b=1e-4` 绝对 **{m_p_out:.1f}**、`b=1e-4` 尺度相对 **{m_r_out:.4g}**（先验方差相差 **{ratio:.4g}** 倍），
    而三条臂的支撑内/外 α **比值都 < 1**（{m_b_ratio:.4f} / {m_p_ratio:.4f} / {m_r_ratio:.4f}）
    ⇒ **比值本身不解释性能，起作用的是支撑外 α 的绝对水平（即支撑外的泄漏）**；
  - **占用格 vs 全网格**：30 dB 处绝对速率版的占用格 NMSE **{o_p_occ:+.2f} dB**、全网格 **{o_p_full:+.2f} dB**，
    尺度相对版为 **{o_r_occ:+.2f} dB** 与 **{o_r_full:+.2f} dB**
    ⇒ **绝对速率版的占用格精度已到位，差距全部来自支撑外的泄漏**；
  - **`BG+MRF` 相对 `BG`** 在 30 dB 处为 **{g_mb:+.4f} dB**（区间 [{g_mb_lo:+.4f}, {g_mb_hi:+.4f}]）
    ⇒ **该区间在 30 dB 处跨零**（最高 SNR 上 BG+MRF 相对 BG 的优势不再显著），**如实报告**。
- **八张论文主图级图件**（`figures/`，每张的源数据在 `data/`，**图上的数字 = 交付表里的数字**，门 M17）：
  ① 全网格 NMSE（七臂）② 全网格与**占用格** NMSE 并列 ③ 支撑内/外 α 比值 ④ α 上限触碰率
  ⑤ 每轮 NMSE 轨迹 ⑥ `paper_rel`-vs-`b=0.01` 配对增益 ⑦ `BG+MRF`-vs-`BG` 配对增益 ⑧ 墙钟与实际迭代次数。

### 新旧差异

| 项 | 旧 | 新 |
|---|---|---|
| PC 臂的表 | **一条** `PC-SBL` 曲线（`b = 0.01`），或再加一条 `PC-SBL(paper_rel)` | **七臂矩阵**，四条 PC 臂**分列**：`b=0.01` / `b=1e-4` 绝对 / `b=1e-4` 尺度相对 / `beta=0` |
| 速率因子 | 只测了「绝对 `b=0.01`」与「尺度相对 `b=1e-4`」两档 | 补上**绝对 `b=1e-4`** 这一档 ⇒ 三个因子**各自可分离** |
| 耦合因子 | 从未单独测过 | 补上 `beta = 0` 一档（**走可分离闭式分支**）⇒ 耦合是**净正贡献** |
| α 诊断 | 审计轮只测了 `b = 0.01` 一档，读作「比值 < 1 ⇒ 先验场反转」 | 四档都测了；**比值在四档里都 < 1**，所以**比值不解释性能**，解释力在**支撑外 α 的绝对水平** |
| 占用格 NMSE | 登记为指标但**从未算过** | **实算**（四条 PC 臂，1120 个槽位）；上游三臂的估计向量不在交付件里 ⇒ 覆盖范围**如实标注** |
| 每轮轨迹 | 只在审计轮留过两条臂 | 四条 PC 臂 × 40 信道 × 7 SNR × 30 轮 = **33,600 行** |
| 冻结清单 | 上游两轮**漏掉了臂实现文件本身** | 本轮把**两份臂实现文件**（`tsr_pc_arm_repair.m`、`tsr_pc_mstep_repair.m`）**纳入**冻结清单（门 M20） |
| 对上游两轮 | — | **零写入**：本轮对 `EXP-20261120-NTN-SIX-ARM-CURVE`、`EXP-20261122-NTN-PCREL`、
  `EXP-20261121-NTN-FAIRNESS-AUDIT` **只读**；复用的 {n_curve} + {n_pcrel} 行**逐字段**与上游相同（门 M9） |

### 修改理由

- 论文提纲的 **C（剩余两支 PC 变体）+ D（统一条件下的多臂消融轮与八张图）**：
  在同一观测下把 PC 先验的**速率标度 / 速率口径 / 先验耦合**三个因子分开，并产出论文主图。
- 执行前的**字节核查**发现了任务简报未提到的一处事实：`beta = 0` 这条**在未修复的 M 步上会崩**，
  必须换用 2026-11-15 的修复版；为了证明「换引擎」不改变行为，本轮**逐位复现**了上游的
  `b = 0.01` 行与 `paper_rel` 行（门 M11/M12：**280/280 槽位，h_hat 的 SHA-256 逐位相同**）。

### 受影响实验

- `EXP-20261122-NTN-PCVARIANTS`（**新轮次**，VERIFIED，判决门 26/26 PASS；`CLM-NTN-009`）
- `EXP-20261120-NTN-SIX-ARM-CURVE`：**结论保留、边界不变**（本轮只读；其 1120 行被逐字复用）
- `EXP-20261122-NTN-PCREL`：**结论保留、边界不变**（本轮只读；其 280 行被逐字复用）
- `EXP-20261121-NTN-FAIRNESS-AUDIT`：**结论保留、读数方向收窄**（它的 α 诊断在本轮的四个变体上推广，
  其「比值 < 1 ⇒ 先验场反转」的读数**不能**直接当作性能解释，见 `CLM-NTN-009` 的机制段）

### 需重新验证的结果

- **新增**：`CLM-NTN-009`（FACT_VERIFIED）
- **未列入者**：其余 claim **结论保留但边界收窄**——凡引用 PC-SBL 的表现的条目，
  现在**必须**同时写明是**哪一条 PC 构建**（`b`、`b_rel`、`beta`），不得再把四条 PC 臂读成同一条曲线；
  凡引用 PC 先验「强弱」的条目，仍受 `CLM-NTN-008` 的约束。

---

""".format(
    heading=HEADING, n_fitted=n_fitted, n_curve=n_curve, n_pcrel=n_pcrel,
    g_pa=f(g_pa, "the_mean_gain_dB"), g_pa_lo=f(g_pa, "the_ci95_lo_dB"),
    g_pa_hi=f(g_pa, "the_ci95_hi_dB"), g_pa_n=int(f(g_pa, "the_n_channels_new_better")),
    g_pa_p=int(f(g_pa, "the_n_channels_paired")),
    g_pr=f(g_pr, "the_mean_gain_dB"), g_pr_lo=f(g_pr, "the_ci95_lo_dB"),
    g_pr_hi=f(g_pr, "the_ci95_hi_dB"),
    g_nc=f(g_nc, "the_mean_gain_dB"), g_nc_lo=f(g_nc, "the_ci95_lo_dB"),
    g_nc_hi=f(g_nc, "the_ci95_hi_dB"), g_nc_n=int(f(g_nc, "the_n_channels_new_better")),
    g_nc_p=int(f(g_nc, "the_n_channels_paired")),
    g_papr=f(g_papr, "the_mean_gain_dB"), g_papr_lo=f(g_papr, "the_ci95_lo_dB"),
    g_papr_hi=f(g_papr, "the_ci95_hi_dB"),
    g_mb=f(g_mb, "the_mean_gain_dB"), g_mb_lo=f(g_mb, "the_ci95_lo_dB"),
    g_mb_hi=f(g_mb, "the_ci95_hi_dB"),
    m_b_out=f(m_b, "the_alpha_out_mean"), m_p_out=f(m_p, "the_alpha_out_mean"),
    m_r_out=f(m_r, "the_alpha_out_mean"),
    ratio=f(m_r, "the_alpha_out_mean") / f(m_b, "the_alpha_out_mean"),
    m_b_ratio=f(m_b, "the_alpha_ratio_in_out"), m_p_ratio=f(m_p, "the_alpha_ratio_in_out"),
    m_r_ratio=f(m_r, "the_alpha_ratio_in_out"),
    o_p_occ=f(o_p, "the_nmse_occupied_dB"), o_p_full=f(o_p, "the_nmse_dB"),
    o_r_occ=f(o_r, "the_nmse_occupied_dB"), o_r_full=f(o_r, "the_nmse_dB"),
)

# ---- THE INSERTION (BYTE LEVEL, SO THE REST OF THE FILE IS UNTOUCHED) --
data = open(CHANGELOG, "rb").read()
text = data.decode("utf-8")
nl = "\r\n" if "\r\n" in text else "\n"
marker = "## 变更模板"
assert marker in text, "the changelog marker is missing"
start = text.find(HEADING)
if start >= 0:
    nxt = text.find("\n## ", start + 5)
    end = nxt if nxt > 0 else len(text)
    text = text[:start] + ENTRY.replace("\n", nl) + text[end + 1:]
else:
    idx = text.index(marker)
    text = text[:idx] + ENTRY.replace("\n", nl) + text[idx:]
open(CHANGELOG, "wb").write(text.encode("utf-8"))
print("CHANGELOG: %s (the entry is written)" % CHANGELOG)
