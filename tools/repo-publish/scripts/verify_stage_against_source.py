#!/usr/bin/env python3
"""Check the staging area against the ORIGINAL working tree.

build_stage.py copies files and records the hash of the COPY.  This checks
the copy against the source it came from, so a file that changed in the
working tree after staging is caught before it is published.

    python verify_stage_against_source.py --stage <dir> --source <root>
"""

from __future__ import annotations

import argparse
import csv
import hashlib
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
    ap.add_argument("--stage", required=True)
    ap.add_argument("--source", required=True)
    args = ap.parse_args()
    stage = Path(args.stage).resolve()
    source = Path(args.source).resolve()

    rows = list(csv.DictReader((stage / "UPLOAD_MANIFEST.csv").open(encoding="utf-8-sig")))
    same = differ = gone = 0
    bad = []
    for r in rows:
        src_rel = r["source_path"].replace("\\", "/")
        if src_rel.startswith("(authored") or not src_rel:
            continue
        src = source / src_rel.replace("/", "\\")
        dst = stage / r["staged_path"].replace("/", "\\")
        if not src.is_file():
            gone += 1
            bad.append(("SOURCE_MISSING", src_rel))
            continue
        if sha256_of(src) != sha256_of(dst):
            differ += 1
            bad.append(("DIFFERS", src_rel))
        else:
            same += 1

    print("staged copies compared to source : %d" % (same + differ + gone))
    print("byte-identical to source          : %d" % same)
    print("differs from source               : %d" % differ)
    print("source no longer present          : %d" % gone)
    for kind, rel in bad[:20]:
        print("   %-16s %s" % (kind, rel))
    ok = differ == 0 and gone == 0
    print("VERDICT: %s" % ("PASS" if ok else "FAIL"))
    return 0 if ok else 1


if __name__ == "__main__":
    sys.exit(main())
