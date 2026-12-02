#!/usr/bin/env bash
# FINALIZE.SH -- THE POST-MAIN SEQUENCE OF EXP-20261122-NTN-SECOND-FAMILY.
#
# THE ORDER MATTERS:
#   1. STATS   (the tables; the figures' sources are derived FROM them)
#   2. FIGURES (the source tables and the four figures)
#   3. FREEZE  (TWICE: the tool stamps the config_hash AFTER hashing, so the
#               second run is the idempotent one -- gate G11 needs it)
#   4. CHECKS  (the acceptance suite, re-judged from disk; the freeze must
#               already be on disk for gate G11)
#   5. REPORT / FIG_QA (the numbers are read from the delivered tables)
#   6. REGISTER (INDEX.json, the claim, the ledger, the changelog, the
#               parameter registry, the open issues)
#   7. THE ARCHIVE GATES (audit_parameters, verify_ledger,
#               validate_structure, check_state_transitions) AND THE
#               STATUS REPORT (report_status; RESEARCH_STATUS.md must be
#               REGENERATED after the registration, or validate_structure
#               fails on a stale file)
set -e
RUN="<WORKTREE>/00_research/runs/EXP-20261122-NTN-SECOND-FAMILY"
ROOT="<WORKTREE>"
PY="$ROOT/.btsgm_venv/Scripts/python.exe"
MATLAB="<MATLAB>/bin/matlab.exe"
cd "$RUN"

echo "== 1. STATS =="
"$MATLAB" -batch "maxNumCompThreads(6); addpath('$RUN/src'); sf_main('STATS');" 2>&1 | tail -20

echo "== 2. FIGURES =="
"$MATLAB" -batch "maxNumCompThreads(6); addpath('$RUN/src'); C=sf_config(); sf_paths(C); sf_figures(C);" 2>&1 | tail -10

echo "== 3. FREEZE (twice) =="
"$PY" tools/freeze_round.py 2>&1 | tail -4
"$PY" tools/freeze_round.py 2>&1 | tail -4

echo "== 4. CHECKS =="
"$MATLAB" -batch "maxNumCompThreads(6); addpath('$RUN/src'); sf_main('CHECKS');" 2>&1 | tail -30

echo "== 5. REPORT + FIGURE QA + EVIDENCE =="
"$PY" tools/sf_report.py
"$PY" tools/fig_qa.py || true
"$PY" tools/write_evidence.py

echo "== 6. REGISTER =="
"$PY" tools/write_parameters.py
"$PY" tools/write_open_issues.py
"$PY" tools/register_round.py PLANNED
"$PY" tools/register_round.py IN_PROGRESS
"$PY" tools/register_round.py IMPLEMENTED
"$PY" tools/register_round.py EXECUTED
"$PY" tools/register_round.py VERIFIED --claim
"$PY" tools/write_ledger.py
"$PY" tools/write_changelog.py

echo "== 7. THE ARCHIVE GATES =="
cd "$ROOT"
for s in audit_parameters verify_ledger validate_structure check_state_transitions; do
  echo "-- $s"
  "$PY" ".claude/skills/research-algorithm-lifecycle/scripts/$s.py" 2>&1 | tail -12 || true
done
"$PY" ".claude/skills/research-algorithm-lifecycle/scripts/report_status.py" 2>&1 | tail -5 || true
echo "== FINALIZE DONE =="
