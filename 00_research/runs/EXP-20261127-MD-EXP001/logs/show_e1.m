R = '<WORKTREE>/00_research/runs/EXP-20261127-MD-EXP001/';
d = readtable([R 'results/e1_summary.csv']);
for a = unique(d.arm, 'stable')
    fprintf('\n== %s ==\n', a);
    sub = d(strcmp(d.arm, a), :);
    fprintf('  kap   mean_marg   marg_d2   marg_d3   marg_d4   cov_nu      cov_tau     p11_tau     entropy   maxerr   iters\n');
    for i = 1:height(sub)
        fprintf('  %.2f  %.8f  %.6f  %.6f  %.6f  %.4e  %.4e  %.8f  %.5f  %.2e  %d\n', ...
            sub.kappa_prod(i), sub.mean_marginal(i), sub.marg_deg2(i), sub.marg_deg3(i), ...
            sub.marg_deg4(i), sub.cov_nu_mean(i), sub.cov_tau_mean(i), sub.p11_tau_mean(i), ...
            sub.entropy(i), sub.max_marg_err(i), sub.iters(i));
    end
end
fprintf('\n== crosscheck ==\n');
x = readtable([R 'results/e1_crosscheck.csv']);
fprintf('max logZ diff %.3e   max marg diff %.3e   max p11 diff %.3e\n', ...
    max(abs(x.logZ_diff)), max(x.marg_maxdiff), max(x.p11_maxdiff));
fprintf('\n== BP ==\n');
b = readtable([R 'results/e1_bp.csv']);
for k = unique(b.kappa_prod)'
    sub = b(b.kappa_prod == k, :);
    fprintf('  kap %.2f  max|diff_bp_prod| %.3e  max|diff_bp_ref| %.3e  bp_prod_conv %d res %.2e  bp_ref_conv %d\n', ...
        k, max(abs(sub.diff_bp_prod)), max(abs(sub.diff_bp_ref)), ...
        sub.bp_prod_converged(1), sub.bp_prod_final_res(1), sub.bp_ref_converged(1));
end
