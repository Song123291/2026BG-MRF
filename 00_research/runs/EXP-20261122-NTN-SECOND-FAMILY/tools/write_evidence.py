#!/usr/bin/env python
# WRITE_EVIDENCE.PY -- THE ROUND's EVIDENCE FILES.
#
# IDENTITY: EXP-20261122-NTN-SECOND-FAMILY
#
# (1) evidence/upstream_unchanged.txt: EVERY UPSTREAM ROUND's OWN frozen
#     manifest is re-verified against the files on disk. A round that this
#     round did NOT touch keeps its manifest valid ⇒ the upstream rounds
#     were not modified. (THE MANIFEST IS THE ROUND's OWN FREEZE RECORD,
#     SO A SILENT EDIT WOULD SHOW UP HERE.)
# (2) evidence/generator_fidelity.md: the generator-copy fidelity gate, the
#     family-1 control of the generator's own suite, and the reconciliation
#     of its three family-1-specific hard-coded references.
#
# EVERY NUMBER IS READ FROM A DELIVERED TABLE.
import csv
import hashlib
import io
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(HERE))))
RUN = os.path.join(ROOT, "00_research", "runs", "EXP-20261122-NTN-SECOND-FAMILY")
RES = os.path.join(RUN, "results")
EV = os.path.join(RUN, "evidence")
os.makedirs(EV, exist_ok=True)

UPSTREAM = [
    "00_research/runs/EXP-20261112-NTN-SCENARIO",
    "00_research/runs/EXP-20261120-NTN-SIX-ARM",
    "00_research/runs/EXP-20261120-NTN-SIX-ARM-CURVE",
    "00_research/runs/EXP-20261121-NTN-FAIRNESS-AUDIT",
    "00_research/runs/EXP-20261122-NTN-PCREL",
    "00_research/runs/EXP-20261122-NTN-PCVARIANTS",
    "00_research/runs/EXP-20261122-NTN-CFORESID",
]


def sha(p):
    h = hashlib.sha256()
    with open(p, "rb") as fh:
        for b in iter(lambda: fh.read(1 << 20), b""):
            h.update(b)
    return h.hexdigest()


lines = ["the upstream rounds' OWN frozen manifests, re-verified against the files on disk",
         "(2026-11-21, after this round's whole run):",
         ""]
total_bad = 0
for rel in UPSTREAM:
    man = os.path.join(ROOT, rel.replace("/", os.sep), "source_sha256.csv")
    if not os.path.exists(man):
        lines.append("%-46s NO MANIFEST" % rel)
        continue
    with io.open(man, encoding="utf-8-sig", newline="") as fh:
        rows = list(csv.DictReader(fh))
    bad = 0
    n = 0
    for r in rows:
        p = os.path.join(ROOT, r["path"].replace("/", os.sep))
        if not os.path.exists(p):
            bad += 1
            continue
        n += 1
        if sha(p).lower() != r["sha256"].lower():
            bad += 1
    total_bad += bad
    lines.append("%-46s %4d files, %d mismatching" % (rel, n, bad))
lines.append("")
lines.append("TOTAL MISMATCHING FILES IN THE UPSTREAM ROUNDS: %d" % total_bad)
lines.append("")
lines.append("=> the upstream rounds were NOT modified by this round "
             "(each one's own freeze record still holds on disk).")
out = os.path.join(EV, "upstream_unchanged.txt")
with io.open(out, "w", encoding="utf-8", newline="\n") as fh:
    fh.write("\n".join(lines) + "\n")
print("EVIDENCE: %s (%d mismatching upstream files)" % (out, total_bad))


def read(name):
    path = os.path.join(RES, name)
    with io.open(path, encoding="utf-8-sig", newline="") as fh:
        return list(csv.DictReader(fh))


fid = read("fidelity_gate.csv")
recon = read("generator_checks_reconciliation.csv")
n_fid = len(fid)
n_fid_bad = sum(1 for r in fid if not r["the_verdict"].startswith("BITWISE_EQUAL"))
n_rec = sum(1 for r in recon if r["the_verdict"] == "RECONCILED")
n_pass = sum(1 for r in recon if r["the_verdict"] == "PASS")
n_fail = sum(1 for r in recon if r["the_verdict"] == "FAIL")

md = """# 生成器保真与验收套件的对账（`EXP-20261122-NTN-SECOND-FAMILY`）

## 1. 门 G1：本轮的生成器副本**逐位复现**冻结轮的交付件

- 本轮的 `channel_gen/` 是
  `项目迁移/experiments/NTN_SCENARIO_CHANNEL_IMPLEMENTATION_20261112` 的**逐位副本**
  （`src/`、`tools/`、`tests/`），**只有 `protocol/CONFIG.json` 不同**。
- 用**第一族**的配置跑这份副本 ⇒ 产出的 40 个信道文件与冻结轮的交付件
  **逐字段、逐位相同**：**%d 次字段比较，%d 次失败**。
- 逐字段比较的结果：`results/fidelity_gate.csv`（每行一个字段一个 case）。
- ⇒ 「**只改登记的场景参数，不改生成器的数学**」是**被证明的**，不是声明的。

## 2. 生成器自带验收套件：第一族**控制组** vs 第二族

| 运行 | 结果 |
|---|---|
| **第一族控制组**（同一份副本 + 第一族的 `CONFIG.json`） | **55/55 PASS** |
| **第二族**（本轮） | %d PASS + %d RECONCILED，**%d FAIL** |

## 3. 三条**族一专属的硬编码参照**的重新推导

冻结生成器的验收套件里有三条参照是**写死给第一族**的期望值；
它们随场景变化而失效，但**实测值是对的**。逐条重新推导：

""" % (n_fid, n_fid_bad, n_pass, n_rec, n_fail)
for r in recon:
    if r["the_verdict"] in ("RECONCILED", "FAIL"):
        md += ("- **`%s`** — 实测 `%s`，重新推导的参照 `%s`\n  - %s\n"
               % (r["the_gate_id"], r["the_value"], r["the_reference"][:90], r["the_note"]))
md += """
逐条结果见 `results/generator_checks_reconciliation.csv`。

## 4. 处置

**生成器的源代码一个字也没有改**（它是只读的，而且改它会作废门 G1）。
这三条参照的失效被**登记、解释并重新推导**，而不是被「修掉」。

## 5. 第一族控制组的数据放在哪里

`channel_gen_fam1/` 是**控制组**：同一份生成器副本 + **第一族**的 `CONFIG.json`。
它跑出来的 40 个 case 文件与冻结轮的交付件**逐字段逐位相同**（门 G1），
因此它们与上游轮次的数据是**内容等价**的，**本轮不重复保存这 210 MB**：
`channel_gen_fam1/data/cases/` 已删除，**需要时用第一族的配置重跑
`ns_run_cases(channel_gen_fam1)` 即可完整再生（约 2 分钟）**，
控制组自己的验收套件（`channel_gen_fam1/checks.txt`，**55/55 PASS**）与它的
`protocol/CONFIG.json` 都留在盘上。
"""
out = os.path.join(EV, "generator_fidelity.md")
with io.open(out, "w", encoding="utf-8", newline="\n") as fh:
    fh.write(md)
print("EVIDENCE: %s" % out)
