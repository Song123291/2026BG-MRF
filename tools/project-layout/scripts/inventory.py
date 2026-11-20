#!/usr/bin/env python3
"""Build the read-only inventory of the project tree.

Four products, all CSV, all written under <root>/00_research/inventory/:

    files.csv        one row per file: relpath, bytes, mtime, sha256
    dir_summary.csv  one row per directory: files, bytes, newest mtime
    top_level.csv    one row per top-level entry: kind, files, bytes, mtime
    duplicates.csv   byte-identical groups (sha256 -> paths)

Junctions and symlinks are recorded but never traversed, so the linked
content is not counted twice.  Files larger than --max-hash-mb are listed
with an empty sha256 and a reason, rather than silently dropped.

    python inventory.py [--root <dir>] [--out <dir>] [--max-hash-mb 2048]
"""

from __future__ import annotations

import argparse
import csv
import hashlib
import os
import sys
import time
from collections import defaultdict
from pathlib import Path

REPARSE = 0x400  # FILE_ATTRIBUTE_REPARSE_POINT
CHUNK = 1 << 20


def is_reparse(st) -> bool:
    return bool(getattr(st, "st_file_attributes", 0) & REPARSE)


def walk_files(root: Path):
    """Yield (path, stat) for every real file, never entering a junction."""
    stack = [root]
    while stack:
        d = stack.pop()
        try:
            entries = list(os.scandir(d))
        except (PermissionError, FileNotFoundError, OSError):
            continue
        for e in entries:
            try:
                st = e.stat(follow_symlinks=False)
            except OSError:
                continue
            if is_reparse(st):
                yield Path(e.path), st, "reparse"
                continue
            if e.is_dir(follow_symlinks=False):
                stack.append(Path(e.path))
            elif e.is_file(follow_symlinks=False):
                yield Path(e.path), st, "file"


def sha256_of(p: Path) -> str:
    h = hashlib.sha256()
    with p.open("rb") as fh:
        while True:
            b = fh.read(CHUNK)
            if not b:
                break
            h.update(b)
    return h.hexdigest()


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--root", default=".")
    ap.add_argument("--out", default=None)
    ap.add_argument("--max-hash-mb", type=int, default=2048)
    args = ap.parse_args()

    root = Path(args.root).resolve()
    out = Path(args.out) if args.out else root / "00_research" / "inventory"
    out.mkdir(parents=True, exist_ok=True)
    cap = args.max_hash_mb * 1024 * 1024
    t0 = time.time()

    # ---- pass 1: walk, record metadata, group by size -------------------
    rows = []            # (relpath, bytes, mtime, kind)
    by_size = defaultdict(list)
    reparse = []
    for p, st, kind in walk_files(root):
        rel = str(p.relative_to(root)).replace("\\", "/")
        if kind == "reparse":
            reparse.append((rel, st.st_size))
            continue
        rows.append((rel, st.st_size, st.st_mtime))
        by_size[st.st_size].append(rel)
    print("[inventory] walked %d files, %d reparse points, %.1fs"
          % (len(rows), len(reparse), time.time() - t0), flush=True)

    # ---- pass 2: hash only what can possibly be duplicated ---------------
    dup_candidates = {s for s, lst in by_size.items() if len(lst) > 1 and s > 0}
    hash_map = {}
    skipped = []
    n = 0
    for rel, size, _mtime in rows:
        if size == 0 or size not in dup_candidates:
            continue
        if size > cap:
            skipped.append((rel, size, "too_large"))
            continue
        hash_map[rel] = sha256_of(root / rel)
        n += 1
        if n % 5000 == 0:
            print("[inventory] hashed %d (%d candidates) %.1fs"
                  % (n, len(dup_candidates), time.time() - t0), flush=True)
    print("[inventory] hashed %d candidate files, skipped %d large, %.1fs"
          % (n, len(skipped), time.time() - t0), flush=True)

    # ---- products --------------------------------------------------------
    with (out / "files.csv").open("w", newline="", encoding="utf-8-sig") as fh:
        w = csv.writer(fh)
        w.writerow(["relpath", "bytes", "mtime", "sha256", "hash_note"])
        for rel, size, mtime in sorted(rows):
            h = hash_map.get(rel, "")
            note = "" if h else ("zero_byte" if size == 0 else
                                 ("unique_size" if size not in dup_candidates else "skipped_large"))
            w.writerow([rel, size, time.strftime("%Y-%m-%d %H:%M:%S", time.localtime(mtime)), h, note])
        for rel, size in sorted(reparse):
            w.writerow([rel, size, "", "", "reparse_point_not_traversed"])

    # duplicate groups
    groups = defaultdict(list)
    for rel, h in hash_map.items():
        groups[h].append(rel)
    with (out / "duplicates.csv").open("w", newline="", encoding="utf-8-sig") as fh:
        w = csv.writer(fh)
        w.writerow(["sha256", "bytes", "copies", "paths"])
        sizes = {rel: size for rel, size, _ in rows}
        for h, lst in sorted(groups.items(), key=lambda kv: -sizes[kv[1][0]]):
            if len(lst) < 2:
                continue
            w.writerow([h, sizes[lst[0]], len(lst), " | ".join(sorted(lst))])

    # directory summary
    dsum = defaultdict(lambda: [0, 0, 0.0])
    for rel, size, mtime in rows:
        parts = rel.split("/")
        for i in range(len(parts)):
            d = "/".join(parts[:i])
            rec = dsum[d]
            rec[0] += 1
            rec[1] += size
            rec[2] = max(rec[2], mtime)
    with (out / "dir_summary.csv").open("w", newline="", encoding="utf-8-sig") as fh:
        w = csv.writer(fh)
        w.writerow(["reldir", "files", "bytes", "newest_mtime"])
        for d in sorted(dsum):
            c, b, m = dsum[d]
            w.writerow([d, c, b, time.strftime("%Y-%m-%d %H:%M:%S", time.localtime(m))])

    # top level
    top = defaultdict(lambda: [0, 0, 0.0])
    for rel, size, mtime in rows:
        head = rel.split("/")[0] if "/" in rel else "(root files)"
        rec = top[head]
        rec[0] += 1
        rec[1] += size
        rec[2] = max(rec[2], mtime)
    with (out / "top_level.csv").open("w", newline="", encoding="utf-8-sig") as fh:
        w = csv.writer(fh)
        w.writerow(["entry", "kind", "files", "bytes", "newest_mtime"])
        for e in sorted(os.listdir(root)):
            p = root / e
            isdir = p.is_dir()
            rec = top.get(e if isdir else "(root files)", [0, 0, 0.0])
            kind = "dir"
            if not isdir:
                kind = "file"
            elif p.is_symlink():
                kind = "symlink"
            else:
                try:
                    if is_reparse(p.lstat()):
                        kind = "junction"
                except OSError:
                    pass
            w.writerow([e, kind, rec[0], rec[1],
                        time.strftime("%Y-%m-%d %H:%M:%S", time.localtime(rec[2])) if rec[2] else ""])

    print("[inventory] wrote %s in %.1fs" % (out, time.time() - t0), flush=True)
    print("[inventory] duplicate groups: %d" % sum(1 for v in groups.values() if len(v) > 1), flush=True)
    return 0


if __name__ == "__main__":
    sys.exit(main())
