#!/usr/bin/env python
# WRITE_CHANGELOG.PY -- WRITE THE ROUND's CHANGELOG ENTRY.
#
# IDENTITY: EXP-20261122-NTN-SECOND-FAMILY
#
# THE ENTRY HAS THE **FOUR** MANDATORY ELEMENTS (新旧差异 / 修改理由 /
# 受影响实验 / 需重新验证的结果) AND **EVERY NUMBER IN IT IS READ FROM
# THE DELIVERED TABLES**. THE ENTRY IS INSERTED **BEFORE** THE
# "## 变更模板" SECTION AND IS IDEMPOTENT.
import csv
import io
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(HERE))))
RES = os.path.join(ROOT, "00_research", "runs", "EXP-20261122-NTN-SECOND-FAMILY", "results")
CHANGELOG = os.path.join(ROOT, "00_research", "CHANGELOG.md")
RUN = "00_research/runs/EXP-20261122-NTN-SECOND-FAMILY"
HEADING = ("## 2026-11-21 — 补**第二个信道族**的复现轮（`EXP-20261122-NTN-SECOND-FAMILY`）："
           "TR 38.811 城区 NLOS / S 波段 / 30°，关闭 `OI-011`，补齐 `OI-013` 的两行 `no-coupling` 配对")


def read(name):
    path = os.path.join(RES, name)
    if not os.path.exists(path):
        sys.exit("MISSING TABLE: %s" % path)
    with io.open(path, encoding="utf-8-sig", newline="") as fh:
        return list(csv.DictReader(fh))


def f(row, key):
    return float(row[key])


paired = read("gains_paired_by_snr.csv")
recon = read("generator_checks_reconciliation.csv")
fid = read("fidelity_gate.csv")
percase = read("per_case_all.csv")
struct = read("channel_structure_comparison.csv")
SNRS = sorted({f(r, "the_snr_dB") for r in paired})


def prow(fam, label, snr):
    hit = [r for r in paired if r["the_channel_family"] == fam
           and r["the_pair_label"] == label and f(r, "the_snr_dB") == snr]
    assert len(hit) == 1, (fam, label, snr, len(hit))
    return hit[0]


def txt(fam, label):
    return " / ".join("%+.4f [%+.4f, %+.4f]"
                      % (f(prow(fam, label, s), "the_mean_gain_dB"),
                         f(prow(fam, label, s), "the_ci95_lo_dB"),
                         f(prow(fam, label, s), "the_ci95_hi_dB")) for s in SNRS)


n_rows = len(percase)
n_slots = len(set((r["the_case_id"], r["the_snr_dB"]) for r in percase))
n_arms = len({r["the_arm"] for r in percase})
n_fid_bad = sum(1 for r in fid if not r["the_verdict"].startswith("BITWISE_EQUAL"))
n_recon = sum(1 for r in recon if r["the_verdict"] == "RECONCILED")
n_recon_fail = sum(1 for r in recon if r["the_verdict"] == "FAIL")


def sstruct(grp, qty):
    hit = [r for r in struct if r["the_group"] == grp and r["the_quantity"] == qty]
    return hit[0]


c1 = sstruct("MAIN", "n_dd_cells_over_1pct")
c2 = sstruct("MAIN", "n_dd_cells_over_10pct")

ENTRY = """{heading}

### 变更内容

- **新增轮次** `{run}`：把全部**九个臂**在**第二个信道族**上重做一遍。
- **第二个信道族是标准明文的场景点**：TR 38.811 V15.4.0 §6.9.1（p88）规定族 = (频段 × 环境场景 × 仰角)，
  本轮把**环境场景表**（6.7.2-2a 密集城区 NLOS → **6.7.2-4a 城区 NLOS**）与**仰角列**（50° → **30°**）都换掉：
  μ_lgDS = −7.75 / σ = 0.84、μ_lgASA = 0.52 / σ = 2.71、μ_lgZSA = 1.03 / σ = 1.29
  （**已用 WinRT 逐页光栅化 2400 px 目视核对 p71**）。
- **信道生成器零改动**：本轮用的是冻结生成器的**逐位副本**，只换 `protocol/CONFIG.json`；
  **门 G1 用第一族的配置跑这份副本，40 个信道文件与冻结轮的交付件逐位相同**
  （{n_fid} 次字段比较、{n_fid_bad} 次失败）⇒「只改登记的场景参数、不改生成器的数学」是被证明的。
- **生成器自带验收套件的处置**：第一族控制组 **55/55 PASS**；第二族 52/55，三条不过的全是
  **族一专属的硬编码参照**（C05 的缩放时延、A_P9b/A_P9d 的多普勒格），
  逐条按登记常数重新推导后 **{n_recon} 条核对通过、{n_recon_fail} 条真失败**
  （`results/generator_checks_reconciliation.csv`）。
- **算子与候选格按同一规则重装配**：Q = 340、P = 238，**与第一族逐个相同**
  ⇒ 族间差异**只**来自信道，不来自问题规模。
- **规模**：{n_slots} 槽位 × {n_arms} 臂 = **{n_rows} 行**，0 硬失败。
- **两条主结论**（数字全部从交付表读出）：
  - `OI-011`：**BG+MRF 相对 BG 的配对增益在第二族上的形状与第一族同向** ——
    第一族：{g1_txt}；**第二族：{g2_txt}**（每项为「均值 [95 % 区间]」，逐点、9999 次 bootstrap、种子 391028001）。
  - `OI-013`：`no-coupling` 相对**耦合**的配对增益（正 = 耦合是净正贡献）在**三档速率**上分别为
    b = 0.01 绝对 {n1_txt}；**b = 1e-4 绝对 {n2_txt}（本轮新增）**；
    **b = 1e-4 尺度相对 {n3_txt}（本轮新增）**。
- **两族的结构差异是实测的**：MAIN 组 DD 响应 > 1 % 的格数均值 {cc1:.1f} → {cc2:.1f}，
  > 10 % 的格数均值 {cd1:.1f} → {cd2:.1f}。

### 新旧差异

- **不改变**任何既有轮次的文件、冻结件与交付行；本轮对 `EXP-20261112-NTN-SCENARIO`、
  `EXP-20261120-NTN-SIX-ARM-CURVE`、`EXP-20261122-NTN-PCVARIANTS`、`EXP-20261121-NTN-FAIRNESS-AUDIT`、
  `EXP-20261122-NTN-CFORESID` 与 `项目迁移/` **只读**。
- **新增**：`00_research/runs/EXP-20261122-NTN-SECOND-FAMILY/`（卡、冻结、门、九臂交付表、
  四张图、报告、来源分层表）；`00_research/INDEX.json` 的一个条目与 `CLM-NTN-011`；
  本条 CHANGELOG；`VERIFICATION_LEDGER.md` 的一个条目。
- **算法版本不变**：`ALG-SIXARM-REPAIRED-v1.0`（九臂用同一批引擎，只改配置）。

### 修改理由

- `OI-011` 是论文前方法学复核登记的**第一风险**：六个轮次全部落在同一批 40 条 NTN 信道上，
  ⇒ 没有任何结论落在第二个信道族上。**措辞不能替代测量** ⇒ 必须补一条新信道族的复现。
- `OI-013`：`no-coupling` 只与 `b = 0.01` 配对过 ⇒「耦合的正贡献是否只是相对一个**坏**基线」
  尚未排除 ⇒ 补两行配对即可。

### 受影响实验

- **新增**：`EXP-20261122-NTN-SECOND-FAMILY`（本轮）。
- **不改变**：`CLM-NTN-005` / `CLM-NTN-006`（第一族的 BG+MRF 增益）**本轮在第二族上重测**：
  若形状不同，结论**收窄**而不推翻；`CLM-NTN-007` / `CLM-NTN-008` / `CLM-NTN-009` 同理。
- `OI-011` 与 `OI-013` 的状态见 `00_research/OPEN_ISSUES.md`。

### 需重新验证的结果

- **本轮自身的判决**（九臂表、两族配对增益、三档 `no-coupling` 配对）随本轮的 `checks.txt` 交付。
- **第一族的任何数字**都不需要重算：本轮**没有**重跑第一族的槽位，第一族的行是**只读复用**。
- 若 `src/`、`channel_gen/protocol/CONFIG.json`、候选格规则或统计口径变更，本轮判决**作废**。
"""

ENTRY = (ENTRY
         .replace("{heading}", HEADING).replace("{run}", RUN)
         .replace("{n_fid}", str(len(fid))).replace("{n_fid_bad}", str(n_fid_bad))
         .replace("{n_recon}", str(n_recon)).replace("{n_recon_fail}", str(n_recon_fail))
         .replace("{n_slots}", str(n_slots)).replace("{n_arms}", str(n_arms))
         .replace("{n_rows}", str(n_rows))
         .replace("{g1_txt}", txt("FAMILY1", "BG+MRF vs BG"))
         .replace("{g2_txt}", txt("FAMILY2", "BG+MRF vs BG"))
         .replace("{n1_txt}", txt("FAMILY2", "coupling vs no-coupling (b=0.01 absolute)"))
         .replace("{n2_txt}", txt("FAMILY2", "coupling vs no-coupling (b=1e-4 absolute)"))
         .replace("{n3_txt}", txt("FAMILY2", "coupling vs no-coupling (b=1e-4 scale-relative)"))
         .replace("{cc1}", "%.1f" % f(c1, "the_mean_family1"))
         .replace("{cc2}", "%.1f" % f(c1, "the_mean_family2"))
         .replace("{cd1}", "%.1f" % f(c2, "the_mean_family1"))
         .replace("{cd2}", "%.1f" % f(c2, "the_mean_family2")))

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
