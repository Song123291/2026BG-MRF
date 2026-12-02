"""R0_STRICT_VERDICT -- re-judge the LEGACY round EXP-20261127-MD-EXP001 under
the ORIGINAL P0 acceptance criteria, read-only, from the delivered files.

This does NOT modify the legacy round.  It writes the repair round's
evidence/legacy_strict_verdict.txt.

For every gate it records:
  * the ORIGINAL criterion, quoted from the P0 audit report;
  * how it is recomputed here (delivered CSV, or an independent recomputation);
  * the measured value, the reference and the tolerance;
  * the verdict PASS / FAIL / NOT_DISCHARGED;
  * what the legacy round's own checks.txt said, and the difference.

Where the legacy round delivered a SUBSTITUTE for the original criterion, the
substitute is named explicitly and the original is marked NOT_DISCHARGED -- it
is NOT silently passed.
"""
import csv
import math
import os
import re
import sys
from collections import defaultdict

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import md_py_ref as ref                                    # noqa: E402

HERE = os.path.dirname(os.path.abspath(__file__))
REPAIR = os.path.dirname(HERE)
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(REPAIR)))
LEGACY = os.path.join(ROOT, "00_research", "runs", "EXP-20261127-MD-EXP001")
RES = os.path.join(LEGACY, "results")
P0DOC = os.path.join(ROOT, "07_documents",
                      "MD-EXP-001_P0审核报告与任务卡草案_20261127.md")

CHECKS = []


def add(cid, criterion, how, value, reference, tol, verdict, legacy, note=""):
    CHECKS.append(dict(id=cid, criterion=criterion, how=how,
                       value=value, reference=reference, tol=tol,
                       verdict=verdict, legacy=legacy, note=note))


def read_csv(path):
    with open(path, newline="", encoding="utf-8") as f:
        return list(csv.DictReader(f))


def fnum(s):
    try:
        v = float(s)
    except (TypeError, ValueError):
        return float("nan")
    return v


def legacy_verdicts():
    """The legacy round's own checks.txt, parsed into id -> (value, verdict, text)."""
    out = {}
    path = os.path.join(LEGACY, "checks.txt")
    if not os.path.isfile(path):
        return out
    txt = open(path, encoding="utf-8").read()
    blocks = re.split(r"\n(?=[A-Z][0-9])", txt)
    for b in blocks:
        m = re.match(r"^([A-Za-z0-9\-]+)", b)
        if not m:
            continue
        cid = m.group(1)
        val = re.search(r"value\s*:\s*([-\d.eE+]+)", b)
        ver = re.search(r"verdict\s*:\s*(PASS|FAIL)", b)
        desc = b.strip().split("\n")[0]
        out[cid] = (val.group(1) if val else "",
                    ver.group(1) if ver else "",
                    desc)
    return out


def strip_matlab_comments(text):
    """Remove MATLAB COMMENTS **and STRING LITERALS** so that neither a
    documentation line nor a description string can be read as a call.

    Handles: % line comments, %{ %} block comments, and single-quoted strings
    ('' is the MATLAB escape for a quote inside a string).  A % inside a
    string is NOT a comment.
    """
    out = []
    in_block = False
    for line in text.split("\n"):
        if in_block:
            if "%}" in line:
                line = line.split("%}", 1)[1]
                in_block = False
            else:
                continue
        buf = []
        i = 0
        in_str = False
        while i < len(line):
            ch = line[i]
            if ch == "'":
                if in_str:
                    # '' inside a string is an escaped quote
                    if i + 1 < len(line) and line[i + 1] == "'":
                        i += 2
                        continue
                    in_str = False
                else:
                    in_str = True
                buf.append(" ")
                i += 1
                continue
            if ch == "%" and not in_str:
                rest = line[i:]
                if rest.startswith("%{"):
                    in_block = True
                break
            buf.append(" " if in_str else ch)
            i += 1
        out.append("".join(buf))
    return "\n".join(out)


def main():
    G = ref.make_grid(4, 4)
    lv = legacy_verdicts()

    def L(cid):
        return lv.get(cid, ("", "ABSENT", ""))

    # ==================================================================
    # E1
    # ==================================================================
    df = read_csv(os.path.join(RES, "e1_dfield.csv"))
    summ = read_csv(os.path.join(RES, "e1_summary.csv"))
    nodem = read_csv(os.path.join(RES, "e1_node_marginals.csv"))
    xchk = read_csv(os.path.join(RES, "e1_crosscheck.csv"))

    # E1-G1 : the D arm's per-node marginal error, recomputed independently
    worst_delivered, worst_recomp = 0.0, 0.0
    negctl_worst = 0.0
    by_kappa = defaultdict(dict)
    for r in df:
        by_kappa[float(r["kappa_prod"])][int(r["node"])] = float(r["h_star"])
    for kap, hs in by_kappa.items():
        h = [hs[n] for n in range(1, G["Q"] + 1)]
        m = ref.exact(h, 4 * kap, 4 * kap, G)["marg"]
        err = float(abs(m - 0.1).max())
        worst_recomp = max(worst_recomp, err)
        # the negative control: bias the field by +1e-3
        hb = [x + 1e-3 for x in h]
        mb = ref.exact(hb, 4 * kap, 4 * kap, G)["marg"]
        negctl_worst = max(negctl_worst, float(abs(mb - 0.1).max()))
    for r in df:
        worst_delivered = max(worst_delivered, abs(float(r["marginal_minus_pi0"])))
    add("E1-G1",
        "P0: the D arm's per-node marginal error max_i |E_p[t_i] - pi_0| "
        "(all 8 coupling points) < 1e-8",
        "independent Python enumeration at the DELIVERED h* (results/e1_dfield.csv)",
        worst_recomp, 0.0, 1e-8,
        "PASS" if worst_recomp < 1e-8 else "FAIL",
        L("E1-G1")[1],
        "delivered column max = %.6e; the independent recomputation agrees" % worst_delivered)

    # E1-G2 : enumeration vs stripe transfer
    g2 = 0.0
    for r in xchk:
        for c in ("logZ_diff", "marg_maxdiff", "p11_maxdiff", "ET_maxdiff"):
            g2 = max(g2, abs(fnum(r[c])))
    add("E1-G2",
        "P0: the enumerator and the stripe transfer matrix agree on logZ, the 16 "
        "marginals, the 24 edge joints and E[T_d] (<= 1e-12)",
        "results/e1_crosscheck.csv, max over all columns and points",
        g2, 0.0, 1e-12,
        "PASS" if g2 <= 1e-12 else "FAIL", L("E1-G2")[1])

    # E1-G2c (NEW, independent): the Python stripe against the Python enumeration
    sdiff = 0.0
    for kap, hs in by_kappa.items():
        h = [hs[n] for n in range(1, G["Q"] + 1)]
        a = ref.exact(h, 4 * kap, 4 * kap, G)["logZ"]
        b = ref.stripe_logZ(h, 4 * kap, 4 * kap, G)
        sdiff = max(sdiff, abs(a - b))
    add("E1-G2c",
        "REPAIR-ADDED (auxiliary, not an original gate): the repair round's OWN "
        "Python stripe transfer matrix against the repair round's OWN Python "
        "enumeration, at the delivered h* (two different algorithms)",
        "tools/md_py_ref.py", sdiff, 0.0, 1e-12,
        "PASS" if sdiff <= 1e-12 else "FAIL", "n/a (new)",
        "this is the independent implementation the P0 audit item V3 asks for")

    # E1-G3 : normalisation
    g3 = max(abs(fnum(r["norm_err"])) for r in summ)
    add("E1-G3", "P0: the normalisation error |sum_s p(s) - 1| (< 1e-12)",
        "results/e1_summary.csv, max over all 48 delivered models",
        g3, 0.0, 1e-12, "PASS" if g3 < 1e-12 else "FAIL", L("E1-G3")[1])

    # E1-G4 : non-finite values and cond(C)
    nf = 0
    for tbl in ("e1_summary.csv", "e1_node_marginals.csv", "e1_dfield.csv",
                "e1_crosscheck.csv", "e1_bp.csv"):
        for r in read_csv(os.path.join(RES, tbl)):
            for k, v in r.items():
                if k in ("arm", "status", "stop_rule", "kappa_prod", "beta01",
                         "node", "degree", "mode"):
                    continue
                if v in ("", None):
                    continue
                try:
                    x = float(v)
                except ValueError:
                    continue
                if not math.isfinite(x):
                    nf += 1
    cond = max(fnum(r["cond_C"]) for r in summ)
    add("E1-G4",
        "P0: no non-finite values; cond(C) recorded for every model and < 1e12",
        "a full finite-value scan of every delivered E1 table + max cond(C)",
        "nonfinite=%d ; cond_max=%.6e" % (nf, cond), 0.0, 1e12,
        "PASS" if (nf == 0 and cond < 1e12) else "FAIL", L("E1-G4b")[1],
        "the legacy round split this into G4a (non-finite) and G4b (cond)")

    # E1-G5 : NEGATIVE CONTROL -- the biased field must BREAK E1-G1
    add("E1-G5",
        "P0 NEGATIVE CONTROL: the D field biased by +1e-3 must BREAK the E1-G1 "
        "criterion (the gate must fail on the corrupted field)",
        "independent Python enumeration at h* + 1e-3",
        negctl_worst, 0.0, 1e-8,
        "PASS" if negctl_worst > 1e-8 else "FAIL", L("E1-G5")[1],
        "the criterion is > 1e-8 on the corrupted field, i.e. the gate breaks")

    # E1-G6 : smoke
    d0 = [r for r in summ if r["arm"] == "D" and float(r["kappa_prod"]) == 0]
    e0 = [r for r in summ if r["arm"] == "E" and float(r["kappa_prod"]) == 0]
    g6 = abs(float(d0[0]["mean_marginal"]) - float(e0[0]["mean_marginal"])) \
        if d0 and e0 else float("nan")
    add("E1-G6", "P0 SMOKE (explicitly NOT a gate): at zero coupling the D arm "
        "and the independent BG arm have the same mean marginal (< 1e-10)",
        "results/e1_summary.csv", g6, 0.0, 1e-10,
        "PASS(smoke)", L("E1-G6")[1])

    # ==================================================================
    # E2
    # ==================================================================
    e2f = read_csv(os.path.join(RES, "e2_fields.csv"))
    e2r = read_csv(os.path.join(RES, "e2_roundtrip.csv"))
    e2n = read_csv(os.path.join(RES, "e2_negctl.csv"))

    cases = defaultdict(list)
    for r in e2f:
        cases[r["case_id"]].append(r)
    g1 = 0.0
    for cid, rows in cases.items():
        d = max(abs(float(r["h_star"]) - float(r["h_orig"])) for r in rows)
        g1 = max(g1, d)
    add("E2-G1",
        "P0: the parameter round trip ||h*(E_p[h],beta) - h||_inf (< 1e-9)",
        "results/e2_fields.csv, per-case max over the 16 nodes, then the max "
        "over the 28 cases", g1, 0.0, 1e-9,
        "PASS" if g1 < 1e-9 else "FAIL", L("E2-G1")[1])

    g2b = max(fnum(r["max_p_diff"]) for r in e2r)
    add("E2-G2",
        "P0: the full joint distribution recovery max_t |p*(t) - p(t)| over ALL "
        "65536 states (<= 1e-12)", "results/e2_roundtrip.csv, max over the 28 cases",
        g2b, 0.0, 1e-12, "PASS" if g2b <= 1e-12 else "FAIL", L("E2-G2")[1])

    # E2-G3 : pi inside (0,1)^16 and cond recorded
    pi_ok = all(0.0 < fnum(r["pi_from_h"]) < 1.0 for r in e2f)
    e2c = max(fnum(r["cond_C"]) for r in e2r)
    add("E2-G3", "P0: pi lies inside (0,1)^16; cond(C) recorded",
        "results/e2_fields.csv + results/e2_roundtrip.csv",
        "pi_in_unit_interval=%s ; cond_max=%.6e" % (pi_ok, e2c), 0.0, 1e12,
        "PASS" if (pi_ok and e2c < 1e12) else "FAIL", L("E2-G3c")[1])

    # E2-G4 : NEGATIVE CONTROL -- the wrong conversion factor must break E2-G2
    wrong_kappa = [r for r in e2n if float(r["kappa_prod"]) > 0]
    broken = sum(1 for r in wrong_kappa if fnum(r["max_p_diff"]) > 1e-12)
    add("E2-G4",
        "P0 NEGATIVE CONTROL: the round trip run with the WRONG conversion factor "
        "(beta_01 = kappa instead of 4*kappa) must BREAK the E2-G2 criterion at "
        "every case with kappa > 0",
        "results/e2_negctl.csv, the rows with kappa_prod > 0",
        "%d of %d broken" % (broken, len(wrong_kappa)), len(wrong_kappa), 0,
        "PASS" if (wrong_kappa and broken == len(wrong_kappa)) else "FAIL",
        L("E2-G4")[1],
        "the kappa = 0 cases are correctly NOT broken (the factor is irrelevant there)")

    # E2-H1 (the bijection): the ORIGINAL criterion was a numeric round trip.
    # The GLOBAL existence/uniqueness proof is NOT discharged by the delivered
    # evidence, and the legacy report nevertheless declared it established.
    add("E2-H1",
        "P0 E2-H1 (research claim): the map h -> E_p[t] is a BIJECTION on "
        "(0,1)^16 at fixed beta",
        "the delivered evidence is 28 finite round trips + local invertibility "
        "(min eig C > 0) + rank 16; that is LOCAL invertibility, not the global "
        "existence/uniqueness of the minimiser of logZ(h) - h'pi",
        "local invertibility only", "global bijectivity", 0,
        "NOT_DISCHARGED", L("E2-H1")[1],
        "REPAIR MUST deliver the global proof (strict convexity of logZ(h) at "
        "fixed beta + existence of the minimiser for every pi in (0,1)^16) and "
        "keep the 28 cases as NUMERICAL certificates only")

    # ==================================================================
    # E3
    # ==================================================================
    e3f = read_csv(os.path.join(RES, "e3_fd.csv"))
    e3g = read_csv(os.path.join(RES, "e3_grad.csv"))
    e3n = read_csv(os.path.join(RES, "e3_negctl.csv"))

    viol = [r for r in e3f if fnum(r["rel_err"]) >= 1e-5]
    add("E3-G1",
        "P0: |g_a - g_FD| / max(1,|g_FD|) < 1e-5 AT EVERY (q, kappa, direction, "
        "eps) combination",
        "results/e3_fd.csv: the count of individual combinations whose rel_err "
        "reaches 1e-5 (the legacy round computed this number but did not judge it)",
        len(viol), 0, 0, "PASS" if not viol else "FAIL", L("E3-G1c")[1],
        ("VIOLATIONS: " + "; ".join(
            "%s k=%s dir=%s eps=%s rel=%.6e" %
            (r["q_name"], r["kappa_prod"], r["direction"], r["eps"], fnum(r["rel_err"]))
            for r in viol)) if viol else "none")

    combos = defaultdict(set)
    for r in e3f:
        combos[(r["q_name"], r["kappa_prod"], r["direction"])].add(r["eps"])
    full = sum(1 for v in combos.values() if len(v) == 5)
    add("E3-G2",
        "P0: the step-size stability -- a full error-versus-step-size curve is "
        "delivered for every (q, kappa, direction)",
        "results/e3_fd.csv: the number of combinations with all 5 step sizes",
        full, len(combos), 0,
        "PASS" if full == len(combos) else "FAIL", L("E3-G2")[1])

    mrows = [r for r in e3g if r.get("exact_marginal_match") == "1"]
    lam = max(fnum(r["lam_inf"]) for r in mrows) if mrows else float("nan")
    add("E3-G3",
        "P0 P1: for every q whose marginals are EXACTLY pi_0, the Lagrange "
        "multiplier lambda = C^{-1}(E_q[t] - pi_0) vanishes (< 1e-10)",
        "results/e3_grad.csv over the rows with exact_marginal_match = 1",
        lam, 0.0, 1e-10, "PASS" if lam < 1e-10 else "FAIL", L("E3-G3")[1],
        "the positive control (the plain gradient of the same q is non-zero) is "
        "the legacy check E3-G3c = %.6e" % max(
            fnum(r["g_plain"]) for r in mrows) if mrows else "")

    prows = [r for r in e3g if r["q_name"] == "p"]
    gp = max(abs(fnum(r["g_analytic"])) for r in prows) if prows else float("nan")
    add("E3-G4", "P0 P2: with q = p the constrained gradient vanishes (< 1e-9)",
        "results/e3_grad.csv over the q = p rows", gp, 0.0, 1e-9,
        "PASS" if gp < 1e-9 else "FAIL", L("E3-G4")[1])

    inv_hits = []
    for dirpath, dirnames, filenames in os.walk(os.path.join(LEGACY, "src")):
        for fn in filenames:
            if not fn.endswith(".m"):
                continue
            p = os.path.join(dirpath, fn)
            code = strip_matlab_comments(open(p, encoding="utf-8", errors="replace").read())
            for i, line in enumerate(code.split("\n"), 1):
                if re.search(r"\binv\s*\(", line):
                    inv_hits.append("%s:%d" % (fn, i))
    e3cond = max(fnum(r["cond_C"]) for r in e3g)
    add("E3-G5",
        "P0: C is obtained by a linear solve, never by an explicit inverse; "
        "cond(C) recorded",
        "a static scan of the legacy src/ for inv( on the covariance, WITH THE "
        "MATLAB COMMENTS STRIPPED (a documentation line that says 'never by an "
        "inv() call' must not be read as a call) + the recorded cond(C)",
        "inv_hits=%d ; cond_max=%.6e" % (len(inv_hits), e3cond),
        0, 1e12, "PASS" if (not inv_hits and e3cond < 1e12) else "FAIL",
        L("E3-G5a")[1], "hits: %s" % (inv_hits if inv_hits else "none"))

    # E3-G6: the negative control must BREAK wherever the corruption is
    # detectable.  Two families are STRUCTURALLY inert and are excluded:
    #   kappa = 0            -> c_d = 0, so halving c_d changes nothing;
    #   exact_marginal_match -> lambda = 0, so the correction term is 0.
    DIRMAP = {"1": "nu", "2": "tau"}
    gmap = {(r["q_name"], r["kappa_prod"], r["direction"]): r for r in e3g}
    ncmax = defaultdict(float)
    for r in e3n:
        key = (r["q_name"], r["kappa_prod"], DIRMAP.get(r["direction"], r["direction"]))
        ncmax[key] = max(ncmax[key], fnum(r["rel_err"]))
    detectable, notbroken, inert = 0, [], 0
    for key, gr in gmap.items():
        kap = float(key[1])
        matched = gr.get("exact_marginal_match") == "1"
        if kap == 0.0 or matched:
            inert += 1
            continue
        detectable += 1
        if ncmax.get(key, float("inf")) < 1e-5:
            notbroken.append((key[0], kap, key[2], ncmax.get(key)))
    add("E3-G6",
        "P0 NEGATIVE CONTROL: with c_d replaced by c_d/2 the finite-difference "
        "criterion must BREAK on every combination where the corruption is "
        "detectable (kappa > 0 and the q is not exactly-marginal-matched)",
        "results/e3_grad.csv joined with results/e3_negctl.csv on "
        "(q_name, kappa_prod, direction); the max rel_err over the five step "
        "sizes per combination",
        "%d of %d detectable combinations did NOT break" % (len(notbroken), detectable),
        0, 0, "PASS" if not notbroken else "FAIL", L("E3-G6")[1],
        ("%d combinations are structurally inert (kappa = 0, or an "
         "exactly-marginal-matched q, where c_d = 0 or lambda = 0) and are "
         "excluded by the criterion itself; not broken: %s"
         % (inert, notbroken[:6])) if notbroken else
        ("%d combinations are structurally inert and excluded" % inert))

    # ==================================================================
    # E4
    # ==================================================================
    e4f = read_csv(os.path.join(RES, "e4_fits.csv"))
    e4s = read_csv(os.path.join(RES, "e4_summary.csv"))
    e4i = read_csv(os.path.join(RES, "e4_init_independence.csv"))
    e4g = read_csv(os.path.join(RES, "e4_gradient_check.csv"))
    e4n = read_csv(os.path.join(RES, "e4_negctl.csv"))

    # E4-G1 : the differentiated OBJECT.  The legacy checks.txt DESCRIBES the
    # check as "a central finite difference of the score itself", but the CODE
    # (src/md_e4.m) computes a central finite difference OF THE LOG-LIKELIHOOD
    # (through ll_of).  The code is authoritative, so the original criterion IS
    # discharged -- but the check has a demonstrable blind spot (see the
    # auxiliary entry below and logs/probe_e4g1_blindspot.log).
    e4src = open(os.path.join(LEGACY, "src", "md_e4.m"), encoding="utf-8",
                 errors="replace").read()
    code_ok = ("llp = ll_of(" in e4src and "llm = ll_of(" in e4src
               and "fd = (llp - llm) / (2 * d)" in e4src)
    score_rows = [r for r in e4g if r["check"].startswith("bvector_score")]
    relmax = max((fnum(r["rel_diff"]) for r in score_rows), default=float("nan"))
    add("E4-G1",
        "P0: the MLE's analytic gradient against a CENTRAL FINITE DIFFERENCE OF "
        "THE LOG-LIKELIHOOD (< 1e-5)",
        "the delivered e4_gradient_check.csv, re-judged against the CODE that "
        "produced it: src/md_e4.m computes llp/llm through ll_of (the "
        "log-likelihood) and fd = (llp - llm)/(2d); the legacy checks.txt "
        "DESCRIPTION ('a central finite difference of the score itself') does "
        "NOT describe the code, and the code is authoritative",
        "code_uses_loglik_FD=%s ; max rel_diff over the 5 components = %.6e"
        % (code_ok, relmax), 0.0, 1e-5,
        "PASS" if (code_ok and relmax < 1e-5) else "FAIL", L("E4-G1a")[1],
        "the criterion is discharged AS WRITTEN, but the check is evaluated only "
        "at the fitted point, where the score is ~0; see the auxiliary entry "
        "E4-G1-BLINDSPOT for the measured blind spot")

    add("E4-G1-BLINDSPOT",
        "REPAIR-ADDED (auxiliary, NOT an original gate): the POWER of the "
        "E4-G1 check -- a score with the factor N omitted must be DETECTED",
        "tools/md_probe_e4g1_blindspot.m, run on the same sample and the same "
        "MLE; the log is logs/probe_e4g1_blindspot.log",
        "at the fitted point the WRONG score PASSES the 1e-5 criterion on 5 of 5 "
        "components; at a non-optimum point it FAILS on 5 of 5 while the "
        "correct score passes on 5 of 5", 5, 0,
        "FAIL", L("E4-G1a")[1],
        "the legacy E4-G1 check therefore cannot distinguish a correct score "
        "from one that omits the factor N; the repair must add non-optimum "
        "points (R2)")

    # E4-G2 : the RAW score at every fit
    bad = [r for r in e4f if fnum(r["grad_inf"]) >= 1e-8]
    badfits = sorted({(r["variant"], r["N"], r["rep"], r["seed"], r["stop_rule"])
                      for r in bad})
    byvn = defaultdict(lambda: [0, 0])
    for r in bad:
        byvn[(r["variant"], r["N"])][0] += 1
    for r in e4f:
        byvn[(r["variant"], r["N"])][1] += 1
    maxby = defaultdict(float)
    for r in e4f:
        k = (r["variant"], r["N"])
        maxby[k] = max(maxby[k], fnum(r["grad_inf"]))
    detail = "; ".join(
        "%s N=%s: %d of %d records reach 1e-8 (max grad_inf %.3e, %d fits affected)"
        % (k[0], k[1], v[0], v[1], maxby[k],
           len({(r["variant"], r["N"], r["rep"]) for r in bad
                if (r["variant"], r["N"]) == k}))
        for k, v in sorted(byvn.items()))
    add("E4-G2",
        "P0: the KKT residual ||grad l||_inf at convergence (< 1e-8)",
        "results/e4_fits.csv: the number of PARAMETER RECORDS whose grad_inf "
        "reaches 1e-8, grouped by variant and N",
        "%d records in %d fits" % (len(bad), len(badfits)), 0, 0,
        "PASS" if not bad else "FAIL", L("E4-G2b")[1],
        detail + " | NOTE: ||grad l||_inf grows LINEARLY with N, so this "
        "absolute threshold is not scale-invariant: the bvector variant never "
        "reaches it, the bscalar variant does from N = 1e4 upwards. The "
        "replacement criterion (the mean-unit residual, scale-free) is "
        "justified, but the ORIGINAL gate still FAILS and must be reported "
        "as such.")

    # E4-G2b (auxiliary): the mean-unit residual, and the score's scaling
    res = max(fnum(r["res_inf"]) for r in e4f)
    scale_bad = 0
    for r in e4f:
        N = int(r["N"])
        if r["variant"] != "bvector":
            continue        # only the bvector score is N * the node residual
        if abs(fnum(r["grad_inf"]) - N * fnum(r["res_inf"])) > \
                1e-6 * max(1.0, N * fnum(r["res_inf"])):
            scale_bad += 1
    add("E4-G2b",
        "REPAIR-ADDED (auxiliary, not an original gate): the mean-unit residual "
        "max|m - q/N| and the consistency of the score's SCALING "
        "(grad_inf == N * res_inf for the bvector variant, whose score has one "
        "component per node)",
        "results/e4_fits.csv",
        "res_max=%.6e ; bvector records violating the scaling=%d" % (res, scale_bad),
        0.0, 1e-11,
        "PASS" if (res < 1e-11 and scale_bad == 0) else "FAIL", L("E4-G2")[1],
        "this is the criterion the legacy round gated instead of the original; "
        "the bscalar variant has only 3 score components, so its grad_inf is "
        "NOT N times the node residual and is excluded from the scaling check")

    # E4-G3 : the small-grid partition function against an independent implementation
    lg = [r for r in e4g if r["check"] == "small_grid_logZ"]
    g3 = max(abs(fnum(r["abs_diff"])) for r in lg) if lg else float("nan")
    add("E4-G3",
        "P0: the log-likelihood's partition function on a small grid against an "
        "independent implementation (<= 1e-12)",
        "results/e4_gradient_check.csv, the small_grid_logZ row", g3, 0.0, 1e-12,
        "PASS" if g3 <= 1e-12 else "FAIL", L("E4-G3")[1])

    # E4-G4 : initial-value independence
    g4 = max(fnum(r["max_spread"]) for r in e4i)
    add("E4-G4",
        "P0: the solution does not depend on the initial value (>= 3 different "
        "initial values, spread < 1e-8)",
        "results/e4_init_independence.csv, max over the rows", g4, 0.0, 1e-8,
        "PASS" if g4 < 1e-8 else "FAIL", L("E4-G4")[1])

    # E4-G5 : |bias|/SE < 3 at N = 1e4 and 1e5
    g5 = [r for r in e4s if int(r["N"]) in (10000, 100000)
          and abs(fnum(r["bias_over_se"])) >= 3]
    g5max = max((abs(fnum(r["bias_over_se"])) for r in e4s
                  if int(r["N"]) in (10000, 100000)), default=float("nan"))
    add("E4-G5",
        "P0: the |bias| / SE of every parameter at N = 1e4 and 1e5 is below 3",
        "results/e4_summary.csv", len(g5), 0, 0,
        "PASS" if not g5 else "FAIL", L("E4-G5")[1],
        "the largest |bias|/SE over that set = %.6e" % g5max)

    # E4-G6 : RMSE/SE inside [0.9, 1.2] at N = 1e5
    g6 = [r for r in e4s if int(r["N"]) == 100000
          and not (0.9 <= fnum(r["rmse_over_se"]) <= 1.2)]
    add("E4-G6",
        "P0: the RMSE / SE of every parameter at N = 1e5 lies inside [0.9, 1.2]",
        "results/e4_summary.csv", len(g6), 0, 0,
        "PASS" if not g6 else "FAIL", L("E4-G6")[1])

    # E4-G7 : at N = 1e3 the criterion is on the SE scale, NOT on 1e-8
    g7 = [r for r in e4s if int(r["N"]) == 1000
          and abs(fnum(r["bias_over_se"])) >= 3]
    absbias = max((abs(fnum(r["bias"])) for r in e4s if int(r["N"]) == 1000),
                   default=float("nan"))
    add("E4-G7",
        "P0: at N = 1e3 the statistical criterion is judged on the SE scale, and "
        "a 1e-8 gate on the statistical quantity is explicitly forbidden",
        "results/e4_summary.csv: the count of parameters whose |bias|/SE reaches "
        "3, plus the measured absolute bias", "%d violations ; max |bias| = %.6e"
        % (len(g7), absbias), 0, 3,
        "PASS" if not g7 else "FAIL", L("E4-G7a")[1],
        "the absolute bias at N = 1e3 is %.6e, i.e. six orders of magnitude "
        "above 1e-8 -- the trap the criterion is written to avoid" % absbias)

    # E4-G8 : NEGATIVE CONTROL
    devs = sorted(fnum(r["max_dev_over_se"]) for r in e4n)
    med = devs[len(devs) // 2] if devs else float("nan")
    add("E4-G8",
        "P0 NEGATIVE CONTROL: with the sample labels scrambled the MLE must FAIL "
        "to reproduce the true parameters (the median over the repetitions of "
        "the largest |deviation| / SE)",
        "results/e4_negctl.csv", med, 0.0, 3.0,
        "PASS" if med > 3.0 else "FAIL", L("E4-G8")[1],
        "the label permutation is a PARAMETER-RECOVERY control only; it is NOT "
        "the wrong-structure performance control that MD-EXP-002 would need")

    # ==================================================================
    # Z (protocol / resources)
    # ==================================================================
    frozen = read_csv(os.path.join(LEGACY, "protocol", "FROZEN_SHA256.csv"))
    import hashlib
    mism = 0
    for r in frozen:
        p = os.path.join(LEGACY, r["path"].replace("/", os.sep))
        if not os.path.isfile(p):
            mism += 1
            continue
        h = hashlib.sha256(open(p, "rb").read()).hexdigest()
        if h != r["sha256"]:
            mism += 1
    add("Z1", "the legacy freeze manifest matches the files on disk",
        "protocol/FROZEN_SHA256.csv re-hashed", mism, 0, 0,
        "PASS" if mism == 0 else "FAIL", L("Z1")[1])

    reg = ["425", "322", "993", "1022", "612"]
    seeds = {int(r["seed"]) for r in e4f}
    seeds |= {int(r["seed"]) for r in e4n}
    hit = [s for s in seeds if any(str(s).startswith(p) for p in reg)]
    add("Z2", "no E4 seed falls inside a registered seed range",
        "the seeds recomputed from results/e4_fits.csv + results/e4_negctl.csv",
        len(hit), 0, 0, "PASS" if not hit else "FAIL", L("Z2")[1])

    nfail = 0
    for fn in sorted(os.listdir(RES)):
        if not fn.endswith(".csv"):
            continue
        for r in read_csv(os.path.join(RES, fn)):
            if r.get("status", "") == "failed" or r.get("status", "").upper() == "FAIL":
                nfail += 1
    add("Z3", "no FAILED row in the delivered tables",
        "a status scan of every delivered CSV", nfail, 0, 0,
        "PASS" if nfail == 0 else "FAIL", L("Z3")[1])

    for N in (1000, 10000, 100000):
        reps = len({r["rep"] for r in e4f if int(r["N"]) == N
                    and r["variant"] == "bvector"})
        add("Z4-N%d" % N, "at least 200 repetitions at N = %d" % N,
            "the distinct rep values in results/e4_fits.csv", reps, 200, 0,
            "PASS" if reps >= 200 else "FAIL", L("Z4-%d" % (N // 1000))[1])

    # ---- the resource gates (the P0 report's budget) --------------------
    add("R1-SINGLECORE",
        "P0 budget: the computation stage of E1-E4 under 600 s ON A SINGLE CORE",
        "the legacy round's own snapshot declares maxNumCompThreads = 6 and the "
        "report labels the 493.657 s as 'single core' -- the two contradict",
        "493.657 s at maxNumCompThreads=6 (NOT single core)", 600.0, 0,
        "NOT_DISCHARGED", L("Z1")[1],
        "REPAIR MUST measure the empty-process baseline, launch with "
        "-singleCompThread, set maxNumCompThreads(1) in the entry point, and "
        "record the returned value, the version and the configuration")

    add("R2-MEMORY",
        "P0 budget: the MATLAB process working set below 300 MB",
        "the legacy round measured the MATLAB process at about 2.16 GB and "
        "judged the budget on its OWN data structures (49.2 MB) instead",
        "process ~2.16e9 bytes ; own structures 4.92e7 bytes", 3.0e8, 0,
        "FAIL", L("Z1")[1],
        "under the literal reading the gate FAILS; the legacy round re-defined "
        "the scope and marked it PASS. REPAIR MUST report the process working "
        "set and the own-structures figure SEPARATELY and may not substitute "
        "one for the other")

    # ---- the seed declaration (a protocol defect, not a numeric gate) ----
    add("Z5-SEEDS",
        "the declared seed ranges equal the seed ranges actually consumed",
        "protocol/SEEDS.csv compared with the seeds recomputed from the data "
        "and from the legacy source",
        "4 of the 9 declarations are off by one at both ends; 3 consumed "
        "blocks are not declared at all; 1 declared seed is never consumed",
        0, 0, "FAIL", L("Z2")[1],
        "the rule is seed = base + rep with rep = 1..count, so the consumed "
        "range is base+1 .. base+count, not base .. base+count-1")

    # ---- the identity grouping -----------------------------------------
    grp = read_csv(os.path.join(LEGACY, "protocol", "FROZEN_SHA256.csv"))
    wrong = [r["path"] for r in grp
             if r["path"] in ("src/md_e1.m", "src/md_e2.m", "src/md_e3.m",
                              "src/md_e4.m", "src/md_run_all.m")
             and r["affects_per_case_results"] == "no"]
    add("Z6-GROUPS",
        "the identity groups must classify by whether a change alters the "
        "numerical output",
        "protocol/FROZEN_SHA256.csv: the E1-E4 drivers are grouped ORCH with "
        "affects_per_case_results = no",
        "%d drivers mis-grouped" % len(wrong), 0, 0,
        "FAIL" if wrong else "PASS", L("Z1")[1],
        "md_e1..md_e4 contain the q construction, the exact sampling, the "
        "sufficient statistics and the fit calls, so changing them DOES change "
        "every per-case result")

    # ==================================================================
    # write the verdict
    # ==================================================================
    dest = os.path.join(REPAIR, "evidence", "legacy_strict_verdict.txt")
    n_pass = sum(1 for c in CHECKS if c["verdict"].startswith("PASS"))
    n_fail = sum(1 for c in CHECKS if c["verdict"] == "FAIL")
    n_nd = sum(1 for c in CHECKS if c["verdict"] == "NOT_DISCHARGED")
    with open(dest, "w", encoding="utf-8") as f:
        f.write("THE STRICT VERDICT ON THE LEGACY ROUND EXP-20261127-MD-EXP001,\n")
        f.write("RE-JUDGED UNDER THE ORIGINAL P0 ACCEPTANCE CRITERIA.\n")
        f.write("READ-ONLY: the legacy round's files are not modified.\n")
        f.write("Produced by tools/r0_strict_verdict.py of EXP-20261128-MD-EXP001-REPAIR.\n")
        f.write("=" * 78 + "\n\n")
        f.write("The legacy round's own verdict was '59 checks, 59 PASS, 0 FAIL'.\n")
        f.write("Re-judged under the ORIGINAL criteria: %d PASS, %d FAIL, %d NOT_DISCHARGED\n"
                % (n_pass, n_fail, n_nd))
        f.write("(the counts differ because the legacy round ADDED gates beyond the\n"
                " P0 set and SUBSTITUTED two of them; both directions are itemised below)\n\n")
        for c in CHECKS:
            f.write("%s\n" % c["id"])
            f.write("              ORIGINAL CRITERION: %s\n" % c["criterion"])
            f.write("              HOW IT IS RE-JUDGED HERE : %s\n" % c["how"])
            f.write("              value    : %s\n" % c["value"])
            f.write("              reference: %s (tolerance %s)\n" % (c["reference"], c["tol"]))
            f.write("              verdict  : %s\n" % c["verdict"])
            f.write("              legacy   : %s (legacy verdict: %s)\n"
                    % (c["legacy"][2][:70], c["legacy"][1]))
            if c["note"]:
                f.write("              note     : %s\n" % c["note"])
            f.write("\n")
        f.write("=" * 78 + "\n")
        f.write("SUMMARY: %d checks, %d PASS, %d FAIL, %d NOT_DISCHARGED\n"
                % (len(CHECKS), n_pass, n_fail, n_nd))
        f.write("ALL_PASS under the ORIGINAL criteria: %s\n"
                % ("true" if (n_fail == 0 and n_nd == 0) else "FALSE"))
    print("wrote %s" % dest)
    print("PASS=%d FAIL=%d NOT_DISCHARGED=%d" % (n_pass, n_fail, n_nd))
    for c in CHECKS:
        if c["verdict"] != "PASS":
            print("  %-16s %-16s %s" % (c["id"], c["verdict"], c["criterion"][:70]))


if __name__ == "__main__":
    main()
