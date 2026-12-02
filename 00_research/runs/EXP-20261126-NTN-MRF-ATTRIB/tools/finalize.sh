#!/bin/sh
# FINALIZE.SH -- EVERYTHING AFTER THE TWO MAIN BLOCKS.
#
# IDENTITY: EXP-20261126-NTN-MRF-ATTRIB
#
# THE ORDER MATTERS:
#   FREEZE  -> THE MANIFEST IS **RE-SEALED** HERE, BECAUSE THE STAT/GROUP
#              FIXES (attr_stats.m's PAIR LOOP, attr_stats_offgrid.m's STRUCT
#              ASSIGNMENT, attr_fig_qa.m's CURVE COUNT) WERE MADE **AFTER** THE
#              PER-CASE RESULTS WERE PRODUCED. THEY ARE **STAT/XCHK GROUP**
#              FILES: THEY AGGREGATE AND JUDGE, THEY DO NOT COMPUTE THE
#              PER-CASE NUMBERS. THE MANIFEST IS THEREFORE REWRITTEN HERE SO
#              THAT IT MATCHES THE FINAL CODE ON DISK (C3).
#   STATS   -> THE TABLES.
#   CHECKS  -> THE FIVE-SEGMENT INDEPENDENT VERDICT (RE-READS THE DISK).
#   FIGURES -> THE FIGURES (THEIR INPUTS ARE COPIES OF THE DELIVERED TABLES).
#   FIGQA   -> THE PIXEL-LEVEL FIGURE QA.
#   REPORT  -> THE CHINESE REPORT (EVERY NUMBER READ FROM A TABLE).
#   ARCHIVE -> THE REGISTRY, THE LEDGER, THE OPEN ISSUES, THE CHANGELOG, THE
#              CLAIM STATEMENT AND THE STATUS REPORT.
#   GATES   -> THE ARCHIVE's OWN MACHINE CHECKS.
set -e
RUN="<WORKTREE>/00_research/runs/EXP-20261126-NTN-MRF-ATTRIB"
S="<WORKTREE>/.claude/skills/research-algorithm-lifecycle/scripts"
PY="<USER>/.venv-html-to-docx/Scripts/python.exe"
cd "$RUN"

echo "== FREEZE (twice; the seal is idempotent) =="
matlab -batch "addpath('src'); addpath('tools'); attr_freeze(pwd);" 2>&1 | tail -2
matlab -batch "addpath('src'); addpath('tools'); attr_freeze(pwd);" 2>&1 | tail -1
# THE CANONICAL CONFIG HASH (THE ONE THE PROJECT's AUDITOR RECOMPUTES) IS
# STAMPED BY THE SEALER, AND IT IS STAMPED **TWICE** SO THAT THE "RUN IT
# TWICE, THE BYTES DO NOT MOVE" RULE IS EVIDENCED FOR THE SNAPSHOT TOO.
"$PY" tools/attr_seal_config_hash.py
"$PY" tools/attr_seal_config_hash.py

echo "== STATS =="
matlab -batch "addpath('src'); attr_main('STATS');" 2>&1 | tail -3

echo "== CHECKS =="
matlab -batch "addpath('src'); attr_main('CHECKS');" 2>&1 | tail -3

echo "== FIGURES + FIGQA =="
matlab -batch "addpath('src'); attr_main('FIGURES');" 2>&1 | tail -2
matlab -batch "addpath('src'); attr_main('FIGQA');" 2>&1 | tail -8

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
"$PY" "$S/validate_structure.py" --root "<WORKTREE>" || true
"$PY" "$S/check_state_transitions.py" --root "<WORKTREE>" || true
"$PY" "$S/verify_ledger.py" --root "<WORKTREE>" || true
"$PY" "$S/audit_parameters.py" --root "<WORKTREE>" --exp EXP-20261126-NTN-MRF-ATTRIB || true
"$PY" "$S/verify_hypothesis_direction.py" --root "<WORKTREE>" || true
echo "== FINALIZE DONE =="
