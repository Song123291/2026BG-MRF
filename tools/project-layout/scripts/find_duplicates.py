#!/usr/bin/env python3
"""Find byte-identical duplicate files under given sub-trees.

Files are grouped by size first and hashed only within a size group, so
this stays affordable on a large tree.  The point is to answer "which
copies are redundant", not to list every match.

    python find_duplicates.py --root <dir> [--min-kb 200] [--sub 00_research ...]
"""

from __future__ import annotations

import argparse
import collections
import csv
import hashlib
import os
import sys
from pathlib import Path

CHUNK = 1 << 20


def sha256_of(p: Path):
    h = hashlib.sha256()
    with p.open("rb") as fh:
        for chunk in iter(lambda: fh.read(CHUNK), b""):
            h.update(chunk)
    return h.hexdigest()


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--root", required=True)
    ap.add_argument("--min-kb", type=int, default=200)
    ap.add_argument("--sub", nargs="*", default=None)
    ap.add_argument("--top", type=int, default=15)
    ap.add_argument("--csv", default=None, help="write the full duplicate report here")
    args = ap.parse_args()

    root = Path(args.root).resolve()
    subs = args.sub or ["00_research", "01_algorithms", "02_channels", "03_data",
                        "04_experiments", "05_results", "06_references",
                        "07_documents", "08_tools", "90_archive", "99_quarantine"]
    floor = args.min_kb * 1024

    by_size = collections.defaultdict(list)
    for s in subs:
        base = root / s
        if not base.is_dir():
            continue
        for dp, dn, fn in os.walk(base):
            for f in fn:
                p = Path(dp) / f
                try:
                    st = p.stat()
                except OSError:
                    continue
                if st.st_size < floor:
                    continue
                by_size[st.st_size].append(p)

    groups = collections.defaultdict(list)
    for size, paths in by_size.items():
        if len(paths) < 2:
            continue
        for p in paths:
            try:
                groups[(size, sha256_of(p))].append(p)
            except OSError:
                pass

    dups = [(k, v) for k, v in groups.items() if len(v) > 1]
    waste = sum(k[0] * (len(v) - 1) for k, v in dups)
    scanned = sum(len(v) for v in by_size.values())
    print("files >= %d KB scanned : %d" % (args.min_kb, scanned))
    print("duplicate groups         : %d" % len(dups))
    print("redundant bytes         : %.1f MB" % (waste / 1e6))
    if args.csv:
        out = Path(args.csv)
        out.parent.mkdir(parents=True, exist_ok=True)
        with out.open("w", newline="", encoding="utf-8-sig") as fh:
            w = csv.writer(fh)
            w.writerow(["sha256", "bytes", "copies", "redundant_bytes", "paths"])
            for (size, h), v in sorted(dups, key=lambda x: -x[0][0] * (len(x[1]) - 1)):
                w.writerow([h, size, len(v), size * (len(v) - 1),
                            " | ".join(str(p.relative_to(root)) for p in v)])
        print("report written          : %s" % out)
    print()
    for (size, _h), v in sorted(dups, key=lambda x: -x[0][0] * (len(x[1]) - 1))[:args.top]:
        print("%.2f MB x %d" % (size / 1e6, len(v)))
        for p in v:
            print("     %s" % p.relative_to(root))
    return 0


if __name__ == "__main__":
    sys.exit(main())
