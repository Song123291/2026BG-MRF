#!/bin/bash
# RUN_FORMAL.SH -- launch the formal five-arm comparison as N independent
# MATLAB processes.
#
# This machine's Windows application-control policy blocks MATLAB's
# parallel-pool session DLL (nativesession.dll), so MATLAB's own pool cannot
# start.  The cases are independent and each is fully determined by its
# seeds, so running them in separate processes gives exactly the same
# results as a serial run.
#
# usage: bash scripts/run_formal.sh [NSLICES]
set -u
ROOT="<WORKTREE>/eva_pq_five_arm_20261028"
N=${1:-12}
mkdir -p "$ROOT/logs"
echo "launching $N slices (channels are interleaved: slice k takes k, k+N, ...)"
for k in $(seq 1 $N); do
  matlab -batch "addpath('$ROOT/scripts'); ep5_run_slice($k,$N)" \
      > "$ROOT/logs/slice_$(printf '%02d' $k).log" 2>&1 &
done
wait
echo "all slices finished"
