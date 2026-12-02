addpath('<WORKTREE>/00_research/runs/EXP-20261127-MD-EXP001/src');
C = md_config(); G = md_grid(C.K, C.L); S = md_states(G);
h_t = md_prior('h_from_eta', G, C.e4_eta_true, C.e4_kappa_nu_true, C.e4_kappa_tau_true);
b_n = 4*C.e4_kappa_nu_true; b_t = 4*C.e4_kappa_tau_true;
Mt = md_moments(S, G, [h_t; b_n; b_t], '01', true);
% three DIFFERENT datasets (as in the real loop)
warm = []; warm_s = [];
for rep = 1:3
  Pq = md_sample_exact(Mt.P, 10000, 261127000+rep);
  s01 = S.Theta01(:,1:G.Q)' * (Pq*10000); Tnu = S.Tnu'*(Pq*10000); Ttau = S.Ttau'*(Pq*10000);
  suff = struct('s01', s01, 'Tnu01', Tnu, 'Ttau01', Ttau, 'N', 10000);
  t0=tic; Rv = md_mle(S,G,'bvector',suff, struct('theta0', warm)); t1=toc(t0); warm = Rv.theta;
  t0=tic; Rm = md_mle(S,G,'bscalar',suff, struct('theta0', warm_s)); t2=toc(t0); warm_s = Rm.theta;
  fprintf('rep%d: bvector %.2f s (it %d, res %.2e)   bscalar %.2f s (it %d, res %.2e)\n', ...
     rep, t1, Rv.iter, Rv.res_inf, t2, Rm.iter, Rm.res_inf);
end
t0=tic; for i=1:50, md_moments(S,G,[h_t;b_n;b_t],'01',false,true,false,true); end, fprintf('moments+cov single: %.1f ms\n', toc(t0)/50*1000);
t0=tic; for i=1:50, md_moments(S,G,[h_t;b_n;b_t],'01',false,true,false,false); end, fprintf('moments+cov double: %.1f ms\n', toc(t0)/50*1000);
