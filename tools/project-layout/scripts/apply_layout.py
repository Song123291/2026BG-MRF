#!/usr/bin/env python3
"""Apply the layout map: move entries, then leave compatibility junctions.

Two passes, in this order, and the order matters:

  1. SCAN   -- read every text file and record which project-root names are
               referenced by absolute path ("<WORKTREE>\\<name>").
               This decides where a junction is REQUIRED: a frozen SHA
               manifest stores absolute paths, and a script that hardcodes
               its own directory would break if the directory moved without
               a junction. The project's own rule is "build the junction,
               never rewrite the source paths".

  2. APPLY  -- move every row of the map, then create a junction at the old
               path for each moved name that the scan found referenced.

The scan result is cached in refscan.json so the two passes can be run
separately while the tree is being edited.

    python apply_layout.py --root <dir> --map layout_map.csv scan
    python apply_layout.py --root <dir> --map layout_map.csv apply
"""

from __future__ import annotations

import argparse
import csv
import json
import os
import re
import shutil
import subprocess
import sys
from pathlib import Path

REPARSE = 0x400
TEXT_EXT = {".m", ".py", ".ps1", ".sh", ".md", ".txt", ".csv", ".json", ".yaml",
            ".yml", ".cfg", ".ini", ".log", ".html", ".xml", ".bat", ".out",
            ".err", ".fig", ".r", ".conf", ".toml", ".mk"}
MAX_SCAN_BYTES = 4 << 20

ABS_REF = re.compile(r"2026BG\+MRF[/\\]([A-Za-z0-9_.\-一-鿿/\\]+)")


def is_reparse(p: Path) -> bool:
    try:
        return bool(getattr(p.lstat(), "st_file_attributes", 0) & REPARSE)
    except OSError:
        return False


def scan_refs(root: Path):
    """Return the set of path suffixes that appear after the absolute root.

    Every absolute reference in the project looks like
    "<WORKTREE>\\<suffix>"; the suffix is what actually identifies a
    location, so the whole suffix is recorded (not just its first segment).
    """
    suffixes = set()
    for dirpath, dirnames, filenames in os.walk(root):
        d = Path(dirpath)
        dirnames[:] = [n for n in dirnames
                       if not is_reparse(d / n)
                       and not (d / n).name.startswith(".")
                       and n not in (".reorg",)]
        for fn in filenames:
            p = d / fn
            if p.suffix.lower() not in TEXT_EXT:
                continue
            try:
                if p.stat().st_size > MAX_SCAN_BYTES:
                    continue
                text = p.read_text(encoding="utf-8", errors="replace")
            except OSError:
                continue
            for m in ABS_REF.finditer(text):
                suffixes.add(m.group(1))
    return sorted(suffixes)


def needs_link(old_rel: str, suffixes) -> bool:
    """True when the old location must keep resolving after a move.

    That is the case when a referenced path is the moved path itself, lives
    inside it, or contains it: any of those makes the old absolute path
    meaningful.
    """
    old = old_rel.replace("\\", "/").rstrip("/")
    for s in suffixes:
        s = s.replace("\\", "/").rstrip("/")
        if s == old or s.startswith(old + "/") or old.startswith(s + "/"):
            return True
    return False


def load_map(path: Path):
    rows = []
    with path.open("r", encoding="utf-8-sig", newline="") as fh:
        for r in csv.DictReader(fh):
            if (r.get("from") or "").strip():
                rows.append({k: (v or "").strip() for k, v in r.items()})
    return rows


def count_files(p: Path):
    if p.is_file():
        return 1, p.stat().st_size
    n = 0
    b = 0
    for dp, dn, fn in os.walk(p):
        d = Path(dp)
        dn[:] = [n2 for n2 in dn if not is_reparse(d / n2)]
        for f in fn:
            fp = d / f
            try:
                b += fp.stat().st_size
                n += 1
            except OSError:
                pass
    return n, b


def do_move(root: Path, src: Path, dst_spec: str):
    """Move src to dst_spec. A trailing separator means 'into that folder'."""
    if dst_spec.endswith("/") or dst_spec.endswith(os.sep):
        dst_dir = root / dst_spec.rstrip("/")
        dst = dst_dir / src.name
    else:
        dst = root / dst_spec
        dst_dir = dst.parent
    dst_dir.mkdir(parents=True, exist_ok=True)
    if dst.exists():
        return dst, "SKIP_TARGET_EXISTS"
    os.rename(src, dst)
    return dst, "MOVED"


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--root", required=True)
    ap.add_argument("--map", required=True)
    ap.add_argument("mode", choices=["scan", "apply"])
    ap.add_argument("--cache", default=None)
    args = ap.parse_args()

    root = Path(args.root).resolve()
    cache = Path(args.cache) if args.cache else root / ".reorg" / "refscan.json"
    rows = load_map(Path(args.map))

    if args.mode == "scan":
        suffixes = scan_refs(root)
        cache.parent.mkdir(parents=True, exist_ok=True)
        cache.write_text(json.dumps(suffixes, ensure_ascii=False, indent=1), encoding="utf-8")
        print("absolute path suffixes seen: %d" % len(suffixes))
        moved = [r for r in rows if r["status"] == "move"]
        need = [r["from"] for r in moved if needs_link(r["from"], suffixes)]
        print("moved entries that need a link at the old path (%d):" % len(need))
        for n in need:
            print("   %s" % n)
        print("cache: %s" % cache)
        return 0

    suffixes = json.loads(cache.read_text(encoding="utf-8")) if cache.exists() else []
    ledger = []
    junctions = []
    for r in rows:
        src_rel = r["from"]
        action = r["status"]
        src = root / src_rel
        if action == "keep":
            ledger.append([src_rel, r["to"], "KEEP", r["category"], r["note"], 0, 0])
            continue
        if action == "link":
            target = root / r["to"]
            junctions.append((src, target, "dir"))
            ledger.append([src_rel, r["to"], "LINK_PENDING", r["category"], r["note"], 0, 0])
            continue
        if not src.exists():
            ledger.append([src_rel, r["to"], "SKIP_MISSING", r["category"], r["note"], 0, 0])
            continue
        if is_reparse(src):
            ledger.append([src_rel, r["to"], "SKIP_REPARSE", r["category"], r["note"], 0, 0])
            continue
        nf, nb = count_files(src)
        was_file = src.is_file()
        try:
            dst, status = do_move(root, src, r["to"])
        except OSError as e:
            ledger.append([src_rel, r["to"], "ERROR:%s" % e, r["category"], r["note"], nf, nb])
            continue
        ledger.append([src_rel, str(dst.relative_to(root)), status, r["category"], r["note"], nf, nb])
        if needs_link(src_rel, suffixes):
            junctions.append((src, dst, "file" if was_file else "dir"))

    # links for moved-and-referenced names, plus explicit LINK rows
    seen = set()
    jrows = []
    for item in junctions:
        link, target = item[0], item[1]
        kind = item[2] if len(item) > 2 else ("file" if link.is_file() else "dir")
        k = str(link)
        if k in seen:
            continue
        seen.add(k)
        jrows.append([str(link.relative_to(root)), str(target.relative_to(root)), kind])

    jcsv = root / ".reorg" / "junctions.csv"
    jcsv.parent.mkdir(parents=True, exist_ok=True)
    with jcsv.open("w", newline="", encoding="utf-8-sig") as fh:
        w = csv.writer(fh)
        w.writerow(["link", "target", "kind"])
        w.writerows(jrows)

    ps = Path(__file__).resolve().parent / "make_junctions.ps1"
    if jrows:
        r = subprocess.run(["powershell", "-NoProfile", "-ExecutionPolicy", "Bypass",
                            "-File", str(ps), "-Csv", str(jcsv)],
                           capture_output=True, text=True)
        print(r.stdout.strip())
        if r.stderr.strip():
            print("STDERR:", r.stderr.strip())

    lcsv = root / ".reorg" / "move_ledger.csv"
    with lcsv.open("w", newline="", encoding="utf-8-sig") as fh:
        w = csv.writer(fh)
        w.writerow(["from", "to", "status", "category", "note", "files", "bytes"])
        w.writerows(ledger)
    print("ledger: %s (%d rows)" % (lcsv, len(ledger)))
    print("junctions: %d" % len(jrows))
    return 0


if __name__ == "__main__":
    sys.exit(main())
