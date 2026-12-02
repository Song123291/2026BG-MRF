addpath('<WORKTREE>/00_research/runs/EXP-20261127-MD-EXP001/src');
C = md_config(); G = md_grid(C.K, C.L); S = md_states(G);
tic; O1 = md_e1(C, G, S); fprintf('E1 %.1f s n_fail=%d\n', toc, O1.n_fail);
tic; O2 = md_e2(C, G, S); fprintf('E2 %.1f s n_fail=%d\n', toc, O2.n_fail);
tic; O3 = md_e3(C, G, S); fprintf('E3 %.1f s n_fail=%d fd_rows=%d\n', toc, O3.n_fail, O3.n_fd_rows);
