#!/usr/bin/env python3
"""Re-verify every recorded file hash against what is on disk now.

The rounds store their source identity in CSV manifests whose path column
holds an ABSOLUTE path (e.g. <WORKTREE>\\channel_x\\src\\y.m) together
with the SHA-256 of that file.  After the tree was reorganised those paths
resolve through the compatibility junctions, so the contract must still hold.

Several manifests carry MORE than one path-like column -- for instance
`directory,absolute_path,sha256,bytes`, where `directory` names the
containing folder and `absolute_path` names the file.  Taking the first
absolute path in the line then hashes a DIRECTORY and reports a false
failure.  So the path column is chosen from the header, and only when the
header is unrecognised do we fall back to "the candidate that is a file".

Scope rule, unchanged on purpose: only rows carrying an ABSOLUTE path are
records.  Relative-path manifests are a separate scope (see --scope-note).

    python verify_contracts.py --root <dir> [--csv <report>]

Verdicts
    PASS            hash matches
    HASH_MISMATCH   file present, hash differs      (failure)
    MISSING         file absent                      (failure)
    UNREADABLE      file present, cannot be read     (failure)
    NOT_A_FILE      the selected path is a directory (not a failure; the
                    path column was a context column)
"""

from __future__ import annotations

import argparse
import csv
import hashlib
import io
import os
import re
import sys
from pathlib import Path

REPARSE = 0x400
MANIFEST_NAMES = ("source_sha256.csv", "FROZEN_SHA256.csv", "SHA256_PKG.csv",
                  "SHA256_R2.csv", "SHA256_R3.csv", "source_sha256_R2.csv")
HASH_RE = re.compile(r"\b([0-9a-fA-F]{64})\b")
# The row is already split into CSV fields, so a COMMA is legal inside a
# path (C:\...\a,b\src\f.m).  Only a semicolon or a quote ends it.
ABS_PATH_RE = re.compile(r"[A-Za-z]:[\\/][^;\"]*")

# header names that may carry the path of the hashed FILE, best first
PATH_COLUMN_PREFERENCE = [
    "absolute_path", "path", "file_path", "resolved_path", "registered_path",
    "the_resolved_path", "relpath", "relative_path", "source_file",
    "input_file", "frozen_file", "script", "file",
]
# header names that may carry the EXPECTED hash, best first
HASH_COLUMN_PREFERENCE = [
    "sha256", "the_sha256", "expected_sha256", "registered_sha256",
    "sha256_before", "artifact_sha256", "hash", "sha256_expected",
]


def is_reparse(p: Path) -> bool:
    try:
        return bool(getattr(p.lstat(), "st_file_attributes", 0) & REPARSE)
    except OSError:
        return False


def norm_header(name: str) -> str:
    return name.replace("﻿", "").strip().strip('"').lower()


def split_row(line: str):
    """Parse one CSV line into fields, tolerating quoted commas."""
    try:
        row = next(csv.reader(io.StringIO(line)))
    except Exception:
        return [line]
    return [c.strip().strip('"') for c in row]


def abs_candidates(fields):
    """Every absolute path appearing in the row, in order."""
    out = []
    for f in fields:
        m = ABS_PATH_RE.search(f)
        if m:
            out.append(m.group(0).strip().strip('"'))
    return out


def header_columns(header_fields):
    """Map normalised header names to column index."""
    return {norm_header(h): i for i, h in enumerate(header_fields) if h}


def pick_path(fields, cols, root: Path):
    """Return the path of the FILE this row describes.

    Header first: the preferred path column that actually holds an absolute
    path wins.  Without a usable header, fall back to the candidate that is
    an existing file -- a directory column must never win.
    """
    cands = abs_candidates(fields)
    if not cands:
        return None, "no_absolute_path"

    if cols:
        for name in PATH_COLUMN_PREFERENCE:
            idx = cols.get(name)
            if idx is None or idx >= len(fields):
                continue
            hit = ABS_PATH_RE.search(fields[idx])
            if hit:
                return hit.group(0).strip().strip('"'), "header:%s" % name

    # no usable header: prefer a candidate that is an existing file
    for c in cands:
        if Path(c).is_file():
            return c, "fallback:existing_file"
    for c in cands:
        if Path(c).exists():
            return c, "fallback:existing_dir"
    return cands[0], "fallback:first"


def pick_hash(fields, cols, line: str):
    if cols:
        for name in HASH_COLUMN_PREFERENCE:
            idx = cols.get(name)
            if idx is None or idx >= len(fields):
                continue
            m = HASH_RE.search(fields[idx])
            if m:
                return m.group(1).lower()
    m = HASH_RE.search(line)
    return m.group(1).lower() if m else None


def sha256_of(p: Path):
    h = hashlib.sha256()
    try:
        with p.open("rb") as fh:
            for chunk in iter(lambda: fh.read(1 << 20), b""):
                h.update(chunk)
    except OSError as e:
        return None, str(e)
    return h.hexdigest(), ""


def find_manifests(root: Path):
    for dp, dn, fn in os.walk(root):
        d = Path(dp)
        # do not descend into junctions/hard links: the same manifest is
        # reachable both at its new home and through the old compatibility
        # link, and counting it twice would inflate the totals
        dn[:] = [x for x in dn
                 if not x.startswith(".")
                 and x != ".reorg"
                 and not is_reparse(d / x)]
        for f in fn:
            if f in MANIFEST_NAMES or ("sha256" in f.lower() and f.lower().endswith(".csv")):
                yield d / f


def looks_like_header(fields) -> bool:
    """A header row names its columns; data rows do not."""
    if len(fields) < 2:
        return False
    known = set(PATH_COLUMN_PREFERENCE) | set(HASH_COLUMN_PREFERENCE)
    return any(norm_header(f) in known for f in fields)


def load_alias_map(root: Path):
    """Load old-absolute-path -> new-real-path aliases.

    Directory reorganisations may move files away from paths frozen in old
    manifests.  We never fake those paths with junctions; instead the verifier
    resolves them through a checked-in alias table.  The manifests themselves
    stay untouched.
    """
    aliases = {}
    ap = root / "00_research" / "layout" / "contract_path_alias_map.csv"
    if not ap.exists():
        return aliases
    try:
        with ap.open("r", encoding="utf-8-sig", newline="") as fh:
            for row in csv.DictReader(fh):
                old = (row.get("old_path") or "").strip()
                new = (row.get("new_path") or "").strip()
                if old and new:
                    aliases[old.replace("/", "\\")] = new
    except OSError:
        pass
    return aliases


def resolve_alias(raw: str, aliases: dict):
    norm = raw.replace("/", "\\")
    if norm in aliases:
        return aliases[norm]
    # longest-prefix alias for moved directories
    best = None
    for old, new in aliases.items():
        if norm.startswith(old.rstrip("\\") + "\\"):
            if best is None or len(old) > len(best[0]):
                best = (old, new)
    if best:
        return best[1] + norm[len(best[0]):]
    return raw


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--root", required=True)
    ap.add_argument("--csv", default=None)
    args = ap.parse_args()
    root = Path(args.root).resolve()
    aliases = load_alias_map(root)

    total = ok = failed = notafile = 0
    rows = []
    for mf in find_manifests(root):
        try:
            text = mf.read_text(encoding="utf-8-sig", errors="replace")
        except OSError:
            continue
        lines = text.splitlines()
        cols = {}
        for line in lines:
            if "," not in line and ";" not in line:
                continue
            fields = split_row(line)
            if not cols:
                if looks_like_header(fields):
                    cols = header_columns(fields)
                    continue
                # no header: treat as data with no column map
            want = pick_hash(fields, cols, line)
            if not want:
                continue
            raw, how = pick_path(fields, cols, root)
            if raw is None:
                continue
            resolved_raw = resolve_alias(raw, aliases)
            total += 1
            p = Path(resolved_raw)
            if not p.is_absolute():
                p = root / raw
            if not p.exists():
                alt = Path(resolved_raw.replace("\\", "/"))
                if not alt.exists():
                    failed += 1
                    rows.append([str(mf.relative_to(root)), raw, want, "MISSING", "", how])
                    continue
                p = alt
            if p.is_dir():
                notafile += 1
                rows.append([str(mf.relative_to(root)), raw, want, "NOT_A_FILE", "", how])
                continue
            got, err = sha256_of(p)
            if got is None:
                failed += 1
                rows.append([str(mf.relative_to(root)), raw, want, "UNREADABLE", err, how])
            elif got == want:
                ok += 1
                rows.append([str(mf.relative_to(root)), raw, want, "PASS", "", how])
            else:
                failed += 1
                rows.append([str(mf.relative_to(root)), raw, want, "HASH_MISMATCH", got, how])

    print("manifest rows checked : %d" % total)
    print("PASS                  : %d" % ok)
    print("FAIL                  : %d" % failed)
    print("NOT_A_FILE (context column, not a contract): %d" % notafile)
    kinds = {}
    for r in rows:
        kinds[r[3]] = kinds.get(r[3], 0) + 1
    for k in ("MISSING", "HASH_MISMATCH", "UNREADABLE", "NOT_A_FILE"):
        if kinds.get(k):
            print("   %-16s %d" % (k, kinds[k]))
    for r in rows:
        if r[3] not in ("PASS",):
            print("   %-18s %s" % (r[3], r[1]))
    if args.csv:
        out = Path(args.csv)
        out.parent.mkdir(parents=True, exist_ok=True)
        with out.open("w", newline="", encoding="utf-8-sig") as fh:
            w = csv.writer(fh)
            w.writerow(["manifest", "recorded_path", "expected_sha256", "verdict", "actual", "path_source"])
            w.writerows(rows)
        print("report: %s" % out)
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main())
