addpath('<WORKTREE>/00_research/runs/EXP-20261127-MD-EXP001/src');
addpath('<WORKTREE>/00_research/runs/EXP-20261127-MD-EXP001/tools');
C = md_config(); G = md_grid(C.K, C.L); S = md_states(G);
tic; OUT = md_e1(C, G, S); t = toc;
fprintf('E1 done in %.1f s, n_fail=%d, rows=%d\n', t, OUT.n_fail, OUT.n_summary_rows);
d = readtable('results/e1_summary.csv');
disp(d(:, {'arm','kappa_prod','mean_marginal','cov_tau_mean','p11_tau_mean','max_marg_err','iters'}));
