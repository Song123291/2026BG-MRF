"""R5_CLAIM_EVIDENCE -- build report/CLAIM_EVIDENCE.csv.

EVERY CLAIM OF THE ROUND IS MAPPED TO (a) THE CHECK THAT JUDGES IT,
(b) THE DELIVERED FILE THAT CARRIES THE EVIDENCE, (c) THE MEASURED VALUE
AND (d) AN EVIDENCE GRADE FROM THE PROJECT'S OWN VOCABULARY
(VERIFIED / UNTESTED / BLOCKED / REPORTED_ONLY / CONFIRMED / STATIC_RISK).

THE TABLE IS **GENERATED FROM THE DELIVERED FILES**, NOT HAND-WRITTEN, SO A
CLAIM CANNOT BE GRADED MORE HIGHLY THAN THE CHECK THAT SUPPORTS IT.

Usage:  python r5_claim_evidence.py
"""
import csv
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
REPAIR = os.path.dirname(HERE)

# THE CLAIM LIST (the same C1..C15 as the algorithm table's claims_to_verify)
CLAIMS = [
    ("C1",  "固定 Ising 外场时，耦合单调压低平均先验边际", ["E1-H2"], "results/e1_summary.csv"),
    ("C2",  "固定 0/1 外场时，耦合单调抬高平均先验边际（与 C1 相反）", ["E1-H3"], "results/e1_summary.csv"),
    ("C3",  "固定 Ising 外场时，τ 方向邻接协方差非单调（内部峰值）", ["E1-H4"], "results/e1_summary.csv"),
    ("C4",  "生产 BP 与精确先验边际之差不随耦合单调增大", ["E1-H5"], "results/e1_bp.csv"),
    ("C5",  "自由边际参数化与 (h,beta) 参数化给出同一联合分布", ["E2-G2", "E2-H3"], "results/e2_roundtrip.csv"),
    ("C6",  "固定 pi 的模型族是自由边际族的严格子族（2 vs 18 自由参数）", ["E2-H3"], "results/e2_freepi.csv"),
    ("C7",  "约束耦合梯度与中心差分一致（每个 (q,kappa,方向,eps)）", ["E3-G1"], "results/e3_fd.csv"),
    ("C8",  "边际恰为 pi_0 的 q 使修正项恒为零，而普通梯度不为零", ["E3-G3", "E3-G3b", "E3-G3c"], "results/e3_grad.csv"),
    ("C9",  "q=p 时约束耦合梯度恒为零", ["E3-G4"], "results/e3_grad.csv"),
    ("C10", "精确 MLE 无偏，RMSE/SE 收敛到 1", ["E4-G5", "E4-G5b", "E4-G6"], "results/e4_summary.csv"),
    ("C11", "打乱标签后 MLE 不能复现真参数", ["E4-G8", "E4-G8b"], "results/e4_negctl.csv"),
    ("C12", "h -> E_p[t] 在固定 beta 下是 (0,1)^16 上的双射（全局证书）", ["E2-H4", "E2-H1-MULTISTART", "E2-H1-ROUNDTRIP", "E2-H1-MARGINAL", "E2-H1-POSDEF", "E2-H1-DIR2"], "results/e2_bijection.csv"),
    ("C13", "超出原 1e-5 容差的两条是二阶中心差分的 O(eps^2) 截断，不是重解失败", ["E3-H3", "DIAG-E3-TRUNC-SLOPE", "E3-M10-RESOLVE", "E3-M10-NOTCONV"], "results/e3_fd.csv + results/e3_solves.csv"),
    ("C14", "E4-G1 的检查在非最优点上仍有鉴别力（能抓到漏掉因子 N 的打分）", ["E4-G1", "E4-G1-NONOPT", "E4-G1-NEGCTL"], "results/e4_gradient_check.csv + _nonoptimum.csv + _wrongN.csv"),
    ("C15", "BP 先验边际与精确边际之差在生产图上被量化", ["V2-BP-GAP", "V2-CONTROL", "V2-COVERAGE"], "results/learned_parameter_prior.csv"),
]


def read_verdicts(path):
    """Parse a five-segment verdict file into {id: (verdict, value, reference)}."""
    out = {}
    if not os.path.isfile(path):
        return out
    txt = open(path, encoding="utf-8", errors="replace").read()
    blocks = re.split(r"\n(?=[A-Za-z][A-Za-z0-9\-]*\n)", txt)
    for b in blocks:
        m = re.match(r"^([A-Za-z][A-Za-z0-9\-]*)\s*$", b.strip().split("\n")[0] if b.strip() else "")
        if not m:
            continue
        cid = m.group(1)
        v = re.search(r"value\s*:\s*(.+)", b)
        r = re.search(r"reference:\s*(.+?)\s*\(tolerance", b)
        vd = re.search(r"verdict\s*:\s*(PASS|FAIL)", b)
        out[cid] = (vd.group(1) if vd else "?", v.group(1).strip() if v else "",
                    r.group(1).strip() if r else "")
    return out


def read_expects(path):
    """Read the `expect:` field of every direction check (the pre-registered
    prediction).  A hypothesis whose expect is 'refuted' is a claim whose
    STATEMENT was refuted -- it must not be graded VERIFIED."""
    out = {}
    if not os.path.isfile(path):
        return out
    txt = open(path, encoding="utf-8", errors="replace").read()
    blocks = re.split(r"\n(?=[A-Za-z][A-Za-z0-9\-]*\n)", txt)
    for b in blocks:
        m = re.match(r"^([A-Za-z][A-Za-z0-9\-]*)\s*$", b.strip().split("\n")[0] if b.strip() else "")
        if not m:
            continue
        e = re.search(r"expect\s*:\s*(\w+)", b)
        if e:
            out[m.group(1)] = e.group(1)
    return out


def main():
    orig = read_verdicts(os.path.join(REPAIR, "checks_original.txt"))
    diag = read_verdicts(os.path.join(REPAIR, "checks_diagnostic.txt"))
    expects = read_expects(os.path.join(REPAIR, "checks_diagnostic.txt"))
    expects.update(read_expects(os.path.join(REPAIR, "checks_original.txt")))
    allv = dict(orig)
    allv.update(diag)
    # the Python (second implementation) verdict
    py = read_verdicts(os.path.join(REPAIR, "evidence", "checks_python.txt"))

    rows = []
    for cid, statement, checks, evidence in CLAIMS:
        vals, verdicts, present = [], [], []
        for c in checks:
            if c in orig:
                present.append(c)
                vals.append("%s=%s" % (c, orig[c][1]))
                verdicts.append(orig[c][0])
            elif c in diag:
                present.append(c)
                vals.append("%s=%s" % (c, diag[c][1]))
                verdicts.append(diag[c][0])
            elif c in py:
                present.append(c)
                vals.append("%s=%s (the Python implementation)" % (c, py[c][1]))
                verdicts.append(py[c][0])
        if not present:
            grade = "UNTESTED"
            v = "no check judges this claim"
        else:
            v = "; ".join(vals)
            # A DIRECTION CHECK IS NOT AN ORDINARY GATE.  ITS VERDICT MEANS
            # "THE MEASUREMENT AGREES WITH THE PRE-REGISTERED `expect`".  SO
            # A CLAIM WHOSE PRE-REGISTERED EXPECT IS **refuted** IS **NOT**
            # VERIFIED -- ITS STATEMENT IS THE ONE THAT WAS REFUTED.  (C4 IS
            # EXACTLY THIS CASE: THE HYPOTHESIS WAS PRE-REGISTERED AS
            # REFUTED, THE MEASUREMENT CONFIRMED IT, AND THEREFORE THE
            # STATEMENT "THE BP GAP GROWS MONOTONICALLY" IS **FALSE**.)
            refuted_direction = False
            for c, vd in zip(present, verdicts):
                if c in expects and expects[c] == "refuted" and vd == "PASS":
                    refuted_direction = True
            if refuted_direction:
                grade = "REFUTED"
                v += "  (the pre-registered expect for this hypothesis is 'refuted' " \
                     "and the measurement confirmed it, so the STATEMENT is false)"
            elif all(x == "PASS" for x in verdicts):
                grade = "VERIFIED"
            elif any(x == "FAIL" for x in verdicts):
                grade = "REFUTED"
            else:
                grade = "REPORTED_ONLY"
        rows.append([cid, statement, ";".join(present), evidence, v,
                     ";".join(verdicts), grade])

    dest = os.path.join(REPAIR, "report", "CLAIM_EVIDENCE.csv")
    with open(dest, "w", newline="", encoding="utf-8") as f:
        w = csv.writer(f)
        w.writerow(["claim_id", "statement", "the_checks_that_judge_it",
                    "the_delivered_evidence", "the_measured_value",
                    "the_verdicts", "evidence_grade"])
        w.writerows(rows)
    print("wrote %s (%d claims)" % (dest, len(rows)))
    for r in rows:
        print("  %-4s %-11s %s" % (r[0], r[6], r[1][:58]))


if __name__ == "__main__":
    main()
