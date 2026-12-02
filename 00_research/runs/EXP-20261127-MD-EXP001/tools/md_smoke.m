function smoke_report = md_smoke()
%MD_SMOKE  A scratch self-check used during development (NOT a deliverable
%          acceptance gate).  The deliverable gates live in md_checks.m.
addpath(fileparts(mfilename('fullpath')));
fprintf('--- 1. grid ---\n');
G = md_grid(4, 4);
fprintf('Q=%d n_nu=%d n_tau=%d nE=%d\n', G.Q, G.n_nu, G.n_tau, G.nE);
fprintf('degree hist (deg 0..4): %s\n', mat2str(G.degree_hist'));
Ck = md_grid_check(G);
fprintf('grid_check all_ok=%d  details:\n', Ck.all_ok);
for i = 1:Ck.n_checks
    fprintf('   (%d) ok=%d  %s\n', i, Ck.ok(i), Ck.detail{i});
end

fprintf('--- 2. states ---\n');
S = md_states(G);
fprintf('nS=%d  Theta01 %s  ThetaIs %s  Te %s\n', S.nS, mat2str(size(S.Theta01)), ...
    mat2str(size(S.ThetaIs)), mat2str(size(S.Te)));
fprintf('Tnu range [%g %g]  Ttau range [%g %g]\n', min(S.Tnu), max(S.Tnu), min(S.Ttau), max(S.Ttau));

pi0 = 0.1;
eta = md_prior('eta_from_pi0', pi0);
fprintf('--- 3. zero-coupling marginal (must be pi0=%.4f), eta=%.10f ---\n', pi0, eta);
h0 = md_prior('h_from_eta', G, eta, 0, 0);
M0 = md_moments(S, G, [h0; 0; 0], '01');
fprintf('enum   mean marg = %.15f  maxdev = %.3e  logZ = %.15f\n', ...
    mean(M0.marg), max(abs(M0.marg - pi0)), M0.logZ);
R0 = md_stripe(G, h0, 0, 0);
fprintf('stripe mean marg = %.15f  maxdev = %.3e  logZ = %.15f\n', ...
    mean(R0.marg), max(abs(R0.marg - pi0)), R0.logZ);
fprintf('logZ diff (enum-stripe) = %.3e   marg diff = %.3e\n', ...
    M0.logZ - R0.logZ, max(abs(M0.marg - R0.marg)));

fprintf('--- 4. conversion: 0/1 vs Ising vs vendored dex_exact ---\n');
kap = 0.3;
h01 = md_prior('h_from_eta', G, eta, kap, kap);
a = md_prior('a_from_h', G, h01, 4 * kap, 4 * kap);
M1 = md_moments(S, G, [h01; 4 * kap; 4 * kap], '01');
M2 = md_moments(S, G, [a; kap; kap], 'ising');
fprintf('01  mean marg = %.15f\n', mean(M1.marg));
fprintf('Is  mean marg = %.15f  (E[s] = 2E[t]-1 must match)\n', mean(M2.marg));
fprintf('marg maxdiff (2E[t]-1 vs E[s]) = %.3e\n', max(abs(2 * M1.marg - 1 - M2.marg)));
off = sum(a) - (G.n_nu * kap + G.n_tau * kap);
fprintf('logZ01 = %.15f   logZIs = %.15f   logZ01-(logZIs+off) = %.3e\n', ...
    M1.logZ, M2.logZ, M1.logZ - (M2.logZ + off));
% the vendored reference, fed through its own convention u = ell/2 - alpha
kapE = [kap * ones(G.n_nu, 1); kap * ones(G.n_tau, 1)];
Rref = md_exact_ref(G.Q, G.E, kapE, -a, zeros(G.Q, 1));
fprintf('vendored dex_exact mean marg = %.15f  maxdiff vs enum = %.3e\n', ...
    mean(Rref.marg), max(abs(Rref.marg - M1.marg)));
fprintf('vendored logZ = %.15f  vs Ising logZ %.3e\n', Rref.logZ, abs(Rref.logZ - M2.logZ));

fprintf('--- 5. stripe cross-check at an anisotropic point ---\n');
bn = 4 * 0.2; bt = 4 * 0.5;
ha = md_prior('h_from_eta', G, eta, 0.2, 0.5);
Ma = md_moments(S, G, [ha; bn; bt], '01');
Ra = md_stripe(G, ha, bn, bt);
fprintf('logZ diff = %.3e\n', Ma.logZ - Ra.logZ);
fprintf('marg maxdiff = %.3e\n', max(abs(Ma.marg - Ra.marg)));
fprintf('p11 maxdiff = %.3e\n', max(abs(Ma.p11 - Ra.p11)));
fprintf('ET diff = %.3e\n', max(abs(Ma.ET - Ra.ET)));

fprintf('--- 6. D arm (exact marginal matching) ---\n');
for kapx = [0 0.05 0.15 0.3 0.6]
    hh = md_prior('h_from_eta', G, eta, kapx, kapx);
    Rd = md_match(S, G, pi0 * ones(G.Q, 1), 4 * kapx, 4 * kapx, struct('tol', 1e-12));
    fprintf('  kappa=%.2f  maxerr=%.3e iters=%d stop=%s condC=%.3e hmin=%.6f hmax=%.6f\n', ...
        kapx, Rd.maxerr, Rd.iter, Rd.stop_rule, Rd.cond_C, min(Rd.h), max(Rd.h));
end

fprintf('--- 7. timing of one moment evaluation ---\n');
fprintf('BLAS threads = %d\n', maxNumCompThreads);
tic;
for i = 1:20
    md_moments(S, G, [h01; 4 * kap; 4 * kap], '01');
end
t1 = toc / 20;
fprintf('md_moments: %.2f ms per call\n', t1 * 1000);
tic;
for i = 1:20
    md_stripe(G, ha, bn, bt);
end
t2 = toc / 20;
fprintf('md_stripe : %.2f ms per call\n', t2 * 1000);
% --- where does the time go? ---
Th = S.Theta01;
P = exp(Th * [h01; bn; bt]); P = P / sum(P);
tic; for i = 1:20, mu = Th' * P; end, t3 = toc / 20;
tic; for i = 1:20, X = Th .* P; end, t4 = toc / 20;
tic; for i = 1:20, Cc = Th' * (Th .* P); end, t5 = toc / 20;
tic; for i = 1:20, E = exp(Th * [h01; bn; bt]); end, t6 = toc / 20;
fprintf('  gemv Th''*P : %.2f ms\n', t3 * 1000);
fprintf('  temp Th.*P  : %.2f ms\n', t4 * 1000);
fprintf('  gemm Th''*(Th.*P) : %.2f ms\n', t5 * 1000);
fprintf('  exp         : %.2f ms\n', t6 * 1000);
tic; for i = 1:20, p11 = S.Te' * P; end, t7 = toc / 20;
fprintf('  gemv Te''*P : %.2f ms\n', t7 * 1000);

smoke_report = struct('t_moments_ms', t1 * 1000, 't_stripe_ms', t2 * 1000);
end
