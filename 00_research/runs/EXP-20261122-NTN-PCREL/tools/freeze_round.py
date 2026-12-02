#!/usr/bin/env python
# FREEZE_ROUND.PY -- FREEZE THIS ROUND's INPUTS WITH THE OFFICIAL TOOL.
#
# IDENTITY: EXP-20261122-NTN-PCREL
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
# freeze leaves the snapshot's own bytes changed and gate M10 would fail.
# The second freeze hashes the stamped snapshot and re-stamps it with the
# SAME value (the config_hash field is excluded from the hash), so the
# second freeze is IDEMPOTENT and M10 passes.
import os
import runpy
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(HERE))))
RUN_REL = "00_research/runs/EXP-20261122-NTN-PCREL"
CURVE_REL = "00_research/runs/EXP-20261120-NTN-SIX-ARM-CURVE"
PARENT_REL = "00_research/runs/EXP-20261120-NTN-SIX-ARM"
V3_REL = "项目迁移/experiments/CONTINUOUS_REPAIR_V3_20261110/src"
TSR_REL = "项目迁移/experiments/TDLC_SIX_ARM_REPAIRED_RERUN_20261111/src"
TSR_PROTO = "项目迁移/experiments/TDLC_SIX_ARM_REPAIRED_RERUN_20261111/protocol"
PROD_REL = "项目迁移/current_program_r2/common"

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
    """The same, but a file that does not exist yet is SKIPPED (the DEV
    stage writes the evidence CSVs, so the FIRST (pre-run) freeze cannot
    list them; the SECOND freeze can)."""
    d = os.path.join(ROOT, rel.replace("/", os.sep))
    if not os.path.isdir(d):
        return
    for name in sorted(os.listdir(d)):
        if any(name.endswith(s) for s in suffixes):
            p = os.path.join(d, name)
            if os.path.exists(p):
                add(rel + "/" + name)


# ---- (A) THIS ROUND's OWN ARTEFACTS -----------------------------------
add(RUN_REL + "/run_prc.m")
add(RUN_REL + "/card.md")
add(RUN_REL + "/config_snapshot.yaml")
add_dir(RUN_REL + "/src", [".m"])
add_dir(RUN_REL + "/tools", [".py"])
add_dir(RUN_REL + "/evidence", [".m", ".txt"])
add_dir_if_exists(RUN_REL + "/evidence", [".csv"])

# ---- (B) THE PARENT ROUND's HARNESS (THE SOURCES OF THIS ROUND's COPIES)
#      (FREEZING BOTH SIDES PROVES THE COPIES ARE BIT-IDENTICAL)
add_dir(PARENT_REL + "/src", [".m"])

# ---- (C) THE READ-ONLY FROZEN SOURCES THE ROUND DEPENDS ON ------------
for n in ("v3_pc_arm.m", "v3_pc_mstep.m", "v3_pc_model.m", "v3_pc_grad_res.m"):
    add(V3_REL + "/" + n)
for n in ("tsr_pc_arm_repair.m", "tsr_pc_mstep_repair.m", "tsr_ext_config.m"):
    add(TSR_REL + "/" + n)
add(TSR_PROTO + "/algorithm_identity.csv")
add(PROD_REL + "/uamp_likelihood_paper_local.m")

# ---- (D) THE REUSED ROWS (THE 280 PER-SLOT CHECKPOINTS + THE TABLES) --
add_dir(CURVE_REL + "/results/case", [".csv"])
for n in ("per_case_all.csv", "summary_by_snr.csv", "gains_by_snr.csv",
          "cost_by_snr.csv", "config_snapshot.yaml"):
    add(CURVE_REL + "/results/" + n if n.endswith(".csv") else CURVE_REL + "/" + n)

print("the file list has %d files" % len(files))

args = ["freeze_config.py", "--exp", "EXP-20261122-NTN-PCREL", "--root", ROOT]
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
