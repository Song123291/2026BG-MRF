"""Collect this round's numbers FROM THE DELIVERED TABLES.

Nothing here is typed by hand: every value is read from results/summary.csv,
results/gains.csv, results/per_case.csv and checks.txt.  The output is the
key/value file that the archive scripts (the ledger, the issues, the
changelog) quote.

THE TABLE LAYOUT (see tools/dd_make_tables.m)
  summary.csv  group | snr_dB | arm_label | n | median_rel_err | ...
               the arm label is "<model>@<compensation>/<domain>"
  gains.csv    the_arm_new | the_arm_reference | the_n | the_n_pos |
               the_mean_gain_dB | ... | the_group | the_snr_dB | the_domain

THE DYNAMIC ORACLE (model C) HAS AN ERROR OF EXACTLY 0 (it reproduces the
truth bit for bit), so no finite paired gain against it exists: the
comparison with the oracle is reported as an ABSOLUTE error level.
"""
import csv
import os
import re

ROOT = r"<WORKTREE>"
RUN = os.path.join(ROOT, "00_research/runs/EXP-20261125-NTN-DELAY-DRIFT")
RES = os.path.join(RUN, "results")
OUT = r"<TMP>/round_numbers.txt"


def read_csv(path):
    with open(path, encoding="utf-8-sig", newline="") as fh:
        return list(csv.DictReader(fh))


def fnum(x):
    try:
        return float(x)
    except (TypeError, ValueError):
        return float("nan")


summary = read_csv(os.path.join(RES, "summary.csv"))
gains = read_csv(os.path.join(RES, "gains.csv"))
percase = read_csv(os.path.join(RES, "per_case.csv"))
checks_txt = open(os.path.join(RUN, "checks.txt"), encoding="utf-8").read()

COMPS = ("O0", "O1", "O2")
MODELS = ("A", "B_train", "B_oracle", "C")


def label(model, comp, domain="channel"):
    return "%s@%s/%s" % (model, comp, domain)


def sum_row(group, lab, snr="NaN"):
    for r in summary:
        if r["group"] == group and r["arm_label"] == lab and r["snr_dB"] == snr:
            return r
    return None


def gain_row(group, new, ref, snr="NaN", domain="channel"):
    for r in gains:
        if (r["the_group"] == group and r["the_arm_new"] == new
                and r["the_arm_reference"] == ref and r["the_snr_dB"] == snr
                and r["the_domain"] == domain):
            return r
    return None


num = {}

# ---- the absolute error levels at the design point ----------------------
for c in COMPS:
    for m in MODELS:
        r = sum_row("PRIMARY", label(m, c))
        if r:
            num["err_%s_%s" % (c, m)] = fnum(r["median_rel_err"])
            num["errdB_%s_%s" % (c, m)] = fnum(r["median_rel_err_dB"])
            num["n_%s_%s" % (c, m)] = r["n"]

# ---- the paired contrasts ----------------------------------------------
CONTRASTS = (
    ("B_train@O0/channel", "A@O0/channel", "gain_O0_Btrain_over_A"),
    ("B_train@O1/channel", "A@O1/channel", "gain_O1_Btrain_over_A"),
    ("B_train@O2/channel", "A@O2/channel", "gain_O2_Btrain_over_A"),
    ("B_oracle@O0/channel", "A@O0/channel", "gain_O0_Boracle_over_A"),
    ("B_oracle@O1/channel", "A@O1/channel", "gain_O1_Boracle_over_A"),
    ("B_oracle@O2/channel", "A@O2/channel", "gain_O2_Boracle_over_A"),
    ("A@O2/channel", "A@O0/channel", "gain_O2_A_over_A_O0"),
    ("A@O1/channel", "A@O0/channel", "gain_O1_A_over_A_O0"),
)
for new, ref, key in CONTRASTS:
    r = gain_row("PRIMARY", new, ref)
    if r:
        num[key] = fnum(r["the_mean_gain_dB"])
        num[key + "_lo"] = fnum(r["the_ci95_lo_dB"])
        num[key + "_hi"] = fnum(r["the_ci95_hi_dB"])
        num[key + "_npos"] = r["the_n_pos"] + "/" + r["the_n"]

# ---- the same contrasts on the noise-sweep group (the hypothesis scope) --
for new, ref, key in CONTRASTS:
    if key not in ("gain_O2_A_over_A_O0", "gain_O1_A_over_A_O0"):
        continue
    for snr in ("0", "10", "20"):
        r = gain_row("NOISE", new, ref, snr=snr)
        if r:
            num["noise_%s_snr%s" % (key, snr)] = fnum(r["the_mean_gain_dB"])
            num["noise_%s_snr%s_npos" % (key, snr)] = \
                r["the_n_pos"] + "/" + r["the_n"]

# ---- the sweeps (the controlled variables) ------------------------------
for grp, key in (("OBS_SWEEP", "obs"), ("BW_SWEEP", "bw"), ("SIGN_SWEEP", "sign"),
                 ("REFTIME", "reftime"), ("DS_SWEEP", "ds"), ("DEV", "dev")):
    r = sum_row(grp, label("A", "O0"))
    if r:
        num["err_%s_A_O0" % key] = fnum(r["median_rel_err"])
        num["err_%s_A_O2" % key] = fnum(sum_row(grp, label("A", "O2"))["median_rel_err"])
        num["n_%s" % key] = r["n"]

n_fail = sum(1 for r in percase if r.get("status") not in ("ok", ""))
n_rows = len(percase)
m = re.search(r"(\d+) checks, (\d+) failed", checks_txt)
n_checks, n_failed_checks = (m.group(1), m.group(2)) if m else ("?", "?")

os.makedirs(os.path.dirname(OUT), exist_ok=True)
with open(OUT, "w", encoding="utf-8", newline="\n") as fh:
    for k in sorted(num):
        fh.write("%s = %s\n" % (k, num[k]))
    fh.write("n_rows = %d\nn_failed_rows = %d\nn_checks = %s\nn_failed_checks = %s\n"
             % (n_rows, n_fail, n_checks, n_failed_checks))

print("numbers written to", OUT)
print("per-case rows:", n_rows, "failed:", n_fail,
      "checks:", n_checks, "failed:", n_failed_checks)
for k in sorted(num):
    print("  %-34s = %s" % (k, num[k]))
