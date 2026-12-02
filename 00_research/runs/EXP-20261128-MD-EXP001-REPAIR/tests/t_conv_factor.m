function ok = t_conv_factor(C, G, S)
%T_CONV_FACTOR  The +-1 <-> 0/1 conversion (the P0 audit section 3.1).
%
% THREE INDEPENDENT CHECKS:
%  (1) THE TWO-NODE ANALYTIC CASE: on a 2-node graph with one edge the
%      partition function is known in closed form in both scales, and the
%      two must agree after the conversion (including the offset).
%  (2) THE 4x4 ENUMERATION: the 0/1 moments and the Ising moments of the
%      SAME model must agree (E[s] = 2 E[t] - 1 and the covariances scale
%      by four), and the partition functions must agree after the offset.
%  (3) THE VENDORED UPSTREAM ENUMERATOR (md_exact_ref, a copy of the
%      project's dex_exact.m) must agree with this round's Ising scale.
%
% THE CONVERSION UNDER TEST:
%     h_i = 2 a_i - 2 d^kappa_i ,  b_d = 4 kappa_d ,
%     logZ_01 = logZ_ising + sum_i a_i - sum_d n_d kappa_d .
%
% A FAILURE HERE INVALIDATES EVERY OTHER RESULT OF THE ROUND.

ok = true;
fprintf('--- t_conv_factor ---\n');

% ---- (1) the two-node analytic case --------------------------------------
% Two nodes, one edge with coupling kappa, fields a1 and a2.
a1 = -0.9; a2 = 0.35; kap = 0.27;
d1 = kap; d2 = kap;                      % each node has one edge
h1 = 2 * a1 - 2 * d1;                    % the 0/1 field
h2 = 2 * a2 - 2 * d2;
b = 4 * kap;                             % the 0/1 coupling
% the Ising partition function, in closed form (four states)
s1 = [1; 1; -1; -1]; s2 = [1; -1; 1; -1];
Zis = sum(exp(s1 * a1 + s2 * a2 + kap * s1 .* s2));
% the 0/1 partition function, in closed form (four states)
t1 = [1; 1; 0; 0]; t2 = [1; 0; 1; 0];
Z01 = sum(exp(h1 * t1 + h2 * t2 + b * t1 .* t2));
off = (a1 + a2) - (1 * kap);             % sum_i a_i - n_d kappa_d
e1 = abs(log(Z01) - (log(Zis) + off));
fprintf('  the two-node analytic case: |logZ01 - (logZis + offset)| = %.3e\n', e1);
ok = ok && (e1 < 1e-14);

% ---- (2) the 4x4 enumeration ---------------------------------------------
kapn = 0.17; kapt = 0.33;
a = -0.6 * ones(G.Q, 1);
b01 = [4 * kapn; 4 * kapt];
h = md_prior('h_from_eta', G, 0.6, kapn, kapt);
a2 = md_prior('a_from_h', G, h, b01(1), b01(2));
M01 = md_moments(S, G, [h; b01], '01');
Mis = md_moments(S, G, [a2; kapn; kapt], 'ising');
e2 = max(abs(2 * M01.marg - 1 - Mis.marg));
fprintf('  the 4x4 marginals: max |2E[t]-1 - E[s]| = %.3e\n', e2);
ok = ok && (e2 < 1e-12);
e3 = max(max(abs(M01.C - Mis.C / 4)));
fprintf('  the 4x4 covariances: max |C01 - Cising/4| = %.3e\n', e3);
ok = ok && (e3 < 1e-12);
off2 = sum(a2) - (G.n_nu * kapn + G.n_tau * kapt);
e4 = abs(M01.logZ - (Mis.logZ + off2));
fprintf('  the 4x4 partition functions: |logZ01 - (logZis + offset)| = %.3e\n', e4);
ok = ok && (e4 < 1e-11);

% ---- (3) the vendored upstream enumerator ---------------------------------
% THE VENDORED ENUMERATOR'S R.marg IS THE 0/1 MARGINAL E[(s+1)/2], NOT
% P(s = +1): the upstream computes it as (P.'*S + 1)/2, and its own header
% does not say which of the two it is.  (The vendoring note in
% src/md_exact_ref.m records this.)  The comparison is therefore made
% against the 0/1 marginal, and the +-1 marginal is checked through
% 2*R.marg - 1.
kapE = [kapn * ones(G.n_nu, 1); kapt * ones(G.n_tau, 1)];
Rref = md_exact_ref(G.Q, G.E, kapE, -a2, zeros(G.Q, 1));
e5 = max(abs(Rref.marg - M01.marg));
fprintf('  the vendored enumerator: max |marg_ref - marg_0_1| = %.3e\n', e5);
ok = ok && (e5 < 1e-12);
e5b = max(abs(2 * Rref.marg - 1 - Mis.marg));
fprintf('  the vendored enumerator: max |2*marg_ref - 1 - E[s]| = %.3e\n', e5b);
ok = ok && (e5b < 1e-12);
e6 = abs(Rref.logZ - Mis.logZ);
fprintf('  the vendored enumerator: |logZ_ref - logZ_ising| = %.3e\n', e6);
ok = ok && (e6 < 1e-11);

% ---- (4) the zero-coupling anchor ----------------------------------------
% At kappa = 0 the production prior marginal is sigma(-2*eta) whatever the
% grid is.  This is the anchor the P0 audit quotes for the 17x6 grid.
pi0 = 0.1;
eta = md_prior('eta_from_pi0', pi0);
h0 = md_prior('h_from_eta', G, eta, 0, 0);
M0 = md_moments(S, G, [h0; 0; 0], '01');
e7 = max(abs(M0.marg - pi0));
fprintf('  the zero-coupling anchor: max |marginal - sigma(-2*eta)| = %.3e\n', e7);
ok = ok && (e7 < 1e-14);

if ok
    fprintf('  VERDICT: PASS\n');
else
    fprintf('  VERDICT: FAIL\n');
end
end
