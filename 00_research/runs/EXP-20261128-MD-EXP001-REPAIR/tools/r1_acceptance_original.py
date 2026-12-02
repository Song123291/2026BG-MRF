"""R1_ACCEPTANCE_ORIGINAL -- extract the P0 AUDIT'S OWN acceptance criteria
into protocol/ACCEPTANCE_ORIGINAL.md, VERBATIM, with their provenance.

THE POINT: the repair plan requires that the ORIGINAL criteria are kept
literally, and that any REVISION is a separate, versioned PROPOSED document
that does not apply retroactively.  Extracting the criteria mechanically from
the P0 report (instead of retyping them) is what makes "verbatim" true.

The source is
    07_documents/MD-EXP-001_P0审核报告与任务卡草案_20261127.md
sections 5.1 - 5.4 (the four experiments' acceptance tables).
"""
import hashlib
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
REPAIR = os.path.dirname(HERE)
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(REPAIR)))
DOCS = os.path.join(ROOT, "07_documents")
P0 = os.path.join(DOCS, "MD-EXP-001_P0审核报告与任务卡草案_20261127.md")


def sha256(path):
    h = hashlib.sha256()
    with open(path, "rb") as f:
        for c in iter(lambda: f.read(1 << 20), b""):
            h.update(c)
    return h.hexdigest()


def main():
    if not os.path.isfile(P0):
        sys.exit("the P0 report is missing: %s" % P0)
    text = open(P0, encoding="utf-8").read()

    # the four acceptance tables: from "### 5.1 E1" to "### 5.5"
    m = re.search(r"(### 5\.1 E1.*?)(?=### 5\.5)", text, re.S)
    if not m:
        sys.exit("the acceptance tables were not found in the P0 report")
    body = m.group(1).rstrip()

    # the budget table, which carries the two RESOURCE gates
    mb = re.search(r"(### 5\.5 预算表.*?)(?=\n---|\n## )", text, re.S)
    budget = mb.group(1).rstrip() if mb else "(the budget table was not found)"

    dest = os.path.join(REPAIR, "protocol", "ACCEPTANCE_ORIGINAL.md")
    with open(dest, "w", encoding="utf-8") as f:
        f.write("# ACCEPTANCE_ORIGINAL -- the P0 AUDIT'S OWN CRITERIA, VERBATIM\n\n")
        f.write("整改轮：`00_research/runs/EXP-20261128-MD-EXP001-REPAIR/`\n")
        f.write("来源：`07_documents/MD-EXP-001_P0审核报告与任务卡草案_20261127.md`\n")
        f.write("来源 SHA-256：`%s`\n" % sha256(P0))
        f.write("提取方式：`tools/r1_acceptance_original.py`（**机器提取，不是重打**）\n\n")
        f.write("**这些是原判据。** 整改轮的 `checks_original.txt` 按它们逐条判决；\n")
        f.write("**一个失败不能被任何辅助证据或诊断性证据抵消。**\n\n")
        f.write("**任何对判据的修改都必须另写成版本化的 PROPOSED 草案（见\n")
        f.write("`protocol/ACCEPTANCE_PROPOSED_v1.md`），状态为 PROPOSED，**不回溯适用于旧结果**。**\n\n")
        f.write("---\n\n")
        f.write("## 原文（逐字）\n\n")
        f.write(body)
        f.write("\n\n---\n\n")
        f.write("## 资源门（原文，逐字）\n\n")
        f.write(budget)
        f.write("\n")
    print("wrote %s" % dest)
    print("  source sha256 %s" % sha256(P0))


if __name__ == "__main__":
    main()
