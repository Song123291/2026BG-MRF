#!/usr/bin/env python
# WRITE_INDEPENDENT_CHECK.PY -- AN **INDEPENDENT** RECOMPUTATION OF THE
# HEADLINE NUMBERS, IN A DIFFERENT LANGUAGE AND A DIFFERENT CODE PATH.
#
# IDENTITY: EXP-20261122-NTN-SECOND-FAMILY
#
# THE MATLAB DELIVERED TABLES ARE READ BACK BY PYTHON AND THE HEADLINE
# PAIRED GAINS ARE RECOMPUTED FROM THE **PER-CASE** TABLE (not from the
# aggregate table): THE MEAN OF THE PER-CHANNEL dB DIFFERENCES, THE
# PROJECT's RULE FOR THE GAINS. THE RESULT MUST MATCH THE DELIVERED
# AGGREGATE TABLE **BIT FOR BIT**.
#
# THE INDEPENDENT READ **ALSO** REPORTS THE OTHER AGGREGATION (THE RATIO OF
# THE AGGREGATE NMSEs), WHICH IS A **DIFFERENT STATISTIC** AND IS REPORTED
# ONLY AS A CROSS-CHECK OF THE SIGN AND THE SHAPE (THE DELIVERED GAIN IS
# THE MEAN OF THE PAIRED dB DIFFERENCES, AS IN EVERY UPSTREAM ROUND).
import csv
import io
import math
import os
import statistics as st
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(HERE))))
RUN = os.path.join(ROOT, "00_research", "runs", "EXP-20261122-NTN-SECOND-FAMILY")
RES = os.path.join(RUN, "results")
EV = os.path.join(RUN, "evidence")
os.makedirs(EV, exist_ok=True)


def read(name):
    path = os.path.join(RES, name)
    if not os.path.exists(path):
        sys.exit("MISSING TABLE: %s" % path)
    with io.open(path, encoding="utf-8-sig", newline="") as fh:
        return list(csv.DictReader(fh))


percase = read("per_case_all.csv")
gp = read("gains_paired_by_snr.csv")
by = {}
for r in percase:
    by[(r["the_case_id"], r["the_snr_dB"], r["the_arm"])] = r
cases = sorted({r["the_case_id"] for r in percase})
snrs = sorted({r["the_snr_dB"] for r in percase}, key=float)

PAIRS = [("BG+MRF", "BG", "BG+MRF vs BG")]
PAIRS += [("PC-SBL", "PC-SBL(no-coupling)",
           "coupling vs no-coupling (b=0.01 absolute)")]
PAIRS += [("PC-SBL(paper)", "PC-SBL(no-coupling, paper)",
           "coupling vs no-coupling (b=1e-4 absolute)")]
PAIRS += [("PC-SBL(paper_rel)", "PC-SBL(no-coupling, paper_rel)",
           "coupling vs no-coupling (b=1e-4 scale-relative)")]

rows = []
n_bad = 0
for fam in ("FAMILY2",):
    for arm_a, arm_b, label in PAIRS:
        for s in snrs:
            lin_a = []
            lin_b = []
            db = []
            for c in cases:
                ra = by[(c, s, arm_a)]
                rb = by[(c, s, arm_b)]
                lin_a.append(float(ra["the_nmse_linear"]))
                lin_b.append(float(rb["the_nmse_linear"]))
                db.append(float(rb["the_nmse_dB"]) - float(ra["the_nmse_dB"]))
            mine = st.mean(db)
            hit = [r for r in gp if r["the_channel_family"] == fam
                   and r["the_pair_label"] == label
                   and abs(float(r["the_snr_dB"]) - float(s)) < 1e-12]
            if len(hit) != 1:
                rows.append((fam, label, arm_a, arm_b, s, len(cases), mine, "",
                             10 * math.log10(st.mean(lin_b) / st.mean(lin_a)), "MISSING"))
                n_bad += 1
                continue
            delivered = float(hit[0]["the_mean_gain_dB"])
            ok = abs(mine - delivered) <= 1e-9
            if not ok:
                n_bad += 1
            rows.append((fam, label, arm_a, arm_b, s, len(cases), mine, delivered,
                         10 * math.log10(st.mean(lin_b) / st.mean(lin_a)),
                         "MATCH" if ok else "MISMATCH"))
out = os.path.join(EV, "independent_recompute.csv")
with io.open(out, "w", encoding="utf-8", newline="") as fh:
    wr = csv.writer(fh)
    wr.writerow(["the_channel_family", "the_pair_label", "the_arm_a", "the_arm_b",
                 "the_snr_dB", "the_n_channels", "the_independent_mean_paired_gain_dB",
                 "the_delivered_mean_gain_dB", "the_ratio_of_the_aggregates_dB",
                 "the_verdict"])
    for r in rows:
        wr.writerow(r)
for r in rows:
    print("%-8s %-46s %5s  independent %+9.4f  delivered %+9.4f  %s"
          % (r[0], r[1][:46], r[4], r[6], r[7], r[9]))
print("INDEPENDENT RECOMPUTE: %d rows, %d mismatching -> %s" % (len(rows), n_bad, out))
sys.exit(1 if n_bad else 0)
