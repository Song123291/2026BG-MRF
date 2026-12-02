#!/usr/bin/env python
# FREEZE_ROUND.PY -- FREEZE THIS ROUND's INPUTS WITH THE OFFICIAL TOOL.
#
# IDENTITY: EXP-20261122-NTN-CFORESID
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
# freeze leaves the snapshot's own bytes changed and gate G14 would fail.
# The second freeze hashes the stamped snapshot and re-stamps it with the
# SAME value (the config_hash field is excluded from the hash), so the
# second freeze is IDEMPOTENT and G14 passes.
#
# THE LIST:
#   (A) THIS ROUND's OWN ARTEFACTS (the card, the config, the driver, the
#       src, the tools).
#   (B) THE UPSTREAM ROUND's src (THE HARNESS THIS ROUND CALLS). FREEZING
#       IT MAKES THE HARNESS PART OF THIS ROUND's IDENTITY: A CHANGE IN
#       IT INVALIDATES THE DELIVERED RESULTS.
#   (C) THE UPSTREAM ROUND's DELIVERED TABLES AND PER-SLOT CHECKPOINTS
#       (THE REFERENCE OF CONDITION A).
#   (D) THE READ-ONLY FROZEN SOURCES THE SIX ARMS DEPEND ON.
import os
import runpy
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(HERE))))
RUN_REL = "00_research/runs/EXP-20261122-NTN-CFORESID"
CURVE_REL = "00_research/runs/EXP-20261120-NTN-SIX-ARM-CURVE"
PARENT_REL = "00_research/runs/EXP-20261120-NTN-SIX-ARM"
V3_REL = "项目迁移/experiments/CONTINUOUS_REPAIR_V3_20261110/src"
MCL_REL = "项目迁移/experiments/MRF_CLOSED_LOOP_REPAIR_20261111/src"
VALID_REL = "项目迁移/experiments/ALGORITHM_VALIDATION_20261109/src"
FA_REL = "项目迁移/experiments/BGMRF_TDLC_OTFS_EQSNR_FULLADAPT_SNR_P_20261104/src"
TUD_REL = "项目迁移/experiments/BGMRF_TDLC_UAMP_BP_EM_DIAG_20261029/src"
ES_REL = "项目迁移/experiments/BGMRF_TDLC_OTFS_EQSNR_PQ_KNOWNNOISE_L1_20261102/src"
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


# ---- (A) THIS ROUND's OWN ARTEFACTS -------------------------------------
add(RUN_REL + "/run_cfo.m")
add(RUN_REL + "/card.md")
add(RUN_REL + "/config_snapshot.yaml")
add(RUN_REL + "/report/PAPER_CLAIMS_ZH.template.md")
add_dir(RUN_REL + "/src", [".m"])
add_dir(RUN_REL + "/tools", [".py"])

# ---- (B) THE UPSTREAM ROUND's HARNESS (THE CODE THIS ROUND CALLS) -----
add_dir(PARENT_REL + "/src", [".m"])

# ---- (C) THE UPSTREAM's DELIVERY (THE REFERENCE OF CONDITION A) -------
add_dir(CURVE_REL + "/results/case", [".csv"])
for n in ("per_case_all.csv", "summary_by_snr.csv", "gains_by_snr.csv",
          "cost_by_snr.csv"):
    add(CURVE_REL + "/results/" + n)

# ---- (D) THE READ-ONLY FROZEN SOURCES THE SIX ARMS DEPEND ON ---------
add_dir(V3_REL, [".m"])
add_dir(MCL_REL, [".m"])
add_dir(VALID_REL, [".m"])
add_dir(FA_REL, [".m"])
add_dir(TUD_REL, [".m"])
add_dir(ES_REL, [".m"])
add_dir(PROD_REL + "/common", [".m"])
add_dir(PROD_REL + "/config", [".m"])
add_dir(PROD_REL + "/algorithms/gmd_gamp_sbl", [".m"])
add_dir(PROD_REL + "/algorithms/nig_prior_uamp", [".m"])

print("the file list has %d files" % len(files))

args = ["freeze_config.py", "--exp", "EXP-20261122-NTN-CFORESID", "--root", ROOT]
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
