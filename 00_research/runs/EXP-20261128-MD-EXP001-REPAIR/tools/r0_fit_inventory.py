"""R0_FIT_INVENTORY -- de-duplicate and audit the E4 fit records of the legacy
round EXP-20261127-MD-EXP001 (read-only), and write the repair round's
results/fit_inventory.csv + results/fit_inventory_summary.csv.

What it does, in order:
  1. reads results/e4_fits.csv and groups by the key (variant, N, rep);
  2. checks the parameter-row count of EVERY fit against the declared
     arity (B-vector 18, B-scalar 3);
  3. counts duplicate keys, missing (variant,N,rep) combinations, parameter
     names that repeat inside one fit, and parameter names that are missing;
  4. counts NaN / Inf in EVERY numeric column -- per column, not via max,
     so that a NaN can never be hidden behind a finite maximum;
  5. counts the abnormal terminations (converged = 0, stop_rule values);
  6. registers the AUXILIARY fits (the negative control, the initial-value
     independence runs, the gradient checks) SEPARATELY -- they are NOT
     main fits and must never be added to the main count;
  7. recomputes the ACTUAL seed ranges from the data and compares them with
     the ranges DECLARED in protocol/SEEDS.csv.

Nothing in the legacy round is modified.
"""
import csv
import json
import math
import os
import re
import sys
from collections import Counter, defaultdict

HERE = os.path.dirname(os.path.abspath(__file__))
REPAIR = os.path.dirname(HERE)
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(REPAIR)))
LEGACY = os.path.join(ROOT, "00_research", "runs", "EXP-20261127-MD-EXP001")
RES = os.path.join(LEGACY, "results")

EXPECTED_ARITY = {"bvector": 18, "bscalar": 3}
NUMERIC_COLS = ["theta_hat", "theta_true", "se", "loglik", "grad_inf", "res_inf",
                "iters"]
INT_COLS = ["iters"]


def is_finite_num(s):
    """True iff s parses as a FINITE float.  NaN/Inf/empty are all False."""
    try:
        v = float(s)
    except (TypeError, ValueError):
        return False
    return math.isfinite(v)


def read_csv(path):
    with open(path, newline="", encoding="utf-8") as f:
        return list(csv.DictReader(f))


def audit_fits(rows):
    """Group the fit rows by (variant, N, rep) and audit every group."""
    groups = defaultdict(list)
    for r in rows:
        groups[(r["variant"], int(r["N"]), int(r["rep"]))].append(r)

    # the full grid of keys that SHOULD exist
    variants = sorted({r["variant"] for r in rows})
    Ns = sorted({int(r["N"]) for r in rows})
    reps = sorted({int(r["rep"]) for r in rows})
    expected_keys = {(v, n, rep) for v in variants for n in Ns for rep in reps}
    missing_keys = sorted(expected_keys - set(groups))

    out = []
    for key in sorted(groups):
        variant, N, rep = key
        g = groups[key]
        arity = EXPECTED_ARITY.get(variant)
        names = [r["parameter"] for r in g]
        dup = [k for k, c in Counter(names).items() if c > 1]
        nan_cols = Counter()
        for r in g:
            for c in NUMERIC_COLS:
                if not is_finite_num(r.get(c, "")):
                    nan_cols[c] += 1
        conv = Counter(r.get("converged", "") for r in g)
        stop = Counter(r.get("stop_rule", "") for r in g)
        iters = [int(r["iters"]) for r in g
                 if r.get("iters", "").strip().lstrip("-").isdigit()]
        seeds = {r.get("seed", "") for r in g}
        out.append(dict(
            variant=variant, N=N, rep=rep,
            n_param_rows=len(g),
            n_expected=arity if arity is not None else -1,
            arity_ok=int(arity is not None and len(g) == arity),
            n_distinct_params=len(set(names)),
            n_dup_param_names=len(dup),
            dup_param_names="|".join(sorted(dup)),
            n_missing_params=0 if arity is None else max(0, arity - len(set(names))),
            n_nonfinite=sum(nan_cols.values()),
            nonfinite_by_col="|".join("%s=%d" % (k, v) for k, v in sorted(nan_cols.items())),
            n_not_converged=conv.get("0", 0),
            stop_rules="|".join("%s:%d" % (k, v) for k, v in sorted(stop.items())),
            n_seeds=len(seeds),
            seed="|".join(sorted(seeds)),
            iters_min=min(iters) if iters else -1,
            iters_max=max(iters) if iters else -1,
        ))
    return out, missing_keys, variants, Ns, reps


def main():
    fits = read_csv(os.path.join(RES, "e4_fits.csv"))
    inv, missing_keys, variants, Ns, reps = audit_fits(fits)

    dest = os.path.join(REPAIR, "results", "fit_inventory.csv")
    fields = ["variant", "N", "rep", "n_param_rows", "n_expected", "arity_ok",
              "n_distinct_params", "n_dup_param_names", "dup_param_names",
              "n_missing_params", "n_nonfinite", "nonfinite_by_col",
              "n_not_converged", "stop_rules", "n_seeds", "seed",
              "iters_min", "iters_max"]
    with open(dest, "w", newline="", encoding="utf-8") as f:
        w = csv.DictWriter(f, fieldnames=fields)
        w.writeheader()
        for r in inv:
            w.writerow(r)

    # ---- the auxiliary fits, registered separately -------------------------
    aux = []
    nc = read_csv(os.path.join(RES, "e4_negctl.csv"))
    aux.append(dict(table="e4_negctl.csv", role="negative_control_scrambled_labels",
                     n_rows=len(nc),
                     n_keys=len({(r["variant"], r["N"], r["rep"]) for r in nc}),
                     n_nonfinite=sum(1 for r in nc
                                      for c in ("max_dev_over_se", "dev_nu", "dev_tau")
                                      if not is_finite_num(r.get(c, "")))))
    ii = read_csv(os.path.join(RES, "e4_init_independence.csv"))
    aux.append(dict(table="e4_init_independence.csv", role="initial_value_independence",
                     n_rows=len(ii),
                     n_keys=len({(r["rep"], r["N"]) for r in ii}),
                     n_nonfinite=sum(1 for r in ii
                                      for c in ("max_spread", "max_diff_12",
                                                "max_diff_13", "max_diff_23")
                                      if not is_finite_num(r.get(c, "")))))
    gc = read_csv(os.path.join(RES, "e4_gradient_check.csv"))
    aux.append(dict(table="e4_gradient_check.csv", role="gradient_and_partition_checks",
                     n_rows=len(gc),
                     n_keys=len(gc),
                     n_nonfinite=sum(1 for r in gc
                                      for c in ("value_a", "value_b", "abs_diff", "rel_diff")
                                      if not is_finite_num(r.get(c, "")))))

    # ---- the seeds: DECLARED vs ACTUAL ------------------------------------
    seeds_decl = read_csv(os.path.join(LEGACY, "protocol", "SEEDS.csv"))
    actual = defaultdict(set)
    for r in fits:
        actual[(r["variant"], int(r["N"]))].add(int(r["seed"]))
    for r in nc:
        actual[("AUX:" + r["variant"], int(r["N"]))].add(int(r["seed"]))

    # the main blocks are shared between the two variants -> merge them
    merged = defaultdict(set)
    for (v, N), s in actual.items():
        if v.startswith("AUX:"):
            continue
        merged[N] |= s
    for r in nc:
        merged[("AUX", int(r["N"]))] |= {int(r["seed"])}

    seed_rows = []
    for r in seeds_decl:
        base = int(r["seed_base"])
        cnt = int(r["seed_count"])
        decl = r["range"]
        m = re.match(r"(\d+)\.\.(\d+)", decl)
        decl_lo, decl_hi = (int(m.group(1)), int(m.group(2))) if m else (None, None)
        # which actual block corresponds to this declaration?
        act = None
        for N in (1000, 10000, 100000):
            if merged.get(N) and min(merged[N]) <= base + cnt <= max(merged[N]) + 1:
                act = merged[N]
                break
        if act is None and r["purpose"].startswith("E4 the NEGATIVE"):
            act = merged.get(("AUX", 10000))
        if act is None:
            act = set()
        act_lo, act_hi = (min(act), max(act)) if act else (None, None)
        seed_rows.append(dict(
            seed_base=base, seed_count=cnt, purpose=r["purpose"],
            declared_range=decl,
            declared_lo=decl_lo, declared_hi=decl_hi,
            actual_lo=act_lo, actual_hi=act_hi,
            actual_n=len(act),
            range_matches_declared=int(act_lo == decl_lo and act_hi == decl_hi),
            intersects_registered_declared=r["intersects_registered_ranges"],
            note=r["note"],
        ))

    dest_s = os.path.join(REPAIR, "results", "fit_inventory_summary.csv")
    sfields = ["seed_base", "seed_count", "purpose", "declared_range",
               "declared_lo", "declared_hi", "actual_lo", "actual_hi", "actual_n",
               "range_matches_declared", "intersects_registered_declared", "note"]
    with open(dest_s, "w", newline="", encoding="utf-8") as f:
        w = csv.DictWriter(f, fieldnames=sfields)
        w.writeheader()
        for r in seed_rows:
            w.writerow(r)

    # ---- the summary counters ---------------------------------------------
    n_main = len(inv)
    arity_bad = [r for r in inv if r["arity_ok"] != 1]
    dup_keys = [r for r in inv if r["n_dup_param_names"] > 0]
    nonfinite = [r for r in inv if r["n_nonfinite"] > 0]
    notconv = [r for r in inv if r["n_not_converged"] > 0]
    seed_mismatch = [r for r in seed_rows if r["range_matches_declared"] != 1]
    sum_rows = [
        ("main_fit_rows_in_e4_fits_csv", len(fits)),
        ("main_fit_parameter_rows_expected",
         sum(EXPECTED_ARITY[r["variant"]] for r in inv)),
        ("distinct_main_fits_by_variant_N_rep", n_main),
        ("variants", ";".join(variants)),
        ("N_values", ";".join(str(n) for n in Ns)),
        ("reps_per_cell", ";".join(str(r) for r in reps)),
        ("main_fits_expected_3N_x_200_x_2variants", len(Ns) * len(reps) * len(variants)),
        ("missing_variant_N_rep_keys", len(missing_keys)),
        ("fits_with_wrong_arity", len(arity_bad)),
        ("fits_with_duplicate_parameter_names", len(dup_keys)),
        ("fits_with_nonfinite_values", len(nonfinite)),
        ("fits_not_converged", len(notconv)),
        ("auxiliary_fit_rows_total", sum(a["n_rows"] for a in aux)),
        ("seed_declarations_matching_actual", len(seed_rows) - len(seed_mismatch)),
        ("seed_declarations_total", len(seed_rows)),
    ]
    dest_sum = os.path.join(REPAIR, "results", "fit_inventory_summary.txt")
    with open(dest_sum, "w", encoding="utf-8") as f:
        f.write("R0 FIT INVENTORY SUMMARY (legacy round EXP-20261127-MD-EXP001, read-only)\n")
        f.write("=" * 78 + "\n")
        for k, v in sum_rows:
            f.write("%-48s %s\n" % (k, v))
        f.write("\nAUXILIARY FITS (registered separately; NOT main fits)\n")
        f.write("-" * 78 + "\n")
        for a in aux:
            f.write("%-34s %-42s rows=%-5d keys=%-5d nonfinite=%d\n"
                    % (a["table"], a["role"], a["n_rows"], a["n_keys"], a["n_nonfinite"]))
        f.write("\nSEEDS: DECLARED vs ACTUAL (actual recomputed from the data)\n")
        f.write("-" * 78 + "\n")
        for r in seed_rows:
            f.write("base=%d count=%d\n  declared : %s\n  actual   : %s..%s (n=%d)\n"
                    "  match    : %s\n  purpose  : %s\n"
                    % (r["seed_base"], r["seed_count"], r["declared_range"],
                       r["actual_lo"], r["actual_hi"], r["actual_n"],
                       "YES" if r["range_matches_declared"] else "NO", r["purpose"]))
        if missing_keys:
            f.write("\nMISSING KEYS (first 20): %s\n" % (missing_keys[:20],))
        if arity_bad:
            f.write("\nFITS WITH WRONG ARITY (first 20):\n")
            for r in arity_bad[:20]:
                f.write("  %s N=%d rep=%d rows=%d expected=%d\n"
                        % (r["variant"], r["N"], r["rep"], r["n_param_rows"], r["n_expected"]))
        if nonfinite:
            f.write("\nFITS WITH NONFINITE VALUES (first 20):\n")
            for r in nonfinite[:20]:
                f.write("  %s N=%d rep=%d by_col=%s\n"
                        % (r["variant"], r["N"], r["rep"], r["nonfinite_by_col"]))
    print(open(dest_sum, encoding="utf-8").read())


if __name__ == "__main__":
    main()
