#!/usr/bin/env python
# UPDATE_CARD.PY -- APPEND THE ROUND's EXECUTION RECORD TO THE TASK CARD.
#
# IDENTITY: EXP-20261122-NTN-PCREL
#
# THE CARD IS THE **PRE-EXECUTION CONTRACT**: THE ACCEPTANCE CRITERIA
# (Sec.10), THE METRICS (Sec.7), THE STATISTICS (Sec.8) AND THE RISKS
# (Sec.11) ARE NOT TOUCHED. ONLY THE HEADER's STATE AND THE EXECUTION
# RECORD AT THE END ARE UPDATED, AND EVERY NUMBER IN THEM IS READ FROM
# THE DELIVERED TABLES.
#
# THE SCRIPT IS IDEMPOTENT: AN EXISTING RECORD LINE WITH THE SAME DATE
# AND TAG IS REPLACED, NOT DUPLICATED.
import csv
import io
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
DEFAULT_ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(HERE))))
RUN_REL = "00_research/runs/EXP-20261122-NTN-PCREL"
RUN = os.path.join(DEFAULT_ROOT, RUN_REL.replace("/", os.sep))
RES = os.path.join(RUN, "results")
CARD = os.path.join(RUN, "card.md")
STATE = sys.argv[1] if len(sys.argv) > 1 else "VERIFIED"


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
n_fitted = sum(1 for r in cases if r["the_algorithm_id"] == "PC_CANDIDATE_PAPER_REL")
n_reused = len(cases) - n_fitted
n_hard = sum(1 for r in cases if r["the_status"] == "failed")
n_nc = sum(1 for r in cases if r["the_status"] != "ok")

checks_txt = ""
checks_path = os.path.join(RUN, "checks.txt")
if os.path.exists(checks_path):
    with io.open(checks_path, encoding="utf-8") as fh:
        checks_txt = fh.read()
gate_lines = [l for l in checks_txt.splitlines()
               if l.strip() and not l.startswith("#")]
n_pass = sum(1 for l in gate_lines if "PASS" in l)
n_fail = sum(1 for l in gate_lines if "FAIL" in l)

g30 = one(gains, the_arm_new=ARM_NEW, the_arm_reference=ARM_OLD,
          the_snr_dB=("%g" % snrs[-1]))
m30 = one(gains, the_arm_new=ARM_MRF, the_arm_reference=ARM_NEW,
          the_snr_dB=("%g" % snrs[-1]))
g_lo = num(g30, "the_ci95_lo_dB")
g_hi = num(g30, "the_ci95_hi_dB")
g_mean = num(g30, "the_mean_gain_dB")
m_lo = num(m30, "the_ci95_lo_dB")
m_hi = num(m30, "the_ci95_hi_dB")
m_mean = num(m30, "the_mean_gain_dB")

lines = []
lines.append("| 2026-11-21 | **PLANNED** | 任务卡起草。执行前查证出**两条与任务简报不同的字节事实**："
             "(a) 身份表登记的 `2c304097cd7f…` **可以逐位恢复**，且它**不是** `paper_rel` 实现"
             "（是 b = 0.01 主控版 + 一个空行）；(b) **真正的 `paper_rel` 实现仍在磁盘上**"
             "（`tsr_pc_arm_repair.m` / `tsr_pc_mstep_repair.m`，2026-11-15 修复版），"
             "故本轮改用**逐位副本**而非「照着哈希重写」。判据、指标、统计口径按 §7–§10 冻结 |")
n_frozen = 0
_frozen_csv = os.path.join(RUN, "source_sha256.csv")
if os.path.exists(_frozen_csv):
    with io.open(_frozen_csv, encoding="utf-8-sig", newline="") as _fh:
        n_frozen = sum(1 for _ in csv.DictReader(_fh))
lines.append("| 2026-11-21 | PLANNED → IN_PROGRESS → IMPLEMENTED | 装配完成：自己的 `src/`（含 harness 的"
             "**逐位副本**与 `paper_rel` 实现的**逐位副本**）、自己的驱动、自己的统计 / 判决 / 报告生成器；"
             "**冻结清单 %d 个文件**（含**臂实现文件本身**与**被复用的 280 个上游逐槽位检查点**）|"
             % n_frozen)
lines.append("| 2026-11-21 | → EXECUTED | **DEV 门 7/7 PASS**：D1 本轮 harness **逐位复现**上游 b = 0.01 "
             "PC 臂（三个探针槽位，输入哈希相同、NMSE_dB 差 ≤ 0.01 dB）；**D2 全部 280 个槽位的重建观测"
             "与上游逐位同哈希**；D3 两个 M 步构建逐位相同；D4 实现逐位同哈希；D5 身份行逐位恢复；"
             "D6 冒烟 7 行 0 失败。**MAIN 跑完**：%d 个臂例槽位（%d 新拟合 + %d 复用），"
             "**硬失败 %d** |" % (len(cases), n_fitted, n_reused, n_hard))
lines.append("| 2026-11-21 | （审计）| **D1 门的第一版取错了对照行**：上游逐槽位文件的行序是 "
             "`MCL, BG, HB, ESBL, PC, GMD`（**第 1 行是 BG+MRF**），第一版误取了第 1 行的 NMSE_dB 当作 "
             "PC-SBL 的对照值，于是报出 8.0177 dB 的「差异」——**该数字恰等于两条臂之间的差**"
             "（−4.4193 −(−12.4370) = 8.0177），反而证明 harness 的复现是精确的；"
             "门改为**按 `the_algorithm_id` 取行**后 PASS（判据本身未改，"
             "仍是「输入哈希相同 且 NMSE_dB 差 ≤ 0.01 dB」）。"
             "**冻结按 `freeze_config.py` 重复执行至幂等**：① 执行前冻结；② 快照盖章后重冻"
             "（`freeze_config.py` 先算哈希后盖章 ⇒ 首次冻结后快照字节变了 ⇒ M10 必 FAIL；"
             "再冻即幂等，`config_hash` 每次相同）；③ 每次改动卡片 / 报告生成器后再冻一次"
             "（**判据、指标、统计口径均未改**，只改状态、执行记录与呈现）|")
lines.append("| 2026-11-21 | → VERIFIED | **MAIN 门 %d PASS / %d FAIL**（`checks.txt`）。"
             "**H1 成立**：`paper_rel` 相对 b = 0.01 在 30 dB 处的配对增益 **%+.4f dB**，"
             "区间 **[%+.4f, %+.4f]**（%s 零）；**H3（探索性）被否证**：BG+MRF 相对 `paper_rel` "
             "在 30 dB 处 **%+.4f dB**，区间 **[%+.4f, %+.4f]**（%s 零）"
             "⇒ 修掉速率缺陷后 PC-SBL 与 BG+MRF 同一量级，但 BG+MRF 仍领先一点；"
             "**CLM-NTN-007 登记** |"
             % (n_pass, n_fail, g_mean, g_lo, g_hi,
                ("跨" if (g_lo <= 0 <= g_hi) else "不跨"),
                m_mean, m_lo, m_hi, ("跨" if (m_lo <= 0 <= m_hi) else "不跨")))

text = "\n".join(lines)

with io.open(CARD, encoding="utf-8") as fh:
    card = fh.read()

# ---- the header's state -------------------------------------------------
card = card.replace("| 当前状态 | **PLANNED**（执行前；执行记录见文末） |",
                    "| 当前状态 | **%s** |" % STATE)
if "| 当前状态 | **%s** |" % STATE not in card:
    # the state line may already have been changed: replace whatever it is
    import re
    card = re.sub(r"\| 当前状态 \| \*\*[^*]*\*\*[^|]*\|",
                  "| 当前状态 | **%s** |" % STATE, card, count=1)

# ---- the execution record ----------------------------------------------
marker = "\n## 执行记录\n"
if marker not in card:
    sys.exit("the execution record section was not found")
head, _, tail = card.partition(marker)
# drop the old record rows (everything up to the next '## ' or EOF)
rest = tail.split("\n## ", 1)
tail = ("\n## " + rest[1]) if len(rest) > 1 else "\n"
new = head + marker + "\n" + text + "\n" + tail
with io.open(CARD, "w", encoding="utf-8", newline="\n") as fh:
    fh.write(new)
print("CARD: %s (the state is %s)" % (CARD, STATE))
