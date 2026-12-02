function md_smoke2()
% A scratch smoke test for the gradient certificate and the MLE (development).
addpath(fileparts(mfilename('fullpath')));
G = md_grid(4, 4);
S = md_states(G);
pi0 = 0.1;

fprintf('=== A. the constrained gradient ===\n');
kap = 0.3;
b = 4 * kap;
R = md_match(S, G, pi0 * ones(G.Q, 1), b, b, struct('tol', 1e-12));
fprintf('D solve: maxerr %.3e iters %d\n', R.maxerr, R.iter);

% (NO "..." LINE CONTINUATION INSIDE A CELL LITERAL: MATLAB splits the
% elements -- one of this project's measured traps.)
qs = cell(5, 1);
qs{1} = md_q('p', S, G, R.h, [b; b]);
qs{2} = md_q('bern_pi', pi0, G);
qs{3} = md_q('bern_off', pi0 / 2, G);
qs{4} = md_q('cluster', S, G, R.h, [b; b]);
qs{5} = md_q('mix', S, G, R.h, [b; b], 0.5);
names = {'p', 'bern_pi', 'bern_off', 'cluster', 'mix'};
for i = 1:numel(qs)
    q = qs{i};
    Gg = md_grad(S, G, R.h, [b; b], q);
    fprintf('  q=%-9s  lam_inf=%.3e  g_nu=%+.6e  g_tau=%+.6e  g_plain=(%+.3e,%+.3e)\n', ...
        names{i}, Gg.lam_inf, Gg.g(1), Gg.g(2), Gg.g_plain(1), Gg.g_plain(2));
end

fprintf('=== B. the finite difference (eps sweep, q = bern_pi) ===\n');
q = md_q('bern_pi', pi0, G);
eps_list = [1e-2 1e-3 1e-4 1e-5 1e-6];
cache = [];
for ie = 1:numel(eps_list)
    F = md_grad_fd(S, G, [b; b], pi0 * ones(G.Q, 1), q, eps_list(ie), cache);
    cache = F.cache;
    Ga = md_grad(S, G, R.h, [b; b], q);
    fprintf('  eps=%.0e  g_fd=(%+.8e, %+.8e)  g_a=(%+.8e, %+.8e)  relerr=(%.2e, %.2e)\n', ...
        eps_list(ie), F.g_fd(1), F.g_fd(2), Ga.g(1), Ga.g(2), ...
        abs(F.g_fd(1) - Ga.g(1)) / max(1, abs(F.g_fd(1))), ...
        abs(F.g_fd(2) - Ga.g(2)) / max(1, abs(F.g_fd(2))));
end

fprintf('=== C. the exact MLE ===\n');
eta_t = 0.4; kap_nu_t = 0.20; kap_tau_t = 0.35;
h_t = md_prior('h_from_eta', G, eta_t, kap_nu_t, kap_tau_t);
b_nu_t = 4 * kap_nu_t; b_tau_t = 4 * kap_tau_t;
Mt = md_moments(S, G, [h_t; b_nu_t; b_tau_t], '01', true);
fprintf('true model: mean marg %.6f  E[Tnu] %.6f  E[Ttau] %.6f\n', ...
    mean(Mt.marg), Mt.ET(1), Mt.ET(2));
N = 10000;
Pq = md_sample_exact(Mt.P, N, 261127001);
s01 = S.Theta01(:, 1:G.Q)' * (Pq * N);
Tnu = S.Tnu' * (Pq * N);
Ttau = S.Ttau' * (Pq * N);
fprintf('sample: mean marg %.6f  Tnu/N %.6f  Ttau/N %.6f\n', mean(s01) / N, Tnu / N, Ttau / N);
suff = struct('s01', s01, 'Tnu01', Tnu, 'Ttau01', Ttau, 'N', N);

tic;
Rm = md_mle(S, G, 'bscalar', suff);
fprintf('bscalar: iters %d  conv %d  grad %.3e  ll %.8f\n', Rm.iter, Rm.converged, Rm.grad_inf, Rm.ll);
fprintf('   eta_hat %.6f (true %.6f)  kap_nu %.6f (true %.6f)  kap_tau %.6f (true %.6f)\n', ...
    Rm.eta, eta_t, Rm.kappa_nu, kap_nu_t, Rm.kappa_tau, kap_tau_t);
fprintf('   se: %s\n', mat2str(Rm.se', 6));
t1 = toc;

tic;
Rv = md_mle(S, G, 'bvector', suff);
fprintf('bvector: iters %d  conv %d  grad %.3e  ll %.8f\n', Rv.iter, Rv.converged, Rv.grad_inf, Rv.ll);
fprintf('   b_nu %.6f (true %.6f)  b_tau %.6f (true %.6f)\n', Rv.b_nu, b_nu_t, Rv.b_tau, b_tau_t);
fprintf('   h range [%.6f %.6f]  (true [%.6f %.6f])\n', min(Rv.h), max(Rv.h), min(h_t), max(h_t));
t2 = toc;
fprintf('timing: bscalar %.2f s  bvector %.2f s\n', t1, t2);

fprintf('=== D. the analytic gradient of the log-likelihood (FD check) ===\n');
% B-vector: the score is r * N
d = 1e-6;
th = Rv.theta;
for kk = [1 5 17 18]
    tp = th; tm = th;
    tp(kk) = tp(kk) + d; tm(kk) = tm(kk) - d;
    llp = -md_mle(S, G, 'bvector', suff, struct('theta0', tp, 'maxit', 0)).ll;
    llm = -md_mle(S, G, 'bvector', suff, struct('theta0', tm, 'maxit', 0)).ll;
    fd = (llp - llm) / (2 * d);
    fprintf('  param %d: FD %.8e\n', kk, fd);
end
end
