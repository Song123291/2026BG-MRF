#!/usr/bin/env python3
"""Build the upload staging area from the allowlist.

Only files the rules mark ALLOW are copied.  The source tree is never
modified.  A manifest of what was copied -- path, bytes, SHA-256 and the
source path it came from -- is written alongside, so the upload can be
verified byte for byte after cloning.

    python build_stage.py --root <src> --stage <stage-dir> [--manifest <csv>]
"""

from __future__ import annotations

import argparse
import csv
import hashlib
import os
import shutil
import sys
import time
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import upload_rules as R  # noqa: E402

CHUNK = 1 << 20

# curated copies: the layout governance skill travels with the library, so
# the repo's contract claims stay checkable.  The local .claude directory as
# a whole stays out (it holds personal agent tooling for other projects).
EXTRA_COPIES = [
    (".claude/skills/project-layout/SKILL.md", "tools/project-layout/SKILL.md"),
    (".claude/skills/project-layout/layout_map.csv", "tools/project-layout/layout_map.csv"),
    (".claude/skills/project-layout/index_status.csv", "tools/project-layout/index_status.csv"),
    (".claude/skills/project-layout/ref_replacements.csv", "tools/project-layout/ref_replacements.csv"),
    (".claude/skills/project-layout/scripts/inventory.py", "tools/project-layout/scripts/inventory.py"),
    (".claude/skills/project-layout/scripts/verify_contracts.py", "tools/project-layout/scripts/verify_contracts.py"),
    (".claude/skills/project-layout/scripts/selftest_verify_contracts.py", "tools/project-layout/scripts/selftest_verify_contracts.py"),
    (".claude/skills/project-layout/scripts/diff_contract_rounds.py", "tools/project-layout/scripts/diff_contract_rounds.py"),
    (".claude/skills/project-layout/scripts/build_issue_register.py", "tools/project-layout/scripts/build_issue_register.py"),
    (".claude/skills/project-layout/scripts/find_duplicates.py", "tools/project-layout/scripts/find_duplicates.py"),
    (".claude/skills/project-layout/scripts/extract_refs.py", "tools/project-layout/scripts/extract_refs.py"),
    (".claude/skills/project-layout/scripts/update_indexes.py", "tools/project-layout/scripts/update_indexes.py"),
    (".claude/skills/project-layout/scripts/apply_layout.py", "tools/project-layout/scripts/apply_layout.py"),
    (".claude/skills/project-layout/scripts/compare_packages.py", "tools/project-layout/scripts/compare_packages.py"),
    (".claude/skills/project-layout/scripts/make_junctions.ps1", "tools/project-layout/scripts/make_junctions.ps1"),
    # the publishing toolchain itself: without it nobody but this machine can
    # re-run the allowlist rules and re-verify UPLOAD_MANIFEST.csv
    (".claude/skills/repo-publish/SKILL.md", "tools/repo-publish/SKILL.md"),
    (".claude/skills/repo-publish/scripts/upload_rules.py", "tools/repo-publish/scripts/upload_rules.py"),
    (".claude/skills/repo-publish/scripts/upload_scan.py", "tools/repo-publish/scripts/upload_scan.py"),
    (".claude/skills/repo-publish/scripts/build_stage.py", "tools/repo-publish/scripts/build_stage.py"),
    (".claude/skills/repo-publish/scripts/finalize_manifest.py", "tools/repo-publish/scripts/finalize_manifest.py"),
    (".claude/skills/repo-publish/scripts/exclusion_summary.py", "tools/repo-publish/scripts/exclusion_summary.py"),
    (".claude/skills/repo-publish/scripts/verify_stage.py", "tools/repo-publish/scripts/verify_stage.py"),
    (".claude/skills/repo-publish/scripts/verify_manifest.py", "tools/repo-publish/scripts/verify_manifest.py"),
    (".claude/skills/repo-publish/scripts/verify_stage_against_source.py", "tools/repo-publish/scripts/verify_stage_against_source.py"),
]

# 源目录 → 仓库目录的重定位。共享文献库在仓库里归入 06_references，
# 保持仓库顶层仍是编号目录（00_research … 08_tools）。
PATH_MAP = {
    "SHARED_LITERATURE": "06_references/shared_literature",
}


def map_rel(rel: str) -> str:
    """Relocate a source-relative path into its place in the repository."""
    top, sep, rest = rel.partition("/")
    if sep and top in PATH_MAP:
        return PATH_MAP[top] + "/" + rest
    return rel


def sha256_of(p: Path):
    h = hashlib.sha256()
    with p.open("rb") as fh:
        for chunk in iter(lambda: fh.read(CHUNK), b""):
            h.update(chunk)
    return h.hexdigest()


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--root", required=True)
    ap.add_argument("--stage", required=True)
    ap.add_argument("--manifest", default=None)
    args = ap.parse_args()

    root = Path(args.root).resolve()
    stage = Path(args.stage).resolve()
    stage.mkdir(parents=True, exist_ok=True)
    manifest_path = Path(args.manifest) if args.manifest else stage / "UPLOAD_MANIFEST.csv"

    rows = []
    t0 = time.time()
    n = 0
    for dirpath, dirnames, filenames in os.walk(root):
        d = Path(dirpath)
        dirnames[:] = [x for x in dirnames
                       if not R.is_reparse(d / x)
                       and x not in (".upload-work",)]
        for fn in filenames:
            src = d / fn
            if R.is_reparse(src):
                continue
            rel = str(src.relative_to(root)).replace("\\", "/")
            size = src.stat().st_size
            decision, _cat, _why = R.classify(rel, size, root)
            if decision != "ALLOW":
                continue
            dst_rel = map_rel(rel)
            dst = stage / dst_rel.replace("/", os.sep)
            dst.parent.mkdir(parents=True, exist_ok=True)
            shutil.copy2(src, dst)
            rows.append([dst_rel, size, sha256_of(dst), rel])
            n += 1
            if n % 500 == 0:
                print("[stage] %d files  %.0fs" % (n, time.time() - t0), flush=True)

    for src_rel, dst_rel in EXTRA_COPIES:
        src = root / src_rel.replace("/", os.sep)
        if not src.is_file():
            print("[stage] SKIP (missing) %s" % src_rel)
            continue
        dst = stage / dst_rel.replace("/", os.sep)
        dst.parent.mkdir(parents=True, exist_ok=True)
        shutil.copy2(src, dst)
        rows.append([dst_rel, dst.stat().st_size, sha256_of(dst), src_rel])
        n += 1

    rows.sort()
    with manifest_path.open("w", newline="", encoding="utf-8-sig") as fh:
        w = csv.writer(fh)
        w.writerow(["staged_path", "bytes", "sha256", "source_path", "staged_at"])
        stamp = time.strftime("%Y-%m-%d %H:%M:%S")
        for r in rows:
            w.writerow(r + [stamp])

    total = sum(r[1] for r in rows)
    print("staged files   : %d" % len(rows))
    print("staged bytes   : %.1f MB" % (total / 1e6))
    print("manifest       : %s" % manifest_path)
    return 0


if __name__ == "__main__":
    sys.exit(main())
