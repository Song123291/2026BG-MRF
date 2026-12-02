#!/usr/bin/env python
# FREEZE_ROUND.PY -- FREEZE THIS ROUND's INPUTS WITH THE OFFICIAL TOOL.
#
# IDENTITY: EXP-20261122-NTN-OFFGRID
#
# THE OFFICIAL TOOL IS
#   .claude/skills/research-algorithm-lifecycle/scripts/freeze_config.py
# IT IS **CALLED AS IT IS** (runpy), SO THE FREEZE LIST, THE config_hash
# STAMPING AND THE HASHES ARE THE OFFICIAL ONES. THIS WRAPPER ONLY
# BUILDS THE (LONG) FILE LIST, BECAUSE THE COMMAND LINE WOULD EXCEED THE
# WINDOWS LIMIT.
#
# THE ONE ADAPTATION: THE MANIFEST's HEADER. THE OFFICIAL TOOL WRITES
# `path,sha256,bytes,frozen_at`; THIS ROUND's OWN GATE M9 (src/og_checks.m)
# READS THE MANIFEST WITH THE COLUMNS `the_path` AND `the_sha256`. SO AFTER
# THE OFFICIAL TOOL HAS WRITTEN THE FILE, THE HEADER IS RENAMED AND
# **NOTHING ELSE**: EVERY PATH, EVERY HASH, EVERY BYTE COUNT AND EVERY
# TIMESTAMP IS COPIED VERBATIM. THE PATHS STAY **RELATIVE TO THE PROJECT
# ROOT**, EXACTLY AS THE OFFICIAL TOOL WRITES THEM (THE OTHER ROUNDS'
# MANIFESTS ARE RELATIVE TOO).
#
# USAGE:
#   python freeze_round.py [--dry-run]
#
# ⚠️ **THE FREEZE MUST BE RUN TWICE.** The tool computes the hashes FIRST
# and stamps the config_hash into the snapshot AFTERWARD, so the first
# freeze leaves the snapshot's own bytes changed and gate M9 would fail.
# The second freeze hashes the stamped snapshot and re-stamps it with the
# SAME value (the config_hash field is excluded from the hash), so the
# second freeze is IDEMPOTENT and M9 passes.
#
# THE PRECONDITIONS (THE OFFICIAL TOOL CHECKS THEM):
#   * THE ROUND IS REGISTERED IN 00_research/INDEX.json (tools/register_round.py)
#   * THIS ROUND's config_snapshot.yaml EXISTS AND HAS A `parameters:` BLOCK
#
# THE LIST:
#   (A) THIS ROUND's OWN ARTEFACTS (the card, the config, the driver, the
#       src, the tools).
#   (B) THE UPSTREAM ROUND's src (THE HARNESS THIS ROUND CALLS). FREEZING
#       IT MAKES THE HARNESS PART OF THIS ROUND's IDENTITY: A CHANGE IN
#       IT INVALIDATES THE DELIVERED RESULTS.
#   (C) THE UPSTREAM ROUNDS's DELIVERED TABLES AND PER-SLOT CHECKPOINTS
#       (THE REFERENCE OF CONDITION A -- THE GATES M5/M6 COMPARE THE GRID
#       WORLD AGAINST THEM, ROW BY ROW).
#   (D) THE READ-ONLY FROZEN SOURCES THE SEVEN ARMS DEPEND ON, PLUS THE
#       **CONTINUOUS-TRUTH CHANNEL FILES**: THIS ROUND's TRUTH IS THE
#       CONTINUOUS (delay, Doppler) STORED IN THE .mat CASES, SO THEY ARE
#       PART OF ITS IDENTITY (THE UPSTREAM's INTEGER-GRID DELIVERY CANNOT
#       SPEAK FOR THEM).
#
# THE DELIVERABLES (results/, figures/, data/, report/, evidence/,
# checks.txt) ARE **NOT** FROZEN: THEY ARE PRODUCED **AFTER** THE FREEZE,
# EXACTLY AS IN THE REFERENCE ROUND.
import csv
import io
import os
import runpy
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(HERE))))
RUN_REL = "00_research/runs/EXP-20261122-NTN-OFFGRID"
PARENT_REL = "00_research/runs/EXP-20261120-NTN-SIX-ARM"
CURVE_REL = "00_research/runs/EXP-20261120-NTN-SIX-ARM-CURVE"
PCREL_REL = "00_research/runs/EXP-20261122-NTN-PCREL"
PCVAR_REL = "00_research/runs/EXP-20261122-NTN-PCVARIANTS"
V3_REL = "项目迁移/experiments/CONTINUOUS_REPAIR_V3_20261110/src"
MCL_REL = "项目迁移/experiments/MRF_CLOSED_LOOP_REPAIR_20261111/src"
VALID_REL = "项目迁移/experiments/ALGORITHM_VALIDATION_20261109/src"
FA_REL = "项目迁移/experiments/BGMRF_TDLC_OTFS_EQSNR_FULLADAPT_SNR_P_20261104/src"
TUD_REL = "项目迁移/experiments/BGMRF_TDLC_UAMP_BP_EM_DIAG_20261029/src"
ES_REL = "项目迁移/experiments/BGMRF_TDLC_OTFS_EQSNR_PQ_KNOWNNOISE_L1_20261102/src"
PROD_REL = "项目迁移/current_program_r2"
NTN_REL = ("项目迁移/experiments/NTN_SCENARIO_CHANNEL_IMPLEMENTATION_20261112"
           "/data/cases")

files = []
DRY = "--dry-run" in sys.argv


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
add(RUN_REL + "/run_og.m")
add(RUN_REL + "/card.md")
add(RUN_REL + "/config_snapshot.yaml")
add_dir(RUN_REL + "/src", [".m"])
add_dir(RUN_REL + "/tools", [".py", ".txt"])   # THE TEXT FILES ARE THE REGISTRATION INPUTS

# ---- (B) THE UPSTREAM ROUND's HARNESS (THE CODE THIS ROUND CALLS) -----
# THE PARENT's src CARRIES nt6_config / nt6_paths / nt6_case_list /
# nt6_score / nt6_read_csv / nt6_write_table AND THE FIVE UPSTREAM ARMS.
add_dir(PARENT_REL + "/src", [".m"])

# ---- (C) THE UPSTREAM's DELIVERY (THE REFERENCE OF CONDITION A) -------
# THE GRID WORLD MUST REPRODUCE THESE ROW BY ROW (THE GATES M5/M6).
for _up in (CURVE_REL, PCREL_REL, PCVAR_REL):
    add_dir(_up + "/results/case", [".csv"])
    for n in ("per_case_all.csv", "summary_by_snr.csv", "gains_by_snr.csv",
              "cost_by_snr.csv"):
        add(_up + "/results/" + n)

# ---- (D) THE READ-ONLY FROZEN SOURCES THE SEVEN ARMS DEPEND ON ---------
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
# ---- (D2) THE CONTINUOUS TRUTH ITSELF (THE .mat CHANNEL CASES) --------
# THE 40 NTN CHANNELS ARE DELIBERATELY REUSED (THE CARD's PREMISE 4), AND
# THEIR **CONTINUOUS** (delay, Doppler) VALUES ARE WHAT THIS ROUND SCORES
# AGAINST, SO THEY ARE FROZEN HERE.
add_dir(NTN_REL, [".mat"])

print("the file list has %d files" % len(files))

args = ["freeze_config.py", "--exp", "EXP-20261122-NTN-OFFGRID", "--root", ROOT]
if DRY:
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


def rename_manifest():
    """THE HEADER IS RENAMED FOR THIS ROUND's OWN GATE M9; NOTHING ELSE.

    THE OFFICIAL TOOL WRITES `path,sha256,bytes,frozen_at`; src/og_checks.m
    READS `the_path` AND `the_sha256`. EVERY VALUE IS COPIED VERBATIM.
    """
    csv_path = os.path.join(ROOT, RUN_REL.replace("/", os.sep),
                            "source_sha256.csv")
    if not os.path.exists(csv_path):
        sys.exit("the manifest was not written: %s" % csv_path)
    with io.open(csv_path, encoding="utf-8-sig", newline="") as fh:
        rows = list(csv.DictReader(fh))
    if not rows:
        sys.exit("the manifest is empty: %s" % csv_path)
    with io.open(csv_path, "w", encoding="utf-8", newline="") as fh:
        wr = csv.DictWriter(fh, fieldnames=["the_path", "the_sha256", "bytes",
                                            "frozen_at"])
        wr.writeheader()
        for r in rows:
            wr.writerow({"the_path": r["path"], "the_sha256": r["sha256"],
                         "bytes": r.get("bytes", ""),
                         "frozen_at": r.get("frozen_at", "")})
    print("MANIFEST: %s (the header is the_path,the_sha256,bytes,frozen_at; "
          "%d rows)" % (csv_path, len(rows)))


try:
    runpy.run_path(script, run_name="__main__")
except SystemExit as exc:
    if exc.code not in (0, None):
        sys.exit(exc.code)
    # THE TOOL FINISHED WITH SUCCESS: THE MANIFEST IS ON DISK.
if not DRY:
    rename_manifest()
