#!/usr/bin/env python3
"""Compare the algorithm package copies and decide which is the current one.

Answers three questions with evidence:
  1. which zip matches the live unpacked directory (file by file, SHA-256);
  2. which manifest (MANIFEST_SHA256.csv) each zip satisfies;
  3. what changed between the two zips.

    python compare_packages.py --root <dir> [--manifest <csv>]
"""

from __future__ import annotations

import argparse
import csv
import hashlib
import io
import sys
import zipfile
from pathlib import Path

CHUNK = 1 << 20


def sha256_bytes(b: bytes) -> str:
    return hashlib.sha256(b).hexdigest()


def sha256_file(p: Path) -> str:
    h = hashlib.sha256()
    with p.open("rb") as fh:
        while True:
            chunk = fh.read(CHUNK)
            if not chunk:
                break
            h.update(chunk)
    return h.hexdigest()


def read_manifest(p: Path):
    """Return {relpath: sha256} from a MANIFEST_SHA256.csv, tolerating headers."""
    out = {}
    with p.open("r", encoding="utf-8-sig", errors="replace") as fh:
        for row in csv.reader(fh):
            if not row or len(row) < 2:
                continue
            cells = [c.strip() for c in row]
            h = next((c for c in cells if len(c) == 64 and all(ch in "0123456789abcdefABCDEF" for ch in c)), None)
            if not h:
                continue
            path = next((c for c in cells if c != h and not c.isdigit()), None)
            if path:
                out[path.replace("\\", "/").lstrip("./")] = h.lower()
    return out


def zip_index(zf: zipfile.ZipFile):
    """{relpath_after_root: (sha256, size)}"""
    names = [n for n in zf.namelist() if not n.endswith("/")]
    if not names:
        return {}
    root = names[0].split("/")[0]
    out = {}
    for n in names:
        rel = n[len(root) + 1:] if n.startswith(root + "/") else n
        rel = rel.replace("\\", "/")
        with zf.open(n) as fh:
            data = fh.read()
        out[rel] = (sha256_bytes(data), len(data))
    return out


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--root", required=True)
    ap.add_argument("--manifest", default=None)
    args = ap.parse_args()
    root = Path(args.root)

    pkg_dir = root / "BGMRF_ALGO_PACKAGE_20261113"
    manifest_path = Path(args.manifest) if args.manifest else pkg_dir / "MANIFEST_SHA256.csv"
    manifest = read_manifest(manifest_path) if manifest_path.exists() else {}
    print("manifest entries: %d (%s)" % (len(manifest), manifest_path.name))

    # live directory
    live = {}
    for p in sorted(pkg_dir.rglob("*")):
        if p.is_file():
            rel = str(p.relative_to(pkg_dir)).replace("\\", "/")
            live[rel] = (sha256_file(p), p.stat().st_size)
    print("live directory files: %d" % len(live))

    zips = sorted(root.glob("BGMRF_ALGO_PACKAGE_*.zip"))
    for z in zips:
        with zipfile.ZipFile(z) as zf:
            idx = zip_index(zf)
        same = sum(1 for k in live if k in idx and idx[k][0] == live[k][0])
        only_zip = [k for k in idx if k not in live]
        only_live = [k for k in live if k not in idx]
        diff = [k for k in idx if k in live and idx[k][0] != live[k][0]]
        # manifest coverage
        if manifest:
            covered = [k for k in manifest if k in idx and idx[k][0] == manifest[k]]
            violated = [k for k in manifest if k in idx and idx[k][0] != manifest[k]]
            missing = [k for k in manifest if k not in idx]
        else:
            covered = violated = missing = []
        print("\n=== %s (%d files) ===" % (z.name, len(idx)))
        print("  identical to live dir : %d / %d" % (same, len(live)))
        print("  only in zip            : %d  %s" % (len(only_zip), only_zip[:8]))
        print("  only in live dir       : %d  %s" % (len(only_live), only_live[:8]))
        print("  content differs        : %d  %s" % (len(diff), diff[:8]))
        print("  manifest covered       : %d / %d   violated: %d   missing-in-zip: %d"
              % (len(covered), len(manifest), len(violated), len(missing)))
        if violated[:5]:
            print("    violated sample:", violated[:5])
        if missing[:5]:
            print("    missing sample :", missing[:5])

    # what changed between the two zips
    if len(zips) == 2:
        with zipfile.ZipFile(zips[0]) as zf:
            a = zip_index(zf)
        with zipfile.ZipFile(zips[1]) as zf:
            b = zip_index(zf)
        added = sorted(set(b) - set(a))
        removed = sorted(set(a) - set(b))
        changed = sorted(k for k in set(a) & set(b) if a[k][0] != b[k][0])
        print("\n=== %s -> %s ===" % (zips[0].name, zips[1].name))
        print("  added   : %d" % len(added))
        for k in added[:40]:
            print("     +", k)
        print("  removed : %d" % len(removed))
        for k in removed[:40]:
            print("     -", k)
        print("  changed : %d" % len(changed))
        for k in changed[:40]:
            print("     ~", k)
    return 0


if __name__ == "__main__":
    sys.exit(main())
