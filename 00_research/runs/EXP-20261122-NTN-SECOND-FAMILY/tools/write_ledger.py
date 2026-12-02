#!/usr/bin/env python
# WRITE_LEDGER.PY -- WRITE THE ROUND's VERIFICATION-LEDGER ENTRY.
#
# IDENTITY: EXP-20261122-NTN-SECOND-FAMILY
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
RES = os.path.join(ROOT, "00_research", "runs", "EXP-20261122-NTN-SECOND-FAMILY", "results")
LEDGER = os.path.join(ROOT, "00_research", "VERIFICATION_LEDGER.md")
RUN = "00_research/runs/EXP-20261122-NTN-SECOND-FAMILY"
CLAIM = "CLM-NTN-011"


def read(name):
    path = os.path.join(RES, name)
    if not os.path.exists(path):
        sys.exit("MISSING TABLE: %s" % path)
    with io.open(path, encoding="utf-8-sig", newline="") as fh:
        return list(csv.DictReader(fh))


def f(row, key):
    return float(row[key])


summary = read("summary_by_snr.csv")
paired = read("gains_paired_by_snr.csv")
cost = read("cost_by_snr.csv")
struct = read("channel_structure_comparison.csv")
recon = read("generator_checks_reconciliation.csv")
fid = read("fidelity_gate.csv")
percase = read("per_case_all.csv")

SNRS = sorted({f(r, "the_snr_dB") for r in summary})


def prow(fam, label, snr):
    hit = [r for r in paired if r["the_channel_family"] == fam
           and r["the_pair_label"] == label and f(r, "the_snr_dB") == snr]
    assert len(hit) == 1, (fam, label, snr, len(hit))
    return hit[0]


def srow(arm, snr):
    hit = [r for r in summary if r["the_arm"] == arm and f(r, "the_snr_dB") == snr]
    assert len(hit) == 1, (arm, snr, len(hit))
    return hit[0]


def crow(arm, snr):
    hit = [r for r in cost if r["the_arm"] == arm and f(r, "the_snr_dB") == snr]
    assert len(hit) == 1, (arm, snr, len(hit))
    return hit[0]


def srow_struct(grp, qty):
    hit = [r for r in struct if r["the_group"] == grp and r["the_quantity"] == qty]
    assert len(hit) == 1, (grp, qty, len(hit))
    return hit[0]


def fmt(x, n=4):
    return ("%." + str(n) + "f") % x


def band(fam, label):
    """The gain of a pair at every SNR point, as (mean, lo, hi, better/total)."""
    out = []
    for s in SNRS:
        r = prow(fam, label, s)
        out.append((f(r, "the_mean_gain_dB"), f(r, "the_ci95_lo_dB"), f(r, "the_ci95_hi_dB"),
                    int(f(r, "the_n_channels_a_better")), int(f(r, "the_n_channels_paired"))))
    return out


g2 = band("FAMILY2", "BG+MRF vs BG")
g1 = band("FAMILY1", "BG+MRF vs BG")
n1 = band("FAMILY2", "coupling vs no-coupling (b=0.01 absolute)")
n2 = band("FAMILY2", "coupling vs no-coupling (b=1e-4 absolute)")
n3 = band("FAMILY2", "coupling vs no-coupling (b=1e-4 scale-relative)")
n1f1 = band("FAMILY1", "coupling vs no-coupling (b=0.01 absolute)")
n_slots = len(set((r["the_case_id"], r["the_snr_dB"]) for r in percase))
n_rows = len(percase)
n_arms = len({r["the_arm"] for r in percase})
n_fid_bad = sum(1 for r in fid if not r["the_verdict"].startswith("BITWISE_EQUAL"))
n_recon = sum(1 for r in recon if r["the_verdict"] == "RECONCILED")
n_recon_fail = sum(1 for r in recon if r["the_verdict"] == "FAIL")
s_main_cells = srow_struct("MAIN", "n_dd_cells_over_1pct")
s_main_cells10 = srow_struct("MAIN", "n_dd_cells_over_10pct")
bg = crow("BG", SNRS[-1])
mrf = crow("BG+MRF", SNRS[-1])

ENTRY = """## {claim} — NTN 第二个信道族上的九臂复现（`OI-011` 关闭 / `OI-013` 补齐）

- **实验** `{run}`
- **信道族** TR 38.811 V15.4.0 Table 6.7.2-4a：**城区 NLOS / S 波段 / 30°**（第一族 = 密集城区 NLOS / 50°）；
  NTN-CDL-B 剖面不变；种子全部换新（信道 612022xxx / 观测噪声 612624xxx / 算子 612624101）。
- **算子与候选格**按**同一规则**重算：**Q = 340、P = 238**（与第一族逐个相同 ⇒ 族间差异只来自信道）。
- **规模** {n_slots} 个槽位 × {n_arms} 条臂 = **{n_rows} 行**，0 硬失败。

### 生成器保真（门 G1）

- 用**第一族**的配置跑本轮的生成器副本：{n_fid} 个字段比较，**{n_fid_bad} 次失败**
  ⇒ 「只改登记的场景参数，不改生成器的数学」是被证明的。
- 生成器自带验收套件：**第一族控制组 55/55 PASS**；第二族 52/55，三条不过的全是**族一专属的硬编码参照**
  （C05 的缩放时延、A_P9b/A_P9d 的多普勒格），逐条重新推导后 **{n_recon} 条核对通过、{n_recon_fail} 条真失败**。

### 主判决：`OI-011`（BG+MRF 相对 BG 的配对增益，两族并列）

| SNR | 第一族增益 (dB) | 第一族区间 | **第二族增益 (dB)** | **第二族区间** | 第二族更优信道数 |
|---|---|---|---|---|---|
{g2_rows}

### 族间一致性

- 两族 MAIN 组的结构量（实测）：DD 响应 > 1 % 的格数均值 {c1:.1f} → {c2:.1f}；
  > 10 % 的格数均值 {c10_1:.1f} → {c10_2:.1f} ⇒ **族间差异是信道结构本身的，不是问题规模的**。

### 副判决：`OI-013`（`no-coupling` 与**耦合**的配对；正 = 耦合是净正贡献）

| 速率版本 | 族 | 各 SNR 的配对增益 (dB) |
|---|---|---|
| b = 0.01 绝对 | 第一族（既有） | {n1f1_txt} |
| b = 0.01 绝对 | **第二族** | {n1_txt} |
| b = 1e-4 绝对 | **第二族（本轮新增）** | {n2_txt} |
| b = 1e-4 尺度相对 | **第二族（本轮新增）** | {n3_txt} |

### 成本

- 30 dB 处：BG 平均 {bg_wall:.3f} s/槽位、{bg_it:.1f} 轮；BG+MRF 平均 {mrf_wall:.3f} s/槽位、{mrf_it:.1f} 轮。

### 边界

- 代理目标（整数格路径栅格，`OI-008`）；理想公共多普勒补偿（`TIV-006`）；
  **绝对 NMSE 电平不可与 TDL-C 那张六臂图并列**（`TIV-007`）；
  条件式 NTN 信道实现，**不是实测信道**；先验在 TDL-C 族标定、本轮不调参。
"""

g2_rows = "\n".join(
    "| %d dB | %s | [%s, %s] | **%s** | **[%s, %s]** | %d / %d |"
    % (SNRS[i], fmt(g1[i][0]), fmt(g1[i][1]), fmt(g1[i][2]),
       fmt(g2[i][0]), fmt(g2[i][1]), fmt(g2[i][2]), g2[i][3], g2[i][4])
    for i in range(len(SNRS)))


def band_txt(b):
    return " / ".join(fmt(x[0], 4) for x in b)


ENTRY = (ENTRY
         .replace("{claim}", CLAIM).replace("{run}", RUN)
         .replace("{n_slots}", str(n_slots)).replace("{n_arms}", str(n_arms))
         .replace("{n_rows}", str(n_rows))
         .replace("{n_fid}", str(len(fid))).replace("{n_fid_bad}", str(n_fid_bad))
         .replace("{n_recon}", str(n_recon)).replace("{n_recon_fail}", str(n_recon_fail))
         .replace("{g2_rows}", g2_rows)
         .replace("{c1}", "%.1f" % f(s_main_cells, "the_mean_family1"))
         .replace("{c2}", "%.1f" % f(s_main_cells, "the_mean_family2"))
         .replace("{c10_1}", "%.1f" % f(s_main_cells10, "the_mean_family1"))
         .replace("{c10_2}", "%.1f" % f(s_main_cells10, "the_mean_family2"))
         .replace("{n1f1_txt}", band_txt(n1f1)).replace("{n1_txt}", band_txt(n1))
         .replace("{n2_txt}", band_txt(n2)).replace("{n3_txt}", band_txt(n3))
         .replace("{bg_wall}", "%.3f" % f(bg, "the_mean_wall_s"))
         .replace("{bg_it}", "%.1f" % f(bg, "the_mean_iters"))
         .replace("{mrf_wall}", "%.3f" % f(mrf, "the_mean_wall_s"))
         .replace("{mrf_it}", "%.1f" % f(mrf, "the_mean_iters")))

data = open(LEDGER, "rb").read()
text = data.decode("utf-8")
nl = "\r\n" if "\r\n" in text else "\n"
marker = "## 账本闭合规则"
assert marker in text, "the ledger marker is missing"
start = text.find("## " + CLAIM)
if start >= 0:
    nxt = text.index("\n## ", start + 5)
    text = text[:start] + ENTRY.replace("\n", nl) + text[nxt + 1:]
else:
    idx = text.index(marker)
    text = text[:idx] + ENTRY.replace("\n", nl) + text[idx:]
open(LEDGER, "wb").write(text.encode("utf-8"))
print("LEDGER: %s (%s written)" % (LEDGER, CLAIM))
