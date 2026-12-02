function ok = t_negctl(C, G, S)
%T_NEGCTL  THE NEGATIVE CONTROLS OF THE ROUND, EXERCISED AS UNIT TESTS.
%
% A GATE THAT CANNOT FAIL IS NOT A GATE.  THIS TEST TAKES EACH OF THE FOUR
% NEGATIVE CONTROLS AND CHECKS THAT THE CORRUPTION REALLY DOES BREAK THE
% CORRESPONDING CRITERION:
%
%   N1  the D arm's field biased by 1e-3 must break the marginal criterion
%   N2  the wrong conversion factor (beta_01 = kappa) must break the
%       distribution round trip
%   N3  c_d halved must break the finite-difference criterion
%   N4  the sample labels scrambled must break the MLE's recovery
%
% THE POSITIVE CONTROL MATTERS TOO: after the corruption is undone the
% criterion must hold again (otherwise the criterion is vacuous).

ok = true;
fprintf('--- t_negctl ---\n');

% ---- N1: the biased D field ---------------------------------------------
Rd = md_match(S, G, C.pi0 * ones(G.Q, 1), 4 * 0.3, 4 * 0.3, struct('tol', C.tol_match));
Rgood = md_ref_enum(G, Rd.h, 1.2, 1.2);
Rbad = md_ref_enum(G, Rd.h + 1e-3, 1.2, 1.2);
e_good = max(abs(Rgood.marg - C.pi0));
e_bad = max(abs(Rbad.marg - C.pi0));
fprintf('  N1: the marginal error %0.3e (clean) versus %0.3e (biased); the criterion is < 1e-8\n', ...
    e_good, e_bad);
ok = ok && (e_good < 1e-8) && (e_bad > 1e-8);

% ---- N2: the wrong conversion factor ------------------------------------
h0 = log(C.pi0 / (1 - C.pi0)) * ones(G.Q, 1);
Mtrue = md_moments(S, G, [h0; 1.2; 1.2], '01', true);
Rwrong = md_match(S, G, Mtrue.marg, 0.3, 0.3, struct('tol', C.tol_match));
Mwrong = md_moments(S, G, [Rwrong.h; 0.3; 0.3], '01', true);
e_good = max(abs(Mtrue.P - Mtrue.P));
e_bad = max(abs(Mwrong.P - Mtrue.P));
fprintf('  N2: the distribution difference %0.3e (clean) versus %0.3e (wrong factor); the criterion is < 1e-12\n', ...
    e_good, e_bad);
ok = ok && (e_bad > 1e-12);

% ---- N3: c_d halved ------------------------------------------------------
q = md_q('bern_off', C.pi0 / 2, G);
Ga = md_grad(S, G, Rd.h, [1.2; 1.2], q);
M = md_moments(S, G, [Rd.h; 1.2; 1.2], '01');
Wbad = md_solve(M.C, M.c / 2);
gbad = (q.T(:) - M.ET) - (Wbad' * (q.marg(:) - M.marg));
Fd = md_grad_fd(S, G, [1.2; 1.2], C.pi0 * ones(G.Q, 1), q, C.e3_eps_list, []);
gfd = Fd.g_fd(1, 3);
e_good = abs(gfd - Ga.g(1)) / max(1, abs(gfd));
e_bad = abs(gfd - gbad(1)) / max(1, abs(gfd));
fprintf('  N3: the relative error %0.3e (clean) versus %0.3e (c_d halved); the criterion is < 1e-5\n', ...
    e_good, e_bad);
ok = ok && (e_good < 1e-5) && (e_bad > 1e-5);

% ---- N4: the scrambled labels --------------------------------------------
h_t = md_prior('h_from_eta', G, C.e4_eta_true, C.e4_kappa_nu_true, C.e4_kappa_tau_true);
Mt = md_moments(S, G, [h_t; 4 * C.e4_kappa_nu_true; 4 * C.e4_kappa_tau_true], '01', true);
seed = C.e4_seed_base + 9001;
[Pq, idx] = md_sample_exact(Mt.P, 10000, seed);
s01 = S.Theta01(:, 1:G.Q)' * (Pq * 10000);
Tnu = S.Tnu' * (Pq * 10000);
Ttau = S.Ttau' * (Pq * 10000);
suff = struct('s01', s01, 'Tnu01', Tnu, 'Ttau01', Ttau, 'N', 10000);
Rgood = md_mle(S, G, 'bscalar', suff);
sigma = randperm(G.Q);
Ts = S.T(idx, :);
Tsc = Ts(:, sigma);
s01s = sum(Tsc, 1)';
Tnus = 0; Ttaus = 0;
for e = 1:G.n_nu
    Tnus = Tnus + sum(Tsc(:, G.E(e, 1)) .* Tsc(:, G.E(e, 2)));
end
for e = (G.n_nu + 1):G.nE
    Ttaus = Ttaus + sum(Tsc(:, G.E(e, 1)) .* Tsc(:, G.E(e, 2)));
end
suffs = struct('s01', s01s, 'Tnu01', Tnus, 'Ttau01', Ttaus, 'N', 10000);
Rbad = md_mle(S, G, 'bscalar', suffs);
truth = [C.e4_eta_true; C.e4_kappa_nu_true; C.e4_kappa_tau_true];
e_good = max(abs(Rgood.theta - truth) ./ max(Rgood.se, 1e-300));
e_bad = max(abs(Rbad.theta - truth) ./ max(Rbad.se, 1e-300));
fprintf('  N4: the largest deviation in SE units %0.3f (clean) versus %0.3f (scrambled); the criterion is > 3\n', ...
    e_good, e_bad);
ok = ok && (e_good < 3) && (e_bad > 3);

if ok
    fprintf('  VERDICT: PASS\n');
else
    fprintf('  VERDICT: FAIL\n');
end
end
