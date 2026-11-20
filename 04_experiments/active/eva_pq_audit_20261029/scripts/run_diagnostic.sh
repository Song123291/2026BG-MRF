#!/bin/bash
# RUN_DIAGNOSTIC.sh -- launch the DIAGNOSTIC comparison in N independent
# MATLAB processes.
#
# This is NOT the formal comparison: the convergence gate failed for every
# arm (see dev/converge_report.txt), so the curves produced here are the
# BUDGET-LIMITED SNAPSHOTS and are labelled as diagnostic everywhere.
#
# usage: bash scripts/run_diagnostic.sh [NSLICES] [NCHANNELS]
set -u
ROOT="<WORKTREE>/eva_pq_audit_20261029"
N=${1:-12}
CH=${2:-20}
mkdir -p "$ROOT/logs"
echo "launching $N slices over $CH diagnostic channels"
for k in $(seq 1 $N); do
  matlab -batch "addpath('$ROOT/scripts'); ep5_run_slice($k,$N,[],$CH)" \
      > "$ROOT/logs/slice_$(printf '%02d' $k).log" 2>&1 &
done
wait
echo "all diagnostic slices finished"
