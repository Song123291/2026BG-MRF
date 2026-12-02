import csv, collections, os
RES = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "results")


def rd(f):
    return list(csv.DictReader(open(os.path.join(RES, f), newline="", encoding="utf-8")))


f = rd("e3_fd.csv")
print("=== E3 ===")
viol = [r for r in f if float(r["rel_err"]) >= 1e-5]
print(" combos (q,k,dir,eps) with rel_err>=1e-5 :", len(viol))
for r in viol:
    print("   ", r["q_name"], "k=", r["kappa_prod"], "dir=", r["direction"],
          "eps=", r["eps"], "rel=", r["rel_err"])
print(" max rel_err overall: %.4e" % max(float(r["rel_err"]) for r in f))
g = rd("e3_grad.csv")
m = [r for r in g if r["exact_marginal_match"] == "1"]
print(" P1 lam_inf max over matched q: %.3e ; |correction| max: %.3e ; |g_plain| max: %.3e"
      % (max(float(r["lam_inf"]) for r in m), max(abs(float(r["correction"])) for r in m),
         max(abs(float(r["g_plain"])) for r in m)))
p = [r for r in g if r["q_name"] == "p"]
print(" P2 max|g| with q=p: %.3e" % max(abs(float(r["g_analytic"])) for r in p))
s = rd("e3_solves.csv")
print(" M10: max constraint residual over the perturbed solves = %.3e"
      % max(float(r["solve_resid"]) for r in s))
print("      not-converged solves = %d of %d"
      % (sum(1 for r in s if "NOT_CONVERGED" in r["solve_status"]), len(s)))
nc = rd("e3_negctl.csv")
print(" G6 (c_d/2): rows with rel_err<1e-5 = %d of %d"
      % (sum(1 for r in nc if float(r["rel_err"]) < 1e-5), len(nc)))

print("\n=== E4 ===")
e = rd("e4_fit_records.csv")
print(" fit records: %d   all success: %s   nonfinite total: %d"
      % (len(e), all(r["success"] == "1" for r in e),
         sum(int(float(r["nonfinite_count"])) for r in e)))
ov = [r for r in e if float(r["grad_inf"]) >= 1e-8]
print(" ORIGINAL E4-G2 (raw score >= 1e-8): %d of %d fits" % (len(ov), len(e)))
c = collections.Counter((r["variant"], r["N"]) for r in ov)
print("  by (variant,N): %s" % dict(c))
print("  max raw score: %.4e" % max(float(r["grad_inf"]) for r in e))
print("  max mean-unit residual: %.4e" % max(float(r["res_inf"]) for r in e))
print("  max cond_J: %.4e" % max(float(r["cond_J"]) for r in e))
w = rd("e4_gradient_check.csv")
print(" G1 (fitted point) max rel_diff: %.4e"
      % max(float(r["rel_diff"]) for r in w if r["check"].startswith("bvector")))
x = rd("e4_gradient_check_nonoptimum.csv")
print(" G1 (non-optimum) max rel_diff: %.4e" % max(float(r["rel_diff"]) for r in x))
nw = rd("e4_gradient_check_wrongN.csv")
print(" NEGCTL (the score with the factor N omitted) detected: %d of %d"
      % (sum(1 for r in nw if float(r["rel_diff"]) >= 1e-5), len(nw)))
s2 = rd("e4_summary.csv")
for N in (1000, 10000, 100000):
    rr = [r for r in s2 if int(r["N"]) == N]
    print(" N=%6d : max|bias|/SE=%.4f  max RMSE/SE=%.4f  max|bias|=%.4e"
          % (N, max(abs(float(r["bias_over_se"])) for r in rr),
             max(float(r["rmse_over_se"]) for r in rr),
             max(abs(float(r["bias"])) for r in rr)))
