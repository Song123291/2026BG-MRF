"""R1_CONFIG_SNAPSHOT -- assemble the repair round's config_snapshot.yaml.

THE LEGACY ROUND'S HYPOTHESIS BLOCK IS CARRIED OVER **VERBATIM** (a byte
slice of the legacy file, not a retype), so that the pre-registered
`expect` fields cannot drift.  The repair round RE-MEASURES them on the
repaired implementation; the criteria are NOT rewritten.

Two NEW hypotheses are added, and they are added BEFORE the formal run:
  E2-H4  the GLOBAL bijection certificate (the legacy could only support a
         LOCAL invertibility argument);
  E3-H3  the truncation diagnosis of the two finite-difference
         combinations that exceed the original tolerance.

The config_hash is NOT written here -- it is stamped by
tools/md_seal_config_hash.py with the PROJECT's canonical algorithm
(ralib.snapshot_config_hash), which excludes the config_hash field itself.
"""
import hashlib
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
REPAIR = os.path.dirname(HERE)
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(REPAIR)))
LEGACY = os.path.join(ROOT, "00_research", "runs", "EXP-20261127-MD-EXP001")
LEGACY_SNAP = os.path.join(LEGACY, "config_snapshot.yaml")
DEST = os.path.join(REPAIR, "config_snapshot.yaml")


def sha256(path):
    h = hashlib.sha256()
    with open(path, "rb") as f:
        for c in iter(lambda: f.read(1 << 20), b""):
            h.update(c)
    return h.hexdigest()


NEW_HYPOTHESES = '''  - id: E2-H4
    statement: "THE GLOBAL BIJECTION CERTIFICATE (the repair round's addition): at a FIXED coupling the map h -> E_p[t] is a BIJECTION onto (0,1)^16, certified NUMERICALLY by (a) the UNIQUENESS of the constrained maximiser -- the SAME target marginal constraint solved from THREE DIFFERENT starting fields (the per-node logit, the neutral field, and a random perturbation of the logit) converges to the SAME h* -- (b) the STRICT convexity of logZ, sampled both as the smallest eigenvalue of Cov_p(t,t) and as the directional second derivative of logZ along random directions, and (c) the ROUND TRIP for a NON-CONSTANT target, which is the case a symmetric solver could hide a bug in. The legacy round could only support a LOCAL invertibility argument (the smallest eigenvalue of C and 28 finite round trips); this entry is what discharges the GLOBAL claim."
    direction: "identity"
    statistic: "multistart_spread, min_eig_C, min_dir_second_deriv, roundtrip_err, marginal_err"
    table: "results/e2_bijection.csv"
    criterion: "multistart_spread <= 1e-9 AND roundtrip_err <= 1e-9 AND marginal_err <= 1e-12 AND min_eig_C > 0 AND min_dir_second_deriv > 0, at EVERY test point"
    scope: "8 coupling points x (the constant target pi_0 and 8 NON-CONSTANT targets drawn from the declared seed 261627002), 3 starting fields each, 8 random curvature directions each"
    expect: "holds"
  - id: E3-H3
    statement: "THE TRUNCATION DIAGNOSIS (the repair round's addition): the two finite-difference combinations that exceed the ORIGINAL 1e-5 tolerance do so because of the O(eps^2) truncation error of the second-order central difference and NOT because of a solve that failed to converge -- over the eps^2 REGIME (the three largest step sizes) the log-log slope of the error against the step size is 2, and EVERY perturbed point's h* re-solve converged with a constraint residual below 1e-12."
    direction: "truncation_signature"
    statistic: "the median log-log slope of the error against the step size over the three largest steps, and the maximum constraint residual of the perturbed h* solves"
    table: "results/e3_fd.csv + results/e3_solves.csv"
    criterion: "the median slope over the combinations is within 0.5 of 2.0 AND the maximum constraint residual of the perturbed h* solves is <= 1e-12 AND no perturbed solve is recorded as not converged"
    scope: "all 96 (q, kappa, direction) combinations and all 480 perturbed solves"
    expect: "holds"
'''


def main():
    if not os.path.isfile(LEGACY_SNAP):
        sys.exit("the legacy snapshot is missing: %s" % LEGACY_SNAP)
    legacy = open(LEGACY_SNAP, encoding="utf-8").read()

    # ---- the legacy's hypotheses block, byte for byte ---------------------
    m = re.search(r"(hypotheses:\n.*?)(?=\n# written by scripts)", legacy, re.S)
    if not m:
        sys.exit("the legacy hypotheses block was not found")
    hyp = m.group(1).rstrip("\n")

    # ---- the parameters block, byte for byte, then the repair additions ---
    mp = re.search(r"(parameters:\n.*?)(?=\n# ---- the conventions)", legacy, re.S)
    params = mp.group(1).rstrip("\n") if mp else "parameters:\n"

    header = '''# THE CONFIG SNAPSHOT OF EXP-20261128-MD-EXP001-REPAIR.
#
# IT IS THE REPAIR ROUND'S SINGLE SOURCE OF TRUTH FOR THE PARAMETERS, THE
# CONVENTIONS AND THE PRE-REGISTERED HYPOTHESES.  IT IS FROZEN BEFORE THE
# FORMAL EXECUTION AND ITS config_hash IS STAMPED WITH THE PROJECT'S
# CANONICAL ALGORITHM (ralib.snapshot_config_hash, which EXCLUDES THE
# config_hash FIELD ITSELF) BY tools/md_seal_config_hash.py.
#
# THE LEGACY ROUND'S HYPOTHESIS BLOCK IS CARRIED OVER **VERBATIM** (A BYTE
# SLICE OF THE LEGACY FILE, NOT A RETYPE), SO THE PRE-REGISTERED `expect`
# FIELDS CANNOT DRIFT.  TWO ENTRIES ARE ADDED (E2-H4, E3-H3); THEY ARE
# PRE-REGISTERED HERE, BEFORE THE FORMAL RUN.
experiment_id: "EXP-20261128-MD-EXP001-REPAIR"
legacy_round_id: "EXP-20261127-MD-EXP001"
frozen_on: "2026-11-28"

# ---- 16 required fields (references/parameter-consistency.md) ----
algorithm_version: "ALG-MD-EXP001-REPAIR-v1.0 (the prior-layer certificate REPAIRED; still no estimator, no observation model, no NMSE)"
channel_model: "NONE: this round is a PURE PRIOR-LAYER experiment. There is no channel, no observation model, no estimator and no NMSE anywhere in this round. The grid is a 4x4 open-boundary four-neighbour graph (Q=16, 24 edges, 12+12, degree histogram {2:4, 3:8, 4:4})."
dataset: "no data set: the only randomness is the exact sampling of 65536 states for E4 (protocol/SEEDS.csv), with the truth fixed by parameters.csv"
snr_range: "NONE (this round has no SNR)"
seeds:
  example: "THE CONSUMED RANGES, NOT THE LEGACY DECLARATION (the legacy declared base..base+R-1; the rule is seed = base + (iN-1)*1000 + rep WITH rep = 1..R, so the consumed range is base+1..base+R). N=1e3: 261127002..261127201; N=1e4: 261128002..261128201; N=1e5: 261129002..261129201. THE NEGATIVE CONTROL: 261135002..261135051 (with the permutation stream drawn at 261135001). THE INITIAL-VALUE INDEPENDENCE RUNS: 261127902..261127904. THE E3 EMPIRICAL CONTROL: 261627001. THE REPAIR ROUND'S NEW TARGET VECTORS: 261627002. THE UNIT TESTS: 261127777, 261127778 (and the SAME stream is reused for the perturbation). SEE protocol/SEEDS.csv AND results/seed_registry_check.csv."
  snr: "n/a"
  channel_short: "n/a"
  channel_noise: "n/a"
n_channels:
  train: 0
  eval: 0
split:
  tuning: "NONE: every constant is a registered production value or a fixed, data-independent prior of this round (see parameters.csv). Nothing is fitted on anything outside this round's own synthetic samples."
  holdout: "n/a"
initialization:
  eta_init: 1.0986122886681098
  beta_init: 0.0
  v_init: "n/a"
  alpha_field: "not applicable: the field h is SOLVED (the D arm) or ESTIMATED (the B-vector MLE), never hand-set to a data-dependent value"
learning_mode:
  sixarm_gmd_alpha: "n/a"
  sixarm_mrf_field: "the D arm solves the per-node field h exactly (damped Newton on the exact enumeration); the B-vector MLE estimates it by maximum likelihood"
  mcl_eta: "n/a (this round has no online learning)"
  mcl_beta: "n/a (this round has no online learning)"
  tud_field: "never learned online: the field is either FIXED (A1 fixes the 0/1 field, A2 fixes the Ising field) or SOLVED (D)"
max_iter:
  outer: 200
  inner: 60
stopping_tol:
  bp_tol: 1e-6
  bp_damping: 0.1
  outer_tol: 1e-14
  note: "the D solver stops at a mean-marginal residual of 1e-14 (the precision floor is 1e-11); the MLE stops at a mean-unit KKT residual of 1e-13"
metrics: ["the_mean_prior_marginal", "the_marginal_by_degree", "the_E_T_nu", "the_E_T_tau", "the_adjacent_joint_probability_tau", "the_adjacent_covariance_tau", "the_prior_entropy", "the_bp_minus_exact_marginal", "the_parameter_round_trip_error", "the_joint_distribution_round_trip_error", "the_constrained_gradient", "the_lagrange_multiplier", "the_mle_estimate", "the_mle_bias", "the_mle_rmse", "the_analytic_standard_error", "the_rmse_over_se", "the_multistart_spread", "the_raw_score", "the_mean_unit_residual", "the_final_jacobian_condition_number"]
baselines: ["A1 (the 0/1 field fixed at logit(pi_0))", "A2 (the Ising field fixed at a = -eta; THE PRODUCTION CONVENTION)", "C (the centred model)", "D (the exact per-node marginal matching)", "E (the independent BG, kappa = 0)", "BP (the production belief propagation on the A2 model)"]
environment:
  os: "Windows 11 Pro 10.0.26200"
  matlab: "23.2.0.2365128 (R2023b)"
  python: "the project interpreter (.btsgm_venv, numpy 2.5.4) for the inspection scripts only; no python in the numerics"
  hardware: "x86-64; THE FORMAL RUN IS SINGLE-CORE: the entry point sets maxNumCompThreads(1) and then QUERIES it (the setter RETURNS THE PREVIOUS VALUE, which is a trap -- see protocol/ACCEPTANCE_PROPOSED_v1.md, P-3). THE EMPTY-PROCESS BASELINE AND THE PROCESS PEAK ARE MEASURED BY AN EXTERNAL MONITOR (tools/md_mem_monitor.ps1)."
git_commit: "not a git repository; the identity is the per-file SHA-256 manifest (protocol/FROZEN_SHA256.csv)"

# ---- the repair round's own additions to the parameters ------------------
repair_additions:
  e2_bij_n_pi: 8
  e2_bij_seed: 261627002
  e2_bij_lo: 0.05
  e2_bij_hi: 0.5
  e2_bij_n_dirs: 8
  e2_bij_dir_step: 0.0001
  e4_nonopt_delta: 0.05
  max_num_comp_threads: 1
  csv_numeric_format: "%.17g (the legacy round wrote %.12g, which silently discarded about five significant digits of every delivered number)"
  tol_grad_fd_original: 1e-5
  tol_mle_grad_original: 1e-8
  tol_bij_multistart: 1e-9
  tol_bij_roundtrip: 1e-9
  tol_bij_marginal: 1e-12

# ---- the acceptance protocol ------------------------------------------------
acceptance_original: "protocol/ACCEPTANCE_ORIGINAL.md -- the P0 AUDIT'S OWN CRITERIA, EXTRACTED VERBATIM BY tools/r1_acceptance_original.py FROM 07_documents/MD-EXP-001_P0审核报告与任务卡草案_20261127.md (source SHA-256 ae410ce5e4ce6efac42d918fb3f8c1d399ab1061857ad14d53028107de45f636). THE VERDICTS ARE JUDGED IN checks_original.txt; A FAILURE THERE CANNOT BE OFFSET."
acceptance_proposed: "protocol/ACCEPTANCE_PROPOSED_v1.md -- the VERSIONED REVISION DRAFT. STATUS PROPOSED. IT DOES NOT APPLY RETROACTIVELY TO THE LEGACY ROUND'S RESULTS AND IT DOES NOT REPLACE THE ORIGINAL CRITERIA."
verdict_files: ["checks_original.txt (the original criteria; a failure cannot be offset)", "checks_diagnostic.txt (the explanatory and auxiliary evidence; it does NOT substitute for an original gate)", "checks.txt (the summary; all_pass is false whenever an original or a resource gate fails)"]
deviations: "report/PROTOCOL_DEVIATIONS.md -- the fourteen deviations of the legacy round against the original criteria, with the strict re-judgement in evidence/legacy_strict_verdict.txt."
'''

    with open(DEST, "w", encoding="utf-8") as f:
        f.write(header)
        f.write("\n# ---- this round's own values (carried over from the legacy snapshot)\n")
        f.write(params)
        f.write("\n\n# ---- the conventions (one place, so that no statement can drift) -----------\n")
        m2 = re.search(r"(sign_convention:.*?)(?=\n# ---- the pre-registered hypotheses)",
                       legacy, re.S)
        f.write(m2.group(1).rstrip("\n") if m2 else "")
        f.write("\n\n# ---- the pre-registered hypotheses -------------------------------------------\n")
        f.write("# CARRIED OVER VERBATIM FROM THE LEGACY SNAPSHOT "
                "(00_research/runs/EXP-20261127-MD-EXP001/config_snapshot.yaml, "
                "SHA-256 %s),\n# WITH TWO ENTRIES ADDED BELOW.  THE `expect` FIELD IS THE "
                "PRE-REGISTERED PREDICTION; IT MAY BE\n# UPDATED TO RECORD WHAT WAS MEASURED; THE "
                "`criterion` AND THE `statement` MAY NOT BE CHANGED AFTER THE FREEZE.\n"
                % sha256(LEGACY_SNAP))
        f.write(hyp)
        f.write("\n")
        f.write(NEW_HYPOTHESES)
        f.write("\n# written by tools/md_seal_config_hash.py; must not be filled by hand\n")
        f.write("config_hash: PENDING\n")
    print("wrote %s" % DEST)
    print("  legacy hypotheses carried over verbatim; 2 entries added")


if __name__ == "__main__":
    main()
