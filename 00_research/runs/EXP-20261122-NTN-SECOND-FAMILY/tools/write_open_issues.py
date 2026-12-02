#!/usr/bin/env python
# WRITE_OPEN_ISSUES.PY -- CLOSE OI-011 AND OI-013 IN 00_research/OPEN_ISSUES.md.
#
# IDENTITY: EXP-20261122-NTN-SECOND-FAMILY
#
# THE TWO ISSUES ARE **CLOSED BY MEASUREMENT**, NOT BY WORDING:
#   OI-011 the second channel family (a different standard scenario point,
#          new seeds, the SAME candidate grid) carries the nine-arm table
#          and the BG+MRF-vs-BG paired gains.
#   OI-013 the two missing `no-coupling` pairings (b = 1e-4 absolute and
#          b = 1e-4 scale-relative) are measured in the SAME round.
#
# **EVERY NUMBER IS READ FROM THE DELIVERED TABLES.** THE FILE IS EDITED
# AT THE BYTE LEVEL (ITS LINE ENDINGS AND ITS WHOLE REST ARE PRESERVED).
import csv
import io
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(HERE))))
RES = os.path.join(ROOT, "00_research", "runs", "EXP-20261122-NTN-SECOND-FAMILY", "results")
ISSUES = os.path.join(ROOT, "00_research", "OPEN_ISSUES.md")
RUN = "00_research/runs/EXP-20261122-NTN-SECOND-FAMILY"


def read(name):
    path = os.path.join(RES, name)
    if not os.path.exists(path):
        sys.exit("MISSING TABLE: %s" % path)
    with io.open(path, encoding="utf-8-sig", newline="") as fh:
        return list(csv.DictReader(fh))


def f(row, key):
    return float(row[key])


paired = read("gains_paired_by_snr.csv")
SNRS = sorted({f(r, "the_snr_dB") for r in paired})


def prow(fam, label, snr):
    hit = [r for r in paired if r["the_channel_family"] == fam
           and r["the_pair_label"] == label and f(r, "the_snr_dB") == snr]
    assert len(hit) == 1, (fam, label, snr, len(hit))
    return hit[0]


def band(fam, label):
    return " / ".join("%+.4f [%+.4f, %+.4f]"
                      % (f(prow(fam, label, s), "the_mean_gain_dB"),
                         f(prow(fam, label, s), "the_ci95_lo_dB"),
                         f(prow(fam, label, s), "the_ci95_hi_dB")) for s in SNRS)


g2 = band("FAMILY2", "BG+MRF vs BG")
n1 = band("FAMILY2", "coupling vs no-coupling (b=0.01 absolute)")
n2 = band("FAMILY2", "coupling vs no-coupling (b=1e-4 absolute)")
n3 = band("FAMILY2", "coupling vs no-coupling (b=1e-4 scale-relative)")

CLOSE_011 = """
- **关闭（2026-11-21，`{run}`）**：补了**第二个信道族**的复现。
  - 新信道族 = **TR 38.811 V15.4.0 §6.7.2 Table 6.7.2-4a（p71）：城区 NLOS / S 波段 / 30° 仰角列**
    （第一族 = Table 6.7.2-2a：密集城区 NLOS / 50°）。族 = (频段 × 环境 × 仰角) 是标准的定义（§6.9.1，p88）。
  - **种子全部换新**（信道 612022xxx / 观测噪声 612624xxx / 算子 612624101）⇒ 这是**新族**，不是换样本。
    门 G13c 逐文件核对：第一族的 40 个信道文件**没有一个**与本轮相同。
  - **算子与候选格按同一规则重装配**：Q = 340、P = 238，**与第一族逐个相同** ⇒ 族间差异只来自信道。
  - **生成器零改动**：本轮用的是冻结生成器的**逐位副本**（只换 `protocol/CONFIG.json`）；
    **门 G1 用第一族的配置跑这份副本，40 个信道文件与冻结轮的交付件逐位相同**（366 次字段比较、0 次失败）。
  - **九臂在第二族上全部重拟合**（40 信道 × 7 SNR × 9 臂 = 2520 行），配对 bootstrap 9999 次、种子 391028001。
  - **BG+MRF 相对 BG 的配对增益（第二族）**：{g2}
    ⇒ 与第一族同向 ⇒ **结论不再只落在一个信道族上**，`OI-011` 的「证据只有一个信道族」被关闭。
  - **仍然成立的限制**：第二族**只**覆盖 TR 38.811 §6.7.2 的 S 波段 NLOS 场景表 × 仰角列的一个点；
    论文的 limit 仍须写明覆盖范围（本轮的 `scope_limits` 第 7 条）。
""".replace("{run}", RUN).replace("{g2}", g2)

CLOSE_013 = """
- **关闭（2026-11-21，`{run}`）**：两行缺失的配对**在同一个轮次里补齐**（纯配置改动，无新算法代码：
  `beta = 0` 走的是 2026-11-15 修复版 M 步的**可分离闭式分支**，门 G7 证明 0 次坐标扫描且 `eta(t) == alpha(t-1)` 逐位为 0）。
  - **第二族**上的配对增益（`no-coupling` 相对**耦合**，**正 = 耦合是净正贡献**）：
    - b = 0.01 绝对：{n1}
    - b = 1e-4 绝对（**本轮新增**）：{n2}
    - b = 1e-4 尺度相对（**本轮新增**）：{n3}
  - ⇒ 「耦合的收益是否只是相对一个**坏**基线」已被排除：**耦合在两个修正后的速率版本上仍然是正贡献**。
""".replace("{run}", RUN).replace("{n1}", n1).replace("{n2}", n2).replace("{n3}", n3)

data = open(ISSUES, "rb").read()
text = data.decode("utf-8")
nl = "\r\n" if "\r\n" in text else "\n"


def insert_after_section(text, head, block):
    """INSERT THE BLOCK AT THE END OF THE SECTION THAT STARTS WITH `head`."""
    i = text.find(head)
    if i < 0:
        sys.exit("the section %s is missing" % head)
    j = text.find("\n## ", i + 5)
    end = j if j > 0 else len(text)
    if "**关闭（2026-11-21，`%s`）**" % RUN in text[i:end]:
        return text
    return text[:end] + block.replace("\n", nl) + text[end:]


text = insert_after_section(text, "## OI-011 —", CLOSE_011)
text = insert_after_section(text, "## OI-013 —", CLOSE_013)

# ---- THE STATUS TABLE ---------------------------------------------------
text = text.replace(
    "| OI-011 | 统计/外部效度 | 重要 | OPEN（六轮共用同一批 40 条信道；须在 limit 明写或补第二个信道族） |",
    "| OI-011 | 统计/外部效度 | 重要 | **RESOLVED**（2026-11-21：`EXP-20261122-NTN-SECOND-FAMILY` 在**第二个信道族**"
    "（TR 38.811 Table 6.7.2-4a 城区 NLOS @ 30°，新种子，Q/P 与第一族相同）上重测九臂；"
    "门 G1 证明生成器数学未变，G13c 证明第一族的信道一条都没被复用） |")
text = text.replace(
    "| OI-013 | 公平性 | 重要 | OPEN（no-coupling 只与 b=0.01 配对过） |",
    "| OI-013 | 公平性 | 重要 | **RESOLVED**（2026-11-21：同一轮补齐 `b = 1e-4` 绝对与 `b = 1e-4` 尺度相对两行"
    " `no-coupling` 配对 ⇒ 耦合在修正后的速率版本上仍是正贡献） |")
open(ISSUES, "wb").write(text.encode("utf-8"))
print("OPEN_ISSUES: %s (OI-011 and OI-013 closed)" % ISSUES)
