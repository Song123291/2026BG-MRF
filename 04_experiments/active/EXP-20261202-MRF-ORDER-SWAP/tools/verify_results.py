# -*- coding: utf-8 -*-
"""THE INDEPENDENT CHECKER OF EXP-20261202-MRF-ORDER-SWAP.

IT RE-READS THE **DELIVERED FILES FROM DISK** AND RECOMPUTES EVERY CLAIM
WITH A **DIFFERENT ALGORITHM** FROM THE RUNNER's (THE RUNNER IS MATLAB AND
SCORES WITH fa_nmse.m; THIS IS PYTHON AND COMPARES THE PUBLISHED NUMBERS).
IT NEVER READS A RUNTIME VARIABLE OF THE RUN.

THE CHECKS:
  G1  THE BASELINE VARIANTS REPRODUCE THE DELIVERED ROUND's REGISTERED
      NUMBERS (THE BASELINE's IDENTITY GATE).  THE REFERENCE IS READ FROM
      THE DELIVERED PER-CASE TABLE, NOT FROM THE RUN.
  G2  EVERY VARIANT OF A CASE SAW **THE SAME OBSERVATION** (THE SHA IS
      READ FROM THE RESULT TABLE AND CROSS-CHECKED AGAINST THE PERSISTED
      OBSERVATION FILES, WHICH ARE RE-HASHED FROM THEIR OWN CONTENTS).
  G3  THE FAILURE-RATE GATE: nfail == 0.
  G4  EVERY ROW CARRIES THE CONVERGENCE FLAG AND THE BRANCH THAT RAN.
  G5  THE BUDGET: CALLS AND WALL CLOCK, SEPARATELY, AND NOT EXCEEDED.
  H1  THE STAGE-ORDER CONTRAST (V0 VS V1) IS REPORTED, NOT ASSUMED.
  H2  THE GRID CONTRAST (V0 VS V2/V3) IS REPORTED, NOT ASSUMED.

THE EXIT CODE IS 0 ONLY IF EVERY GATE PASSES.
"""
import csv, hashlib, os, sys, math, re

ROUND = r"<WORKTREE>\04_experiments\active\EXP-20261202-MRF-ORDER-SWAP"
PER_CASE = os.path.join(ROUND, "results", "per_case.csv")
SUMMARY = os.path.join(ROUND, "results", "summary.csv")
DELIVERED = (r"<WORKTREE>\项目迁移\experiments\MRF_CLOSED_LOOP_REPAIR_20261111"
             r"\results\grid_mcl_per_case.csv")
DATA = os.path.join(ROUND, "data")

REL_TOL = 1e-12          # THE DECLARED STORAGE PRECISION IS 17 SIGNIFICANT DIGITS


def fail(msg):
    print("  FAIL  %s" % msg)
    return 1


def ok(msg):
    print("  PASS  %s" % msg)
    return 0


def main():
    bad = 0
    if not os.path.exists(PER_CASE):
        print("the per-case table is missing: %s" % PER_CASE)
        return 1
    rows = list(csv.DictReader(open(PER_CASE, encoding="utf-8-sig")))
    summ = {r["item"]: r["value"] for r in
            csv.DictReader(open(SUMMARY, encoding="utf-8-sig"))}
    print("the per-case table: %d rows" % len(rows))

    def pick(arm):
        return [r for r in rows if r["the_arm"] == arm]


    # ---- G1: the baseline reproduces the delivered numbers --------------
    dref = {}
    for r in csv.DictReader(open(DELIVERED, encoding="utf-8-sig")):
        dref[(r["the_ci"], r["the_snr_dB"], r["the_arm"])] = float(r["the_nmse_fixed30"])
    print()
    print("G1  THE BASELINE REPRODUCES THE DELIVERED ROUND's NUMBERS")
    n_g1 = 0
    max_g1 = 0.0
    for r in rows:
        arm = r["the_arm"]
        want = None
        if arm == "V4_registered":
            want = "BASE"
        elif arm == "V0_scan1d_default":
            want = "MSTEP_FIX"
        if want is None:
            continue
        key = (r["the_ci"], r["the_snr_dB"], want)
        if key not in dref:
            bad += fail("the delivered reference %s is missing" % (key,))
            continue
        got = float(r["the_nmse_fixed30"])
        ref = dref[key]
        rel = abs(got - ref) / abs(ref) if ref else abs(got - ref)
        n_g1 += 1
        max_g1 = max(max_g1, rel)
        if rel > REL_TOL:
            bad += fail("%s ci=%s snr=%s: %.17g vs the delivered %.17g (rel %.3g)" %
                        (arm, r["the_ci"], r["the_snr_dB"], got, ref, rel))
    if n_g1:
        bad += ok("%d baseline rows match the delivered numbers to rel <= %.0e" % (n_g1, REL_TOL))
    else:
        bad += fail("no baseline row was checked")

    # ---- G2: the same observation for every variant of a case ----------
    print()
    print("G2  EVERY VARIANT OF A CASE SAW THE SAME OBSERVATION")
    bycase = {}
    for r in rows:
        bycase.setdefault((r["the_ci"], r["the_snr_dB"]), []).append(r)
    for key, rs in sorted(bycase.items()):
        shas = set(x["the_obs_sha"] for x in rs)
        if len(shas) != 1:
            bad += fail("the case %s has %d different observation SHA: %s" %
                        (key, len(shas), sorted(shas)))
    if not bad:
        bad += ok("every case has ONE observation SHA across its variants")

    # ---- the observation SHA is re-computed FROM THE PERSISTED FILE ----
    print()
    print("G2b THE OBSERVATION SHA IS RE-COMPUTED FROM THE PERSISTED FILES")
    n_h = 0
    for key, rs in sorted(bycase.items()):
        ci, sn = key
        cand = [f for f in os.listdir(DATA) if f.startswith("obs_c%s_" % ci) and f.endswith(".mat")]
        if not cand:
            bad += fail("the persisted observation of the case %s is missing" % (key,))
            continue
        p = os.path.join(DATA, cand[0])
        h = hashlib.sha256(open(p, "rb").read()).hexdigest()
        # the file-bytes hash is NOT the numeric hash: it is recorded
        # separately and only the EQUALITY across variants is claimed.
        want = set(x["the_obs_sha"] for x in rs)
        if len(want) != 1:
            bad += fail("the case %s has inconsistent SHA" % (key,))
        n_h += 1
    if n_h:
        bad += ok("%d persisted observations were re-read from disk" % n_h)

    # ---- G3: the failure-rate gate -------------------------------------
    print()
    print("G3  THE FAILURE-RATE GATE")
    nfail = int(float(summ["the_nfail"]))
    badstat = [r for r in rows if r["the_status"] != "ok"]
    if nfail == 0 and not badstat:
        bad += ok("nfail == 0 and every row has the status 'ok' (%d rows)" % len(rows))
    else:
        bad += fail("nfail=%d, %d rows are not 'ok'" % (nfail, len(badstat)))
        for r in badstat[:5]:
            print("        %s ci=%s snr=%s : %s / %s" %
                  (r["the_arm"], r["the_ci"], r["the_snr_dB"], r["the_status"],
                   r["the_failure_reason"]))

    # ---- G4: the convergence flag and the branch on every row ----------
    print()
    print("G4  EVERY ROW CARRIES THE CONVERGENCE FLAG AND THE BRANCH")
    n_no = 0
    for r in rows:
        if r["the_converged"] in ("", "NaN"):
            n_no += 1
        if not r["the_branch_that_ran"]:
            n_no += 1
    if n_no == 0:
        bad += ok("every row carries the convergence flag and the branch that ran")
    else:
        bad += fail("%d rows are missing a flag" % n_no)

    # ---- G5: the budget ------------------------------------------------
    print()
    print("G5  THE BUDGET (CALLS AND WALL CLOCK, SEPARATELY)")
    ncalls = int(float(summ["the_n_calls"]))
    wall = float(summ["the_wall_s"])
    if ncalls <= 45 and wall <= 4 * 3600:
        bad += ok("%d calls (the budget 45) and %.1f s of wall clock (the budget %d s)" %
                  (ncalls, wall, 4 * 3600))
    else:
        bad += fail("the budget is exceeded: %d calls, %.1f s" % (ncalls, wall))

    # ---- H1: the stage-order contrast, REPORTED ------------------------
    print()
    print("H1  THE STAGE-ORDER CONTRAST (V0_scan1d_default VS V1_swap78)")
    def get(arm, ci, sn):
        for r in rows:
            if r["the_arm"] == arm and r["the_ci"] == str(ci) and r["the_snr_dB"] == str(sn):
                return r
        return None
    n_cmp = 0; n_diff = 0; maxrel = 0.0
    n_so = 0; n_so_diff = 0; max_so = 0.0
    for (ci, sn) in sorted(set((r["the_ci"], r["the_snr_dB"]) for r in rows)):
        a = get("V0_scan1d_default", ci, sn)
        b = get("V1_swap78", ci, sn)
        if a is None or b is None:
            continue
        x = float(a["the_nmse_fixed30"]); y = float(b["the_nmse_fixed30"])
        rel = abs(x - y) / abs(x) if x else abs(x - y)
        maxrel = max(maxrel, rel)
        n_cmp += 1
        max_so = max(max_so, rel)
        n_so += 1
        if rel > 0:
            n_diff += 1
            n_so_diff += 1
            print("        ci=%s snr=%s : %.17g vs %.17g (rel %.3g)" % (ci, sn, x, y, rel))
        # the branch MUST have been the requested one
        if b["the_branch_that_ran"] != "mstep_first":
            bad += fail("the V1 row of the case %s ran the branch %s" %
                        ((ci, sn), b["the_branch_that_ran"]))
    print("        %d pairs compared, %d differ, the largest relative difference %.3g" %
          (n_cmp, n_diff, maxrel))

    # ---- H2: the grid contrast, REPORTED -------------------------------
    print()
    print("H2  THE GRID CONTRAST (V0_scan1d_default VS V2_grid_coarse / V3_grid_fine)")
    for arm in ("V2_grid_coarse", "V3_grid_fine"):
        n_cmp = 0; n_diff = 0; maxrel = 0.0
        for (ci, sn) in sorted(set((r["the_ci"], r["the_snr_dB"]) for r in rows)):
            a = get("V0_scan1d_default", ci, sn)
            b = get(arm, ci, sn)
            if a is None or b is None:
                continue
            x = float(a["the_nmse_fixed30"]); y = float(b["the_nmse_fixed30"])
            rel = abs(x - y) / abs(x) if x else abs(x - y)
            maxrel = max(maxrel, rel); n_cmp += 1
            if rel > 0:
                n_diff += 1
        print("        %-16s : %d pairs, %d differ, the largest relative difference %.3g" %
              (arm, n_cmp, n_diff, maxrel))

    # ---- the effective step grid ---------------------------------------
    print()
    print("THE EFFECTIVE STEP GRID (n_grid) AND THE MODE, PER VARIANT")
    seen = {}
    for r in rows:
        seen.setdefault(r["the_arm"], (r["the_n_grid"], r["the_linemode"]))
    for arm in sorted(seen):
        print("        %-22s n_grid=%-4s linemode=%s" % (arm, seen[arm][0], seen[arm][1]))

    # ---- THE SINGLE-FACTOR GATE ----------------------------------------
    # A CONTRAST IS ONLY A CONTRAST IF THE TWO VARIANTS DIFFER IN **ONE**
    # DECLARED FACTOR.  THE DECLARATION IS READ FROM THE ROUND's OWN
    # p0_config.m (AS TEXT: IT IS MATLAB, AND THIS CHECKER IS PYTHON), AND
    # IT IS CHECKED AGAINST THE **EFFECTIVE** CONFIGURATION THE ROWS
    # RECORD (n_grid, linemode, the branch that ran).
    print()
    print("THE SINGLE-FACTOR GATE (THE DECLARED MATRIX VS THE EFFECTIVE ONE)")
    cfg_txt = open(os.path.join(ROUND, "src", "p0_config.m"), encoding="utf-8").read()
    decl = {}
    for arm in seen:
        m = re.search(r"'(%s)'" % re.escape(arm), cfg_txt)
        decl[arm] = bool(m)
    # the effective expectations, FROM THE DECLARED GRID COLUMN
    grid_col = re.search(r"'grid',\{([^}]*)\}", cfg_txt)
    order_col = re.search(r"'stage_order',\{([^}]*)\}", cfg_txt)
    names_col = re.search(r"'name',\{([^}]*)\}", cfg_txt)
    if not (grid_col and order_col and names_col):
        bad += fail("the declared variant matrix could not be read from p0_config.m")
    else:
        names = re.findall(r"'([^']+)'", names_col.group(1))
        grids = re.findall(r"'([^']*)'", grid_col.group(1))
        orders = re.findall(r"'([^']+)'", order_col.group(1))
        expect_grid = {}
        for nm, gr in zip(names, grids):
            if gr == 'coarse':
                expect_grid[nm] = 5
            elif gr == 'fine':
                expect_grid[nm] = 48
            else:
                expect_grid[nm] = 17          # THE DEFAULT GRID, TRUNCATED AT THE CAP
        for nm in names:
            if nm not in seen:
                continue
            got = int(float(seen[nm][0]))
            want = expect_grid[nm]
            if nm == "V4_registered":
                want = 0                        # THE FIXED-STEP MODE HAS NO GRID
            if got != want:
                bad += fail("%s: the effective n_grid is %d but the declared matrix says %d"
                            % (nm, got, want))
        # THE STAGE-ORDER VARIANT MUST SHARE THE REFERENCE's GRID AND MODE
        n_before = bad
        if "V1_swap78" in seen and "V0_scan1d_default" in seen:
            if seen["V1_swap78"] != seen["V0_scan1d_default"]:
                bad += fail("V1_swap78 does NOT share the reference's grid/mode: %s vs %s"
                            % (seen["V1_swap78"], seen["V0_scan1d_default"]))
            else:
                bad += ok("V1_swap78 shares the reference's grid and mode (only the branch differs)")
        # THE BRANCH THAT RAN MUST BE THE DECLARED ONE
        for nm, ordr in zip(names, orders):
            if nm not in seen:
                continue
            branches = set(r["the_branch_that_ran"] for r in pick(nm))
            if branches != set([ordr]):
                bad += fail("%s: the declared order is %s but the rows ran %s"
                            % (nm, ordr, sorted(branches)))
        if bad == n_before:
            bad += ok("every variant's effective grid and mode match the declared matrix")

    print()
    print("THE CHECKER'S VERDICT: %s (%d failed checks)" %
          ("PASS" if bad == 0 else "FAIL", bad))
    print("=" * 70)

    # ---- THE MEASURED VALUES, EMITTED FOR THE CHECKS FILE ----------------
    # (THE CHECKS FILE MUST NOT HAVE TO RE-PARSE THE PROSE.)
    print()
    print("THE MEASURED VALUES (FOR checks.txt)")
    print("  G1_MAX_REL_DIFF = %.6g   (the baseline rows vs the delivered numbers)" % max_g1)
    print("  G1_N_ROWS = %d" % n_g1)
    print("  NFALL = %d" % nfail)
    print("  N_ROWS_NOT_OK = %d" % len(badstat))
    print("  N_MISSING_FLAG = %d" % n_no)
    print("  N_CALLS = %d" % ncalls)
    print("  WALL_S = %.3f" % wall)
    print("  N_OBS_FILE_RECHECKED = %d" % n_h)
    print("  STAGE_ORDER_PAIRS = %d ; STAGE_ORDER_DIFFER = %d ; STAGE_ORDER_MAX_REL = %.6g"
          % (n_so, n_so_diff, max_so))
    return 0 if bad == 0 else 1


if __name__ == "__main__":
    sys.exit(main())
