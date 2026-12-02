#!/usr/bin/env python
# FREEZE_ROUND.PY -- FREEZE THIS ROUND's INPUTS WITH THE OFFICIAL TOOL.
#
# IDENTITY: EXP-20261122-NTN-SECOND-FAMILY
#
# THE OFFICIAL TOOL IS
#   .claude/skills/research-algorithm-lifecycle/scripts/freeze_config.py
# IT IS **CALLED AS IT IS** (runpy), SO THE FREEZE LIST, THE CSV COLUMNS
# AND THE config_hash STAMPING ARE THE OFFICIAL ONES. THIS WRAPPER ONLY
# BUILDS THE (LONG) FILE LIST, BECAUSE THE COMMAND LINE WOULD EXCEED THE
# WINDOWS LIMIT.
#
# USAGE:
#   python freeze_round.py [--dry-run]
#
# ⚠️ **THE FREEZE MUST BE RUN TWICE.** The tool computes the hashes FIRST
# and stamps the config_hash into the snapshot AFTERWARD, so the first
# freeze leaves the snapshot's own bytes changed and gate G11 would fail.
# The second freeze hashes the stamped snapshot and re-stamps it with the
# SAME value (the config_hash field is excluded from the hash), so the
# second freeze is IDEMPOTENT and G11 passes.
#
# THE FREEZE LIST INCLUDES:
#   * THIS ROUND's OWN src AND ITS TOOLS (INCLUDING THE ARM IMPLEMENTATION
#     FILES -- the gap of the two parent rounds),
#   * **BOTH SIDES** OF EVERY BIT-IDENTICAL COPY (the six-arm round's src
#     and this round's copies of the nt6_* files; the PCVARIANTS round's
#     src and this round's copies of the tsr_pc_* files; the frozen
#     channel generator and this round's copy of it),
#   * THE SECOND FAMILY's 40 CHANNEL FILES (THE ROUND's PRIMARY INPUT),
#   * THE READ-ONLY FAMILY-1 DELIVERED ROWS (THE TWO UPSTREAM ROUNDS'
#     PER-SLOT CHECKPOINTS, WHICH THIS ROUND READS FOR THE COMPARISON),
#   * THE READ-ONLY FROZEN ALGORITHM SOURCES THE NINE ARMS DEPEND ON.
import os
import runpy
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(HERE))))
RUN_REL = "00_research/runs/EXP-20261122-NTN-SECOND-FAMILY"
SIX_REL = "00_research/runs/EXP-20261120-NTN-SIX-ARM"
CURVE_REL = "00_research/runs/EXP-20261120-NTN-SIX-ARM-CURVE"
PCV_REL = "00_research/runs/EXP-20261122-NTN-PCVARIANTS"
V3_REL = "项目迁移/experiments/CONTINUOUS_REPAIR_V3_20261110/src"
MCL_REL = "项目迁移/experiments/MRF_CLOSED_LOOP_REPAIR_20261111/src"
FA_REL = "项目迁移/experiments/BGMRF_TDLC_OTFS_EQSNR_FULLADAPT_SNR_P_20261104/src"
TUD_REL = "项目迁移/experiments/BGMRF_TDLC_UAMP_BP_EM_DIAG_20261029/src"
GEN_REL = "项目迁移/experiments/NTN_SCENARIO_CHANNEL_IMPLEMENTATION_20261112"
PROD_REL = "项目迁移/current_program_r2"

files = []


def add(rel):
    p = os.path.join(ROOT, rel.replace("/", os.sep))
    if not os.path.exists(p):
        sys.exit("MISSING FILE TO FREEZE: %s" % rel)
    files.append(rel)


def add_dir(rel, suffixes):
    d = os.path.join(ROOT, rel.replace("/", os.sep))
    if not os.path.isdir(d):
        sys.exit("MISSING DIRECTORY: %s" % rel)
    for name in sorted(os.listdir(d)):
        if any(name.endswith(s) for s in suffixes):
            add(rel + "/" + name)


def add_dir_if_exists(rel, suffixes):
    d = os.path.join(ROOT, rel.replace("/", os.sep))
    if not os.path.isdir(d):
        return
    for name in sorted(os.listdir(d)):
        if any(name.endswith(s) for s in suffixes):
            p = os.path.join(d, name)
            if os.path.exists(p):
                add(rel + "/" + name)


# ---- (A) THIS ROUND's OWN ARTEFACTS -----------------------------------
add_dir_if_exists(RUN_REL + "/src", [".m"])
add_dir_if_exists(RUN_REL + "/tools", [".py"])
add(RUN_REL + "/card.md")
add(RUN_REL + "/config_snapshot.yaml")
add_dir_if_exists(RUN_REL + "/evidence", [".md", ".txt", ".csv"])
add_dir_if_exists(RUN_REL + "/report", [".md"])
add_dir_if_exists(RUN_REL + "/docs", [".png", ".md"])

# ---- (B) THE SOURCE OF THIS ROUND's BIT-IDENTICAL COPIES --------------
# FREEZING BOTH SIDES PROVES THE COPIES ARE BIT-IDENTICAL.
add_dir(SIX_REL + "/src", [".m"])
add_dir(PCV_REL + "/src", [".m"])
# THE CHANNEL GENERATOR: THE READ-ONLY ORIGINAL AND THIS ROUND's COPY.
add_dir(GEN_REL + "/src", [".m"])
add_dir(GEN_REL + "/tools", [".m"])
add_dir(GEN_REL + "/tests", [".m"])
add(GEN_REL + "/protocol/CONFIG.json")
add(GEN_REL + "/protocol/SEEDS.csv")
add(GEN_REL + "/checks.txt")
add_dir(RUN_REL + "/channel_gen/src", [".m"])
add_dir(RUN_REL + "/channel_gen/tools", [".m"])
add_dir(RUN_REL + "/channel_gen/tests", [".m"])
add(RUN_REL + "/channel_gen/protocol/CONFIG.json")
add(RUN_REL + "/channel_gen/protocol/SEEDS.csv")
add(RUN_REL + "/channel_gen/checks.txt")

# ---- (C) THE SECOND FAMILY's 40 CHANNEL FILES (THE PRIMARY INPUT) -----
add_dir(RUN_REL + "/channel_gen/data/cases", [".mat"])

# ---- (D) THE READ-ONLY FROZEN ALGORITHM SOURCES -----------------------
for n in ("v3_pc_model.m", "v3_pc_grad_res.m"):
    add(V3_REL + "/" + n)
for n in ("mcl_config.m", "mcl_arm.m"):
    add(MCL_REL + "/" + n)
add(FA_REL + "/fa_config.m")
for n in ("tud_config.m", "tud_solve.m", "tud_grid.m"):
    add(TUD_REL + "/" + n)
add(PROD_REL + "/algorithms/nig_prior_uamp/fun5_nigprior_uamp_v2.m")
add(PROD_REL + "/common/uamp_likelihood_paper_local.m")
add(PROD_REL + "/config/uamp5_config_v1.m")

# ---- (E) THE FAMILY-1 DELIVERED ROWS (READ-ONLY) ----------------------
add_dir(CURVE_REL + "/results/case", [".csv"])
add_dir(PCV_REL + "/results/case", [".csv"])
for rel in (CURVE_REL, PCV_REL, SIX_REL):
    add(rel + "/card.md")
    add(rel + "/source_sha256.csv")
    add(rel + "/checks.txt")

# ---- (F) THE DELIVERED TABLES AND THE FIGURES' SOURCE DATA -----------
for n in ("per_case_all.csv", "summary_by_snr.csv", "gains_by_snr.csv",
          "cost_by_snr.csv", "gains_paired_by_snr.csv",
          "occupied_cell_by_snr.csv", "alpha_mechanism_by_snr.csv",
          "trajectory_by_snr_round.csv", "mstep_sweeps_by_snr.csv",
          "channel_structure_comparison.csv",
          "fidelity_gate.csv", "generator_checks_reconciliation.csv"):
    # ⚠️ **results/checks_table.csv IS DELIBERATELY NOT FROZEN**: IT IS THE
    # ACCEPTANCE SUITE's OWN OUTPUT, AND IT IS WRITTEN **AFTER** THE FREEZE
    # (THE FREEZE MUST PRECEDE THE GATE THAT READS THE MANIFEST). FREEZING
    # IT WOULD MAKE THE GATE FAIL ON ITS OWN OUTPUT.
    p = os.path.join(ROOT, RUN_REL.replace("/", os.sep), "results", n)
    if os.path.exists(p):
        add(RUN_REL + "/results/" + n)
add_dir_if_exists(RUN_REL + "/data", [".csv"])

print("the file list has %d files" % len(files))

args = ["freeze_config.py", "--exp", "EXP-20261122-NTN-SECOND-FAMILY", "--root", ROOT]
if "--dry-run" in sys.argv:
    args.append("--dry-run")
else:
    args.append("--force")
for f in files:
    args.append("--file")
    args.append(f)

sys.argv = args
script = os.path.join(ROOT, ".claude", "skills", "research-algorithm-lifecycle",
                      "scripts", "freeze_config.py")
if not os.path.exists(script):
    sys.exit("the official freeze tool is missing: %s" % script)
try:
    runpy.run_path(script, run_name="__main__")
except SystemExit as exc:
    sys.exit(exc.code)
