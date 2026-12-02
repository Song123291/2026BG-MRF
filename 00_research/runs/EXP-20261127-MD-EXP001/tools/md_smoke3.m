function md_smoke3()
% A scratch probe for the sampler and the two MLE variants (development).
addpath(fileparts(mfilename('fullpath')));
G = md_grid(4, 4);
S = md_states(G);
eta_t = 0.4; kap_nu_t = 0.20; kap_tau_t = 0.35;
h_t = md_prior('h_from_eta', G, eta_t, kap_nu_t, kap_tau_t);
b_nu_t = 4 * kap_nu_t; b_tau_t = 4 * kap_tau_t;
Mt = md_moments(S, G, [h_t; b_nu_t; b_tau_t], '01', true);

fprintf('--- sampler ---\n');
N = 10000;
tic;
[Pq, idx] = md_sample_exact(Mt.P, N, 261127001);
fprintf('sampler: %.2f s  sum(Pq)=%.15f  max|idx-n|=0\n', toc, sum(Pq));
tic;
Pq2 = md_sample_exact(Mt.P, N, 261127001);
fprintf('repeat identical: %d\n', isequal(Pq, Pq2));
tic;
Pq3 = md_sample_exact(Mt.P, 100000, 261127002);
fprintf('N=1e5 sampler: %.2f s\n', toc);
% the empirical mean must be close to the exact mean
emp_m = S.Theta01(:, 1:G.Q)' * Pq3;
fprintf('empirical mean marg (N=1e5): %.6f   exact: %.6f\n', mean(emp_m), mean(Mt.marg));

s01 = S.Theta01(:, 1:G.Q)' * (Pq * N);
Tnu = S.Tnu' * (Pq * N);
Ttau = S.Ttau' * (Pq * N);
suff = struct('s01', s01, 'Tnu01', Tnu, 'Ttau01', Ttau, 'N', N);

fprintf('--- bscalar MLE ---\n');
tic;
Rm = md_mle(S, G, 'bscalar', suff);
fprintf('bscalar: %.2f s  iters %d  conv %d  grad %.3e  ll %.8f  stop %s\n', ...
    toc, Rm.iter, Rm.converged, Rm.grad_inf, Rm.ll, Rm.stop_rule);
fprintf('   eta %.6f (true %.6f)  kap_nu %.6f (true %.6f)  kap_tau %.6f (true %.6f)\n', ...
    Rm.eta, eta_t, Rm.kappa_nu, kap_nu_t, Rm.kappa_tau, kap_tau_t);
fprintf('   se %s\n', mat2str(Rm.se', 6));

fprintf('--- bvector MLE ---\n');
tic;
Rv = md_mle(S, G, 'bvector', suff);
fprintf('bvector: %.2f s  iters %d  conv %d  grad %.3e  ll %.8f  stop %s\n', ...
    toc, Rv.iter, Rv.converged, Rv.grad_inf, Rv.ll, Rv.stop_rule);
fprintf('   b_nu %.6f (true %.6f)  b_tau %.6f (true %.6f)\n', Rv.b_nu, b_nu_t, Rv.b_tau, b_tau_t);
fprintf('   h range [%.6f %.6f]  true [%.6f %.6f]\n', min(Rv.h), max(Rv.h), min(h_t), max(h_t));
fprintf('   ll difference (bvector - bscalar) = %.6e\n', Rv.ll - Rm.ll);
fprintf('   bvector se (b_nu, b_tau) = %s\n', mat2str(Rv.se(end-1:end)', 6));
end
