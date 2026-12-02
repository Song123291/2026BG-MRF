"""R1_VENDOR -- copy the legacy round's MATLAB sources into the repair round
and record the provenance (source path, source SHA-256, repair SHA-256).

The legacy round stays READ-ONLY.  The repair round's src/ and tests/ are
SELF-CONTAINED: they never add another round's src/ to the MATLAB path.
"""
import csv
import hashlib
import os
import shutil
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
REPAIR = os.path.dirname(HERE)
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(REPAIR)))
LEGACY = os.path.join(ROOT, "00_research", "runs", "EXP-20261127-MD-EXP001")


def sha256(path):
    h = hashlib.sha256()
    with open(path, "rb") as f:
        for c in iter(lambda: f.read(1 << 20), b""):
            h.update(c)
    return h.hexdigest()


def main():
    rows = []
    for sub in ("src", "tests"):
        src_dir = os.path.join(LEGACY, sub)
        dst_dir = os.path.join(REPAIR, sub)
        os.makedirs(dst_dir, exist_ok=True)
        for fn in sorted(os.listdir(src_dir)):
            if not fn.endswith(".m"):
                continue
            s = os.path.join(src_dir, fn)
            d = os.path.join(dst_dir, fn)
            shutil.copy2(s, d)
            rows.append(dict(
                file="%s/%s" % (sub, fn),
                source="00_research/runs/EXP-20261127-MD-EXP001/%s/%s" % (sub, fn),
                source_sha256=sha256(s),
                vendored_sha256=sha256(d),
                status="copied_unchanged"))
    dest = os.path.join(REPAIR, "protocol", "VENDOR_SOURCES.csv")
    with open(dest, "w", newline="", encoding="utf-8") as f:
        w = csv.DictWriter(f, fieldnames=["file", "source", "source_sha256",
                                          "vendored_sha256", "status"])
        w.writeheader()
        for r in rows:
            w.writerow(r)
    print("vendored %d files -> %s" % (len(rows), dest))
    bad = [r for r in rows if r["source_sha256"] != r["vendored_sha256"]]
    print("byte-identical at vendoring: %d of %d" % (len(rows) - len(bad), len(rows)))


if __name__ == "__main__":
    main()
