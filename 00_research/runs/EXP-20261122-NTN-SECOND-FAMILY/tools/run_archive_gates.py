#!/usr/bin/env python
# RUN_ARCHIVE_GATES.PY -- RUN THE FOUR ARCHIVE GATES AND RECORD THEIR RESULT.
#
# IDENTITY: EXP-20261122-NTN-SECOND-FAMILY
#
# THE FOUR GATES (research-algorithm-lifecycle):
#   audit_parameters / verify_ledger / validate_structure / check_state_transitions
# THEIR OUTPUT IS **CAPTURED** IN results/archive_gates.csv AND PUT INTO THE
# DELIVERY REPORT (THE COORDINATING SESSION ASKED FOR IT EXPLICITLY).
#
# ⚠️ A GATE THAT FAILS ON **ANOTHER** EXPERIMENT IS **NOT** THIS ROUND's
# FAILURE: THE LINE IS REPORTED AS IT IS, AND THE OWNING ROUND IS NAMED.
import csv
import io
import os
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(HERE))))
RUN = os.path.join(ROOT, "00_research", "runs", "EXP-20261122-NTN-SECOND-FAMILY")
RES = os.path.join(RUN, "results")
PY = sys.executable
SCRIPTS = os.path.join(ROOT, ".claude", "skills", "research-algorithm-lifecycle", "scripts")
GATES = ["audit_parameters", "verify_ledger", "validate_structure", "check_state_transitions"]

rows = []
n_fail_ours = 0
for g in GATES:
    cmd = [PY, os.path.join(SCRIPTS, g + ".py")]
    if g == "audit_parameters":
        cmd += ["--exp", "EXP-20261122-NTN-SECOND-FAMILY"]
    p = subprocess.run(cmd, capture_output=True, text=True, cwd=ROOT)
    out = (p.stdout or "") + (p.stderr or "")
    npass = out.count("[PASS]")
    nfail = out.count("[FAIL]")
    nwarn = out.count("[WARN]")
    # THE FAILING LINES THAT BELONG TO **ANOTHER** EXPERIMENT.
    others = []
    for line in out.split("\n"):
        if "[FAIL]" in line and "EXP-20261122-NTN-SECOND-FAMILY" not in line:
            others.append(line.strip())
    mine = []
    for line in out.split("\n"):
        if "[FAIL]" in line and "EXP-20261122-NTN-SECOND-FAMILY" in line:
            mine.append(line.strip())
    if mine:
        n_fail_ours += len(mine)
    rows.append((g, npass, nfail, nwarn, p.returncode,
                 " | ".join(mine) if mine else "-",
                 " | ".join(others) if others else "-"))
    print("%-24s PASS=%-4d FAIL=%-3d WARN=%-3d exit=%d" % (g, npass, nfail, nwarn, p.returncode))
    for o in others:
        print("      (ANOTHER ROUND's failure, NOT ours): %s" % o[:160])

out_csv = os.path.join(RES, "archive_gates.csv")
with io.open(out_csv, "w", encoding="utf-8", newline="") as fh:
    wr = csv.writer(fh)
    wr.writerow(["the_gate", "the_n_pass", "the_n_fail", "the_n_warn", "the_exit_code",
                 "the_failures_of_this_round", "the_failures_of_other_rounds"])
    for r in rows:
        wr.writerow(r)
print("ARCHIVE GATES: %d gates, %d failures of THIS ROUND -> %s" % (len(rows), n_fail_ours, out_csv))
sys.exit(1 if n_fail_ours else 0)
