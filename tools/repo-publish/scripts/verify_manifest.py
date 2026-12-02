#!/usr/bin/env python3
"""Verify a directory against an UPLOAD_MANIFEST.csv.

Used twice: on the staging area before pushing, and on a fresh clone after
pushing.  Compares the file set AND every SHA-256, so a truncated upload,
a line-ending rewrite, or a missing file is caught.

    python verify_manifest.py --dir <dir> --manifest <csv>
"""

from __future__ import annotations

import argparse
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
    ap.add_argument("--dir", required=True)
    ap.add_argument("--manifest", required=True)
    ap.add_argument("--quiet", action="store_true")
    args = ap.parse_args()
    base = Path(args.dir).resolve()
    man = Path(args.manifest).resolve()

    rows = list(csv.DictReader(man.open(encoding="utf-8-sig")))
    expected = {r["staged_path"].replace("\\", "/"): r["sha256"] for r in rows}
    # a manifest cannot contain its own hash; that entry is checked for
    # presence only
    unhashed = {k for k, v in expected.items() if not v}

    present = set()
    for dp, dn, fn in os.walk(base):
        dn[:] = [d for d in dn if d not in (".git", "_work")]
        for f in fn:
            p = Path(dp) / f
            present.add(str(p.relative_to(base)).replace("\\", "/"))

    missing = sorted(set(expected) - present)
    extra = sorted(present - set(expected))
    mismatched = []
    checked = 0
    for rel in sorted(set(expected) & present):
        if rel in unhashed:
            checked += 1
            continue
        got = sha256_of(base / rel.replace("/", os.sep))
        checked += 1
        if got != expected[rel]:
            mismatched.append(rel)

    total_bytes = sum((base / r.replace("/", os.sep)).stat().st_size
                      for r in set(expected) & present)
    if not args.quiet:
        print("manifest entries      : %d" % len(expected))
        print("files present         : %d" % len(present))
        print("hashes verified       : %d" % (checked - len(mismatched)))
        print("total bytes (matched) : %.1f MB" % (total_bytes / 1e6))
        print("MISSING               : %d" % len(missing))
        for m in missing[:20]:
            print("    - %s" % m)
        print("UNEXPECTED (extra)    : %d" % len(extra))
        for e in extra[:20]:
            print("    + %s" % e)
        print("HASH MISMATCH         : %d" % len(mismatched))
        for m in mismatched[:20]:
            print("    ! %s" % m)

    ok = not missing and not extra and not mismatched
    print("VERDICT: %s" % ("PASS" if ok else "FAIL"))
    return 0 if ok else 1


if __name__ == "__main__":
    sys.exit(main())
