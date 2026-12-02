function ok = t_enum_vs_stripe(C, G, S)
%T_ENUM_VS_STRIPE  The enumeration against the stripe transfer matrix.
%
% THE TWO ARE DIFFERENT ALGORITHMS: the enumeration visits all 65536 states
% and sums a precomputed 65536x18 table, the stripe transfer matrix
% contracts a 16x16 transfer matrix row by row.  A defect in a reshape, a
% transposition or a broadcast cannot survive both.
%
% THE CHECK IS RUN AT EVERY POINT OF THE PRODUCTION SCALE, AT BOTH THE
% ISOTROPIC AND THE ANISOTROPIC SETTINGS (the upstream pmed_grid defect --
% sortrows(E) without reordering the per-edge couplings -- is INVISIBLE
% under an isotropic coupling and moves the per-node marginals by up to
% 2.2e-1 under an anisotropic one).

ok = true;
fprintf('--- t_enum_vs_stripe ---\n');
worst_logz = 0; worst_marg = 0; worst_p11 = 0; worst_et = 0;
for ik = 1:numel(C.kappa_scan)
    kap = C.kappa_scan(ik);
    b01 = 4 * kap;
    h = md_prior('h_from_eta', G, C.eta, kap, kap);
    M = md_moments(S, G, [h; b01; b01], '01');
    R = md_stripe(G, h, b01, b01);
    e1 = abs(M.logZ - R.logZ);
    e2 = max(abs(M.marg - R.marg));
    e3 = max(abs(M.p11_01 - R.p11));
    e4 = max(abs(M.ET - R.ET));
    worst_logz = max(worst_logz, e1); worst_marg = max(worst_marg, e2);
    worst_p11 = max(worst_p11, e3); worst_et = max(worst_et, e4);
end
for ia = 1:size(C.aniso_points, 1)
    kn = C.aniso_points(ia, 1); kt = C.aniso_points(ia, 2);
    h = md_prior('h_from_eta', G, C.eta, kn, kt);
    M = md_moments(S, G, [h; 4 * kn; 4 * kt], '01');
    R = md_stripe(G, h, 4 * kn, 4 * kt);
    worst_logz = max(worst_logz, abs(M.logZ - R.logZ));
    worst_marg = max(worst_marg, max(abs(M.marg - R.marg)));
    worst_p11 = max(worst_p11, max(abs(M.p11_01 - R.p11)));
    worst_et = max(worst_et, max(abs(M.ET - R.ET)));
end
fprintf('  the worst logZ difference            : %.3e\n', worst_logz);
fprintf('  the worst marginal difference        : %.3e\n', worst_marg);
fprintf('  the worst edge-joint difference      : %.3e\n', worst_p11);
fprintf('  the worst E[T_d] difference          : %.3e\n', worst_et);
ok = (worst_logz < C.tol_xcheck) && (worst_marg < C.tol_xcheck) ...
    && (worst_p11 < C.tol_xcheck) && (worst_et < C.tol_xcheck);
if ok
    fprintf('  VERDICT: PASS\n');
else
    fprintf('  VERDICT: FAIL\n');
end
end
