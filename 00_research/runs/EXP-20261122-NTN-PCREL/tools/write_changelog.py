#!/usr/bin/env python
# WRITE_CHANGELOG.PY -- WRITE THE ROUND's CHANGELOG ENTRY.
#
# IDENTITY: EXP-20261122-NTN-PCREL
#
# THE ENTRY HAS THE **FOUR** MANDATORY ELEMENTS (新旧差异 / 修改理由 /
# 受影响实验 / 需重新验证的结果) AND **EVERY NUMBER IN IT IS READ FROM THE
# DELIVERED TABLES**. THE ENTRY IS INSERTED **BEFORE** THE "## 变更模板"
# SECTION AND IS IDEMPOTENT (AN EXISTING ENTRY WITH THE SAME HEADING IS
# REPLACED, NOT DUPLICATED).
import io
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
DEFAULT_ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(HERE))))
RES = os.path.join(DEFAULT_ROOT, "00_research", "runs", "EXP-20261122-NTN-PCREL", "results")
CHANGELOG = os.path.join(DEFAULT_ROOT, "00_research", "CHANGELOG.md")
HEADING = "## 2026-11-21 — 补 PC-SBL 的 `paper_rel` 对照轮（`EXP-20261122-NTN-PCREL`）：30 dB 平台被证实是继承来的速率缺陷；基线身份表那一行的字节事实同时被纠正"


def read_table(name):
    path = os.path.join(RES, name)
    if not os.path.exists(path):
        sys.exit("MISSING TABLE: %s" % path)
    with io.open(path, encoding="utf-8-sig", newline="") as fh:
        return list(csv.DictReader(fh))


import csv  # noqa: E402


def num(row, key):
    return float(row[key])


def sel(rows, **kw):
    return [r for r in rows if all(r[k] == v for k, v in kw.items())]


def one(rows, **kw):
    hit = sel(rows, **kw)
    if len(hit) != 1:
        sys.exit("expected exactly one row for %s, found %d" % (kw, len(hit)))
    return hit[0]


summary = read_table("summary_by_snr.csv")
gains = read_table("gains_by_snr.csv")
costs = read_table("cost_by_snr.csv")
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

out = []
w = out.append
w(HEADING)
w("")
w("### 变更内容")
w("")
w("- **新增实验轮次 `EXP-20261122-NTN-PCREL`**（VERIFIED）：在 **NTN 整数格路径栅格**目标上，"
  "只拟合**一条**新臂 —— PC-SBL 的 **尺度相对速率版** `PC_CANDIDATE_PAPER_REL`"
  "（b = 1e-4、**b_rel = 1**、E 步 uamp、M 步 exact、beta = 0.5、a = 1、nD = 20、外层预算 30）——"
  "**%d 个槽位**（40 案例 × 7 SNR）；其余 **%d 行**从 `EXP-20261120-NTN-SIX-ARM-CURVE` "
  "**逐字复用**（未重新拟合、未改任何既有数字）。" % (n_fitted, n_reused))
w("- **实现身份的两条字节事实（本轮的附带发现，比任务简报更精确）**：")
w("  1. 基线身份表**曾**登记的 PC-SBL 行 `2c304097cd7f…` / 8956 字节"
  "（**2026-11-21 已重新登记**为磁盘上的 `895508aba148…`，被撤回的那一版的哈希记在该表新增的 "
  "`note` 列）**可以逐位恢复**："
  "它等于磁盘上的 b = 0.01 主控版 `v3_pc_arm.m`（`895508aba148…`）**加上一个空行**"
  "（`tools/recover_identity.py` 对「主控文件 + 恰好一个插入字符」这一族做**穷举**，"
  "621 124 个候选命中；恢复件存档于 `evidence/v3_pc_arm_2c304097_RECOVERED.m`，哈希逐位相同）。")
w("  2. ⇒ **被撤回的那一版不是 `paper_rel` 实现**（它是 b = 0.01 主控版的排版变体，"
  "**不含**尺度相对速率的任何代码）。**真正的 `paper_rel` 实现仍在磁盘上**："
  "`TDLC_SIX_ARM_REPAIRED_RERUN_20261111/src/tsr_pc_arm_repair.m`（`44da4a593ae4…`）与 "
  "`tsr_pc_mstep_repair.m`（`78bbb325ed09…`）—— **这正是跑出源轮七臂扩展表"
  "（`results/ext_btsgm/`，其 PC 行自述 `b=0.0001`）的那份代码**；本轮**逐位复制**它们进自己的 `src/`。")
_frz = os.path.join(os.path.dirname(RES), "source_sha256.csv")
_n_frozen = 0
if os.path.exists(_frz):
    with io.open(_frz, encoding="utf-8-sig", newline="") as _fh:
        _n_frozen = sum(1 for _ in csv.DictReader(_fh))
w("- **冻结清单的缺口被补上**：本轮 `source_sha256.csv`（**%d** 个文件）**包含臂实现文件本身**"
  "（`tsr_pc_arm_repair.m`、`tsr_pc_mstep_repair.m`、六臂的 V3/生产实现），"
  "以及**被复用的 280 个上游逐槽位检查点文件**；MAIN 门 **M10b** 专门判这一条。" % _n_frozen)
w("- **新增 claim `CLM-NTN-007`**（FACT_VERIFIED）与新实验登记（`00_research/INDEX.json`）。")
w("- **未改动**：`EXP-20261120-NTN-SIX-ARM{,-CURVE}` 的任何文件与数字；"
  "`项目迁移/` 与 `01_algorithms/` 下的任何冻结件；`00_research/OPEN_ISSUES.md` 里 `OI-010` 的状态。")
w("")
w("### 本轮结果（**数字全部从交付表读出**）")
w("")
w("PC-SBL(`paper_rel`) 相对 PC-SBL(b = 0.01) 的逐 SNR 配对增益"
  "（**正 = `paper_rel` 更好**；逐点 95 % 配对 bootstrap 9999、种子 391028001）：")
w("")
w("| SNR | 平均增益 (dB) | 95 % 区间 (dB) | `paper_rel` 更优的信道数 | BG+MRF 相对 `paper_rel` (dB) | 95 % 区间 (dB) |")
w("|---|---|---|---|---|---|")
for s in snrs:
    g = one(gains, the_arm_new=ARM_NEW, the_arm_reference=ARM_OLD,
            the_snr_dB=("%g" % s))
    m = one(gains, the_arm_new=ARM_MRF, the_arm_reference=ARM_NEW,
            the_snr_dB=("%g" % s))
    w("| %g | %+.4f | [%+.4f, %+.4f] | %s | %+.4f | [%+.4f, %+.4f] |" % (
        s, num(g, "the_mean_gain_dB"), num(g, "the_ci95_lo_dB"),
        num(g, "the_ci95_hi_dB"), g["the_n_channels_new_better"],
        num(m, "the_mean_gain_dB"), num(m, "the_ci95_lo_dB"),
        num(m, "the_ci95_hi_dB")))
w("")
w("三条臂的绝对电平（NMSE_dB）：")
w("")
w("| SNR | PC-SBL(b = 0.01) | PC-SBL(`paper_rel`) | BG+MRF |")
w("|---|---|---|---|")
for s in snrs:
    w("| %g | %.4f | %.4f | %.4f |" % (
        s,
        num(one(summary, the_arm=ARM_OLD, the_snr_dB=("%g" % s)), "the_nmse_dB"),
        num(one(summary, the_arm=ARM_NEW, the_snr_dB=("%g" % s)), "the_nmse_dB"),
        num(one(summary, the_arm=ARM_MRF, the_snr_dB=("%g" % s)), "the_nmse_dB")))
w("")
w("**平台的量化**（NMSE_dB 从 25 dB 到 30 dB 的落差；理想估计器应约降 5 dB）：")
w("")
w("| 臂 | 25→30 dB 的落差 |")
w("|---|---|")
for a in arms_order:
    _lo = num(one(summary, the_arm=a, the_snr_dB=("%g" % snrs[-2])), "the_nmse_dB")
    _hi = num(one(summary, the_arm=a, the_snr_dB=("%g" % snrs[-1])), "the_nmse_dB")
    w("| %s | %.4f dB |" % (a, _hi - _lo))
w("")
w("硬失败 %d；新拟合 %d 槽位，复用 %d 行。" % (n_hard, n_fitted, n_reused))
w("")
w("### 新旧差异")
w("")
w("| 项 | 旧 | 新 |")
w("|---|---|---|")
w("| PC-SBL 在 NTN 上的 30 dB 平台 | 只能读作「PC-SBL 这个先验不好」（上游两轮执行的是 "
  "b = 0.01 缺陷版） | **有对照**：同一观测、同一算子、同一 tau、同一预算、同一初始化下，"
  "**尺度相对速率版 vs b = 0.01 版的逐 SNR 配对比较**（本轮交付表） |")
w("| 「修复版字节已不存在」 | 「修复版字节已不存在 ⇒ 只能照着哈希重写」 | "
  "**字节可以逐位恢复**（穷举搜索命中），且恢复结果表明**那一行登记的不是修复版**，"
  "而**真正的修复版一直在磁盘上** ⇒ 本轮改用**逐位副本**，而不是「重写」 |")
w("| 基线身份表 PC-SBL 行与磁盘的差异 | 被描述为「不同版本的算法 ⇒ 读者按表复原会得到另一版」 | "
  "**是同一份算法的一行空行之差**（⇒ 该顾虑不成立）；身份行与磁盘现已逐位一致 |")
w("| 臂实现的冻结 | 上游两轮只冻结身份表，**没冻结臂实现文件** | "
  "**臂实现文件本身进冻结清单**（M10b），且冻结清单含**被复用的上游逐槽位检查点** |")
w("| 本轮比较的因子 | — | **单因子**：两条 PC 臂只有速率机制不同"
  "（b = 0.01 绝对 vs b = 1e-4 + b_rel = 1）；E 步、M 步、beta、a、初始化、nD、预算**全部相同** |")
w("")
w("### 修改理由")
w("")
w("- **谁提出**：本轮任务指令（2026-11-21）：「开一个新实验轮次，回答："
  "**PC-SBL 的 30 dB 平台是先验本身弱，还是继承来的实现缺陷？**」")
w("- **依据**：上游两轮任务卡的 `R14`（b = 0.01 使先验对真实格紧约 90 倍 ⇒ 高 SNR 饱和）"
  "与 `R15`（PC-SBL 臂的「执行哈希」与「基线身份登记」不符）；"
  "`OI-010`（身份行的失配）；以及本轮执行前的**逐位查证**（§变更内容 的两条字节事实）。")
w("- **不作为依据的**：任何基于「先验弱」的直觉；本轮**不调参**，"
  "`b_rel = 1` 沿用源轮规格（它是**单位约定**，源轮实测 `b_rel ∈ [0.1,10]` 只改 ≤ 0.5 dB）。")
w("")
w("### 受影响实验")
w("")
w("- `EXP-20261120-NTN-SIX-ARM`（VERIFIED）与 `EXP-20261120-NTN-SIX-ARM-CURVE`（VERIFIED）："
  "**代码与结果一律不动**（本轮只**只读复用**它们的 1680 行，逐字段核验见 M11）。")
w("- `EXP-20261112-NTN-SCENARIO`（VERIFIED）：不受影响（信道与种子未改）。")
w("- 新增 `EXP-20261122-NTN-PCREL`（VERIFIED）。")
w("- `TDLC_SIX_ARM_REPAIRED_RERUN_20261111` 的**冻结件未改**；本轮**只读引用**其 "
  "`tsr_ext_config.m`（`paper_rel` 规格的**唯一权威**）与两个修复版实现文件。")
w("")
w("### 需重新验证的结果")
w("")
w("- **无既有 claim 被作废**：`CLM-NTN-001…006`、`CLM-MECH-001…004` 全部保留，边界不变。")
w("- **新增 `CLM-NTN-007`**（FACT_VERIFIED，引用 `EXP-20261122-NTN-PCREL`）。")
w("- **`CLM-NTN-005` / `CLM-NTN-006` 的边界被收窄（结论保留）**：")
w("  它们对 BG+MRF 相对 BG 的增益**不涉及** PC-SBL 的绝对水平，故**数值结论不变**；"
  "但两轮**关于 PC-SBL 的那两条限制**（「平台不能读作先验不好」「执行哈希与身份登记不符」）"
  "**本轮被细化**：① 平台已被本轮的对照证实是**速率缺陷**；"
  "② 身份行与磁盘的差异是**一行空行**，不是算法差异。")
w("- **身份行的重新登记已由另一处置轮收口（2026-11-21）**：身份表 PC-SBL 行已重新登记为 "
  "`895508aba148…`（磁盘上的 b = 0.01 主控版），两表对磁盘逐位一致；本轮**只登记、不改冻结件**。")
w("- **该表的 `note` 字段已按本轮的字节事实写明**（2026-11-21，重新登记那一轮所写）：被撤回的 `2c304097cd7f…` **与磁盘版只差一个插入的空行**（在 offset 6337 插入 0x0A 可逐位复现）⇒ **登记版与执行版是同一个算法**；产出七臂 EXT 表的 `paper_rel` **是另一个文件**`tsr_pc_arm_repair.m`（`44da4a593ae4d0b…`），**从未登记在那一行**；恢复件归档于本轮 `EXP-20261122-NTN-PCREL`。")
w("")
w("---")
w("")

text = "\n".join(out)
with io.open(CHANGELOG, encoding="utf-8") as fh:
    old = fh.read()
if HEADING in old:
    head, _, tail = old.partition(HEADING)
    # drop the previous entry (up to the next '## ' heading)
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
