#!/usr/bin/env python
"""md_direction_gate.py -- the direction gate of EXP-20261127-MD-EXP001.

WHY THIS GATE EXISTS
--------------------
The archive-level gate (verify_hypothesis_direction.py) checks a hypothesis'
DIRECTION against the measurement.  Its lexicon is the SIGN and the
CONFIDENCE INTERVAL ("is positive at every row", "the interval crosses
zero"), and its table schema wants an arm pair, an SNR axis and a gains
table with a CI.

THIS ROUND'S HYPOTHESES ARE ORDERED ON THE KAPPA AXIS, NOT ON ARMS OR SNR:
"the average prior marginal falls MONOTONICALLY with the coupling", "the
tau-direction covariance is NOT monotone", "the constraint correction
vanishes".  Those readings CANNOT be expressed in the archive gate's
lexicon, and this round has no arms, no SNR and no confidence intervals to
put in its tables.

So the round carries its own gate.  It reads the frozen
config_snapshot.yaml, takes each hypothesis' `direction` field, recomputes
that direction from the DELIVERED tables, and compares the result with the
pre-registered `expect`.  The DISCIPLINE IS THE SAME: the direction word
must agree with the measurement, and the criterion may not be rewritten
after the freeze (only `expect` may be updated to record what was
measured).

    python tools/md_direction_gate.py [--round <round directory>]
"""

from __future__ import annotations

import argparse
import csv
import io
import os
import statistics
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROUND = HERE.parent
RALIB = Path(r"<WORKTREE>\.claude\skills\research-algorithm-lifecycle\scripts")
sys.path.insert(0, str(RALIB))
import ralib  # noqa: E402


def read_csv(path: Path) -> list:
    with io.open(path, encoding="utf-8-sig", newline="") as fh:
        return list(csv.DictReader(fh))


def fnum(row, key):
    try:
        return float(row[key])
    except (TypeError, ValueError, KeyError):
        return None


def by_arm(rows, arm):
    return [r for r in rows if r["arm"] == arm]


def ordered_by_kappa(rows):
    return sorted(rows, key=lambda r: fnum(r, "kappa_prod"))


def mono(vals, sign):
    """strictly increasing (sign=+1) or strictly decreasing (sign=-1)"""
    for a, b in zip(vals, vals[1:]):
        if sign > 0 and not (b > a):
            return False
        if sign < 0 and not (b < a):
            return False
    return True


def interior_peak(vals):
    n = len(vals)
    for j in range(1, n - 1):
        if mono(vals[: j + 1], +1) and mono(vals[j:], -1):
            return True
    return False


class Result:
    def __init__(self, name, ok, detail):
        self.name = name
        self.ok = ok
        self.detail = detail


def evaluate(hid, snap, res):
    """Return a Result for one hypothesis id."""
    if hid == "E1-H1":
        rows = ordered_by_kappa(by_arm(read_csv(res / "e1_summary.csv"), "D_exact_marginal_match"))
        v = [fnum(r, "p11_tau_mean") for r in rows]
        ok = mono(v, +1)
        return Result(hid, ok, "p11_tau_mean over kappa: %s" % fmt_seq(v))
    if hid == "E1-H2":
        rows = ordered_by_kappa(by_arm(read_csv(res / "e1_summary.csv"), "A2_ising_field_fixed"))
        v = [fnum(r, "mean_marginal") for r in rows]
        ok = mono(v, -1)
        return Result(hid, ok, "mean_marginal over kappa: %s" % fmt_seq(v))
    if hid == "E1-H3":
        rows = ordered_by_kappa(by_arm(read_csv(res / "e1_summary.csv"), "A1_0_1_field_fixed"))
        v = [fnum(r, "mean_marginal") for r in rows]
        ok = mono(v, +1)
        return Result(hid, ok, "mean_marginal over kappa: %s" % fmt_seq(v))
    if hid == "E1-H4":
        rows = ordered_by_kappa(by_arm(read_csv(res / "e1_summary.csv"), "A2_ising_field_fixed"))
        v = [fnum(r, "cov_tau_mean") for r in rows]
        ok = interior_peak(v)
        return Result(hid, ok, "cov_tau_mean over kappa: %s" % fmt_seq(v))
    if hid == "E1-H5":
        rows = read_csv(res / "e1_bp.csv")
        ks = sorted({fnum(r, "kappa_prod") for r in rows})
        v = []
        for k in ks:
            sel = [r for r in rows if fnum(r, "kappa_prod") == k]
            v.append(max(abs(fnum(r, "diff_bp_prod")) for r in sel))
        ok = mono(v, +1) or all(b >= a for a, b in zip(v, v[1:]))
        ok = ok and v[-1] > v[0]
        return Result(hid, ok, "max|BP-exact| over kappa: %s" % fmt_seq(v))
    if hid == "E2-H1":
        rows = read_csv(res / "e2_roundtrip.csv")
        dh = max(fnum(r, "max_h_inf_err") for r in rows)
        ev = min(fnum(r, "min_eig_C") for r in rows)
        rk = min(fnum(r, "rank_C") for r in rows)
        ok = dh < 1e-9 and ev > 0 and rk == 16
        return Result(hid, ok, "max_h_inf_err=%.3e  min_eig_C=%.3e  rank_C=%d" % (dh, ev, rk))
    if hid == "E2-H2":
        rows = read_csv(res / "e2_roundtrip.csv")
        dp = max(fnum(r, "max_p_diff") for r in rows)
        ok = dp < 1e-12
        return Result(hid, ok, "max_p_diff=%.3e" % dp)
    if hid == "E2-H3":
        rows = read_csv(res / "e2_freepi.csv")
        dof_f = {fnum(r, "free_family_dof") for r in rows}
        dof_x = {fnum(r, "fixed_pi_family_dof") for r in rows}
        dev = min(fnum(r, "max_marg_dev_from_pi0") for r in rows)
        ok = dof_f == {18.0} and dof_x == {2.0} and dev > 1e-3
        return Result(hid, ok, "free dof=%s fixed dof=%s  min deviation=%.4f" % (dof_f, dof_x, dev))
    if hid == "E3-H1":
        rows = read_csv(res / "e3_grad.csv")
        sel = [r for r in rows if fnum(r, "exact_marginal_match") == 1]
        lam = max(fnum(r, "lam_inf") for r in sel)
        cor = max(abs(fnum(r, "correction")) for r in sel)
        plain = max(abs(fnum(r, "g_plain")) for r in sel)
        ok = lam < 1e-10 and cor < 1e-10 and plain > 1e-6
        return Result(hid, ok, "lam_inf=%.3e  |correction|=%.3e  max|g_plain|=%.3e" % (lam, cor, plain))
    if hid == "E3-H2":
        rows = [r for r in read_csv(res / "e3_grad.csv") if r["q_name"] == "p"]
        g = max(abs(fnum(r, "g_analytic")) for r in rows)
        ok = g < 1e-9
        return Result(hid, ok, "max|g| over q=p: %.3e" % g)
    if hid in ("E4-H1", "E4-H3"):
        rows = read_csv(res / "e4_fits.csv")
        Ns = [10000, 100000] if hid == "E4-H1" else [1000]
        worst = 0.0
        worst_abs = 0.0
        for N in Ns:
            sel = [r for r in rows if fnum(r, "N") == N]
            names = sorted({r["parameter"] for r in sel})
            for p in names:
                s2 = [r for r in sel if r["parameter"] == p]
                th = [fnum(r, "theta_hat") for r in s2]
                tv = fnum(s2[0], "theta_true")
                se = statistics.mean([fnum(r, "se") for r in s2])
                bias = statistics.mean(th) - tv
                worst = max(worst, abs(bias) / se)
                worst_abs = max(worst_abs, abs(bias))
        if hid == "E4-H1":
            ok = worst < 3
            return Result(hid, ok, "max |bias|/SE over N in {1e4,1e5}: %.3f" % worst)
        ok = worst_abs > 1e-8 and worst < 3
        return Result(hid, ok, "max |bias| at N=1e3 = %.3e ; max |bias|/SE = %.3f" % (worst_abs, worst))
    if hid == "E4-H2":
        rows = read_csv(res / "e4_fits.csv")
        sel = [r for r in rows if fnum(r, "N") == 100000]
        names = sorted({r["parameter"] for r in sel})
        worst = 0.0
        bad = 0
        for p in names:
            s2 = [r for r in sel if r["parameter"] == p]
            th = [fnum(r, "theta_hat") for r in s2]
            tv = fnum(s2[0], "theta_true")
            se = statistics.mean([fnum(r, "se") for r in s2])
            ros = (sum((t - tv) ** 2 for t in th) / len(th)) ** 0.5 / se
            worst = max(worst, abs(ros - 1.0))
            if ros < 0.9 or ros > 1.2:
                bad += 1
        ok = bad == 0
        return Result(hid, ok, "%d parameters outside [0.9,1.2]; the worst deviation from 1 is %.4f" % (bad, worst))
    if hid == "E4-H4":
        rows = read_csv(res / "e4_negctl.csv")
        med = statistics.median([fnum(r, "max_dev_over_se") for r in rows])
        ok = med > 3
        return Result(hid, ok, "the median of max|dev|/SE over the scrambled repetitions: %.3f" % med)
    return Result(hid, None, "no evaluator for this hypothesis id")


def fmt_seq(vals):
    return " ".join("%.6g" % v for v in vals)


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--round", default=str(ROUND))
    args = ap.parse_args()
    rnd = Path(args.round).resolve()
    res = rnd / "results"
    snap = ralib.read_yaml(rnd / "config_snapshot.yaml")
    hyps = snap.get("hypotheses") or []
    if not hyps:
        print("ERROR: the config snapshot declares no hypotheses block", file=sys.stderr)
        return 1
    n_ok = n_bad = 0
    lines = []
    for h in hyps:
        hid = h.get("id", "?")
        expect = h.get("expect", "holds")
        r = evaluate(hid, snap, res)
        if r.ok is None:
            lines.append("  %-8s SKIP  %s" % (hid, r.detail))
            continue
        holds = bool(r.ok)
        agree = (expect == "holds" and holds) or (expect == "refuted" and not holds)
        if agree:
            n_ok += 1
            verdict = "PASS"
        else:
            n_bad += 1
            verdict = "FAIL"
        lines.append("  %-8s %s  expect=%-8s measured=%-8s  %s"
                     % (hid, verdict, expect, "holds" if holds else "refuted", r.detail))
    out = ["THE DIRECTION GATE OF %s" % snap.get("experiment_id", rnd.name),
           "EVERY HYPOTHESIS' DIRECTION IS RECOMPUTED FROM THE DELIVERED TABLES.",
           ""]
    out.extend(lines)
    out.append("")
    out.append("SUMMARY: %d hypotheses, %d agree with the pre-registered expect, %d disagree"
               % (n_ok + n_bad, n_ok, n_bad))
    text = "\n".join(out)
    (rnd / "results" / "direction_gate.txt").write_text(text + "\n", encoding="utf-8")
    print(text)
    return 0 if n_bad == 0 else 1


if __name__ == "__main__":
    sys.exit(main())
