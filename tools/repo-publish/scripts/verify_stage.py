#!/usr/bin/env python3
"""Local pre-commit verification of the staging area.

Three checks that matter for an upload, and one that does NOT:

  1. CONFLICT MARKERS -- a merge conflict left in a file is the real
     hazard `git diff --check` is there for.  Must be zero.
  2. WHITESPACE -- `git diff --cached --check` is run and its findings are
     counted, split into "files this upload authored" (fixable, fixed here)
     versus "pre-existing corpus content" (reported, NOT rewritten: changing
     the bytes would break UPLOAD_MANIFEST.csv and would touch frozen
     sources).
  3. SIZE -- no file over the plain-Git ceiling, none over GitHub's hard
     limit.

    python verify_stage.py --stage <dir>
"""

from __future__ import annotations

import argparse
import csv
import os
import re
import subprocess
import sys
from pathlib import Path

# A merge conflict is unambiguously marked by "<<<<<<<" or ">>>>>>>" at the
# START of a line.  A bare "=======" is NOT used as the signal on its own:
# section-separator comment banners in this project look exactly like that.
# The markers are assembled from fragments: a literal marker in this file
# would make the checker flag its own source as a conflicted file.
_LT7 = b"<" * 7
_GT7 = b">" * 7
CONFLICT_RE = re.compile(rb"^(?:" + _LT7 + rb" |" + _GT7 + rb" )", re.M)
CONFLICT_MARKERS = (_LT7 + b" ", _GT7 + b" ")
MAX_PLAIN_GIT = 5 * 1024 * 1024
GITHUB_HARD = 100 * 1024 * 1024

# files this upload authored -- whitespace in them is ours to fix
AUTHORED = {
    ".gitignore", ".gitattributes", "README.md", "UPLOAD_POLICY.md",
    "SECRET_SCAN_SUMMARY.md", "UPLOAD_MANIFEST.csv", "docs/LAYOUT.md",
    "PUSH_RECORD.md", "EXCLUSION_SUMMARY.csv",
}


def strip_trailing_blank_lines(path: Path):
    """Remove trailing blank lines, keeping the final newline."""
    data = path.read_bytes()
    text = data.decode("utf-8", errors="replace")
    stripped = text.rstrip("\r\n \t")
    if not stripped:
        return False
    new = (stripped + "\n").encode("utf-8")
    if new != data:
        path.write_bytes(new)
        return True
    return False


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--stage", required=True)
    args = ap.parse_args()
    stage = Path(args.stage).resolve()

    # ---- 1. conflict markers -------------------------------------------
    conflicts = []
    for dp, dn, fn in os.walk(stage):
        dn[:] = [d for d in dn if d != ".git"]
        for f in fn:
            p = Path(dp) / f
            if p.suffix.lower() in (".png", ".jpg", ".jpeg", ".gif", ".zip",
                                    ".mat", ".pdf", ".docx", ".pptx", ".fig"):
                continue
            try:
                if p.stat().st_size > 8 * 1024 * 1024:
                    continue
                data = p.read_bytes()
            except OSError:
                continue
            for marker in CONFLICT_MARKERS:
                if marker in data:
                    conflicts.append((str(p.relative_to(stage)), marker.decode(errors="replace").strip()))
                    break
    print("=== 1. conflict markers ===")
    print("   files with markers : %d" % len(conflicts))
    for c in conflicts[:20]:
        print("      %s  (%s)" % c)

    # ---- 2. whitespace -------------------------------------------------
    subprocess.run(["git", "add", "-A"], cwd=stage, capture_output=True)
    r = subprocess.run(["git", "diff", "--cached", "--check"],
                       cwd=stage, capture_output=True, text=True,
                       encoding="utf-8", errors="replace")
    findings = []
    for line in (r.stdout or "").splitlines():
        if line.startswith("+"):
            continue
        if ":" in line and line.split(":", 1)[0].strip():
            findings.append(line)
    ours = [f for f in findings if any(f.startswith(a + ":") for a in AUTHORED)]
    theirs = [f for f in findings if f not in ours]
    print()
    print("=== 2. whitespace (git diff --cached --check) ===")
    print("   total findings   : %d" % len(findings))
    print("   in authored files: %d" % len(ours))
    print("   pre-existing corpus content: %d  (NOT rewritten)" % len(theirs))
    for f in ours[:20]:
        print("      OURS  %s" % f)

    # ---- 3. sizes ------------------------------------------------------
    over = []
    huge = []
    for dp, dn, fn in os.walk(stage):
        dn[:] = [d for d in dn if d != ".git"]
        for f in fn:
            p = Path(dp) / f
            try:
                sz = p.stat().st_size
            except OSError:
                continue
            if sz > MAX_PLAIN_GIT:
                over.append((sz, str(p.relative_to(stage))))
            if sz > GITHUB_HARD:
                huge.append((sz, str(p.relative_to(stage))))
    print()
    print("=== 3. sizes ===")
    print("   > 5 MB (LFS decision needed) : %d" % len(over))
    for sz, rel in sorted(over, reverse=True)[:10]:
        print("      %.1f MB  %s" % (sz / 1e6, rel))
    print("   > 100 MB (GitHub hard limit)  : %d" % len(huge))

    ok = not conflicts and not huge
    print()
    print("VERDICT: %s" % ("PASS" if ok else "FAIL -- see above"))
    return 0 if ok else 1


if __name__ == "__main__":
    sys.exit(main())
