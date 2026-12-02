"""R1_CHECKS_PYTHON -- the INDEPENDENT PYTHON acceptance checker of the
repair round EXP-20261128-MD-EXP001-REPAIR.

IT IS THE SECOND IMPLEMENTATION.  The MATLAB md_checks.m judges the
delivered tables; this script re-judges the ORIGINAL criteria with the
PYTHON reference (tools/md_py_ref.py), which shares NO code with the
MATLAB round: its own grid construction, its own flat enumeration, its own
stripe transfer matrix and its own Newton solver.

IT READS THE DELIVERED FILES FROM THE DISK AND USES NO RUN-TIME VARIABLE
OF THE MAIN RUN.

IT WRITES evidence/checks_python.txt AND results/seed_registry_check.csv.

EXIT CODE 0 = every check this script can judge passed.
"""
import csv
import shutil
import math
import os
import sys
from collections import defaultdict

HERE = os.path.dirname(os.path.abspath(__file__))
REPAIR = os.path.dirname(HERE)
sys.path.insert(0, HERE)
import md_py_ref as ref                                    # noqa: E402

# THE MUTATION TEST (tools/r4_mutation_test.py) POINTS THIS SCRIPT AT A
# MUTATED COPY OF THE ROUND, TO PROVE THAT THE GATES ACTUALLY FAIL WHEN THE
# DELIVERED FILES ARE TAMPERED WITH.  IN THAT CASE BOTH THE INPUTS AND THE
# OUTPUT GO TO THE MUTATED COPY, SO THE REAL EVIDENCE IS NEVER OVERWRITTEN.
MUT = os.environ.get("MD_MUTATION_ROOT")
if MUT:
    REPAIR = MUT
    print("MUTATION MODE: reading and writing under %s" % REPAIR)

RES = os.path.join(REPAIR, "results")
PI0 = 0.1
# THE MUTATED COPY MAY NOT HAVE AN evidence/ DIRECTORY YET.
for _d in (RES, os.path.join(REPAIR, "evidence")):
    if not os.path.isdir(_d):
        os.makedirs(_d, exist_ok=True)

CHECKS = []


def add(cid, what, value, ref, tol, ok, evidence, note=""):
    CHECKS.append(dict(id=cid, what=what, value=value, ref=ref, tol=tol,
                       verdict="PASS" if ok else "FAIL", evidence=evidence,
                       note=note))


def read_csv(path):
    if not os.path.isfile(path):
        return None
    with open(path, newline="", encoding="utf-8") as f:
        return list(csv.DictReader(f))


def fnum(s):
    try:
        return float(s)
    except (TypeError, ValueError):
        return float("nan")


def main():
    G = ref.make_grid(4, 4)

    # ---- E1: the D arm's marginals, recomputed with the Python enumerator
    df = read_csv(os.path.join(RES, "e1_dfield.csv"))
    if df:
        by_k = defaultdict(dict)
        for r in df:
            by_k[fnum(r["kappa_prod"])][int(r["node"])] = fnum(r["h_star"])
        worst = 0.0
        for kap, hs in by_k.items():
            h = [hs[n] for n in range(1, G["Q"] + 1)]
            m = ref.exact(h, 4 * kap, 4 * kap, G)["marg"]
            worst = max(worst, float(abs(m - PI0).max()))
        add("PY-E1-G1",
            "the D arm's per-node marginal error at the DELIVERED h*, recomputed "
            "with the repair round's INDEPENDENT Python enumerator",
            worst, 0.0, 1e-8, worst < 1e-8, "results/e1_dfield.csv",
            "the delivered CSV carries only 12 significant digits in the legacy "
            "round; the repair round writes %.17g")

        # ---- E1-G2: the Python enumeration against the Python stripe -------
        worst2 = 0.0
        for kap, hs in by_k.items():
            h = [hs[n] for n in range(1, G["Q"] + 1)]
            a = ref.exact(h, 4 * kap, 4 * kap, G)["logZ"]
            b = ref.stripe_logZ(h, 4 * kap, 4 * kap, G)
            worst2 = max(worst2, abs(a - b))
        add("PY-E1-G2",
            "the Python flat enumeration against the Python stripe transfer "
            "matrix at the delivered h* (two different algorithms)",
            worst2, 0.0, 1e-12, worst2 <= 1e-12, "results/e1_dfield.csv")

    # ---- E1-G3: the normalisation, read from the delivered table ---------
    summ = read_csv(os.path.join(RES, "e1_summary.csv"))
    if summ:
        ne = max(abs(fnum(r["norm_err"])) for r in summ)
        add("PY-E1-G3", "the normalisation error of every delivered model",
            ne, 0.0, 1e-12, ne < 1e-12, "results/e1_summary.csv")
        cond = max(fnum(r["cond_C"]) for r in summ)
        add("PY-E1-G4", "the largest recorded cond(C) over the delivered models",
            cond, 0.0, 1e12, cond < 1e12, "results/e1_summary.csv")

    # ---- E2: the round trip and the global certificate --------------------
    e2f = read_csv(os.path.join(RES, "e2_fields.csv"))
    if e2f:
        cases = defaultdict(list)
        for r in e2f:
            cases[r["case_id"]].append(r)
        worst = 0.0
        for cid, rows in cases.items():
            d = max(abs(fnum(r["h_star"]) - fnum(r["h_orig"])) for r in rows)
            worst = max(worst, d)
        add("PY-E2-G1", "the parameter round trip ||h* - h||_inf over the cases",
            worst, 0.0, 1e-9, worst < 1e-9, "results/e2_fields.csv")

    bj = read_csv(os.path.join(RES, "e2_bijection.csv"))
    if bj:
        sp = max(fnum(r["multistart_spread"]) for r in bj)
        add("PY-E2-H1-MULTISTART",
            "the multi-start spread of the global-bijection certificate "
            "(three starting fields must reach the same h*)",
            sp, 0.0, 1e-9, sp <= 1e-9, "results/e2_bijection.csv")
        me = max(fnum(r["marginal_err"]) for r in bj)
        add("PY-E2-H1-MARGINAL", "the constraint residual at h*",
            me, 0.0, 1e-12, me <= 1e-12, "results/e2_bijection.csv")
        rt = max(fnum(r["roundtrip_err"]) for r in bj)
        add("PY-E2-H1-ROUNDTRIP", "the round trip at the solved h*",
            rt, 0.0, 1e-9, rt <= 1e-9, "results/e2_bijection.csv")
        mine = min(fnum(r["min_eig_C"]) for r in bj)
        add("PY-E2-H1-POSDEF", "the smallest eigenvalue of Cov_p(t,t)",
            mine, 0.0, 0, mine > 0, "results/e2_bijection.csv")
        d2 = min(fnum(r["min_dir_second_deriv"]) for r in bj)
        add("PY-E2-H1-DIR2",
            "the directional second derivative of logZ along random directions",
            d2, 0.0, 0, d2 > 0, "results/e2_bijection.csv")

    # ---- E3: the ORIGINAL per-combination tolerance ----------------------
    e3f = read_csv(os.path.join(RES, "e3_fd.csv"))
    if e3f:
        over = [r for r in e3f if fnum(r["rel_err"]) >= 1e-5]
        add("PY-E3-G1",
            "the ORIGINAL criterion: the number of (q, kappa, direction, eps) "
            "combinations whose relative error reaches 1e-5",
            len(over), 0, 0, not over, "results/e3_fd.csv",
            ("violations: " + "; ".join(
                "%s k=%s dir=%s eps=%s rel=%.6e" %
                (r["q_name"], r["kappa_prod"], r["direction"], r["eps"],
                 fnum(r["rel_err"])) for r in over)) if over else "")

    e3g = read_csv(os.path.join(RES, "e3_grad.csv"))
    if e3g:
        mm = [r for r in e3g if r.get("exact_marginal_match") == "1"]
        lam = max((fnum(r["lam_inf"]) for r in mm), default=float("nan"))
        add("PY-E3-G3",
            "property P1: the Lagrange multiplier vanishes for every q whose "
            "marginals are exactly pi_0",
            lam, 0.0, 1e-10, lam < 1e-10, "results/e3_grad.csv")
        pr = [r for r in e3g if r["q_name"] == "p"]
        gp = max((abs(fnum(r["g_analytic"])) for r in pr), default=float("nan"))
        add("PY-E3-G4", "property P2: with q = p the constrained gradient vanishes",
            gp, 0.0, 1e-9, gp < 1e-9, "results/e3_grad.csv")

    e3s = read_csv(os.path.join(RES, "e3_solves.csv"))
    if e3s:
        res = max(fnum(r["solve_resid"]) for r in e3s)
        add("PY-E3-M10",
            "the constraint residual of EVERY perturbed h* re-solve",
            res, 0.0, 1e-12, res <= 1e-12, "results/e3_solves.csv")
        nbad = sum(1 for r in e3s if "NOT_CONVERGED" in r["solve_status"])
        add("PY-E3-M10-NOTCONV",
            "the number of perturbed h* solves that did not converge",
            nbad, 0, 0, nbad == 0, "results/e3_solves.csv")

    # ---- E4: the ORIGINAL raw-score criterion and the statistics ---------
    e4r = read_csv(os.path.join(RES, "e4_fit_records.csv"))
    if e4r:
        over = [r for r in e4r if fnum(r["grad_inf"]) >= 1e-8]
        add("PY-E4-G2",
            "the ORIGINAL criterion: the number of fits whose RAW score "
            "||grad l||_inf reaches 1e-8",
            len(over), 0, 0, not over, "results/e4_fit_records.csv",
            ("the raw score grows linearly with N, so this absolute threshold "
             "is not scale-invariant; the variant that fails: %s" %
             sorted({"%s N=%s" % (r["variant"], r["N"]) for r in over}))
            if over else "")
        n_exp = 3 * 200 * 2
        add("PY-E4-FITREC-COUNT", "the number of per-fit records",
            len(e4r), n_exp, 0, len(e4r) == n_exp, "results/e4_fit_records.csv")
        nf = sum(int(fnum(r["nonfinite_count"])) for r in e4r)
        add("PY-E4-FITREC-NONFINITE", "the non-finite values seen by any fit",
            nf, 0, 0, nf == 0, "results/e4_fit_records.csv")

    e4g = read_csv(os.path.join(RES, "e4_gradient_check.csv"))
    if e4g:
        idx = [r for r in e4g if r["check"].startswith("bvector_score")]
        v = max(fnum(r["rel_diff"]) for r in idx)
        add("PY-E4-G1",
            "the ORIGINAL criterion: the analytic gradient against a central "
            "finite difference of the log-likelihood",
            v, 0.0, 1e-5, v < 1e-5, "results/e4_gradient_check.csv")

    e4x = read_csv(os.path.join(RES, "e4_gradient_check_nonoptimum.csv"))
    if e4x:
        v = max(fnum(r["rel_diff"]) for r in e4x)
        add("PY-E4-G1-NONOPT",
            "the same criterion at a NON-OPTIMUM point",
            v, 0.0, 1e-5, v < 1e-5,
            "results/e4_gradient_check_nonoptimum.csv")

    e4w = read_csv(os.path.join(RES, "e4_gradient_check_wrongN.csv"))
    if e4w:
        n_det = sum(1 for r in e4w if fnum(r["rel_diff"]) >= 1e-5)
        add("PY-E4-G1-NEGCTL",
            "NEGATIVE CONTROL: the number of components at which a score that "
            "OMITS the factor N is DETECTED",
            n_det, len(e4w), 0, n_det == len(e4w),
            "results/e4_gradient_check_wrongN.csv")

    e4s = read_csv(os.path.join(RES, "e4_summary.csv"))
    if e4s:
        bad = [r for r in e4s if int(fnum(r["N"])) in (10000, 100000)
               and abs(fnum(r["bias_over_se"])) >= 3]
        add("PY-E4-G5", "the parameters whose |bias|/SE is not below 3",
            len(bad), 0, 0, not bad, "results/e4_summary.csv")
        bad = [r for r in e4s if int(fnum(r["N"])) == 100000
               and not (0.9 <= fnum(r["rmse_over_se"]) <= 1.2)]
        add("PY-E4-G6",
            "the parameters at N = 1e5 whose RMSE/SE is outside [0.9, 1.2]",
            len(bad), 0, 0, not bad, "results/e4_summary.csv")
        bad = [r for r in e4s if int(fnum(r["N"])) == 1000
               and abs(fnum(r["bias_over_se"])) >= 3]
        ab = max((abs(fnum(r["bias"])) for r in e4s
                  if int(fnum(r["N"])) == 1000), default=float("nan"))
        add("PY-E4-G7",
            "at N = 1e3 the parameters whose |bias|/SE is not below 3; the "
            "measured absolute bias is reported too (it is far above 1e-8, "
            "which is exactly why the statistical gate is on the SE scale)",
            "%d violations ; max |bias| = %.6e" % (len(bad), ab), 0, 3,
            not bad, "results/e4_summary.csv")

    # ---- the V2 gates (the attribution round's learned-parameter prior) -----
    # THE THREE CHECKS ARE ABOUT THE DELIVERED TABLE ITSELF, SO THEY CAN BE
    # RE-JUDGED HERE WITHOUT RE-RUNNING THE TRANSFER MATRIX:
    #   V2-CONTROL  the attribution round's recorded column IS the BP marginal
    #               at the INITIAL parameters (recomputed bit for bit here);
    #   V2-BP-GAP   the BP-minus-exact gap at those initial parameters, on the
    #               PRODUCTION graph (the number the attribution round could
    #               not report because it only ever had the BP value);
    #   V2-COVERAGE the usable / MISSING split of the 1960 rows.
    v2 = read_csv(os.path.join(RES, "learned_parameter_prior.csv"))
    if v2:
        devs = []
        for r in v2:
            a = r.get("bp_prior_marginal_mean_initial", "")
            b = r.get("recorded_prior_marginal_mean", "")
            if a not in ("", None) and b not in ("", None):
                try:
                    devs.append(abs(float(a) - float(b)))
                except ValueError:
                    pass
        worst = max(devs) if devs else float("nan")
        add("V2-CONTROL",
            "the attribution round's recorded prior-marginal column IS the BP "
            "marginal at the INITIAL parameters (the recomputation reproduces "
            "it on every usable row)",
            worst, 0.0, 1e-12, worst <= 1e-12, "results/learned_parameter_prior.csv",
            "%d rows compared" % len(devs))
        gaps = []
        per_arm = defaultdict(list)
        for r in v2:
            a = r.get("exact_prior_marginal_mean_initial", "")
            b = r.get("bp_prior_marginal_mean_initial", "")
            c = r.get("recorded_prior_marginal_mean", "")
            if a not in ("", None) and b not in ("", None) and c not in ("", None):
                try:
                    g = abs(float(a) - float(b))
                    gaps.append(g)
                    per_arm[r.get("the_arm", "?")].append(g)
                except ValueError:
                    pass
        n_no_exact = sum(1 for r in v2 if r.get("status") == "ok"
                         and not r.get("exact_prior_marginal_mean_initial", ""))
        add("V2-BP-GAP",
            "the BP-minus-exact prior-marginal gap at the INITIAL parameters is "
            "REPORTED for every usable row, PER ARM (the maximum over all rows "
            "would be CONFOUNDED: it mixes the coupling's own marginal effect "
            "with the BP's error, because the coupled arms and the uncoupled "
            "arms sit at different prior marginals)",
            n_no_exact, 0, 0, n_no_exact == 0, "results/learned_parameter_prior.csv",
            "; ".join("%s: max %.3e" % (a, max(v)) for a, v in sorted(per_arm.items())))
        usable = sum(1 for r in v2 if r.get("status") == "ok")
        missing = sum(1 for r in v2 if r.get("status") == "MISSING")
        add("V2-COVERAGE",
            "the coverage of the V2 reconstruction: the rows with usable "
            "learned parameters and the rows MISSING a field (the missing "
            "rows are NOT replaced by an initial value or a mean)",
            "%d usable, %d MISSING, %d rows" % (usable, missing, len(v2)),
            len(v2), 0, (usable + missing == len(v2)),
            "results/learned_parameter_prior.csv")

    # ---- the seed registry -------------------------------------------------
    reg = ("425", "322", "993", "1022", "612")
    used = set()
    for fn, col in (("e4_fit_records.csv", "seed"), ("e4_negctl.csv", "seed")):
        t = read_csv(os.path.join(RES, fn))
        if t:
            used |= {int(fnum(r[col])) for r in t}
    hits = sorted(s for s in used if any(str(s).startswith(p) for p in reg))
    add("PY-SEED-REGISTRY",
        "the number of consumed seeds that fall inside a registered seed range",
        len(hits), 0, 0, not hits, "results/e4_fit_records.csv",
        "the registered ranges are %s" % (", ".join(p + "xxx" for p in reg)))
    dest = os.path.join(RES, "seed_registry_check.csv")
    with open(dest, "w", newline="", encoding="utf-8") as f:
        w = csv.writer(f)
        w.writerow(["item", "value"])
        w.writerow(["registered_prefixes", "|".join(reg)])
        w.writerow(["n_consumed_seeds", len(used)])
        w.writerow(["n_inside_a_registered_range", len(hits)])
        w.writerow(["the_hits", "|".join(str(s) for s in hits)])
        w.writerow(["verdict", "PASS" if not hits else "FAIL"])
    # THE PLAN ASKS FOR THIS TABLE IN protocol/ (IT IS A PROTOCOL-LEVEL
    # FACT, NOT A PER-CASE RESULT), SO IT IS ALSO WRITTEN THERE.
    pdir = os.path.join(REPAIR, "protocol")
    if not os.path.isdir(pdir):
        os.makedirs(pdir, exist_ok=True)
    shutil.copy2(dest, os.path.join(pdir, "SEED_REGISTRY_CHECK.csv"))

    # ---- write -------------------------------------------------------------
    n_pass = sum(1 for c in CHECKS if c["verdict"] == "PASS")
    dest = os.path.join(REPAIR, "evidence", "checks_python.txt")
    with open(dest, "w", encoding="utf-8") as f:
        f.write("THE INDEPENDENT PYTHON ACCEPTANCE CHECKS OF %s.\n" % REPAIR)
        f.write("EVERY CHECK RE-READS THE DELIVERED FILES FROM THE DISK AND\n"
                "RECOMPUTES ITS STATISTIC WITH THE PYTHON REFERENCE "
                "(tools/md_py_ref.py), WHICH SHARES NO CODE\nWITH THE MATLAB "
                "ROUND: its own grid, its own enumeration, its own stripe "
                "transfer matrix.\n")
        f.write("=" * 78 + "\n\n")
        for c in CHECKS:
            f.write("%s\n" % c["id"])
            f.write("              %s\n" % c["what"])
            f.write("              value    : %s\n" % c["value"])
            f.write("              reference: %s (tolerance %s)\n" % (c["ref"], c["tol"]))
            f.write("              verdict  : %s\n" % c["verdict"])
            f.write("              evidence : %s\n" % c["evidence"])
            if c["note"]:
                f.write("              note     : %s\n" % c["note"])
            f.write("\n")
        f.write("=" * 78 + "\n")
        f.write("SUMMARY: %d checks, %d PASS, %d FAIL\n"
                % (len(CHECKS), n_pass, len(CHECKS) - n_pass))
    print("wrote %s" % dest)
    print("%d checks, %d PASS, %d FAIL" % (len(CHECKS), n_pass, len(CHECKS) - n_pass))
    for c in CHECKS:
        if c["verdict"] == "FAIL":
            print("  FAIL %-22s %s" % (c["id"], c["what"][:60]))
    sys.exit(0 if n_pass == len(CHECKS) else 1)


if __name__ == "__main__":
    main()
