#!/bin/sh
# RUN_ALL.SH -- THE WHOLE ROUND, IN ORDER.
#
# IDENTITY: EXP-20261126-NTN-MRF-ATTRIB
#
# THE ORDER MATTERS:
#   SMOKE  -> the seven arms run and the production arm is bit for bit the
#             upstream one (the faithfulness gate) BEFORE anything is frozen;
#   FREEZE -> the identity and the manifest are sealed BEFORE the results;
#   MAIN   -> Block A (the integer-grid proxy, the seven arms);
#   MAINOFF-> Block B (the continuous-truth world, the four arms);
#   STATS  -> the tables (the numbers the report reads);
#   CHECKS -> the five-segment independent verdict (re-reads the files on disk);
#   FIGURES-> the figures (their inputs are copies of the delivered tables);
#   REPORT -> the Chinese report (every number read from a table);
#   ARCHIVE-> the registry, the ledger, the open issues, the changelog;
#   GATES  -> the archive's own machine checks.
#
# EVERY STEP IS **RESUMABLE**: A STEP THAT IS ALREADY DONE IS SKIPPED.
set -e
RUN="<WORKTREE>/00_research/runs/EXP-20261126-NTN-MRF-ATTRIB"
S="<WORKTREE>/.claude/skills/research-algorithm-lifecycle/scripts"
PY="<USER>/.venv-html-to-docx/Scripts/python.exe"
cd "$RUN"

echo "== SMOKE =="
matlab -batch "addpath('src'); attr_main('SMOKE');"

echo "== FREEZE (twice; the seal is idempotent) =="
matlab -batch "addpath('src'); addpath('tools'); attr_freeze(pwd);"
matlab -batch "addpath('src'); addpath('tools'); attr_freeze(pwd);"

echo "== MAIN (Block A) =="
matlab -batch "addpath('src'); attr_main('MAIN');"

echo "== MAIN-OFFGRID (Block B) =="
matlab -batch "addpath('src'); attr_main('MAINOFF');"

echo "== STATS =="
matlab -batch "addpath('src'); attr_main('STATS');"

echo "== CHECKS =="
matlab -batch "addpath('src'); attr_main('CHECKS');"

echo "== FIGURES =="
matlab -batch "addpath('src'); attr_main('FIGURES');"

echo "== REPORT =="
"$PY" tools/attr_report.py

echo "== ARCHIVE =="
"$PY" tools/register_round.py IN_PROGRESS
"$PY" tools/register_round.py IMPLEMENTED
"$PY" tools/register_round.py EXECUTED
"$PY" tools/write_ledger.py
"$PY" tools/update_open_issues.py
"$PY" tools/write_changelog.py
"$PY" tools/make_claim_statement.py
"$PY" tools/register_round.py VERIFIED --claim --claim-level FACT_VERIFIED
"$PY" "$S/report_status.py" --root "<WORKTREE>"

echo "== GATES =="
"$PY" "$S/validate_structure.py" --root "<WORKTREE>"
"$PY" "$S/check_state_transitions.py" --root "<WORKTREE>"
"$PY" "$S/verify_ledger.py" --root "<WORKTREE>"
"$PY" "$S/audit_parameters.py" --root "<WORKTREE>" --exp EXP-20261126-NTN-MRF-ATTRIB
"$PY" "$S/verify_hypothesis_direction.py" --root "<WORKTREE>"
echo "== DONE =="
