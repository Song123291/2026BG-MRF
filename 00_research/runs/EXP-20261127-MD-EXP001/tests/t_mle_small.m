function ok = t_mle_small(C, G, S)
%T_MLE_SMALL  The exact MLE against a KNOWN solution on a small grid.
%
% THE SMALL GRID (2x3, Q = 6, 7 edges) IS SMALL ENOUGH FOR THE VENDORED
% REFERENCE ENUMERATOR TO BE USED AS A COMPLETELY SEPARATE IMPLEMENTATION
% OF THE LOG-LIKELIHOOD.
%
% THE CHECKS:
%  (1) the MLE of a LARGE sample reproduces the true parameters of a model
%      whose sufficient statistics are known in closed form (the ISING
%      ferromagnet's mean spin and its pair statistics);
%  (2) the log-likelihood at the MLE computed by md_mle agrees with the one
%      computed by the vendored reference enumerator;
%  (3) the MLE is the MAXIMUM: a perturbation of the estimate in a random
%      direction lowers the log-likelihood.

ok = true;
fprintf('--- t_mle_small ---\n');

G2 = md_grid(2, 3);
S2 = md_states(G2);
eta_t = 0.35; kn_t = 0.18; kt_t = 0.24;
h_t = md_prior('h_from_eta', G2, eta_t, kn_t, kt_t);
b_n = 4 * kn_t; b_t = 4 * kt_t;
Mt = md_moments(S2, G2, [h_t; b_n; b_t], '01', true);

N = 200000;
Pq = md_sample_exact(Mt.P, N, 261127777);
s01 = S2.Theta01(:, 1:G2.Q)' * (Pq * N);
Tnu = S2.Tnu' * (Pq * N);
Ttau = S2.Ttau' * (Pq * N);
suff = struct('s01', s01, 'Tnu01', Tnu, 'Ttau01', Ttau, 'N', N);

Rm = md_mle(S2, G2, 'bscalar', suff);
fprintf('  the scalar MLE: eta %.6f (true %.6f), kappa_nu %.6f (true %.6f), kappa_tau %.6f (true %.6f)\n', ...
    Rm.eta, eta_t, Rm.kappa_nu, kn_t, Rm.kappa_tau, kt_t);
e1 = max(abs([Rm.eta - eta_t; Rm.kappa_nu - kn_t; Rm.kappa_tau - kt_t]) ...
    ./ max(Rm.se, 1e-12));
fprintf('  the largest deviation in SE units: %.3f\n', e1);
ok = ok && (e1 < 4) && Rm.converged;

Rv = md_mle(S2, G2, 'bvector', suff);
e2 = max(abs([Rv.b_nu - b_n; Rv.b_tau - b_t] ...
    ./ max(Rv.se([G2.Q + 1; G2.Q + 2]), 1e-12)));
fprintf('  the vector MLE: b_nu %.6f (true %.6f), b_tau %.6f (true %.6f); the deviation in SE units: %.3f\n', ...
    Rv.b_nu, b_n, Rv.b_tau, b_t, e2);
ok = ok && (e2 < 4) && Rv.converged;
% the free family must fit strictly better than the constrained one
fprintf('  the log-likelihood difference (vector - scalar): %.6f\n', Rv.ll - Rm.ll);
ok = ok && (Rv.ll > Rm.ll);

% ---- the log-likelihood against the vendored reference enumerator --------
a2 = md_prior('a_from_h', G2, Rv.h, Rv.b_nu, Rv.b_tau);
kapE = [Rv.b_nu / 4 * ones(G2.n_nu, 1); Rv.b_tau / 4 * ones(G2.n_tau, 1)];
Rref = md_exact_ref(G2.Q, G2.E, kapE, -a2, zeros(G2.Q, 1));
off = sum(a2) - (G2.n_nu * Rv.b_nu / 4 + G2.n_tau * Rv.b_tau / 4);
logZ_ref = Rref.logZ + off;
ll_ref = Rv.h' * s01 + Rv.b_nu * Tnu + Rv.b_tau * Ttau - N * logZ_ref;
fprintf('  the log-likelihood: md_mle %.10f, the vendored reference %.10f\n', Rv.ll, ll_ref);
e3 = abs(Rv.ll - ll_ref);
fprintf('  the absolute difference: %.3e\n', e3);
ok = ok && (e3 < 1e-6 * max(1, abs(Rv.ll)));

% ---- the MLE is a maximum -----------------------------------------------
rng(261127778, 'twister');
worst = 0;
for k = 1:8
    d = randn(G2.Q + 2, 1);
    d = d / max(abs(d));
    th = Rv.theta + 0.01 * d;
    M2 = md_moments(S2, G2, th, '01');
    ll2 = th(1:G2.Q)' * s01 + th(G2.Q + 1) * Tnu + th(G2.Q + 2) * Ttau - N * M2.logZ;
    worst = max(worst, ll2 - Rv.ll);
end
fprintf('  the largest log-likelihood gain over 8 random perturbations of 0.01: %.3e\n', worst);
ok = ok && (worst < 1e-6);

if ok
    fprintf('  VERDICT: PASS\n');
else
    fprintf('  VERDICT: FAIL\n');
end
end
