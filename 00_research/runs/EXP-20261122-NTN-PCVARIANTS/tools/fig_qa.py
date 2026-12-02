#!/usr/bin/env python
# FIG_QA.PY -- THE PIXEL-LEVEL QA OF THE EIGHT FIGURES.
#
# IDENTITY: EXP-20261122-NTN-PCVARIANTS
#
# WHAT IT CHECKS (AND WHY EACH ITEM IS A REAL DEFECT MODE):
#   1. THE PNG's **MEASURED** PIXEL SIZE (NOT "figure size x resolution":
#      exportgraphics/print CROP the canvas, so the arithmetic does not
#      hold; the size is READ OUT OF THE FILE).
#   2. THE IMAGE IS NOT BLANK: the fraction of non-white pixels and the
#      number of distinct colours (a figure whose axes never rendered
#      shows up as a nearly-empty canvas).
#   3. THE **LEGEND ENTRY COUNT** MATCHES THE NUMBER OF PLOTTED CURVES
#      (the source table's arm count): R2023b's Legend has no Entries
#      property, so the count is checked on the DATA side instead.
#   4. EVERY FIGURE HAS ITS SOURCE TABLE AND ITS PDF AND ITS .fig.
#
# USAGE:
#   python fig_qa.py
import csv
import io
import os
import sys

from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(HERE))))
RUN = os.path.join(ROOT, "00_research", "runs", "EXP-20261122-NTN-PCVARIANTS")
FIGDIR = os.path.join(RUN, "figures")
DATADIR = os.path.join(RUN, "data")

FIGS = [
    ("nmse_vs_snr_seven_arms_ntn", 7),
    ("nmse_occupied_vs_snr_ntn", 4),
    ("alpha_ratio_in_out_vs_snr_ntn", 4),
    ("alpha_ceiling_rate_vs_snr_ntn", 4),
    ("nmse_trajectory_vs_round_ntn", 4),
    ("gain_paper_rel_vs_b001_ntn", 1),
    ("gain_mrf_vs_bg_ntn", 1),
    ("cost_wall_and_iters_ntn", 7),
]

rows = []
n_fail = 0
for name, n_curves in FIGS:
    png = os.path.join(FIGDIR, name + ".png")
    pdf = os.path.join(FIGDIR, name + ".pdf")
    fig = os.path.join(FIGDIR, name + ".fig")
    csvp = os.path.join(DATADIR, name + "_source.csv")
    problems = []
    if not os.path.exists(png):
        problems.append("the PNG is missing")
        rows.append((name, "0x0", "0", "0", "MISSING", "; ".join(problems)))
        n_fail += 1
        continue
    im = Image.open(png).convert("RGB")
    w, h = im.size
    px = im.load()
    n_white = 0
    colours = set()
    for y in range(0, h, 3):
        for x in range(0, w, 3):
            c = px[x, y]
            colours.add(c)
            if c == (255, 255, 255):
                n_white += 1
    total = len(range(0, h, 3)) * len(range(0, w, 3))
    frac_ink = 1.0 - n_white / float(total)
    if frac_ink < 0.005:
        problems.append("the canvas is almost empty (%.4f non-white)" % frac_ink)
    if len(colours) < 20:
        problems.append("only %d distinct colours" % len(colours))
    for ext, p in ((".pdf", pdf), (".fig", fig), ("_source.csv", csvp)):
        if not os.path.exists(p):
            problems.append("the %s is missing" % ext)
        elif os.path.getsize(p) < 512:
            problems.append("the %s is suspiciously small (%d bytes)" % (ext, os.path.getsize(p)))
    # ---- the LEGEND ENTRY COUNT (ON THE DATA SIDE) ----------------------
    n_arms = 0
    if os.path.exists(csvp):
        with io.open(csvp, encoding="utf-8-sig", newline="") as fh:
            r = list(csv.DictReader(fh))
        if "the_arm" in (r[0].keys() if r else []):
            n_arms = len({row["the_arm"] for row in r})
        elif "the_arm_new" in (r[0].keys() if r else []):
            n_arms = 1
    if n_arms != n_curves:
        problems.append("the source table has %d curves, the figure should have %d"
                        % (n_arms, n_curves))
    verdict = "PASS" if not problems else "FAIL"
    if problems:
        n_fail += 1
    rows.append((name, "%dx%d" % (w, h), "%.4f" % frac_ink, str(len(colours)),
                 verdict, "; ".join(problems) if problems else "-"))

out = os.path.join(RUN, "evidence", "figure_qa.csv")
with io.open(out, "w", encoding="utf-8", newline="") as fh:
    wr = csv.writer(fh)
    wr.writerow(["the_figure", "the_png_pixels", "the_nonwhite_fraction",
                 "the_distinct_colours", "the_verdict", "the_problems"])
    for row in rows:
        wr.writerow(row)
for row in rows:
    print("%-38s %-12s ink=%.4f colours=%-5s %s %s"
          % (row[0], row[1], float(row[2]), row[3], row[4], row[5]))
print("FIGURE QA: %d figures, %d problems -> %s" % (len(rows), n_fail, out))
sys.exit(1 if n_fail else 0)
