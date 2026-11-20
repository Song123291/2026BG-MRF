#!/usr/bin/env python3
"""Regenerate the layout indexes from what is actually on disk.

Five indexes, one per content class, plus the tree map:

    01_algorithms/algorithm_index.csv
    02_channels/channel_index.csv
    03_data/data_index.csv
    04_experiments/experiment_index.csv
    05_results/result_index.csv
    06_references/REFERENCE_INDEX.csv

Each row is one bundle (a round, a package, a paper), not one file, so the
index stays readable at the size of this project.  The provenance column is
the path the bundle had BEFORE the reorganisation, taken from the move
ledger, so nothing loses its origin.

Statuses are the six the project uses:
  ACTIVE         in use now
  REPRODUCIBLE   reproducible, but not on the main line
  REFERENCE_ONLY kept for reading only
  SUPERSEDED     replaced by a newer version
  SCRATCH        temporary
  UNKNOWN        not yet judged -- must not be deleted

    python update_indexes.py --root <dir> [--ledger .reorg/move_ledger.csv]
"""

from __future__ import annotations

import argparse
import csv
import hashlib
import os
import sys
from datetime import datetime
from pathlib import Path

REPARSE = 0x400
STATUSES = ("ACTIVE", "REPRODUCIBLE", "REFERENCE_ONLY", "SUPERSEDED", "SCRATCH", "UNKNOWN")

# fallback status when neither the ledger nor the override file says
CLASS_DEFAULT = {
    "references": "REFERENCE_ONLY",
}

# bundle id prefix per class
PREFIX = {
    "algorithms": "ALG",
    "channels": "CHN",
    "data": "DAT",
    "experiments": "EXP",
    "results": "RES",
    "references": "REF",
}

# where each class lives, and which sub-trees hold one bundle per directory
CLASSES = {
    "algorithms": ["01_algorithms", "90_archive/superseded_algorithms"],
    "channels": ["02_channels/synthetic/tdlc", "02_channels/synthetic/integer_grid",
                 "02_channels/synthetic/fractional_grid", "02_channels/synthetic/doppler",
                 "02_channels/physical/ntn_cdl_b", "02_channels/figures",
                 "02_channels/tools", "02_channels/previews"],
    "data": ["03_data"],
    "experiments": ["04_experiments/active", "04_experiments/executed",
                    "04_experiments/verified", "04_experiments/superseded"],
    "results": ["05_results/topics", "05_results/figures", "05_results/previews"],
    "references": ["06_references/standards", "06_references/reading_notes",
                   "06_references/tables", "06_references/reference_algorithms"],
}

# bundle entries that are files rather than directories
FILE_BUNDLES = {
    "algorithms": ["01_algorithms/BGMRF_ALGO_PACKAGE_20261120.zip"],
    "references": [],
}

# bundles that live two levels down (one dir per experiment round)
DEEP_GLOBS = {
    "data": ["项目迁移/experiments/*/data"],
}

# individual files that are bundles in their own right (one paper, one PDF)
FLAT_FILES = {
    "references": ["06_references/papers/*.pdf",
                   "06_references/papers/extracted_text/*",
                   "06_references/standards/*/*.pdf"],
}

ARCHIVE_MD = ("README.md", "REPORT_ZH.md", "READ_ME_ZH.md", "PROTOCOL.md",
              "card.md", "MANIFEST_SHA256.csv", "README_CURRENT.md")


def is_reparse(p: Path) -> bool:
    try:
        return bool(getattr(p.lstat(), "st_file_attributes", 0) & REPARSE)
    except OSError:
        return False


def measure(p: Path):
    if p.is_file():
        return 1, p.stat().st_size
    n = b = 0
    for dp, dn, fn in os.walk(p):
        d = Path(dp)
        dn[:] = [x for x in dn if not is_reparse(d / x)]
        for f in fn:
            try:
                b += (d / f).stat().st_size
                n += 1
            except OSError:
                pass
    return n, b


def sha256_of(p: Path):
    h = hashlib.sha256()
    try:
        with p.open("rb") as fh:
            for chunk in iter(lambda: fh.read(1 << 20), b""):
                h.update(chunk)
    except OSError:
        return ""
    return h.hexdigest()


def entry_point(p: Path):
    if p.is_file():
        return p.name
    for name in ARCHIVE_MD:
        if (p / name).is_file():
            return name
    subs = sorted(x.name for x in p.iterdir() if x.is_dir() and not is_reparse(x))
    return subs[0] if subs else (sorted(x.name for x in p.iterdir() if x.is_file()) or [""])[0]


def load_ledger(path: Path):
    """new path -> (old path, category) so each bundle keeps its provenance."""
    if not path.exists():
        return {}
    out = {}
    with path.open("r", encoding="utf-8-sig", newline="") as fh:
        for r in csv.DictReader(fh):
            if r.get("status") in ("MOVED", "LINK_PENDING", "KEEP"):
                out[str(r["to"]).rstrip("/")] = (str(r["from"]), str(r.get("category") or ""))
    return out


def load_overrides(path: Path):
    if not path.exists():
        return {}
    out = {}
    with path.open("r", encoding="utf-8-sig", newline="") as fh:
        for r in csv.DictReader(fh):
            key = (r.get("path") or "").strip().rstrip("/")
            if key:
                out[key] = {k: (v or "").strip() for k, v in r.items()}
    return out


def bundles_for(root: Path, cls: str):
    out = []
    for rel in CLASSES[cls]:
        base = root / rel
        if not base.is_dir():
            continue
        if rel in FILE_BUNDLES.get(cls, []):
            out.append((rel, base))
            continue
        for child in sorted(base.iterdir()):
            if child.is_dir() and not is_reparse(child):
                out.append((str(child.relative_to(root)).replace("\\", "/"), child))
            elif child.is_file() and child.suffix.lower() in (".zip", ".pdf", ".txt", ".md"):
                out.append((str(child.relative_to(root)).replace("\\", "/"), child))
    for pattern in DEEP_GLOBS.get(cls, []):
        for match in sorted(root.glob(pattern)):
            if match.is_dir() and not is_reparse(match):
                out.append((str(match.relative_to(root)).replace("\\", "/"), match))
    for pattern in FLAT_FILES.get(cls, []):
        for match in sorted(root.glob(pattern)):
            if match.is_file() and match.suffix.lower() in (".pdf", ".txt", ".md", ".zip"):
                out.append((str(match.relative_to(root)).replace("\\", "/"), match))
    return out


def ledger_source(ledger, rel: str):
    """Longest ledger entry that is a prefix of `rel` -> (old path, category).

    The ledger stores Windows separators; the index uses forward slashes, so
    both sides are normalised before comparing.
    """
    rel = rel.replace("\\", "/").rstrip("/")
    best = None
    for new, (old, cat) in ledger.items():
        new = new.replace("\\", "/").rstrip("/")
        if rel == new or rel.startswith(new + "/"):
            if best is None or len(new) > len(best[0]):
                best = (new, old, cat)
    if best is None:
        return "", ""
    return best[1], best[2]


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--root", required=True)
    ap.add_argument("--ledger", default=None)
    ap.add_argument("--overrides", default=None)
    args = ap.parse_args()

    root = Path(args.root).resolve()
    ledger = load_ledger(Path(args.ledger) if args.ledger else root / ".reorg" / "move_ledger.csv")
    overrides = load_overrides(Path(args.overrides) if args.overrides
                               else root / ".claude" / "skills" / "project-layout" / "index_status.csv")
    stamp = datetime.now().strftime("%Y-%m-%d %H:%M")

    written = []
    for cls, out_rel in (
        ("algorithms", "01_algorithms/algorithm_index.csv"),
        ("channels", "02_channels/channel_index.csv"),
        ("data", "03_data/data_index.csv"),
        ("experiments", "04_experiments/experiment_index.csv"),
        ("results", "05_results/result_index.csv"),
        ("references", "06_references/REFERENCE_INDEX.csv"),
    ):
        rows = []
        for i, (rel, path) in enumerate(bundles_for(root, cls), 1):
            nf, nb = measure(path)
            ov = overrides.get(rel, {})
            old, cat = ledger_source(ledger, rel)
            src = ov.get("source") or old
            status = ov.get("status") or cat or CLASS_DEFAULT.get(cls, "UNKNOWN")
            if status not in STATUSES:
                status = "UNKNOWN"
            rows.append([
                "%s-%04d" % (PREFIX[cls], i),
                path.name if path.is_dir() else path.stem,
                cls[:-1] if cls.endswith("s") else cls,
                rel,
                nf,
                nb,
                status,
                entry_point(path),
                src,
                sha256_of(path / "MANIFEST_SHA256.csv") if (path / "MANIFEST_SHA256.csv").is_file() else "",
                ov.get("notes", ""),
            ])
        outp = root / out_rel
        outp.parent.mkdir(parents=True, exist_ok=True)
        with outp.open("w", newline="", encoding="utf-8-sig") as fh:
            w = csv.writer(fh)
            w.writerow(["id", "name", "class", "path", "files", "bytes", "status",
                        "entry_point", "source_path_before_reorg", "manifest_sha256",
                        "notes", "updated"])
            for r in rows:
                w.writerow(r + [stamp])
        written.append((out_rel, len(rows)))

    for rel, n in written:
        print("%-46s %d rows" % (rel, n))
    return 0


if __name__ == "__main__":
    sys.exit(main())
