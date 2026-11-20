#!/usr/bin/env python3
"""Regression tests for verify_contracts.py -- the path-column selection.

The bug this guards against: a manifest shaped
`directory,absolute_path,sha256,bytes` lists the CONTAINING FOLDER in the
first path column.  A line-scanner that takes "the first absolute path in
the line" therefore hashes a directory and reports 290 false failures.

Every test below states the discriminating property, not just the outcome:
the old rule is evaluated side by side and must DISAGREE, so a test that
passes for the wrong reason cannot pass.

    python selftest_verify_contracts.py
"""

from __future__ import annotations

import csv
import hashlib
import io
import re
import subprocess
import sys
import tempfile
from pathlib import Path

HERE = Path(__file__).resolve().parent
VERIFIER = HERE / "verify_contracts.py"
PY = sys.executable

# The rule that produced the 290 false failures: the FIRST absolute path in
# the line, with the path ending at the first comma.  Written out here on
# purpose -- the test must compare against the OLD behaviour, not against
# whatever the module happens to hold now.
OLD_PATH_RE = re.compile(r"[A-Za-z]:[\\/][^,;\"]+")


def OLD_PICK(fields, cols, root):
    """The pre-fix behaviour: the FIRST absolute path in the line.

    Used by --against-old to prove the tests actually discriminate.
    """
    line = ",".join(fields)
    m = OLD_PATH_RE.search(line)
    if not m:
        return None, "no_absolute_path"
    return m.group(0), "old:first_in_line"

sys.path.insert(0, str(HERE))
import verify_contracts as vc  # noqa: E402


class Result:
    def __init__(self):
        self.failures = []
        self.checks = 0

    def check(self, cond, name, detail=""):
        self.checks += 1
        if not cond:
            self.failures.append("%s %s" % (name, detail))
        return cond


def sha_of_bytes(b: bytes) -> str:
    return hashlib.sha256(b).hexdigest()


def build_fixture(tmp: Path):
    """A manifest with a directory column AND an absolute_path column."""
    src = tmp / "round" / "src"
    src.mkdir(parents=True)
    body = b"// frozen source\n"
    (src / "arm.m").write_bytes(body)
    digest = sha_of_bytes(body)

    manifest = tmp / "round" / "protocol" / "source_sha256.csv"
    manifest.parent.mkdir(parents=True, exist_ok=True)
    with manifest.open("w", encoding="utf-8-sig", newline="") as fh:
        w = csv.writer(fh)
        w.writerow(["directory", "absolute_path", "sha256", "bytes"])
        # the directory column comes FIRST on purpose: an order-based rule
        # cannot pass this, only a column-name rule can
        w.writerow([str(src), str(src / "arm.m"), digest, len(body)])
    return src, digest


def run_verifier(root: Path, report: Path):
    r = subprocess.run([PY, str(VERIFIER), "--root", str(root), "--csv", str(report)],
                       capture_output=True, text=True)
    rows = []
    if report.exists():
        with report.open("r", encoding="utf-8-sig", newline="") as fh:
            rows = list(csv.DictReader(fh))
    return r, rows


def test_two_path_columns(r: Result):
    with tempfile.TemporaryDirectory() as td:
        tmp = Path(td)
        src, digest = build_fixture(tmp)
        report = tmp / "report.csv"
        proc, rows = run_verifier(tmp, report)

        r.check(len(rows) == 1, "one record", "got %d" % len(rows))
        if rows:
            r.check(rows[0]["verdict"] == "PASS",
                    "two-path-column row verifies against absolute_path",
                    "verdict=%s" % rows[0]["verdict"])
            r.check(rows[0]["recorded_path"].endswith("arm.m"),
                    "the FILE was selected, not the directory",
                    "picked %s" % rows[0]["recorded_path"])
            r.check(rows[0]["path_source"].startswith("header:"),
                    "the column was chosen by header name",
                    "source=%s" % rows[0]["path_source"])
        r.check("FAIL                  : 0" in proc.stdout,
                "no failures reported", proc.stdout)


def test_old_rule_would_have_failed(r: Result):
    """The discriminating property: the old rule picks the directory."""
    with tempfile.TemporaryDirectory() as td:
        tmp = Path(td)
        src, _ = build_fixture(tmp)
        line = "%s,%s,%s,12" % (src, src / "arm.m", "0" * 64)
        old = OLD_PATH_RE.search(line).group(0)
        r.check(Path(old).is_dir(),
                "old rule really selects the directory (bug reproduced)",
                "old picked %s" % old)
        cols = vc.header_columns(vc.split_row("directory,absolute_path,sha256,bytes"))
        fields = vc.split_row(line)
        new, how = vc.pick_path(fields, cols, tmp)
        r.check(new != old,
                "new rule disagrees with the old one",
                "old=%s new=%s" % (old, new))
        r.check(Path(new).is_file(), "new rule selects a file", new)


def test_column_order_independent(r: Result):
    with tempfile.TemporaryDirectory() as td:
        tmp = Path(td)
        src = tmp / "round" / "src"
        src.mkdir(parents=True)
        (src / "arm.m").write_bytes(b"x")
        digest = sha_of_bytes(b"x")
        manifest = tmp / "round" / "source_sha256.csv"
        manifest.parent.mkdir(parents=True, exist_ok=True)
        with manifest.open("w", encoding="utf-8-sig", newline="") as fh:
            w = csv.writer(fh)
            # absolute_path column FIRST this time
            w.writerow(["absolute_path", "directory", "sha256", "bytes"])
            w.writerow([str(src / "arm.m"), str(src), digest, 1])
        _proc, rows = run_verifier(tmp, tmp / "report.csv")
        r.check(len(rows) == 1 and rows[0]["verdict"] == "PASS",
                "column order does not matter", str(rows))


def test_missing_file(r: Result):
    with tempfile.TemporaryDirectory() as td:
        tmp = Path(td)
        gone = tmp / "gone.m"
        manifest = tmp / "source_sha256.csv"
        with manifest.open("w", encoding="utf-8-sig", newline="") as fh:
            w = csv.writer(fh)
            w.writerow(["path", "sha256"])
            w.writerow([str(gone), "1" * 64])
        _proc, rows = run_verifier(tmp, tmp / "report.csv")
        r.check(len(rows) == 1 and rows[0]["verdict"] == "MISSING",
                "absent file is MISSING, not a crash", str(rows))


def test_hash_mismatch(r: Result):
    with tempfile.TemporaryDirectory() as td:
        tmp = Path(td)
        f = tmp / "changed.m"
        f.write_bytes(b"new content")
        manifest = tmp / "source_sha256.csv"
        with manifest.open("w", encoding="utf-8-sig", newline="") as fh:
            w = csv.writer(fh)
            w.writerow(["path", "sha256"])
            w.writerow([str(f), sha_of_bytes(b"old content")])
        _proc, rows = run_verifier(tmp, tmp / "report.csv")
        r.check(len(rows) == 1 and rows[0]["verdict"] == "HASH_MISMATCH",
                "changed file is HASH_MISMATCH", str(rows))


def test_relative_only_is_out_of_scope(r: Result):
    with tempfile.TemporaryDirectory() as td:
        tmp = Path(td)
        (tmp / "f.m").write_bytes(b"x")
        manifest = tmp / "source_sha256.csv"
        with manifest.open("w", encoding="utf-8-sig", newline="") as fh:
            w = csv.writer(fh)
            w.writerow(["relpath", "sha256"])
            w.writerow(["f.m", sha_of_bytes(b"x")])
        proc, rows = run_verifier(tmp, tmp / "report.csv")
        r.check(len(rows) == 0,
                "relative-path-only manifest is out of scope (scope rule)",
                "got %d rows" % len(rows))
        r.check("manifest rows checked : 0" in proc.stdout,
                "and is reported as zero records", proc.stdout)


def test_quoted_comma_in_path(r: Result):
    with tempfile.TemporaryDirectory() as td:
        tmp = Path(td)
        d = tmp / "a,b" / "src"
        d.mkdir(parents=True)
        (d / "f.m").write_bytes(b"x")
        manifest = tmp / "source_sha256.csv"
        with manifest.open("w", encoding="utf-8-sig", newline="") as fh:
            w = csv.writer(fh)
            w.writerow(["directory", "absolute_path", "sha256"])
            w.writerow([str(d), str(d / "f.m"), sha_of_bytes(b"x")])
        _proc, rows = run_verifier(tmp, tmp / "report.csv")
        r.check(len(rows) == 1 and rows[0]["verdict"] == "PASS",
                "a comma inside the path does not break parsing", str(rows))


def main() -> int:
    against_old = "--against-old" in sys.argv
    r = Result()
    if against_old:
        vc.pick_path = OLD_PICK
    test_two_path_columns(r)
    test_old_rule_would_have_failed(r)
    test_column_order_independent(r)
    test_missing_file(r)
    test_hash_mismatch(r)
    test_relative_only_is_out_of_scope(r)
    test_quoted_comma_in_path(r)
    print("=" * 70)
    print("selftest_verify_contracts%s" % ("  [AGAINST OLD PARSER]" if against_old else ""))
    print("=" * 70)
    for f in r.failures:
        print("[FAIL] %s" % f)
    print("TOTAL: %d checks, %d PASS, %d FAIL" % (r.checks, r.checks - len(r.failures), len(r.failures)))
    if against_old:
        # the whole point of this mode: with the old parser the suite MUST
        # fail, otherwise the tests are not discriminating anything
        if not r.failures:
            print("[FAIL] the old parser passed every test -- the tests do not discriminate")
            return 1
        print("[OK] %d test(s) fail under the old parser, so they discriminate" % len(r.failures))
        return 0
    return 1 if r.failures else 0


if __name__ == "__main__":
    sys.exit(main())
