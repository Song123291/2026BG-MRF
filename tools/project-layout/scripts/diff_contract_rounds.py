#!/usr/bin/env python3
"""Diff two contract-verification rounds record by record.

Answers the only question that matters for a reorganisation: did the tree
CHANGE any contract verdict?  A change in the VERIFIER (a fixed parser) is
not a change in the tree, and this script separates the two.

Records are matched on (manifest, expected_sha256) rather than on the path,
because a fixed parser may legitimately point at a different column of the
same row.

    python diff_contract_rounds.py --before <csv> --after <csv>
"""

from __future__ import annotations

import argparse
import collections
import csv
import io
import sys

CHECKED = ("PASS", "MISSING", "HASH_MISMATCH", "UNREADABLE")


def load(path):
    rows = list(csv.DictReader(io.open(path, encoding="utf-8-sig")))
    keyed = collections.defaultdict(list)
    for r in rows:
        keyed[(r["manifest"], r["expected_sha256"])].append(r)
    return rows, keyed


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--before", required=True)
    ap.add_argument("--after", required=True)
    ap.add_argument("--csv", default=None)
    args = ap.parse_args()

    b_rows, b_key = load(args.before)
    a_rows, a_key = load(args.after)

    print("records before : %d" % len(b_rows))
    print("records after  : %d" % len(a_rows))
    same_set = set(b_key) == set(a_key)
    print("record set identical (manifest, expected_sha256): %s" % ("YES" if same_set else "NO"))
    if not same_set:
        only_b = set(b_key) - set(a_key)
        only_a = set(a_key) - set(b_key)
        print("   only before: %d   only after: %d" % (len(only_b), len(only_a)))
        for k in list(only_b)[:5]:
            print("     - %s" % (k,))
        for k in list(only_a)[:5]:
            print("     + %s" % (k,))

    matrix = collections.Counter()
    regressions = []   # was a real PASS, now not PASS
    newly_checked = []  # was UNREADABLE (never actually verified), now has a verdict
    for key, brows in b_key.items():
        arows = a_key.get(key)
        if not arows:
            continue
        for br, ar in zip(brows, arows):
            matrix[(br["verdict"], ar["verdict"])] += 1
            if br["verdict"] == "PASS" and ar["verdict"] != "PASS":
                regressions.append((br, ar))
            if br["verdict"] == "UNREADABLE" and ar["verdict"] in ("PASS", "HASH_MISMATCH", "MISSING"):
                newly_checked.append((br, ar))

    print()
    print("verdict transitions (before -> after):")
    for (b, a), n in sorted(matrix.items(), key=lambda kv: -kv[1]):
        flag = ""
        if b == "PASS" and a != "PASS":
            flag = "   <-- REGRESSION"
        if b == "UNREADABLE" and a != "UNREADABLE":
            flag = "   (was never actually verified)"
        print("   %-16s -> %-16s %6d%s" % (b, a, n, flag))

    print()
    print("records that PASSED before and do not pass now : %d" % len(regressions))
    for br, ar in regressions[:20]:
        print("   %s" % ar["recorded_path"])
    print("records that were UNREADABLE before (never checked) and now have a verdict: %d"
          % len(newly_checked))
    verdicts = collections.Counter(ar["verdict"] for _b, ar in newly_checked)
    for k, v in sorted(verdicts.items()):
        print("   now %-16s %d" % (k, v))

    if args.csv:
        with io.open(args.csv, "w", encoding="utf-8-sig", newline="") as fh:
            w = csv.writer(fh)
            w.writerow(["manifest", "recorded_path", "before_verdict", "after_verdict",
                        "expected_sha256", "actual_after", "note"])
            for br, ar in regressions:
                w.writerow([ar["manifest"], ar["recorded_path"], br["verdict"], ar["verdict"],
                            ar["expected_sha256"], ar.get("actual", ""), "REGRESSION"])
            for br, ar in newly_checked:
                w.writerow([ar["manifest"], ar["recorded_path"], br["verdict"], ar["verdict"],
                            ar["expected_sha256"], ar.get("actual", ""), "newly_checked"])
        print("report: %s" % args.csv)
    return 0


if __name__ == "__main__":
    sys.exit(main())
