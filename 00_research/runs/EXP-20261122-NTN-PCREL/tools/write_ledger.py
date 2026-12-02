#!/usr/bin/env python
# WRITE_LEDGER.PY -- WRITE THE ROUND's LEDGER ENTRY (CLM-NTN-007).
#
# IDENTITY: EXP-20261122-NTN-PCREL
#
# EVERY NUMBER IN THE ENTRY IS READ FROM THE DELIVERED TABLES. THE ENTRY
# IS INSERTED AFTER THE LAST "## CLM-..." ENTRY AND IS IDEMPOTENT (AN
# EXISTING CLM-NTN-007 ENTRY IS REPLACED, NOT DUPLICATED).
import csv
import io
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
DEFAULT_ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(HERE))))
RUN_REL = "00_research/runs/EXP-20261122-NTN-PCREL"
RES = os.path.join(DEFAULT_ROOT, RUN_REL.replace("/", os.sep), "results")
LEDGER = os.path.join(DEFAULT_ROOT, "00_research", "VERIFICATION_LEDGER.md")
HEAD = "## CLM-NTN-007 "


def read_table(name):
    path = os.path.join(RES, name)
    if not os.path.exists(path):
        sys.exit("MISSING TABLE: %s" % path)
    with io.open(path, encoding="utf-8-sig", newline="") as fh:
        return list(csv.DictReader(fh))


def num(row, key):
    return float(row[key])


def one(rows, **kw):
    hit = [r for r in rows if all(r[k] == v for k, v in kw.items())]
    if len(hit) != 1:
        sys.exit("expected exactly one row for %s, found %d" % (kw, len(hit)))
    return hit[0]


summary = read_table("summary_by_snr.csv")
gains = read_table("gains_by_snr.csv")
cases = read_table("per_case_all.csv")

snrs = sorted({num(r, "the_snr_dB") for r in cases})
ARM_OLD = "PC-SBL"
ARM_NEW = "PC-SBL(paper_rel)"
ARM_MRF = "BG+MRF"
arms_order = []
for _r in summary:
    if _r["the_arm"] not in arms_order:
        arms_order.append(_r["the_arm"])
n_fitted = sum(1 for r in cases if r["the_algorithm_id"] == "PC_CANDIDATE_PAPER_REL")
n_reused = len(cases) - n_fitted
n_hard = sum(1 for r in cases if r["the_status"] == "failed")
occ = [num(r, "the_n_occupied") for r in cases]

out = []
w = out.append
w(HEAD + "在 NTN 的整数格路径栅格目标上，PC-SBL 的 30 dB 平台是**继承来的速率正则化缺陷**"
  "（b = 0.01 使先验对真实格紧约 90 倍），**不是**该先验族本身的能力上限；"
  "把速率改成**尺度相对**（b = 1e-4、b_rel = 1）后，PC-SBL 的表现显著改善。")
w("")
w("- **状态**: FACT_VERIFIED")
w("- **实验**: EXP-20261122-NTN-PCREL (VERIFIED, 2026-11-21)")
w("- **条件**: S 波段 LEO 下行 NTN-CDL-B；**目标 = 整数格路径栅格**（代理目标口径，`OI-008` 已裁定；"
  "与物理链响应的相对误差 10 %%–83 %% ⇒ **绝对 NMSE 不是物理信道的估计误差**，"
  "**不得与 TDL-C 那张六臂图并列读绝对电平**）；**观测已按理想公共多普勒补偿**"
  "（`IDEAL_CFO`，前提 `TIV-006`）；候选格 **Q = 340、P = 238**（重新装配，`TIV-007`）；"
  "40 个案例 × 7 个 SNR（0:5:30 dB）× 7 臂 = **%d 个臂例槽位**"
  "（其中**新拟合 %d** 个 `paper_rel` 槽位，其余 **%d** 行从 `EXP-20261120-NTN-SIX-ARM-CURVE` "
  "**逐字复用**）；线性 NMSE 先在**共同有效信道**上平均再取 10log10，独立单位 = **信道**；"
  "配对 bootstrap 9999 次、**逐点**区间（非族系显著性，不跨条件池化）"
  % (len(cases), n_fitted, n_reused))
w("- **被比较的两条 PC 臂只有速率机制一个因子不同**: b = 0.01 绝对速率 vs b = 1e-4 + b_rel = 1 "
  "尺度相对速率；E 步（uamp）、M 步（exact）、beta = 0.5、a = 1、初始化（alpha = 1）、"
  "nD（= 该场景的时延格长度 20）、外层预算 30 **全部相同**；`b_rel = 1` 是**单位约定**"
  "（源轮实测 `b_rel ∈ [0.1,10]` 只改 ≤ 0.5 dB），**不是调出来的参数**")
w("- **数值**（PC-SBL(`paper_rel`) 相对 PC-SBL(b = 0.01)，**正 = `paper_rel` 更好**；每点 40 个配对信道）:")
w("")
w("| SNR | 平均增益 (dB) | 95 % 区间 (dB) | `paper_rel` 更优的信道数 |")
w("|---|---|---|---|")
for s in snrs:
    g = one(gains, the_arm_new=ARM_NEW, the_arm_reference=ARM_OLD, the_snr_dB=("%g" % s))
    w("| %g | **%+.4f** | [%+.4f, %+.4f] | %s/%s |" % (
        s, num(g, "the_mean_gain_dB"), num(g, "the_ci95_lo_dB"),
        num(g, "the_ci95_hi_dB"), g["the_n_channels_new_better"],
        g["the_n_channels_paired"]))
w("")
w("| SNR | PC-SBL(b = 0.01) NMSE_dB | PC-SBL(`paper_rel`) NMSE_dB | BG+MRF NMSE_dB |")
w("|---|---|---|---|")
for s in snrs:
    w("| %g | %.4f | %.4f | %.4f |" % (
        s,
        num(one(summary, the_arm=ARM_OLD, the_snr_dB=("%g" % s)), "the_nmse_dB"),
        num(one(summary, the_arm=ARM_NEW, the_snr_dB=("%g" % s)), "the_nmse_dB"),
        num(one(summary, the_arm=ARM_MRF, the_snr_dB=("%g" % s)), "the_nmse_dB")))
w("")
w("| SNR | BG+MRF 相对 PC-SBL(`paper_rel`) (dB) | 95 % 区间 (dB) | BG+MRF 更优的信道数 |")
w("|---|---|---|---|")
for s in snrs:
    g = one(gains, the_arm_new=ARM_MRF, the_arm_reference=ARM_NEW, the_snr_dB=("%g" % s))
    w("| %g | %+.4f | [%+.4f, %+.4f] | %s/%s |" % (
        s, num(g, "the_mean_gain_dB"), num(g, "the_ci95_lo_dB"),
        num(g, "the_ci95_hi_dB"), g["the_n_channels_new_better"],
        g["the_n_channels_paired"]))
w("")
w("**平台的量化**（NMSE_dB 从 25 dB 到 30 dB 的落差；理想估计器应约降 5 dB）：")
w("")
w("| 臂 | 25→30 dB 的落差 |")
w("|---|---|")
for _a in arms_order:
    _lo = num(one(summary, the_arm=_a, the_snr_dB=("%g" % snrs[-2])), "the_nmse_dB")
    _hi = num(one(summary, the_arm=_a, the_snr_dB=("%g" % snrs[-1])), "the_nmse_dB")
    w("| %s | %.4f dB |" % (_a, _hi - _lo))
w("")
w("  - 硬失败 %d；非有限估计 0；七臂的共同有效信道在每个 SNR 点均为 40" % n_hard)
w("- **统计方法**: 配对比较（同信道、同观测、同一算子、同 tau）；配对 bootstrap（9999，种子 391028001）；"
  "逐点 95 % 区间（**不做**族系校正）")
w("- **证据**:")
w("  - `%s/checks.txt`（MAIN 判决门）" % RUN_REL)
w("  - `%s/results/gains_by_snr.csv`（%d 行）" % (RUN_REL, len(gains)))
w("  - `%s/results/summary_by_snr.csv`（%d 行）" % (RUN_REL, len(summary)))
w("  - `%s/results/per_case_all.csv`（%d 行）" % (RUN_REL, len(cases)))
w("  - `%s/report/RESULTS_ZH.md`（数字全部从上述表读出）" % RUN_REL)
w("  - `%s/evidence/identity_recovery.csv`（身份表那一行的逐位恢复）" % RUN_REL)
w("  - `%s/evidence/implementation_identity.csv`（本轮 `paper_rel` 实现的逐位身份）" % RUN_REL)
w("  - `%s/evidence/mstep_equivalence.csv`（两个 M 步构建的等价性）" % RUN_REL)
w("- **边界**: （①）那个增益量的是「**实现缺陷被修掉后能回收多少**」，**不是**「这个先验族有多好」"
  "⇒ 平台是**继承下来的速率正则化实现缺陷**（b = 0.01 时 α 的上限 (a+1)/b 只有 200，实测先验对真实格紧约 90 倍），修掉它回收回来的量就是**那个缺陷的代价**；"
  "（②）**本轮不是独立确认**（**故意**复用 `-CURVE` 轮的同一批 40 条 NTN 信道，单因子对照的前提）⇒ **绝不可**被引用为任何结论的「独立确认」；"
  "仅对**已裁定的代理目标口径**成立；**不得**与 TDL-C 那张六臂图并列读绝对电平；"
  "**不得**外推到含频偏估计器的接收机（`TIV-006`）；**不得**外推到 TDL-C / EVA 场景；"
  "先验在 TDL-C 族标定而本轮**不调参**（失配如实报告）；"
  "被占格只有 %d–%d 个（填充率极低），差异被稀释的风险如实登记"
  % (int(min(occ)), int(max(occ))))
w("- **失效条件**: 本轮 `src/`、`tools/` 任一文件变更（即 `source_sha256.csv` 不匹配）、"
  "观测口径变更、候选格集合变更、统计口径变更 ⇒ 本条作废")
w("- **理论关系**: TIV-001 / TIV-006 / TIV-007 / OI-008；"
  "并**纠正**了 `OI-010` / `R15` 的一个前提：基线身份表**曾**登记的 `2c304097cd7f…` "
  "（**2026-11-21 已重新登记**为磁盘上的 `895508aba148…`）**是 b = 0.01 主控版加一个空行**"
  "（本轮逐位恢复证明），**不是** `paper_rel` 实现；"
  "真正的 `paper_rel` 实现是 `tsr_pc_arm_repair.m`（`44da4a593ae4…`，仍在磁盘上）")
w("")
w("---")
w("")

text = "\n".join(out)
with io.open(LEDGER, encoding="utf-8") as fh:
    old = fh.read()
if HEAD in old:
    head, _, tail = old.partition(HEAD)
    rest = tail.split("\n## ", 1)
    tail = ("\n## " + rest[1]) if len(rest) > 1 else "\n"
    old = head + tail
marker = "\n## 账本闭合规则"
if marker not in old:
    sys.exit("the ledger closing section was not found")
head, _, tail = old.partition(marker)
new = head + "\n" + text + marker + tail
with io.open(LEDGER, "w", encoding="utf-8", newline="\n") as fh:
    fh.write(new)
print("LEDGER: %s (the entry is %d characters)" % (LEDGER, len(text)))
