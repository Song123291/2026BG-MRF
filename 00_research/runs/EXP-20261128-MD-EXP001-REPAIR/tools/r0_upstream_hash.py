"""R0_UPSTREAM_HASH -- build and verify protocol/UPSTREAM_SHA256.csv for the
MD-EXP-001 repair round (EXP-20261128-MD-EXP001-REPAIR).

It records, for every file the repair round depends on:
  * the complete legacy round (EXP-20261127-MD-EXP001) -- read-only evidence;
  * the two governing documents in 07_documents/;
  * the upstream frozen sources the legacy round vendored (their originals).

Usage:
  python r0_upstream_hash.py build     # (re)write the manifest
  python r0_upstream_hash.py verify    # re-check every recorded hash
Exit code 0 = all hashes match, 1 = at least one mismatch.
"""
import csv
import hashlib
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
REPAIR = os.path.dirname(HERE)
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(REPAIR)))
LEGACY = os.path.join(ROOT, "00_research", "runs", "EXP-20261127-MD-EXP001")
DOCS = os.path.join(ROOT, "07_documents")
MIG = os.path.join(ROOT, "项目迁移")

# the upstream sources the legacy round vendored (origins are read-only)
UPSTREAM_SOURCES = [
    ("项目迁移/experiments/PRIOR_MATCH_DIAG_20261015/src/dex_exact.m",
     "vendored as src/md_exact_ref.m (unmodified)"),
    ("项目迁移/experiments/PRIOR_MATCH_DIAG_20261015/src/pmed_prior_marginals.m",
     "vendored as src/md_stripe.m (modified)"),
    ("项目迁移/experiments/BGMRF_TDLC_UAMP_BP_EM_DIAG_20261029/src/tud_bp.m",
     "vendored as src/md_bp_ref.m (unmodified)"),
]

GOVERNING_DOCS = [
    "MD-EXP-001_P0审核报告与任务卡草案_20261127.md",
    "MD-EXP-001_P1整改收口实施方案与执行指令_20261128.md",
]


def sha256(path):
    h = hashlib.sha256()
    with open(path, "rb") as f:
        for chunk in iter(lambda: f.read(1 << 20), b""):
            h.update(chunk)
    return h.hexdigest()


def legacy_files():
    out = []
    for dirpath, dirnames, filenames in os.walk(LEGACY):
        dirnames.sort()
        for fn in sorted(filenames):
            full = os.path.join(dirpath, fn)
            rel = os.path.relpath(full, ROOT).replace(os.sep, "/")
            out.append((rel, full, "legacy_round_read_only"))
    return out


def governing_docs():
    out = []
    for fn in GOVERNING_DOCS:
        full = os.path.join(DOCS, fn)
        if not os.path.isfile(full):
            raise SystemExit("MISSING GOVERNING DOCUMENT: " + full)
        out.append((os.path.relpath(full, ROOT).replace(os.sep, "/"), full,
                    "governing_document"))
    return out


def upstream_files():
    out = []
    for rel, note in UPSTREAM_SOURCES:
        full = os.path.join(ROOT, rel.replace("/", os.sep))
        if not os.path.isfile(full):
            raise SystemExit("MISSING UPSTREAM SOURCE: " + full)
        out.append((rel, full, "upstream_source_read_only|" + note))
    return out


def build(dest):
    rows = legacy_files() + governing_docs() + upstream_files()
    rows.sort(key=lambda r: r[0])
    with open(dest, "w", newline="", encoding="utf-8") as f:
        w = csv.writer(f)
        w.writerow(["rel_path", "category", "bytes", "sha256", "note"])
        for rel, full, cat in rows:
            note = cat.split("|", 1)[1] if "|" in cat else ""
            w.writerow([rel, cat.split("|", 1)[0], os.path.getsize(full),
                        sha256(full), note])
    return len(rows)


def verify(dest):
    if not os.path.isfile(dest):
        print("FAIL: manifest absent:", dest)
        return 1
    bad = 0
    n = 0
    with open(dest, newline="", encoding="utf-8") as f:
        for r in csv.DictReader(f):
            n += 1
            full = os.path.join(ROOT, r["rel_path"].replace("/", os.sep))
            if not os.path.isfile(full):
                print("MISSING  %s" % r["rel_path"])
                bad += 1
                continue
            got = sha256(full)
            if got != r["sha256"]:
                print("CHANGED  %s\n  recorded %s\n  actual   %s"
                      % (r["rel_path"], r["sha256"], got))
                bad += 1
            elif str(os.path.getsize(full)) != r["bytes"]:
                print("SIZE     %s" % r["rel_path"])
                bad += 1
    print("verified %d files, %d mismatches" % (n, bad))
    return 0 if bad == 0 else 1


if __name__ == "__main__":
    dest = os.path.join(REPAIR, "protocol", "UPSTREAM_SHA256.csv")
    mode = sys.argv[1] if len(sys.argv) > 1 else "build"
    if mode == "build":
        n = build(dest)
        print("wrote %d rows -> %s" % (n, dest))
    else:
        sys.exit(verify(dest))
