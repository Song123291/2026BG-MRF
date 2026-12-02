#!/usr/bin/env python
# FILL_CLAIMS_NUMBERS.PY -- FILL THE NUMBER MARKERS IN THE PAPER-CLAIMS FILE.
#
# IDENTITY: EXP-20261122-NTN-CFORESID
#
# USAGE:
#   python fill_claims_numbers.py <TEMPLATE_MD> <RESULTS_DIR> [OUT_MD]
#
# THE TEMPLATE (report/PAPER_CLAIMS_ZH.template.md) CARRIES THE MARKERS;
# THE DELIVERED FILE (report/PAPER_CLAIMS_ZH.md) IS REGENERATED FROM IT, SO
# THE DELIVERABLE IS ALWAYS REPRODUCIBLE AND NEVER HAND-TYPED.
#
# EVERY MARKER {{...}} IS REPLACED BY A VALUE READ FROM THE **DELIVERED
# TABLES**. THE SCRIPT FAILS LOUDLY IF A MARKER CANNOT BE RESOLVED.
import csv
import io
import os
import re
import sys

ARM_MRF = "BG+MRF"
ARM_BG = "BG"


def read_table(res, name):
    path = os.path.join(res, name)
    if not os.path.exists(path):
        sys.exit("MISSING TABLE: %s" % path)
    with io.open(path, encoding="utf-8-sig", newline="") as fh:
        return list(csv.DictReader(fh))


def one(rows, **kw):
    hit = [r for r in rows if all(r[k] == v for k, v in kw.items())]
    if len(hit) != 1:
        sys.exit("expected exactly one row for %s, found %d" % (kw, len(hit)))
    return hit[0]


def main():
    if len(sys.argv) < 3:
        sys.exit("usage: fill_claims_numbers.py <TEMPLATE_MD> <RESULTS_DIR> [OUT_MD]")
    tpl, res = sys.argv[1], sys.argv[2]
    out = sys.argv[3] if len(sys.argv) > 3 else tpl.replace(".template.md", ".md")
    gains = read_table(res, "gains_by_cond_snr.csv")
    summary = read_table(res, "summary_by_cond_snr.csv")
    displ = read_table(res, "displacement.csv")

    def gain(cond, snr):
        r = one(gains, the_condition=cond, the_arm_new=ARM_MRF,
                the_arm_reference=ARM_BG, the_snr_dB=("%g" % snr))
        return "%+.3f dB [%+.3f, %+.3f]" % (
            float(r["the_mean_gain_dB"]), float(r["the_ci95_lo_dB"]),
            float(r["the_ci95_hi_dB"]))

    def nmse(cond, snr, arm=ARM_MRF, col="the_nmse_dB"):
        r = one(summary, the_condition=cond, the_arm=arm,
                the_snr_dB=("%g" % snr))
        return "%.3f dB" % float(r[col])

    def plateau(cond):
        drops = {}
        for r in summary:
            if r["the_condition"] != cond:
                continue
            drops.setdefault(r["the_arm"], {})[r["the_snr_dB"]] = float(r["the_nmse_dB"])
        pc = drops["PC-SBL"]["30"] - drops["PC-SBL"]["20"]
        # THE **SMALLEST MAGNITUDE** OVER THE OTHER ARMS (THE PLATEAU'S
        # REFERENCE): THE PLATEAU MEANS THE PC-SBL's DROP MAGNITUDE IS THE
        # SMALLEST ONE, SO THE REFERENCE IS THE SMALLEST MAGNITUDE AMONG
        # THE OTHERS -- NOT THE MOST NEGATIVE DROP.
        others = [abs(v["30"] - v["20"]) for k, v in drops.items() if k != "PC-SBL"]
        return pc, min(others)

    def mech(cond):
        a = [float(r["the_nmse_dB"]) for r in summary if r["the_condition"] == cond]
        b = [float(r["the_nmse_dB_displaced"]) for r in summary
             if r["the_condition"] == cond]
        d = [r for r in displ if r["the_condition"] == cond]
        nm = [float(r["the_n_moved"]) for r in d]
        em = [float(r["the_energy_moved_frac"]) for r in d]
        return (sum(a) / len(a), sum(b) / len(b), sum(nm) / len(nm),
                sum(em) / len(em))

    pc_a, other_a = plateau("A_IDEAL")
    vals = {
        "GAIN_A_0DB": gain("A_IDEAL", 0),
        "GAIN_A_30DB": gain("A_IDEAL", 30),
        "GAIN_B20_0DB": gain("B_DF020", 0),
        "GAIN_B117_0DB": gain("B_DF117", 0),
        "GAIN_C20_0DB": gain("C_E020", 0),
        "NMSE_A_0DB": nmse("A_IDEAL", 0),
        "NMSE_B117_0DB": nmse("B_DF117", 0),
        "PCPLAT_A": "%.3f dB" % pc_a,
        "OTHERDROP_A": "%.3f dB" % other_a,
    }
    for cond, tag in (("B_DF020", "B20"), ("B_DF117", "B117")):
        a, b, nm, em = mech(cond)
        vals["MECH_%s_ABS" % tag] = "%.3f dB" % a
        vals["MECH_%s_DISP" % tag] = "%.3f dB" % b
        vals["MECH_%s_NMOVED" % tag] = "%.2f" % nm
        vals["MECH_%s_EMOVED" % tag] = "%.4f" % em

    with io.open(tpl, encoding="utf-8") as fh:
        text = fh.read()

    missing = []

    def sub(m):
        key = m.group(1)
        if key not in vals:
            missing.append(key)
            return m.group(0)
        return vals[key]

    new = re.sub(r"\{\{([A-Z0-9_]+)\}\}", sub, text)
    if missing:
        sys.exit("UNRESOLVED MARKERS: %s" % ", ".join(sorted(set(missing))))
    d = os.path.dirname(os.path.abspath(out))
    if d and not os.path.isdir(d):
        os.makedirs(d)
    with io.open(out, "w", encoding="utf-8", newline="\n") as fh:
        fh.write(new)
    print("CLAIMS: %s (from %s, %d marker values available)"
          % (out, tpl, len(vals)))


if __name__ == "__main__":
    main()
