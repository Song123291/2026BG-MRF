#!/usr/bin/env python3
"""Register the historical contract issues, classified but NOT fixed.

The reorganisation did not change any contract verdict.  What remains are
records whose target is gone (historical temporary evidence) or whose
source drifted after the manifest was frozen.  Those are REGISTERED, not
repaired: rewriting an old manifest or fabricating a missing file would
destroy the evidence chain, which is the whole point of the manifest.

    python build_issue_register.py --root <dir>
"""

from __future__ import annotations

import argparse
import csv
import io
import os
import sys
from pathlib import Path

CLASSIFY = {
    "MISSING": ("historical_missing_evidence",
                "目标位于系统临时目录下，属历史临时证据，随临时目录清理而消失；"
                "不得补造文件冒充恢复"),
    "HASH_MISMATCH": ("historical_source_drift",
                      "历史轮次源码在该清单冻结之后发生过变化；"
                      "不改旧清单、不覆盖现有源码"),
}


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--root", required=True)
    args = ap.parse_args()
    root = Path(args.root).resolve()
    layout = root / "00_research" / "layout"

    after = list(csv.DictReader((layout / "contracts_after.csv").open(encoding="utf-8-sig")))
    diff_path = layout / "contract_round_diff.csv"
    newly = set()
    if diff_path.exists():
        for d in csv.DictReader(diff_path.open(encoding="utf-8-sig")):
            if d.get("note") == "newly_checked":
                newly.add((d["manifest"], d["recorded_path"]))

    rows = []
    for r in after:
        verdict = r["verdict"]
        if verdict == "PASS":
            continue
        cls, reason = CLASSIFY.get(verdict, ("unclassified", ""))
        rows.append([r["manifest"], r["recorded_path"], verdict, cls,
                     r["expected_sha256"], r.get("actual", ""), r.get("path_source", ""),
                     "YES" if (r["manifest"], r["recorded_path"]) in newly else "NO",
                     reason])

    out = layout / "historical_contract_issues.csv"
    with out.open("w", newline="", encoding="utf-8-sig") as fh:
        w = csv.writer(fh)
        w.writerow(["manifest", "recorded_path", "verdict", "classification",
                    "expected_sha256", "actual_sha256", "path_source",
                    "first_checked_after_fix", "reason"])
        w.writerows(rows)

    counts = {}
    for r in rows:
        k = (r[2], r[3], r[7])
        counts[k] = counts.get(k, 0) + 1
    print("register: %s" % out)
    for k in sorted(counts):
        print("   %-14s %-28s first_checked=%-3s %d" % (k[0], k[1], k[2], counts[k]))
    print("total issues: %d" % len(rows))
    return 0


if __name__ == "__main__":
    sys.exit(main())
