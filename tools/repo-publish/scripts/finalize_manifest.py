#!/usr/bin/env python3
"""Fold the repository scaffolding into UPLOAD_MANIFEST.csv.

The manifest is produced by build_stage.py from the working tree, but the
repository scaffolding (.gitignore, README.md, the policy, the scan summary)
is authored afterwards.  This adds whatever is in the staging area but not
yet in the manifest, so the manifest covers EXACTLY what is committed and a
fresh clone can be compared file by file.

The manifest cannot contain its own hash, so its own row is recorded with an
empty sha256 and verify_manifest.py skips it.

    python finalize_manifest.py --stage <dir>
"""

from __future__ import annotations

import argparse
import csv
import hashlib
import os
import sys
import time
from pathlib import Path

CHUNK = 1 << 20
SELF = "UPLOAD_MANIFEST.csv"


def sha256_of(p: Path):
    h = hashlib.sha256()
    with p.open("rb") as fh:
        for chunk in iter(lambda: fh.read(CHUNK), b""):
            h.update(chunk)
    return h.hexdigest()


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--stage", required=True)
    args = ap.parse_args()
    stage = Path(args.stage).resolve()
    man = stage / SELF

    rows = list(csv.DictReader(man.open(encoding="utf-8-sig")))
    have = {r["staged_path"].replace("\\", "/") for r in rows}

    added = []
    refreshed = []
    for dp, dn, fn in os.walk(stage):
        dn[:] = [d for d in dn if d not in (".git", "_work")]
        for f in fn:
            p = Path(dp) / f
            rel = str(p.relative_to(stage)).replace("\\", "/")
            if rel == SELF:
                continue
            digest = sha256_of(p)
            if rel in have:
                # a file already in the manifest may have been edited after
                # it was staged -- refresh its hash rather than trusting the
                # stale value
                for r in rows:
                    if r["staged_path"].replace("\\", "/") == rel and r["sha256"] != digest:
                        refreshed.append([rel, r["sha256"], digest])
                        r["sha256"] = digest
                        r["bytes"] = str(p.stat().st_size)
                continue
            added.append([rel, p.stat().st_size, digest, "(authored in staging)"])
            have.add(rel)

    for r in rows:
        if r["staged_path"].replace("\\", "/") == SELF:
            r["sha256"] = ""
            r["bytes"] = str((stage / SELF).stat().st_size)

    # The manifest cannot contain its own hash, but it MUST contain its own
    # row -- verify_manifest.py treats the file as "unexpected" when the
    # manifest does not list it.  build_stage.py never writes that row, so
    # it is created here (an empty sha256 means "presence only").
    if SELF not in have:
        rows.append({"staged_path": SELF, "bytes": "0", "sha256": "",
                     "source_path": "(authored in staging)", "staged_at": ""})

    stamp = time.strftime("%Y-%m-%d %H:%M:%S")
    out = rows + [dict(zip(["staged_path", "bytes", "sha256", "source_path"], a),
                       **{"staged_at": stamp}) for a in added]
    out.sort(key=lambda r: r["staged_path"])
    for r in out:
        if not r.get("staged_at"):
            r["staged_at"] = stamp

    def write(rows_out):
        with man.open("w", newline="", encoding="utf-8-sig") as fh:
            w = csv.DictWriter(fh, fieldnames=["staged_path", "bytes", "sha256",
                                               "source_path", "staged_at"])
            w.writeheader()
            for r in rows_out:
                w.writerow(r)

    # The self row records the size of the file it lives in, and writing the
    # row changes that size.  Iterate to a fixed point (the digit count
    # settles after one round).
    write(out)
    for _ in range(5):
        size = man.stat().st_size
        for r in out:
            if r["staged_path"] == SELF:
                r["bytes"] = str(size)
        write(out)
        if man.stat().st_size == size:
            break

    print("manifest entries : %d  (added %d, refreshed %d)" % (len(out), len(added), len(refreshed)))
    for a in added:
        print("   + %s" % a[0])
    for r in refreshed:
        print("   ~ %s  (%s -> %s)" % (r[0], r[1][:12], r[2][:12]))
    print("self row         : %s  %d bytes" % (SELF, man.stat().st_size))
    print("total bytes       : %.1f MB" % (sum(int(r["bytes"]) for r in out) / 1e6))
    return 0


if __name__ == "__main__":
    sys.exit(main())
