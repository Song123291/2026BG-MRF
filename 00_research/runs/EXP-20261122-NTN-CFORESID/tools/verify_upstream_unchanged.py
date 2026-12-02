#!/usr/bin/env python
# VERIFY_UPSTREAM_UNCHANGED.PY -- PROVE THAT THE UPSTREAM ROUNDS ARE
# BYTE-FOR-BYTE UNCHANGED BY THIS ROUND.
#
# IDENTITY: EXP-20261122-NTN-CFORESID
#
# USAGE:
#   python verify_upstream_unchanged.py [OUT_TXT]
#
# THE TASK'S BOUNDARY IS "THE EXISTING THREE ROUNDS' NUMBERS MUST NOT CHANGE
# BY A SINGLE BYTE (THEIR DELIVERY TABLE SHAs MUST STAY THE SAME: THIS ROUND
# ONLY ADDS CONDITIONS)". THIS SCRIPT RE-HASHES EVERY FILE LISTED IN EACH
# UPSTREAM ROUND's OWN source_sha256.csv AND COMPARES IT WITH THE REGISTERED
# VALUE. ANY CHANGE, ANY MISSING FILE ⇒ THE BOUNDARY IS BROKEN.
#
# THE EXIT CODE IS NON-ZERO IF ANY UPSTREAM FILE CHANGED.
import csv
import hashlib
import io
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
DEFAULT_ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(HERE))))
UPSTREAMS = ["EXP-20261120-NTN-SIX-ARM", "EXP-20261120-NTN-SIX-ARM-CURVE",
             "EXP-20261122-NTN-PCREL"]


def main():
    root = DEFAULT_ROOT
    out = sys.argv[1] if len(sys.argv) > 1 else None
    lines = []
    total_ok = total_bad = 0
    for exp in UPSTREAMS:
        man = os.path.join(root, "00_research", "runs", exp, "source_sha256.csv")
        if not os.path.exists(man):
            lines.append("%-38s NO MANIFEST" % exp)
            continue
        n_ok = n_bad = n_missing = 0
        bad = []
        with io.open(man, encoding="utf-8-sig", newline="") as fh:
            for r in csv.DictReader(fh):
                p = os.path.join(root, r["path"].replace("/", os.sep))
                if not os.path.exists(p):
                    n_missing += 1
                    bad.append("MISSING " + r["path"])
                    continue
                with open(p, "rb") as fh2:
                    h = hashlib.sha256(fh2.read()).hexdigest()
                if h.lower() == r["sha256"].lower():
                    n_ok += 1
                else:
                    n_bad += 1
                    bad.append("CHANGED " + r["path"])
        total_ok += n_ok
        total_bad += n_bad + n_missing
        lines.append("%-38s %4d files: %4d match, %d changed, %d missing %s"
                     % (exp, n_ok + n_bad + n_missing, n_ok, n_bad, n_missing,
                        ("<- " + "; ".join(bad[:6])) if bad else ""))
    lines.append("")
    lines.append("TOTAL: %d files match, %d changed or missing" % (total_ok, total_bad))
    text = "\n".join(lines)
    print(text)
    if out:
        d = os.path.dirname(os.path.abspath(out))
        if d and not os.path.isdir(d):
            os.makedirs(d)
        with io.open(out, "w", encoding="utf-8", newline="\n") as fh:
            fh.write(text + "\n")
        print("written: %s" % out)
    sys.exit(1 if total_bad else 0)


if __name__ == "__main__":
    main()
