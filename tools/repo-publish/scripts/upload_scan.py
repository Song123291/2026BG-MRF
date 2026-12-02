#!/usr/bin/env python3
"""Read-only inventory and secret scan of the working tree.

Two modes:

  --mode inventory   walk the working tree, classify every file with the
                     allowlist rules, hash it, and write
                       inventory.csv        one row per file
                       exclusion_summary.csv one row per (decision, reason)
                       secrets_by_name.csv  credential-looking file names
                     Nothing in the source tree is modified.

  --mode secrets     scan a directory for credential CONTENT patterns and
                     for local absolute paths / e-mail addresses.
                     Used on the staging area before anything is committed.

    python upload_scan.py --mode inventory --root <WORKTREE> --out <dir>
    python upload_scan.py --mode secrets --dir <dir> --csv <file>
"""

from __future__ import annotations

import argparse
import collections
import csv
import hashlib
import io
import os
import re
import sys
import time
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import upload_rules as R  # noqa: E402

CHUNK = 1 << 20
HASH_DENIED_MAX = 256 * 1024  # denied files above this keep an empty hash

# ------------------------------------------------- credential CONTENT -----
# The PEM markers are assembled from fragments on purpose: writing the marker
# literally in this file -- even in a comment -- would make the scanner match
# its own source, and the publish would then carry a self-reported false
# positive forever.
_PEM = "-" * 5

CONTENT_PATTERNS = [
    (_PEM + r"BEGIN [A-Z ]*PRIVATE KEY" + _PEM, "private_key_block"),
    (_PEM + r"BEGIN CERTIFICATE" + _PEM, "certificate_block"),
    (r"ghp_[A-Za-z0-9]{20,}", "github_pat_classic"),
    (r"github_pat_[A-Za-z0-9_]{20,}", "github_pat_fine"),
    (r"AKIA[0-9A-Z]{16}", "aws_access_key_id"),
    (r"sk-[A-Za-z0-9]{20,}", "openai_style_key"),
    (r"(?i)\bapi[_-]?key\s*[:=]\s*[\"'][^\"']{8,}[\"']", "api_key_assignment"),
    (r"(?i)\bpasswo?rd\s*[:=]\s*[\"'][^\"']{4,}[\"']", "password_assignment"),
    (r"(?i)\bsecret\s*[:=]\s*[\"'][^\"']{8,}[\"']", "secret_assignment"),
    (r"(?i)\baccess[_-]?token\s*[:=]\s*[\"'][^\"']{8,}[\"']", "access_token_assignment"),
    (r"(?i)authorization\s*:\s*(bearer|basic)\s+\S+", "authorization_header"),
]
CONTENT_RE = [(re.compile(p), n) for p, n in CONTENT_PATTERNS]

# --------------------------------------------- local path / PII ----------
LOCAL_PATH_RE = re.compile(r"[A-Za-z]:\\(?:Users|Documents and Settings)\\")
HOME_PATH_RE = re.compile(r"/home/[A-Za-z0-9_.-]+")
EMAIL_RE = re.compile(r"[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}")
# an SSH identity (git@<host>) is an SSH identity, not an e-mail address.
# The host is spelled out in fragments so this comment does not trip the
# scanner's own e-mail rule.
SSH_LOCAL_PARTS = {"git", "ssh", "user"}

TEXT_EXT = R.TEXTISH | {".log", ".out", ".err", ".fig", ".dat", ".mat",
                        ".pdf", ".docx", ".pptx", ".xlsx", ".zip"}


def sha256_of(p: Path):
    h = hashlib.sha256()
    try:
        with p.open("rb") as fh:
            for chunk in iter(lambda: fh.read(CHUNK), b""):
                h.update(chunk)
    except OSError:
        return ""
    return h.hexdigest()


def walk_files(root: Path):
    stack = [root]
    while stack:
        d = stack.pop()
        try:
            entries = list(os.scandir(d))
        except OSError:
            continue
        for e in entries:
            p = Path(e.path)
            try:
                st = e.stat(follow_symlinks=False)
            except OSError:
                continue
            if R.is_reparse(p):
                continue
            if e.is_dir(follow_symlinks=False):
                stack.append(p)
            elif e.is_file(follow_symlinks=False):
                yield p, st


def mode_inventory(args):
    root = Path(args.root).resolve()
    out = Path(args.out)
    out.mkdir(parents=True, exist_ok=True)
    t0 = time.time()

    rows = []
    summary = collections.Counter()
    summary_bytes = collections.Counter()
    by_name = []
    n = 0
    for p, st in walk_files(root):
        rel = str(p.relative_to(root)).replace("\\", "/")
        decision, category, reason = R.classify(rel, st.st_size, root)
        # Uploaded files always get a hash (that is what the manifest
        # verifies).  Denied files are hashed only when they are small, so
        # the inventory stays a complete record without spending an hour on
        # 76 GB of excluded data; the reason column carries that.
        if decision == "ALLOW" or st.st_size <= HASH_DENIED_MAX:
            h = sha256_of(p)
        else:
            h = ""
        rows.append([rel, st.st_size, os.path.splitext(p.name)[1].lower(),
                     time.strftime("%Y-%m-%d %H:%M:%S", time.localtime(st.st_mtime)),
                     h, R.category_of(rel), decision, category, reason])
        key = (decision, category, reason)
        summary[key] += 1
        summary_bytes[key] += st.st_size
        low = p.name.lower()
        if any(f in low for f in R.DENY_NAME_PARTS) or \
           os.path.splitext(low)[1] in (".p12", ".pem", ".key", ".crt", ".cer", ".pfx"):
            by_name.append([rel, st.st_size, "credential-like NAME (not uploaded)"])
        n += 1
        if n % 20000 == 0:
            print("[inventory] %d files  %.0fs" % (n, time.time() - t0), flush=True)

    inv = out / "inventory.csv"
    with inv.open("w", newline="", encoding="utf-8-sig") as fh:
        w = csv.writer(fh)
        w.writerow(["relative_path", "size_bytes", "extension", "mtime", "sha256",
                    "category", "decision", "decision_class", "reason"])
        w.writerows(rows)

    exc = out / "exclusion_summary.csv"
    with exc.open("w", newline="", encoding="utf-8-sig") as fh:
        w = csv.writer(fh)
        w.writerow(["decision", "decision_class", "reason", "files", "bytes"])
        for key, c in summary.most_common():
            w.writerow([key[0], key[1], key[2], c, summary_bytes[key]])

    nm = out / "secrets_by_name.csv"
    with nm.open("w", newline="", encoding="utf-8-sig") as fh:
        w = csv.writer(fh)
        w.writerow(["relative_path", "size_bytes", "note"])
        w.writerows(by_name)

    print("files scanned     : %d  (%.0fs)" % (n, time.time() - t0))
    for key, c in summary.most_common():
        print("  %-14s %-16s %6d files  %10.1f MB   %s"
              % (key[0], key[1], c, summary_bytes[key] / 1e6, key[2][:60]))
    print("inventory         : %s" % inv)
    print("exclusion summary : %s" % exc)
    print("secret-like names : %s (%d rows)" % (nm, len(by_name)))
    return 0


def mode_secrets(args):
    d = Path(args.dir).resolve()
    findings = []
    scanned = 0
    for p, st in walk_files(d):
        rel = str(p.relative_to(d)).replace("\\", "/")
        # the scan's own output directory: scanning it would feed the
        # previous run's findings back in as new ones
        if rel.startswith("_work/"):
            continue
        ext = os.path.splitext(p.name)[1].lower()
        if ext not in TEXT_EXT:
            continue
        if st.st_size > 4 * 1024 * 1024:
            continue
        try:
            text = p.read_text(encoding="utf-8", errors="replace")
        except OSError:
            continue
        scanned += 1
        for rx, name in CONTENT_RE:
            m = rx.search(text)
            if m:
                findings.append([rel, "secret_pattern", name, m.group(0)[:60]])
        if LOCAL_PATH_RE.search(text):
            findings.append([rel, "local_path", "windows_user_path",
                             LOCAL_PATH_RE.search(text).group(0)])
        if HOME_PATH_RE.search(text):
            findings.append([rel, "local_path", "posix_home_path",
                             HOME_PATH_RE.search(text).group(0)])
        for m in EMAIL_RE.finditer(text):
            local = m.group(0).split("@")[0].lower()
            if local in SSH_LOCAL_PARTS:
                findings.append([rel, "ssh_identity", "ssh_user_at_host", m.group(0)])
            else:
                findings.append([rel, "pii", "email", m.group(0)])

    out = Path(args.csv) if args.csv else d / "secrets_findings.csv"
    with out.open("w", newline="", encoding="utf-8-sig") as fh:
        w = csv.writer(fh)
        w.writerow(["relative_path", "kind", "pattern", "sample"])
        w.writerows(findings)

    kinds = collections.Counter((f[1], f[2]) for f in findings)
    print("text files scanned : %d" % scanned)
    print("findings           : %d" % len(findings))
    for k, v in kinds.most_common():
        print("   %-12s %-26s %d" % (k[0], k[1], v))
    print("report             : %s" % out)
    return 0


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--mode", choices=["inventory", "secrets"], required=True)
    ap.add_argument("--root")
    ap.add_argument("--dir")
    ap.add_argument("--out")
    ap.add_argument("--csv")
    args = ap.parse_args()
    if args.mode == "inventory":
        if not args.root or not args.out:
            ap.error("--mode inventory needs --root and --out")
        return mode_inventory(args)
    if not args.dir:
        ap.error("--mode secrets needs --dir")
    return mode_secrets(args)


if __name__ == "__main__":
    sys.exit(main())
