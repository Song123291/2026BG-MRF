#!/usr/bin/env python3
"""Build the reference-relation table: which archive files point at what.

Scans the research archive (INDEX.json, every Markdown/YAML/CSV/JSON under it)
for path-like tokens, resolves each against the project root, and records
whether the target still exists on disk.

    python extract_refs.py --root <project-root> [--archive 00_research]
                            [--out <csv>]

Columns: source_file, token, resolved, exists, kind, notes
kind: archive | project | external | literal
"""

from __future__ import annotations

import argparse
import csv
import json
import os
import re
import sys
from pathlib import Path

# a path-ish token: at least one separator, no spaces, plausible file chars
TOKEN = re.compile(r"[A-Za-z0-9_.一-鿿-]+(?:[/\\][A-Za-z0-9_.一-鿿 ()（）+-]+)+")
EXT = (".md", ".json", ".yaml", ".yml", ".csv", ".txt", ".m", ".py", ".sh", ".ps1")

# A token is only a path if its FIRST segment names something that exists at
# the project root -- otherwise prose like "10/10" or "DS/ASA/ZSA" matches.
KNOWN_ROOT = set()


def is_path_like(tok: str) -> bool:
    if " " in tok or "\t" in tok:
        return False
    head = tok.replace("\\", "/").split("/")[0]
    if not head or head.startswith("."):
        return False
    return head in KNOWN_ROOT


def iter_archive_files(rdir: Path):
    """Archive text files, excluding the layout/inventory artefacts.

    Those hold the scan's own output (every path it ever saw), so reading
    them back would report the scan as if it were a reference.
    """
    skip = {"layout", "inventory"}
    for p in sorted(rdir.rglob("*")):
        if not p.is_file() or p.suffix.lower() not in EXT:
            continue
        rel = p.relative_to(rdir)
        if rel.parts and rel.parts[0] in skip:
            continue
        yield p


def tokens_from(text: str):
    for m in TOKEN.finditer(text):
        tok = m.group(0)
        if is_path_like(tok):
            yield tok


RUN_RELATIVE = {"results", "raw", "logs", "src", "report", "stats", "tools", "env", "protocol", "config"}


def classify(root: Path, rdir: Path, tok: str):
    tok = tok.replace("\\", "/").strip()
    # strip trailing punctuation
    tok = tok.rstrip(".,;:)]}`\"'")
    if tok.startswith("http"):
        return None, "external", ""
    p = Path(tok)
    resolved = p if p.is_absolute() else root / tok
    if str(resolved).replace("\\", "/").startswith(str(rdir).replace("\\", "/")):
        kind = "archive"
    elif tok.split("/")[0] in RUN_RELATIVE and not resolved.exists():
        # "results/x.csv" inside a run card means the RUN's own results dir
        kind = "run_relative"
    else:
        kind = "project"
    exists = "yes" if resolved.exists() else "NO"
    return resolved, kind, exists


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--root", required=True)
    ap.add_argument("--archive", default="00_research")
    ap.add_argument("--out", default=None)
    args = ap.parse_args()

    root = Path(args.root).resolve()
    rdir = root / args.archive
    if not rdir.is_dir():
        rdir = root / "research"
    KNOWN_ROOT.update(os.listdir(root))
    KNOWN_ROOT.update({args.archive, "research"})
    out = Path(args.out) if args.out else rdir / "inventory" / "reference_relation.csv"
    out.parent.mkdir(parents=True, exist_ok=True)

    rows = []
    seen = set()
    for f in iter_archive_files(rdir):
        try:
            text = f.read_text(encoding="utf-8", errors="replace")
        except OSError:
            continue
        for tok in tokens_from(text):
            resolved, kind, exists = classify(root, rdir, tok)
            if resolved is None:
                continue
            key = (str(f.relative_to(root)), tok)
            if key in seen:
                continue
            seen.add(key)
            rows.append([key[0], tok, str(resolved), exists, kind])

    rows.sort()
    with out.open("w", newline="", encoding="utf-8-sig") as fh:
        w = csv.writer(fh)
        w.writerow(["source_file", "token", "resolved_path", "exists", "kind"])
        w.writerows(rows)

    missing = [r for r in rows if r[3] == "NO" and r[4] != "run_relative"]
    runrel = [r for r in rows if r[4] == "run_relative"]
    print("archive dir      : %s" % rdir)
    print("references found : %d  (distinct tokens %d)" % (len(rows), len(set(r[1] for r in rows))))
    print("run-relative     : %d  (resolved inside their own run dir, not project root)"
          % len(runrel))
    print("missing on disk  : %d" % len(missing))
    for r in missing[:40]:
        print("   MISSING  %-50s -> %s" % (r[0], r[1]))
    if len(missing) > 40:
        print("   ... and %d more" % (len(missing) - 40))
    print("written          : %s" % out)
    return 0


if __name__ == "__main__":
    sys.exit(main())
