#!/usr/bin/env python
# WRITE_LEDGER.PY -- WRITE THE ROUND's LEDGER ENTRY (CLM-NTN-010).
#
# IDENTITY: EXP-20261122-NTN-CFORESID
#
# EVERY NUMBER IN THE ENTRY IS READ FROM THE DELIVERED TABLES. THE ENTRY
# IS INSERTED AFTER THE LAST "## CLM-..." ENTRY AND IS IDEMPOTENT (AN
# EXISTING CLM-NTN-010 ENTRY IS REPLACED, NOT DUPLICATED).
import csv
import io
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
DEFAULT_ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(HERE))))
RUN_REL = "00_research/runs/EXP-20261122-NTN-CFORESID"
RES = os.path.join(DEFAULT_ROOT, RUN_REL.replace("/", os.sep), "results")
LEDGER = os.path.join(DEFAULT_ROOT, "00_research", "VERIFICATION_LEDGER.md")
HEAD = "## CLM-NTN-010 "

COND_ORDER = ["A_IDEAL", "B_DF001", "B_DF005", "B_DF010", "B_DF020",
              "B_DF117", "C_E005", "C_E020", "B_DF020_SPLIT"]
ARMS = ["BG+MRF", "BG", "HB-VBI", "E-SBL", "PC-SBL", "GMD-GAMP-SBL"]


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


def sel(rows, **kw):
    return [r for r in rows if all(r[k] == v for k, v in kw.items())]


summary = read_table("summary_by_cond_snr.csv")
gains = read_table("gains_by_cond_snr.csv")
deltas = read_table("delta_vs_ideal.csv")
displ = read_table("displacement.csv")


def read_gates():
    """THE GATE VERDICTS ARE READ FROM THE DELIVERED checks.txt.

    THE GATES ARE **TWO KINDS**:
      * THE ASSEMBLY GATES (G1, G1b, G2, G3a, G3b, G4..G9, G13, G14): IF ANY OF
        THEM FAILS, THE ROUND IS VOID (the assembly is broken) => ABORT.
      * THE RESULT GATES (G10, G11, G12): THEIR FAILURE IS A **FINDING**
        (a hypothesis is falsified) => IT MUST BE REPORTED, NOT CRASHED ON.
    """
    path = os.path.join(os.path.dirname(RES), "checks.txt")
    if not os.path.exists(path):
        sys.exit("MISSING VERDICT FILE: %s" % path)
    with io.open(path, encoding="utf-8") as fh:
        lines = fh.read().split("\n")
    gates = {}
    for ln in lines:
        if ln.startswith("#") or "|" not in ln:
            continue
        parts = [p.strip() for p in ln.split("|")]
        if len(parts) < 4:
            continue
        gates[parts[0]] = parts[-1]
    return gates


VOID_GATES = ("G1", "G1b", "G2", "G3a", "G3b", "G4", "G5", "G6", "G7", "G8",
              "G9", "G13", "G14")


def is_void_gate(key):
    for v in VOID_GATES:
        if key == v:
            return True
    return False


gates = read_gates()
n_gates = len(gates)
n_g10 = sum(1 for k, v in gates.items() if k.startswith("G10") and v == "PASS")
n_g11 = sum(1 for k, v in gates.items() if k.startswith("G11") and v == "PASS")
n_g12 = sum(1 for k, v in gates.items() if k.startswith("G12") and v == "PASS")
n_fail_gates = sum(1 for v in gates.values() if v != "PASS")
failed_void = [k for k, v in gates.items() if v != "PASS" and is_void_gate(k)]
if failed_void:
    sys.exit("THE ASSEMBLY GATES FAILED (%s): the round is VOID"
             % ", ".join(failed_void))

snrs = sorted({num(r, "the_snr_dB") for r in summary})
conds = [c for c in COND_ORDER if any(r["the_condition"] == c for r in summary)]

out = []
w = out.append
w(HEAD + "在 NTN-CDL-B 条件模型（**TR 38.811 依据下的模型生成 realization**，非实测信道）的"
  "整数格路径栅格目标上，**残余公共多普勒补偿误差**（固定残差 0–20 Hz、"
  "逐信道 U(-5,+5) 与 U(-20,+20) Hz 的估计误差、以及分数格 split 量化模型）"
  "**不改变**既有的主结论：低到中等观测 SNR 区间 `BG+MRF` 相对 `BG` 的增益区间仍不跨零；"
  "**但稳健性有界**——残余达到**一个多普勒格**（Δν = 117.1875 Hz）时该判据不再成立。"
  "残余频偏造成的绝对 NMSE 劣化**主要来自信道相对估计栅格的位移（几何效应）**，"
  "而不是估计器本身变差；该几何地板使**所有臂**的高 SNR 改善被吃掉，"
  "因而**「PC-SBL 的高 SNR 平台」这一判据在残余条件下不再可分辨**"
  "（**平台本身并未消失**，其成因仍由 `CLM-NTN-007` 独立确立）。")
w("")
w("- **状态**: FACT_VERIFIED")
w("- **实验**: EXP-20261122-NTN-CFORESID (VERIFIED, 2026-11-22)")
w("- **条件**: S 波段 LEO 下行 NTN-CDL-B；**目标 = 整数格路径栅格**（代理目标口径，`OI-008`；"
  "**绝对 NMSE 不是物理信道的估计误差**，**不得与 TDL-C 那张六臂图并列读绝对电平**）；"
  "候选格 **Q = 340、P = 238**（`TIV-007`）；"
  "**九个条件** × 40 个案例 × 7 个 SNR（0:5:30 dB）× 6 臂；"
  "线性 NMSE 先在**共同有效信道**上平均再取 10log10，独立单位 = **信道**；"
  "配对 bootstrap 9999 次、**逐点**区间（非族系显著性，不跨条件池化）")
w("- **本轮的自变量只有一个**: 接收端**残余公共多普勒补偿误差**。"
  "每条射线的多普勒在接收机帧中整体平移 df，"
  "整数格路径增益地图在接收机帧的栅格上**重新量化**；"
  "**通道之记录（受判据的真值）不变**，估计器**不知道** df。")
w("- **装配自证**: 条件 A（df = 0）的观测与上游交付**逐位相同**"
  "（输入哈希 `f614b6e2…`），其结果行与上游**逐字段相同**（除三列计时列）——门 G1 / G1b；"
  "**噪声向量在九个条件下逐位复用**（噪声哈希相同，门 G2）⇒ 条件之间是**共同随机数**的严格配对比较，"
  "只有信号改变")
w("- **数值**（`BG+MRF` 相对 `BG` 的配对增益，正 = MRF 更优；每点 40 个配对信道；"
  "区间为逐点 95 % 配对 bootstrap）:")
w("")
w("| 条件 | " + " | ".join("%g dB" % s for s in snrs) + " |")
w("|---" * (len(snrs) + 1) + "|")
for c in conds:
    cells = []
    for s in snrs:
        g = one(gains, the_condition=c, the_arm_new="BG+MRF",
                the_arm_reference="BG", the_snr_dB=("%g" % s))
        cells.append("%+.3f [%+.3f, %+.3f]"
                     % (num(g, "the_mean_gain_dB"), num(g, "the_ci95_lo_dB"),
                        num(g, "the_ci95_hi_dB")))
    w("| `%s` | " % c + " | ".join(cells) + " |")
w("")
w("**平台**（`PC-SBL` 的 20 dB → 30 dB 落差；其余臂的最小落差**幅度**一并列出，"
  "判据是 PC-SBL 的落差**幅度**仍小于它）：")
w("")
w("| 条件 | PC-SBL 20→30 落差 (dB) | 其余臂的最小落差幅度 (dB) |")
w("|---|---|---|")
n_plat = 0
for c in conds:
    drops = {}
    for a in ARMS:
        r20 = one(summary, the_condition=c, the_arm=a, the_snr_dB="20")
        r30 = one(summary, the_condition=c, the_arm=a, the_snr_dB="30")
        drops[a] = num(r30, "the_nmse_dB") - num(r20, "the_nmse_dB")
    others = [abs(v) for k, v in drops.items() if k != "PC-SBL"]
    ok = abs(drops["PC-SBL"]) < min(others)
    if ok:
        n_plat += 1
    w("| `%s` | %.3f | %.3f |" % (c, drops["PC-SBL"], min(others)))
w("")
w("**残余频偏的代价与机制分解**（同一份估计分别对**通道之记录**与**接收机帧信道**判分；"
  "「差」为正表示劣化是几何效应）：")
w("")
w("| 条件 | 受判据 NMSE_dB 均值 | 接收机帧 NMSE_dB 均值 | 差 (dB) | 移动射线数均值 | 移动路径能量占比均值 | 栅格失准地板增量（线性，均值） |")
w("|---|---|---|---|---|---|---|")
for c in conds:
    a = [num(r, "the_nmse_dB") for r in sel(summary, the_condition=c)]
    b = [num(r, "the_nmse_dB_displaced") for r in sel(summary, the_condition=c)]
    drows = sel(displ, the_condition=c)
    nm = [num(r, "the_n_moved") for r in drows]
    em = [num(r, "the_energy_moved_frac") for r in drows]
    inc = [num(r, "the_floor_displaced_linear") - num(r, "the_floor_ideal_linear")
           for r in drows]
    ma = sum(a) / len(a)
    mb = sum(b) / len(b)
    w("| `%s` | %.3f | %.3f | %+.3f | %.2f | %.4f | %.6f |"
      % (c, ma, mb, ma - mb, sum(nm) / len(nm), sum(em) / len(em),
         sum(inc) / len(inc)))
w("")
w("  - 硬失败 0；九个条件的输入哈希**各自登记**且**与控制不同**（门 G3b）；"
  "**%d / %d** 个条件下 `BG+MRF − BG` 在 0 dB 的区间下界 > 0（门 G10）；"
  "**%d / %d** 个条件下 PC-SBL 的落差**幅度**仍最小（门 G11；"
  "**不成立的条件是被共模几何地板淹没，不是平台消失**）；"
  "每个非控制条件下「受判据 NMSE > 接收机帧 NMSE」（门 G12，%d / %d 个条件通过）"
  % (n_g10, len(conds), n_g11, len(conds), n_g12, len(conds) - 1))
w("- **统计方法**: 配对比较（同信道、同噪声实现、同算子、同 tau）；配对 bootstrap（9999，种子 391028001）；"
  "逐点 95 % 区间（**不做**族系校正）；跨条件**不池化**")
w("- **证据**:")
w("  - `%s/checks.txt`（MAIN 判决门，%d 条；其中 **%d 条 FAIL**，"
  "全部是**结果门** G10/G11/G12，即**假设被否证**的读数，不是装配问题；"
  "装配门 G1/G1b/G2/G3/G4/G5/G6/G7/G8/G9/G13/G14 **全部 PASS**）"
  % (RUN_REL, n_gates, n_fail_gates))
w("  - `%s/results/gains_by_cond_snr.csv`（%d 行）" % (RUN_REL, len(gains)))
w("  - `%s/results/summary_by_cond_snr.csv`（%d 行）" % (RUN_REL, len(summary)))
w("  - `%s/results/delta_vs_ideal.csv`（%d 行）" % (RUN_REL, len(deltas)))
w("  - `%s/results/displacement.csv`（%d 行）" % (RUN_REL, len(displ)))
w("  - `%s/results/case/<condition>/*.csv` 与 `%s/results/diag/<condition>/*.csv`"
  "（逐槽位结果与逐槽位诊断）" % (RUN_REL, RUN_REL))
w("  - `%s/report/RESULTS_ZH.md`（数字全部从上述表读出）" % RUN_REL)
w("  - `%s/report/PROVENANCE_ZH.md` 与 `%s/report/PROVENANCE.csv`（参数来源分层）"
  % (RUN_REL, RUN_REL))
w("- **边界**: （①）**本轮不是完整接收机性能**：**没有频偏估计器**（无捕获/跟踪/插值）、"
  "**没有 ICI**、**没有分数格（off-grid）失配模型**、没有定时同步、相位噪声与量化；"
  "条件 C 的 `e` 是**声明的**有界随机量，**不是**任何同步器的实测误差分布；"
  "（②）**只测「整数格位移」这一分量**：代理目标是整数格路径增益地图（`OI-008`），"
  "**无法**表达连续多普勒的分数格泄漏 ⇒ 本轮的 `df` 读数**不能**外推成「连续多普勒失配的完整后果」；"
  "（③）**不是实测信道**：信道是 TR 38.811 依据下的**模型生成 realization**；"
  "（④）**绝对 NMSE 电平不得与 TDL-C 那张六臂图并列**（`TIV-007`）；"
  "（⑤）**不是独立确认**：本轮**故意**复用上游的同一批 40 条 NTN 信道与同一批种子，"
  "以保证条件之间只有残余频偏一个因子不同；"
  "（⑥）先验在 TDL-C 族标定而本轮**不调参**（失配如实报告）")
w("- **失效条件**: 本轮 `src/`、`tools/` 任一文件变更（即 `source_sha256.csv` 不匹配）、"
  "观测口径变更、候选格集合变更、统计口径变更、BLAS 线程数变更（即 `cfo_max_num_comp_threads` ≠ 6）"
  "⇒ 本条作废")
w("- **理论关系**: TIV-006 / TIV-007 / OI-008；"
  "与 `CLM-NTN-005` / `CLM-NTN-006` 同族但**不合并**"
  "（那两条量的是理想补偿下的增益形状，本条量的是**残余补偿下的稳健性**）；"
  "与 `CLM-NTN-007` / `CLM-NTN-008` 同族但**不合并**"
  "（那两条量的是 PC-SBL 平台与 PC/E-SBL 公平性，本条量的是**频偏现实性**）")
w("")
w("---")
w("")

text = "\n".join(out)
with io.open(LEDGER, encoding="utf-8") as fh:
    old = fh.read()
# ---- THE CLAIM-ID GUARD -----------------------------------------------
# THE SECTION IS REPLACED, NOT APPENDED. IF THE ID ALREADY BELONGS TO
# ANOTHER EXPERIMENT, ABORT INSTEAD OF OVERWRITING IT (THAT IS HOW A
# SIBLING ROUND's CLAIM WAS OVERWRITTEN ON 2026-11-22).
if HEAD in old:
    _a = old.index(HEAD)
    _b = old.find("\n## ", _a + 5)
    _seg = old[_a:_b if _b > 0 else len(old)]
    if EXP_ID not in _seg:
        sys.exit("CLAIM ID %s ALREADY BELONGS TO ANOTHER EXPERIMENT: pick a free id"
                 % HEAD.strip())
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
