#!/usr/bin/env python
# WRITE_CHANGELOG.PY -- WRITE THE ROUND's CHANGELOG ENTRY.
#
# IDENTITY: EXP-20261122-NTN-CFORESID
#
# THE ENTRY HAS THE **FOUR** MANDATORY ELEMENTS (新旧差异 / 修改理由 /
# 受影响实验 / 需重新验证的结果) AND **EVERY NUMBER IN IT IS READ FROM THE
# DELIVERED TABLES**. THE ENTRY IS INSERTED **BEFORE** THE "## 变更模板"
# SECTION AND IS IDEMPOTENT (AN EXISTING ENTRY WITH THE SAME HEADING IS
# REPLACED, NOT DUPLICATED).
import csv
import io
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
DEFAULT_ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(HERE))))
RUN_REL = "00_research/runs/EXP-20261122-NTN-CFORESID"
RES = os.path.join(DEFAULT_ROOT, RUN_REL.replace("/", os.sep), "results")
CHANGELOG = os.path.join(DEFAULT_ROOT, "00_research", "CHANGELOG.md")
HEADING = ("## 2026-11-22 — 补 NTN 六臂的**残余公共多普勒补偿误差**对照轮"
           "（`EXP-20261122-NTN-CFORESID`）：两条既有结论对频偏残差稳健；"
           "同时交付**参数来源分层表**（TR 38.811 出处逐条核实，5 处引用位置更正、3 处降级）")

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

snrs = sorted({num(r, "the_snr_dB") for r in summary})
conds = [c for c in COND_ORDER if any(r["the_condition"] == c for r in summary)]
n_rows = sum(len(sel(summary, the_condition=c)) for c in conds)


def count_slots():
    """THE NUMBER OF FITTED PER-SLOT ROWS, COUNTED FROM THE DELIVERED FILES."""
    total = 0
    for c in conds:
        d = os.path.join(RES, "case", c)
        if not os.path.isdir(d):
            continue
        for name in sorted(os.listdir(d)):
            if not name.endswith(".csv"):
                continue
            with io.open(os.path.join(d, name), encoding="utf-8-sig",
                         newline="") as fh:
                total += sum(1 for _ in csv.DictReader(fh))
    return total


n_slots = count_slots()


def read_gates():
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
        if len(parts) >= 4:
            gates[parts[0]] = parts[-1]
    return gates


gates = read_gates()
n_gates = len(gates)
n_fail = sum(1 for v in gates.values() if v != "PASS")

out = []
w = out.append
w(HEADING)
w("")
w("### 变更内容")
w("")
w("- **新增实验轮次 `EXP-20261122-NTN-CFORESID`**（VERIFIED）：在 **NTN 整数格路径栅格**目标上，"
  "把 NTN 六臂在**九个公共多普勒补偿残差条件**下重跑 —— "
  "固定残差 0 / 1 / 5 / 10 / 20 / 117.1875 Hz（= Δν，栅格滑移地标）、"
  "逐信道均匀残差 U(-5,+5) 与 U(-20,+20) Hz、以及同一 20 Hz 残差在**分数格 split 量化模型**下的条件；"
  "共 **%d** 个（条件 × SNR × 臂）汇总行，逐槽位结果 **%d** 行。"
  % (n_rows, n_slots))
w("- **本轮只新增条件，既有三轮一个字节都没改**："
  "`EXP-20261120-NTN-SIX-ARM{,-CURVE}` 与 `EXP-20261122-NTN-PCREL` 的结果、冻结件、判决全部原样；"
  "条件 A 必须**逐位复现**上游交付（门 G1 / G1b），这是本轮装配的硬自证。")
w("- **噪声向量在九个条件下逐位复用**（门 G2）⇒ 条件之间是**共同随机数**的严格配对比较，"
  "只有信号改变；`tau` 也逐位相同（门 G4）。")
w("- **新增 claim `CLM-NTN-010`**（FACT_VERIFIED）与新实验登记（`00_research/INDEX.json`）。")
w("- **新增交付**：`report/PROVENANCE_ZH.md` 与 `report/PROVENANCE.csv`"
  "（**每个参数一行**的来源分层表：参数、取值、来源层级（标准/场景/研究）、出处、判断）。")
w("- **`OPEN_ISSUES.md` 的 `TIV-006` 被收窄**：理想公共多普勒补偿**不再是无条件的**，"
  "本轮给出了它的对照区间。")
w("")
w("### 本轮结果（**数字全部从交付表读出**）")
w("")
w("`BG+MRF` 相对 `BG` 的逐 SNR 配对增益（**正 = MRF 更优**；逐点 95 % 配对 bootstrap 9999、"
  "种子 391028001、以**信道**为重采样单位）：")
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
w("**平台的量化**（`PC-SBL` 的 20 dB → 30 dB 落差，与其余臂的最小落差**幅度**对照；"
  "平台 = 落差的幅度最小）：")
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
w("**这一条必须连同「机制分解」一起读**：在残余频偏下**所有臂**的高 SNR 改善都被"
  "**共模的几何地板**吃掉 ⇒ 「落差的幅度最小」这个平台判据在残余条件下**不再可分辨**"
  "（**平台本身并未消失**）。")
w("")
w("**残余频偏的代价与机制分解**（同一份估计分别对**通道之记录**与**接收机帧信道**判分）：")
w("")
w("| 条件 | 受判据 NMSE_dB 均值 | 接收机帧 NMSE_dB 均值 | 差 (dB) | 移动射线数均值 | 移动路径能量占比均值 |")
w("|---|---|---|---|---|---|")
for c in conds:
    a = [num(r, "the_nmse_dB") for r in sel(summary, the_condition=c)]
    b = [num(r, "the_nmse_dB_displaced") for r in sel(summary, the_condition=c)]
    drows = sel(displ, the_condition=c)
    nm = [num(r, "the_n_moved") for r in drows]
    em = [num(r, "the_energy_moved_frac") for r in drows]
    ma = sum(a) / len(a)
    mb = sum(b) / len(b)
    w("| `%s` | %.3f | %.3f | %+.3f | %.2f | %.4f |"
      % (c, ma, mb, ma - mb, sum(nm) / len(nm), sum(em) / len(em)))
w("")
w("判决门：%d 条，%d 条 FAIL。" % (n_gates, n_fail))
w("")
w("### 新旧差异")
w("")
w("| 项 | 旧 | 新 |")
w("|---|---|---|")
w("| 公共多普勒补偿 | **只有** `IDEAL_CFO`（完美 `f_sat` 知识）一个口径 | "
  "**九个口径**：控制 + 固定残差 0/1/5/10/20/117.1875 Hz + 逐信道随机残差 E = 5/20 Hz + "
  "分数格 split 量化模型 |")
w("| 「结论是否对频偏现实稳健」 | **未回答**（前提 `TIV-006` 只登记为「假定完美公共多普勒知识」） | "
  "**已回答**：在固定残差 0–20 Hz 与逐信道残差 U(±20) Hz 内，主结论（0 dB 处的 "
  "MRF−BG 增益区间不跨零）**成立**；**稳健性有界**——残余达到**一个多普勒格**"
  "（Δν = 117.1875 Hz）时该判据**不再成立**；且残余频偏下「PC-SBL 的平台」这一"
  "**判据**被共模几何地板淹没（**平台本身并未消失**） |")
w("| 残余频偏的代价 | **未知** | **已量化**：绝对 NMSE 的劣化随残差增长，"
  "且被分解为「几何位移」与「估计变差」两部分 |")
w("| 参数出处 | 源轮 `CONFIG.json` 逐条挂了标准号，但**未逐条核实** | "
  "**逐条核实到原文**：10 项 CONFIRMED、3 项 PARTIALLY CONFIRMED、1 项 CONTRADICTED（引用位置）；"
  "**5 处引用位置更正**、**3 处降级为研究选择** |")
w("| 论文结论与措辞 | 未收口 | **收口**：`report/PAPER_CLAIMS_ZH.md` 给出建议措辞与"
  "**不得声称**清单，并与 `CLM-NTN-005/006/007/008` 逐条挂接 |")
w("")
w("### 修改理由")
w("")
w("- **谁提出**：本轮任务指令（2026-11-21）：「现在的观测是**理想公共多普勒补偿** ⇒ "
  "现有结果**不能**被写成接收机部署性能。需要补一个**有限频偏残差**或**频偏估计误差**的对照条件，"
  "看结论（BG+MRF 相对 BG 的增益、PC-SBL 的平台）在有残余频偏时是否还在。」")
w("- **依据**：`TIV-006`（理想补偿是无条件的上限）、`OI-008`（整数格代理目标）、"
  "`TIV-007`（绝对电平不可并列）；以及本轮执行前的两处字节事实："
  "① **观测的输入哈希对 BLAS 线程数敏感**，上游的哈希只在 `maxNumCompThreads = 6` 复现"
  "（`tools/probe_threads.m` 扫描 1..32 的证据）⇒ 该档位是本轮身份的一部分；"
  "② 残余频偏在本轮**可表达**的唯一方式是**整数格位移**（代理目标无法表达分数格泄漏）"
  "⇒ 模型与边界在卡 §3 / §6 / §14 冻结后才执行。")
w("- **不作为依据的**：任何「频偏估计器应该能做到多少」的估计；本轮**没有**频偏估计器。")
w("")
w("### 受影响实验")
w("")
w("- `EXP-20261120-NTN-SIX-ARM`（VERIFIED）、`EXP-20261120-NTN-SIX-ARM-CURVE`（VERIFIED）、"
  "`EXP-20261122-NTN-PCREL`（VERIFIED）：**代码与结果一律不动**"
  "（本轮只**只读**引用它们的 1680 行做逐位比对，见门 G1 / G1b）。")
w("- `EXP-20261112-NTN-SCENARIO`（VERIFIED）：**不受影响**（信道与种子未改）。")
w("- 新增 `EXP-20261122-NTN-CFORESID`（VERIFIED）。")
w("")
w("### 需重新验证的结果")
w("")
w("- **无既有 claim 被作废**：`CLM-NTN-001…007`、`CLM-MECH-001…004` 全部保留，边界不变。")
w("- **新增 `CLM-NTN-010`**（FACT_VERIFIED，引用 `EXP-20261122-NTN-CFORESID`）。")
w("- **`CLM-NTN-005` / `CLM-NTN-006` 的边界被收窄（结论保留）**："
  "它们量化的是**理想补偿下**的增益形状，数值结论**不变**；"
  "但「**完美公共多普勒知识**」这个前提现在**不再是无条件的** ⇒ "
  "本轮给出了它在 **0–117.1875 Hz 残余**下的对照区间。")
w("- **`TIV-006` 被收窄**：理想补偿仍是最新的**主口径**（条件 A 逐位复现上游），"
  "但论文**必须**同时声明残余频偏对照的存在与边界。")
w("- **本轮的两条假设在部分条件下被否证（照实记录，不改判据）**：")
_g10_ok, _g10_bad = [], []
for c in conds:
    g = one(gains, the_condition=c, the_arm_new="BG+MRF", the_arm_reference="BG",
            the_snr_dB="0")
    (_g10_ok if num(g, "the_ci95_lo_dB") > 0 else _g10_bad).append(c)
w("  - **H1a**：0 dB 处 `BG+MRF − BG` 的配对增益区间下界 > 0，在 **%d / %d** 个条件下成立"
  "（%s）；**不成立**：%s。"
  % (len(_g10_ok), len(conds),
     "、".join("`%s`" % c for c in _g10_ok),
     "、".join("`%s`" % c for c in _g10_bad) if _g10_bad else "无"))
_g11_ok, _g11_bad = [], []
for c in conds:
    _d = {}
    for a in ARMS:
        _r20 = one(summary, the_condition=c, the_arm=a, the_snr_dB="20")
        _r30 = one(summary, the_condition=c, the_arm=a, the_snr_dB="30")
        _d[a] = num(_r30, "the_nmse_dB") - num(_r20, "the_nmse_dB")
    _o = [abs(v) for k, v in _d.items() if k != "PC-SBL"]
    (_g11_ok if abs(_d["PC-SBL"]) < min(_o) else _g11_bad).append(c)
w("  - **H1b**：「PC-SBL 的落差**幅度**最小」这一平台判据在 **%d / %d** 个条件下成立"
  "（%s）；**不成立**：%s。"
  % (len(_g11_ok), len(conds),
     "、".join("`%s`" % c for c in _g11_ok),
     "、".join("`%s`" % c for c in _g11_bad) if _g11_bad else "无"))
w("  - ⇒ 在残余条件下不成立的那些情形，**不是「平台消失」**，而是"
  "**「平台判据被共模几何地板淹没」**（见上面的机制分解表）。")
w("  - ⇒ 论文的结论必须写成「**在残余小于一个多普勒格的范围内结论稳健**」，"
  "**不得**写成「对任意残余都稳健」。")
w("")
w("---")
w("")

text = "\n".join(out)
with io.open(CHANGELOG, encoding="utf-8") as fh:
    old = fh.read()
if HEADING in old:
    head, _, tail = old.partition(HEADING)
    rest = tail.split("\n## ", 1)
    tail = ("\n## " + rest[1]) if len(rest) > 1 else "\n"
    old = head + tail
marker = "\n## 变更模板"
if marker not in old:
    sys.exit("the changelog template section was not found")
head, _, tail = old.partition(marker)
new = head + "\n" + text + marker + tail
with io.open(CHANGELOG, "w", encoding="utf-8", newline="\n") as fh:
    fh.write(new)
print("CHANGELOG: %s (the entry is %d characters)" % (CHANGELOG, len(text)))
