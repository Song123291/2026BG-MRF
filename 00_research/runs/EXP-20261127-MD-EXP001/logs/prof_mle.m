addpath('<WORKTREE>/00_research/runs/EXP-20261127-MD-EXP001/src');
C = md_config(); G = md_grid(C.K, C.L); S = md_states(G);
h_t = md_prior('h_from_eta', G, C.e4_eta_true, C.e4_kappa_nu_true, C.e4_kappa_tau_true);
b_n = 4*C.e4_kappa_nu_true; b_t = 4*C.e4_kappa_tau_true;
Mt = md_moments(S, G, [h_t; b_n; b_t], '01', true);
N = 10000;
Pq = md_sample_exact(Mt.P, N, 261127001);
s01 = S.Theta01(:,1:G.Q)' * (Pq*N); Tnu = S.Tnu'*(Pq*N); Ttau = S.Ttau'*(Pq*N);
suff = struct('s01', s01, 'Tnu01', Tnu, 'Ttau01', Ttau, 'N', N);
warm = [];
for rep = 1:4
  t0=tic; Rv = md_mle(S,G,'bvector',suff, struct('theta0', warm)); t1=toc(t0);
  warm = Rv.theta;
  fprintf('bvector rep%d: %.2f s iters=%d ls_trials=%d conv=%d res=%.2e\n', rep, t1, Rv.iter, Rv.n_line_search_trials, Rv.converged, Rv.res_inf);
end
warm = [];
for rep = 1:4
  t0=tic; Rm = md_mle(S,G,'bscalar',suff, struct('theta0', warm)); t1=toc(t0);
  warm = Rm.theta;
  fprintf('bscalar rep%d: %.2f s iters=%d ls_trials=%d conv=%d res=%.2e\n', rep, t1, Rm.iter, Rm.n_line_search_trials, Rm.converged, Rm.res_inf);
end
% the moment evaluation alone
t0=tic; for i=1:50, md_moments(S,G,[h_t;b_n;b_t],'01'); end, fprintf('moments+cov: %.1f ms\n', toc(t0)/50*1000);
t0=tic; for i=1:50, md_moments(S,G,[h_t;b_n;b_t],'01',false,false); end, fprintf('moments nocov: %.1f ms\n', toc(t0)/50*1000);
