#!/usr/bin/env python3
"""Fast exclusion summary: classify the whole tree WITHOUT hashing.

Same rules as upload_rules, no file contents read.  Produces the audit
table that says, for the whole working tree, what was excluded and why.

    python exclusion_summary.py --root <dir> --csv <file>
"""

from __future__ import annotations

import argparse
import collections
import csv
import io
import os
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import upload_rules as R  # noqa: E402


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--root", required=True)
    ap.add_argument("--csv", required=True)
    args = ap.parse_args()
    root = Path(args.root).resolve()

    counts = collections.Counter()
    byts = collections.Counter()
    by_top = collections.Counter()
    top_byts = collections.Counter()
    n = 0
    total = 0
    for dp, dn, fn in os.walk(root):
        d = Path(dp)
        dn[:] = [x for x in dn if not R.is_reparse(d / x) and x != ".upload-work"]
        for f in fn:
            p = d / f
            try:
                size = p.stat().st_size
            except OSError:
                continue
            rel = str(p.relative_to(root)).replace("\\", "/")
            decision, cat, reason = R.classify(rel, size, root)
            key = (decision, cat, reason)
            counts[key] += 1
            byts[key] += size
            top = rel.split("/")[0]
            by_top[(decision, top)] += 1
            top_byts[(decision, top)] += size
            total += size
            n += 1

    out = Path(args.csv)
    out.parent.mkdir(parents=True, exist_ok=True)
    with out.open("w", newline="", encoding="utf-8-sig") as fh:
        w = csv.writer(fh)
        w.writerow(["scope", "decision", "decision_class", "reason", "files", "bytes"])
        for key, c in counts.most_common():
            w.writerow(["rule", key[0], key[1], key[2], c, byts[key]])
        for (decision, top), c in sorted(by_top.items(), key=lambda kv: -top_byts[kv[0]]):
            w.writerow(["top_dir", decision, top, "", c, top_byts[(decision, top)]])

    print("files scanned : %d   total %.1f MB" % (n, total / 1e6))
    print()
    print("%-14s %-16s %8s %12s  %s" % ("DECISION", "CLASS", "FILES", "MB", "REASON"))
    for key, c in counts.most_common():
        print("%-14s %-16s %8d %12.1f  %s" % (key[0], key[1], c, byts[key] / 1e6, key[2][:44]))
    print()
    allowed = sum(c for k, c in counts.items() if k[0] == "ALLOW")
    allowed_b = sum(byts[k] for k in counts if k[0] == "ALLOW")
    lfs = sum(c for k, c in counts.items() if k[0] == "LFS_CANDIDATE")
    print("ALLOW          : %d files  %.1f MB" % (allowed, allowed_b / 1e6))
    print("LFS_CANDIDATE  : %d files (over the 5 MB plain-Git ceiling)" % lfs)
    print("DENY           : %d files" % sum(c for k, c in counts.items() if k[0] == "DENY"))
    print("summary        : %s" % out)
    return 0


if __name__ == "__main__":
    sys.exit(main())
