#!/bin/sh
# RUN_MAIN.sh -- THE TWO MAIN BLOCKS, SEQUENTIALLY.
#
# IDENTITY: EXP-20261126-NTN-MRF-ATTRIB
#
# **SEQUENTIALLY, NEVER IN PARALLEL**: (i) THE OBSERVATION's INPUT HASH IS
# SENSITIVE TO THE BLAS THREAD SCHEDULING, SO A CONCURRENT MATLAB INSTANCE
# COULD CHANGE THE HASH AND INVALIDATE THE CHECKPOINT; (ii) THE PROJECT's
# RECORDED LESSON: "CONCURRENT MATLAB INSTANCES SILENTLY DESTROY THE
# DELIVERED TABLES".
set -e
RUN="<WORKTREE>/00_research/runs/EXP-20261126-NTN-MRF-ATTRIB"
cd "$RUN"
echo "== MAIN (Block A: the integer-grid proxy, seven arms) =="
matlab -batch "addpath('src'); attr_main('MAIN');" 2>&1 | tee logs/main.log | tail -5
echo "== MAIN-OFFGRID (Block B: the continuous-truth world, four arms) =="
matlab -batch "addpath('src'); attr_main('MAINOFF');" 2>&1 | tee logs/mainoff.log | tail -5
echo "== BOTH BLOCKS DONE =="
