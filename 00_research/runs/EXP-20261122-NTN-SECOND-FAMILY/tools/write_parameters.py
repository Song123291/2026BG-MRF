#!/usr/bin/env python
# WRITE_PARAMETERS.PY -- REGISTER THIS ROUND's NEW PARAMETERS.
#
# IDENTITY: EXP-20261122-NTN-SECOND-FAMILY
#
# THE PARAMETERS OF THE SECOND CHANNEL FAMILY (the standard scenario point
# and the two NEW `beta = 0` rate builds) ARE **NOT** IN THE REGISTRY YET:
# THE REGISTRY IS THE SINGLE SOURCE OF TRUTH FOR EVERY PARAMETER'S VALUE,
# ITS SOURCE AND ITS IDENTITY CLASS, SO A NEW EXPERIMENT THAT INTRODUCES A
# NEW REGISTERED VALUE MUST REGISTER IT.
#
# THE ENTRY IS APPENDED **AT THE END** OF THE `parameters:` LIST AND IS
# IDEMPOTENT (AN EXISTING ENTRY WITH THE SAME NAME IS REPLACED).
import io
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(HERE))))
REG = os.path.join(ROOT, "00_research", "PARAMETER_REGISTRY.yaml")
RUN = "00_research/runs/EXP-20261122-NTN-SECOND-FAMILY"
SCOPE = "[ALG-SIXARM-REPAIRED-v1.0]"

NEW = [
    ("fam2_scenario_table",
     "TR 38.811 V15.4.0 Sec.6.7.2 Table 6.7.2-4a (p71): URBAN Scenario (NLOS) at S band, the 30 deg elevation column",
     "-",
     "the SECOND CHANNEL FAMILY's standard scenario point. The family-1 round used Table 6.7.2-2a (Dense Urban NLOS, S band, 50 deg). TR 38.811 Sec.6.9.1 (p88) defines a channel family as (band, environment scenario, elevation angle), so this is a different family, NOT a resampling",
     "TR 38.811 V15.4.0 Sec.6.7.2 Table 6.7.2-4a (p71), read off the rasterised page image (2400 px); the family definition is Sec.6.9.1 (p88)"),
    ("fam2_elevation_deg", 30, "deg",
     "the elevation of the second family. It is BOTH a standard scenario column (Table 6.7.2-4a) and the geometry input of the slant range, the common Doppler and the cluster ZOD (90 + alpha)",
     "TR 38.811 V15.4.0 Sec.6.7.2 Table 6.7.2-4a (p71); the geometry uses Sec.6.6.2 eq. (6.6-3) (p48), Sec.6.9.2 (p91) and Sec.6.9.1 eq. (6.9-1) (p88)"),
    ("fam2_ds_log_mean", -7.75, "log10(s)",
     "the log-median delay spread of the second family: 10^(mu) s = 1.7783e-8 s",
     "TR 38.811 V15.4.0 Sec.6.7.2 Table 6.7.2-4a (p71), the 30 deg column"),
    ("fam2_ds_log_std", 0.84, "log10(s)",
     "the log standard deviation of the delay spread of the second family",
     "TR 38.811 V15.4.0 Sec.6.7.2 Table 6.7.2-4a (p71), the 30 deg column"),
    ("fam2_asa_target_deg", 3.3113112148, "deg",
     "the target azimuth angular spread of the second family: 10^0.52 deg (the NTN-CDL-B profile is scaled to it)",
     "TR 38.811 V15.4.0 Sec.6.7.2 Table 6.7.2-4a (p71) + Sec.6.9.1 and TR 38.901 Sec.7.7.5.1"),
    ("fam2_zsa_target_deg", 10.7151930524, "deg",
     "the target zenith angular spread of the second family: 10^1.03 deg",
     "TR 38.811 V15.4.0 Sec.6.7.2 Table 6.7.2-4a (p71) + Sec.6.9.1 eq. (6.9-2) (p88) and TR 38.901 Sec.7.7.5.1"),
    ("fam2_ds_design_points_s",
     "[1.49106537380623e-09 1.77827941003892e-08 2.12081758165710e-07]",
     "s",
     "the 10 %, 50 % and 90 % quantiles of the second family's log-normal DS; they SET the candidate grid's delay extent (l_max = 19)",
     "10^(mu +/- sigma*norminv(p)) from fam2_ds_log_mean / fam2_ds_log_std; the grid rule is the family-1 round's rule (card Sec.6)"),
    ("fam2_Q_candidates",
     "340 (17 Doppler rows x 20 delay columns; RE-COMPUTED from the family-2 registered constants, NOT copied)",
     "cells",
     "the candidate count of the second family. It is IDENTICAL to the family-1 round's 340, so the family-to-family difference is the CHANNEL and not the problem size",
     "the family-1 round's rule, re-applied to the family-2 constants (the round's src/sf_config.m); gate G4 re-computes it"),
    ("fam2_P_pilots", "238 (round(0.7 * 340))", "measurements",
     "the measurement count of the second family: the same compression ratio, and the same value as the family-1 round's",
     "the family-1 round's rule (round(0.7 Q))"),
    ("fam2_common_doppler_f_sat_hz", 39930.119129, "Hz",
     "the public satellite Doppler of the second family (at 30 deg elevation; the family-1 round's 50 deg gives 29637.220476 Hz)",
     "TR 38.811 V15.4.0 Sec.5.3.4.3 (p34-35) and Sec.6.9.2 (p91), with the 30 deg elevation"),
    ("fam2_slant_range_m", 1075088.0169, "m",
     "the slant range of the second family (the family-1 round's 50 deg gives 760823.178 m)",
     "TR 38.811 V15.4.0 Sec.6.6.2 eq. (6.6-3) (p48), with the 30 deg elevation"),
    ("fam2_nocpl_paper_rate_b", 1e-4, "1 (the hyperprior's rate regularisation)",
     "the rate of the NEW `no-coupling, paper` build (beta = 0, ABSOLUTE rate). This is the OI-013 row: the coupling is tested against the CORRECTED rate, not only against b = 0.01",
     "the paper's Eq (26) value, transferred verbatim (as in pcvar_paper_rate_b)"),
    ("fam2_nocpl_paper_beta", 0, "-",
     "the coupling of the NEW `no-coupling, paper` build: zero => eta = alpha and the M step takes the separable closed-form branch anew = (a+1)/(w+b). A PURE CONFIGURATION CHANGE: no new algorithm code",
     "the family-1 round's C.pc_nocpl (the same zero-coupling build, at b = 0.01)"),
    ("fam2_nocpl_paper_rel_rate_b", 1e-4, "1 (the hyperprior's rate regularisation)",
     "the rate of the NEW `no-coupling, paper_rel` build (beta = 0, SCALE-RELATIVE rate). The second OI-013 row",
     "the paper's Eq (26) value, transferred verbatim (as in pcrel_rate_b)"),
    ("fam2_nocpl_paper_rel_rate_b_rel", 1, "-",
     "the rate SCALE of the NEW `no-coupling, paper_rel` build: b_eff = b * b_rel * mean(posterior second moments). b_rel = 1 is a UNITS CONVENTION, not a tuned value",
     "the 2026-11-15 repair's scale-relative rate (the family-1 round's C.pc_paper_rel)"),
    ("fam2_channel_seed_base", 612022001, "seed",
     "the base seed of the SECOND family's 16 main physical conditions. A FRESH prefix: the family-1 round's 612012001 is NOT reused, so this round is a NEW FAMILY and not a resampling",
     "the round's channel_gen/protocol/CONFIG.json (seeds.main_base); the overlap check is channel_gen/protocol/SEED_REGISTRY_CHECK.csv"),
    ("fam2_observation_noise_base", 612624001, "seed",
     "the base seed of the second family's observation noise: seed_noise_base + 1000 * the case index. The family-1 round's 612614001 is NOT reused",
     "the round's src/sf_config.m (C.ntn.seed_noise_base)"),
    ("fam2_observation_operator_seed", 612624101, "seed",
     "the seed of the second family's measurement operator (a random subsample of the rows of the Q-point DFT). The family-1 round's 612614101 is NOT reused",
     "the round's src/sf_config.m (C.ntn.seed_matrix)"),
]

text = open(REG, "rb").read().decode("utf-8")
nl = "\r\n" if "\r\n" in text else "\n"

blocks = []
for name, default, unit, notes, source in NEW:
    blocks.append(
        "  - name: %s\n"
        "    default: %s\n"
        "    learnable: false\n"
        "    unit: \"%s\"\n"
        "    scope: %s\n"
        "    source: \"%s\"\n"
        "    notes: \"%s\"\n"
        % (name,
           ("\"%s\"" % default) if isinstance(default, str) else default,
           unit, SCOPE,
           source.replace('"', "'"),
           notes.replace('"', "'")))
NEWBLOCK = ("  # ---------- EXP-20261122-NTN-SECOND-FAMILY (the SECOND channel family) ----------\n"
            + "\n".join(blocks))

# IDEMPOTENCE: REPLACE AN EXISTING BLOCK WITH THE SAME NAME, ELSE APPEND.
removed = 0
for name, _, _, _, _ in NEW:
    marker = "  - name: %s\n" % name
    i = text.find(marker)
    if i >= 0:
        j = text.find("\n  - name: ", i + 5)
        end = j if j > 0 else len(text)
        text = text[:i] + text[end + 1:] if j > 0 else text[:i]
        removed += 1
text = text.rstrip("\n") + "\n\n" + NEWBLOCK
text = text.replace("updated: 2026-11-22", "updated: 2026-11-21", 1)
open(REG, "wb").write(text.replace("\n", nl).encode("utf-8"))
print("PARAMETERS: %s (%d entries replaced, %d appended)"
      % (REG, removed, len(NEW) - removed))
