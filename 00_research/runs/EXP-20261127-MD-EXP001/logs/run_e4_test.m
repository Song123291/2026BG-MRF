addpath('<WORKTREE>/00_research/runs/EXP-20261127-MD-EXP001/src');
C = md_config(); G = md_grid(C.K, C.L); S = md_states(G);
C.e4_R = 2; C.e4_N_list = [1000 10000];
tic; O4 = md_e4(C, G, S); fprintf('E4 (tiny) %.1f s n_fail=%d fit_rows=%d sum_rows=%d nc=%d\n', toc, O4.n_fail, O4.n_fit_rows, O4.n_sum_rows, O4.n_nc_rows);
