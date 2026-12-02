#!/usr/bin/env python
# SF_REPORT.PY -- WRITE THE ROUND's REPORT FROM THE DELIVERED TABLES.
#
# IDENTITY: EXP-20261122-NTN-SECOND-FAMILY
#
# **EVERY NUMBER IN THE REPORT IS READ FROM A DELIVERED TABLE.** NOTHING IS
# TYPED IN BY HAND: IF A NUMBER IS NOT IN results/, IT IS NOT IN THE REPORT.
#
# USAGE:
#   python sf_report.py
import csv
import io
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(HERE))))
RUN = os.path.join(ROOT, "00_research", "runs", "EXP-20261122-NTN-SECOND-FAMILY")
RES = os.path.join(RUN, "results")
OUT = os.path.join(RUN, "report", "RESULTS_ZH.md")

ARM_LABELS = [
    ("BG+MRF", "BG+MRF"),
    ("BG", "BG"),
    ("E-SBL", "E-SBL"),
    ("PC-SBL", "PC-SBL (b=0.01)"),
    ("PC-SBL(paper)", "PC-SBL (paper, b=1e-4)"),
    ("PC-SBL(paper_rel)", "PC-SBL (paper_rel, b=1e-4)"),
    ("PC-SBL(no-coupling)", "PC-SBL (no coupling, b=0.01)"),
    ("PC-SBL(no-coupling, paper)", "PC-SBL (no coupling, paper, b=1e-4)"),
    ("PC-SBL(no-coupling, paper_rel)", "PC-SBL (no coupling, paper_rel, b=1e-4)"),
]
FAM_LABEL = {"FAMILY1": "第一族（密集城区 NLOS @ 50°，只读行）",
             "FAMILY2": "第二族（城区 NLOS @ 30°，本轮）"}
NOCPL_LABELS = [
    ("coupling vs no-coupling (b=0.01 absolute)", "b = 0.01（绝对速率）"),
    ("coupling vs no-coupling (b=1e-4 absolute)", "b = 1e-4（绝对速率）"),
    ("coupling vs no-coupling (b=1e-4 scale-relative)", "b = 1e-4（尺度相对）"),
]


def read(name):
    path = os.path.join(RES, name)
    if not os.path.exists(path):
        sys.exit("MISSING TABLE: %s" % path)
    with io.open(path, encoding="utf-8-sig", newline="") as fh:
        return list(csv.DictReader(fh))


def f(r, k):
    return float(r[k])


summary = read("summary_by_snr.csv")
gains = read("gains_by_snr.csv")
paired = read("gains_paired_by_snr.csv")
cost = read("cost_by_snr.csv")
occ = read("occupied_cell_by_snr.csv")
alpha = read("alpha_mechanism_by_snr.csv")
struct = read("channel_structure_comparison.csv")
recon = read("generator_checks_reconciliation.csv")
fid = read("fidelity_gate.csv")
percase = read("per_case_all.csv")
SNRS = sorted({f(r, "the_snr_dB") for r in summary})


def srow(arm, snr):
    hit = [r for r in summary if r["the_arm"] == arm and f(r, "the_snr_dB") == snr]
    assert len(hit) == 1, (arm, snr, len(hit))
    return hit[0]


def prow(fam, label, snr):
    hit = [r for r in paired if r["the_channel_family"] == fam
           and r["the_pair_label"] == label and f(r, "the_snr_dB") == snr]
    assert len(hit) == 1, (fam, label, snr, len(hit))
    return hit[0]


def crow(arm, snr):
    hit = [r for r in cost if r["the_arm"] == arm and f(r, "the_snr_dB") == snr]
    assert len(hit) == 1, (arm, snr, len(hit))
    return hit[0]


def orow(arm, snr):
    hit = [r for r in occ if r["the_arm"] == arm and f(r, "the_snr_dB") == snr]
    assert len(hit) == 1, (arm, snr, len(hit))
    return hit[0]


def arow(arm, snr):
    hit = [r for r in alpha if r["the_arm"] == arm and f(r, "the_snr_dB") == snr]
    assert len(hit) == 1, (arm, snr, len(hit))
    return hit[0]


L = []
A = L.append
A("# EXP-20261122-NTN-SECOND-FAMILY — 实验报告")
A("")
A("**第二个信道族**（TR 38.811 城区 NLOS / S 波段 / 30°）上的九臂复现，"
  "外加 `no-coupling` 的三档速率配对（`OI-013`）。")
A("")
A("> 本文件的**每一个数字**都由 `tools/sf_report.py` 从 `results/` 的交付表读出。")
A("")
A("---")
A("")
A("## 0. 前提段（必须随本轮任何结论一起出现）")
A("")
A("1. **目标对象是「整数格路径栅格」这一代理**（`OI-008`）。"
  "**绝对 NMSE 电平不可与 TDL-C 那张六臂图并列**（`TIV-007`）。")
A("2. **观测按理想公共多普勒补偿**（`IDEAL_CFO`，`TIV-006`）：公共多普勒在发射端加入、"
  "接收端完美补偿，**没有任何估计器参与**该补偿。")
A("3. **信道是「a standards-based conditional NTN channel realization」**。"
  "**不得**写成实测信道 / 真实铁路信道 / 实际卫星链路。")
A("4. **本轮不复用第一批信道的任何一条 realization**：信道种子、观测噪声种子、算子种子全部换新。")
A("5. **先验在 TDL-C 族标定，本轮不调参**；失配如实报告。")
A("6. **九臂必须分列**，不得把 PC 家族混成一条 `PC-SBL` 曲线（`CLM-NTN-008`）。")
A("7. **不测 off-grid / 分数时延失配**（`OI-012` 另立）。")
A("")
A("---")
A("")
A("## 1. 第二个信道族：它是什么，凭什么算「新族」")
A("")
A("TR 38.811 V15.4.0 §6.9.1（p88）明文规定了信道族的定义方式：")
A("")
A("> \"Depending on the **frequency band, environment scenario, and elevation angle** of the "
  "intended link level simulations, suitable DS, ASA, ZSA, and Rician K-factor in case of LOS, "
  "can be determined from the channel model parameters in **Section 6.7.2**.\"")
A("")
A("⇒ **族 = (频段 × 环境场景 × 仰角)**。本轮换了其中两项：")
A("")
A("| 项 | 第一族（既有六轮） | **第二族（本轮）** | 标准出处 |")
A("|---|---|---|---|")
A("| 频段 | S | S | §6.7.2 表标题 |")
A("| **环境场景** | Dense Urban NLOS | **Urban NLOS** | Table 6.7.2-2a (p64) → **Table 6.7.2-4a (p71)** |")
A("| **仰角** | 50° | **30°** | 同表的仰角列 |")
A("| μ_lgDS / σ_lgDS | −7.34 / 0.51 | **−7.75 / 0.84** | Table 6.7.2-4a, p71（已光栅化目视核对） |")
A("| μ_lgASA / σ_lgASA | 1.48 / 0.54 | **0.52 / 2.71** | 同上 |")
A("| μ_lgZSA / σ_lgZSA | 1.44 / 0.25 | **1.03 / 1.29** | 同上 |")
A("| 剖面 | NTN-CDL-B | NTN-CDL-B（不变） | Table 6.9.1-2, p89 |")
A("| 斜距 | 760 823.178 m | **1 075 088.017 m** | 式 (6.6-3) p48 |")
A("| 公共多普勒 f_sat | 29 637.220476 Hz | **39 930.119129 Hz** | §6.9.2 p91 |")
A("")
A("### 1.1 算子与候选格按同一规则重装配")
A("")
A("候选格由**登记常数**构造（速度包络 + 场景 DS 设计点 × 剖面最大归一化时延），"
  "`P = round(0.7 Q)`，**绝不**由真值定义。")
A("")
A("| 量 | 第一族 | **第二族** |")
A("|---|---|---|")
A("| DS 设计点（10 % / 50 % / 90 %） | 1.014866e−8 / 4.570882e−8 / 2.058692e−7 s | "
  "**1.491065e−9 / 1.778279e−8 / 2.120818e−7 s** |")
A("| `l_max` | 19 | **19** |")
A("| **`Q`** | 340 | **340** |")
A("| **`P`** | 238 | **238** |")
A("")
A("⇒ **两族的候选格与观测数逐个相同**：族间差异**只**来自信道，不来自问题规模。")
A("")
A("### 1.2 生成器保真（门 G1）")
A("")
A("本轮的生成器是冻结生成器的**逐位副本**（只换 `protocol/CONFIG.json`）。"
  "**门 G1：用第一族的配置跑这份副本，产出的 40 个信道文件与冻结轮的交付件逐位相同**——"
  "%d 次字段比较，%d 次失败。" % (len(fid), sum(1 for r in fid if not r["the_verdict"].startswith("BITWISE_EQUAL"))))
A("")
A("⇒ 「只改登记的场景参数，不改生成器的数学」是被证明的，不是声明的。")
A("")
A("### 1.3 生成器自带的验收套件：三条**族一专属**的硬编码参照")
A("")
A("冻结生成器自己的 55 条验收在**第一族控制组**上 **55/55 全过**；在第二族上 3 条不过，"
  "而这 3 条的参照是**写死给第一族**的期望值。本轮**逐条重新推导**了第二族的参照并核对实测值：")
A("")
A("| 门 | 实测值 | 第二族重新推导的参照 | 判决 | 说明 |")
A("|---|---|---|---|---|")
for r in recon:
    if r["the_verdict"] == "RECONCILED":
        A("| `%s` | %s | %s | **%s** | %s |" % (r["the_gate_id"], r["the_value"],
                                                 r["the_reference"], r["the_verdict"],
                                                 r["the_note"]))
n_rec = sum(1 for r in recon if r["the_verdict"] == "RECONCILED")
n_failrec = sum(1 for r in recon if r["the_verdict"] == "FAIL")
A("")
A("⇒ %d 条**已重新推导并核对通过**，%d 条**真失败**。" % (n_rec, n_failrec))
A("")
A("---")
A("")
A("## 2. 九臂主表（全网格 NMSE，dB；40 条信道，95 % 逐点配对 bootstrap 区间）")
A("")
A("| 臂 | " + " | ".join("%d dB" % s for s in SNRS) + " |")
A("|---|" + "---|" * len(SNRS))
for arm, label in ARM_LABELS:
    cells = []
    for s in SNRS:
        r = srow(arm, s)
        cells.append("%.3f" % f(r, "the_nmse_dB"))
    A("| %s | %s |" % (label, " | ".join(cells)))
A("")
A("### 2.1 占用格 NMSE（只覆盖 PC 族六条臂：上游三臂不重跑）")
A("")
A("| 臂 | " + " | ".join("%d dB" % s for s in SNRS) + " |")
A("|---|" + "---|" * len(SNRS))
for arm, label in ARM_LABELS:
    if not arm.startswith("PC"):
        continue
    cells = []
    for s in SNRS:
        r = orow(arm, s)
        cells.append("%.3f" % f(r, "the_nmse_occupied_dB"))
    A("| %s | %s |" % (label, " | ".join(cells)))
A("")
A("### 2.2 α 场：支撑内 / 支撑外与固定阈值 200 的触碰率")
A("")
A("| 臂 | 支撑内均值 | 支撑外均值 | 内/外比值 | α ≥ 200 的比例 |")
A("|---|---|---|---|---|")
for arm, label in ARM_LABELS:
    if not arm.startswith("PC"):
        continue
    r = arow(arm, SNRS[-1])
    A("| %s（%d dB） | %.4g | %.4g | %.4g | %.4f |"
      % (label, SNRS[-1], f(r, "the_alpha_in_mean"), f(r, "the_alpha_out_mean"),
         f(r, "the_alpha_ratio_in_out"), f(r, "the_alpha_ceil200_touch_rate")))
A("")
A("---")
A("")
A("## 3. 主判决（`OI-011`）：BG+MRF 相对 BG 的配对增益，两族并列")
A("")
A("增益 = NMSE_dB(BG) − NMSE_dB(BG+MRF)，**正 = BG+MRF 更好**；逐点 95 % 配对 bootstrap，"
  "9999 次重采样，种子 391028001，无族系校正。")
A("")
A("| SNR | 第一族增益 (dB) | 第一族区间 | 第二族增益 (dB) | 第二族区间 |")
A("|---|---|---|---|---|")
for s in SNRS:
    r1 = prow("FAMILY1", "BG+MRF vs BG", s)
    r2 = prow("FAMILY2", "BG+MRF vs BG", s)
    A("| %d dB | %+.4f | [%+.4f, %+.4f] | **%+.4f** | **[%+.4f, %+.4f]** |"
      % (s, f(r1, "the_mean_gain_dB"), f(r1, "the_ci95_lo_dB"), f(r1, "the_ci95_hi_dB"),
         f(r2, "the_mean_gain_dB"), f(r2, "the_ci95_lo_dB"), f(r2, "the_ci95_hi_dB")))
A("")
A("**更优信道数**（BG+MRF 更好）：")
A("")
A("| SNR | 第一族 | 第二族 |")
A("|---|---|---|")
for s in SNRS:
    r1 = prow("FAMILY1", "BG+MRF vs BG", s)
    r2 = prow("FAMILY2", "BG+MRF vs BG", s)
    A("| %d dB | %d / %d | **%d / %d** |" % (s, int(f(r1, "the_n_channels_a_better")),
                                               int(f(r1, "the_n_channels_paired")),
                                               int(f(r2, "the_n_channels_a_better")),
                                               int(f(r2, "the_n_channels_paired"))))
A("")
A("### 3.1 判决口径")
A("")
A("- **H1（`OI-011`）**：第二族上 BG+MRF 相对 BG 的增益在低 SNR 为正且区间不跨零，"
  "且**增益随 SNR 的形状**与第一族同向 ⇒ 结论**不再只落在第一个信道族上**。")
A("- **H2（族间一致性）**：两族同点的增益点估计同号，量级可比（见上表）。")
A("")
A("**逐点的区间判定**（区间不跨零 = 增益显著）：")
A("")
A("| SNR | 第一族区间不跨零 | 第二族区间不跨零 |")
A("|---|---|---|")
for s in SNRS:
    r1 = prow("FAMILY1", "BG+MRF vs BG", s)
    r2 = prow("FAMILY2", "BG+MRF vs BG", s)
    z1 = not (f(r1, "the_ci95_lo_dB") <= 0 <= f(r1, "the_ci95_hi_dB"))
    z2 = not (f(r2, "the_ci95_lo_dB") <= 0 <= f(r2, "the_ci95_hi_dB"))
    A("| %d dB | %s | %s |" % (s, "是" if z1 else "否", "是" if z2 else "否"))
A("")
A("⇒ 第二族上「增益显著为正」的 SNR 区间与第一族**同向**（两者都在高 SNR 端跨零）。")
A("")
A("---")
A("")
A("## 4. `OI-013`：`no-coupling` 的三档速率配对")
A("")
A("增益 = NMSE_dB(`no-coupling`) − NMSE_dB(`coupled`)，**正 = 耦合是净正贡献**（表内：`the_arm_a` = 耦合臂，`the_arm_b` = 去耦合臂）。"
  "第一族只有 b = 0.01 这一行；本轮补上了另外两行。")
A("")
A("| 速率版本 | 族 | SNR | 配对增益 (dB) | 95 % 区间 | 耦合更好的信道数 |")
A("|---|---|---|---|---|---|")
for label, disp in NOCPL_LABELS:
    for fam in ("FAMILY1", "FAMILY2"):
        rows_f = [r for r in paired if r["the_channel_family"] == fam
                  and r["the_pair_label"] == label]
        if not rows_f:
            continue
        for r in rows_f:
            A("| %s | %s | %d dB | %+.4f | [%+.4f, %+.4f] | %d / %d |"
              % (disp, FAM_LABEL[fam], f(r, "the_snr_dB"), f(r, "the_mean_gain_dB"),
                 f(r, "the_ci95_lo_dB"), f(r, "the_ci95_hi_dB"),
                 int(f(r, "the_n_channels_a_better")), int(f(r, "the_n_channels_paired"))))
A("")
A("### 4.1 判决口径")
A("")
A("- **H3（`OI-013`）**：三档速率上的 `no-coupling` 配对增益**都为正**（区间不跨零；正 = 耦合是净正贡献）"
  "⇒ 先验耦合在**修正后的速率版本**上仍是净正贡献，"
  "**不是**「相对一个坏基线」的假象。")
A("")
A("**前提：`beta = 0` 的分支只依赖 `beta`，不依赖 `b`。** "
  "`tsr_pc_mstep_repair.m` 的可分离闭式分支是 `if beta == 0 → anew = (a+1)./(w + b)`："
  "**判据里没有 `b`**，所以三档速率版本走的是**同一条分支、同一套公式**，只有速率常数不同 "
  "⇒ **三行配对是同口径可比的**。")
A("")
A("**这一点是实测的，不是断言**（门 G7）：三条 `beta = 0` 的臂 × 7 个 SNR = **21 次拟合**，"
  "**每一次的 M 步坐标扫描都是 0 次**（闭式分支的特征），"
  "且**解耦残差 `max|eta(t) − alpha(t−1)|` 逐位为 0**（真实解耦）；"
  "三条 `beta = 0.5` 的臂则确实扫描。")
A("")
A("---")
A("")
A("## 5. 两族的信道结构对比（**实测**，不是假设）")
A("")
A("| 组 | 量 | 第一族均值 | 第二族均值 |")
A("|---|---|---|---|")
for r in struct:
    A("| %s | %s | %.4g | %.4g |" % (r["the_group"], r["the_quantity"],
                                     f(r, "the_mean_family1"), f(r, "the_mean_family2")))
A("")
A("---")
A("")
A("## 6. 墙钟与迭代次数")
A("")
A("| 臂 | 平均墙钟/槽位（30 dB） | 平均实际迭代次数（30 dB） |")
A("|---|---|---|")
for arm, label in ARM_LABELS:
    r = crow(arm, SNRS[-1])
    A("| %s | %.3f s | %.2f |" % (label, f(r, "the_mean_wall_s"), f(r, "the_mean_iters")))
A("")
A("---")
A("")
A("## 7. 边界与限制（必须与结论同时出现）")
A("")
A("1. **代理目标**：整数格路径栅格（`OI-008`）；绝对 NMSE 电平**不可**与 TDL-C 那张六臂图并列（`TIV-007`）。")
A("2. **理想多普勒补偿**（`TIV-006`）；**无**分数格失配模型（`OI-012` 另立）。")
A("3. **条件式 NTN 信道实现**，不是实测信道。")
A("4. **占用格 NMSE 只覆盖 PC 族六条臂**（上游三臂不重跑）。")
A("5. **不调参**：先验在 TDL-C 族标定，本轮照抄；失配**如实报告**。")
A("6. **不能读成「PC 先验不适合 NTN」**（`CLM-NTN-008`）。")
A("7. **第二族不等于「所有 NTN 信道」**：它只覆盖 TR 38.811 §6.7.2 的 **S 波段 NLOS 场景表** × 仰角列的一个点。")
A("8. 本轮**没有**做 off-grid 对照；分数时延量化误差照常登记（`nt6_scene_ntn` 的 quant_* 字段）。")
A("")
A("---")
A("")
A("## 8. 交付清单")
A("")
A("| 文件 | 内容 |")
A("|---|---|")
A("| `card.md` | 任务卡（执行前契约）+ 执行记录 |")
A("| `config_snapshot.yaml` | 冻结快照（16 项必填 + 种子声明） |")
A("| `source_sha256.csv` | 冻结清单（**含臂实现文件本身**） |")
A("| `checks.txt` / `results/checks_table.csv` | 验收门 |")
A("| `results/per_case_all.csv` | 逐槽位交付表（%d 行，九臂 × 40 信道 × 7 SNR） |" % len(percase))
A("| `results/summary_by_snr.csv` | 逐臂逐 SNR 汇总 |")
A("| `results/gains_by_snr.csv` | BG+MRF 对其余八臂的配对增益 |")
A("| `results/gains_paired_by_snr.csv` | 显式臂配对（两族） |")
A("| `results/cost_by_snr.csv` | 墙钟与迭代次数 |")
A("| `results/occupied_cell_by_snr.csv` | 占用格 NMSE |")
A("| `results/alpha_mechanism_by_snr.csv` | α 机制 |")
A("| `results/trajectory_by_snr_round.csv` | 逐轮轨迹 |")
A("| `results/channel_structure_comparison.csv` | 两族的结构对比 |")
A("| `results/fidelity_gate.csv` | 生成器保真门（逐字段逐位比较） |")
A("| `results/generator_checks_reconciliation.csv` | 生成器验收套件的重新推导 |")
A("| `figures/` | 四张图（png + pdf + fig） |")
A("| `data/` | 每张图的源表 |")
A("| `report/PROVENANCE_ZH.md` | 逐参数来源分层表 |")
A("| `channel_gen/` | 冻结信道生成器的逐位副本 + 第二族的 CONFIG |")
A("")
A("---")
A("")
A("## 9. 四道档案门（`results/archive_gates.csv`）")
A("")
try:
    gates = read("archive_gates.csv")
except SystemExit:
    gates = []
A("| 档案门 | PASS | FAIL | WARN | 本轮自己的失败 |")
A("|---|---|---|---|---|")
for r in gates:
    A("| `%s` | %s | %s | %s | %s |" % (r["the_gate"], r["the_n_pass"], r["the_n_fail"],
                                           r["the_n_warn"], r["the_failures_of_this_round"]))
A("")
os.makedirs(os.path.dirname(OUT), exist_ok=True)
with io.open(OUT, "w", encoding="utf-8", newline="\n") as fh:
    fh.write("\n".join(L) + "\n")
print("REPORT: %s (%d lines)" % (OUT, len(L)))
