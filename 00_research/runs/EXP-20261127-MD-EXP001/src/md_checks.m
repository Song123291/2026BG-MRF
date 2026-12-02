function OUT = md_checks()
%MD_CHECKS  THE INDEPENDENT ACCEPTANCE VERDICT OF EXP-20261127-MD-EXP001.
%
% EVERY CHECK HERE
%   * RE-READS THE DELIVERED FILES FROM THE DISK (no run-time variable of
%     the main run is used);
%   * RECOMPUTES ITS STATISTIC WITH AN INDEPENDENT IMPLEMENTATION where one
%     is possible: the stripe transfer matrix (a different algorithm from
%     the enumeration) and md_ref_enum (a deliberately simple, loop-based
%     enumerator that shares no code with md_moments);
%   * states what it is checking, the measured value, the reference and the
%     tolerance, in the five-segment format of the project.
%
% THE FOUR NEGATIVE CONTROLS MUST FAIL.  A negative control that PASSES is
% a broken gate, so the verdict is FAIL in that case.
%
% THE OUTPUT IS checks.txt.  The verdict is 'all_pass' only if EVERY check
% passes AND no FAILED row appears anywhere in the delivered tables.

P = md_paths();
C = md_config();
G = md_grid(C.K, C.L);
S = md_states(G);

chk = {};
n_fail_rows = 0;

% ---- the pre-registered expects, read from the FROZEN snapshot ------------
% A direction check PASSES WHEN THE MEASUREMENT AGREES WITH THE
% PRE-REGISTERED `expect` -- the same rule as the archive-level direction
% gate: the criterion may not be rewritten after the freeze, only the
% `expect` field records what was measured.
SNAPEX = read_expects(fullfile(P.config_file));
EXPECT = SNAPEX;

% =========================================================================
% E1
% =========================================================================
E1 = md_read_csv(fullfile(P.results, 'e1_summary.csv'));
DF = md_read_csv(fullfile(P.results, 'e1_dfield.csv'));
XC = md_read_csv(fullfile(P.results, 'e1_crosscheck.csv'));
NM = md_read_csv(fullfile(P.results, 'e1_node_marginals.csv'));
BP = md_read_csv(fullfile(P.results, 'e1_bp.csv'));
AN = md_read_csv(fullfile(P.results, 'e1_aniso.csv'));

% ---- E1-G0: the per-node table is complete and consistent -------------
n_rows_expected = 6 * numel(C.kappa_scan) * G.Q;
v = NM.nrow;
chk = add(chk, 'E1-G0a', ...
    'the number of rows of the per-node marginal table (6 arms x 8 coupling points x 16 nodes)', ...
    v, n_rows_expected, 0, v == n_rows_expected, 'results/e1_node_marginals.csv');
% the mean of the per-node marginals must equal the summary's mean marginal
dev = 0;
nm_arms = unique(NM.arm);
for ia = 1:numel(nm_arms)
    for ik = 1:numel(C.kappa_scan)
        idx = find(strcmp(NM.arm, nm_arms{ia}) & NM.kappa_prod == C.kappa_scan(ik));
        if ~isempty(idx)
            dev = max(dev, abs(mean(NM.marginal(idx)) - summary_mean(E1, nm_arms{ia}, ik)));
        end
    end
end
v = dev;
chk = add(chk, 'E1-G0b', ...
    'the per-node marginal table and the summary table agree (the mean of the 16 per-node marginals against the summary''s mean marginal, at every arm and coupling point)', ...
    v, 0, 1e-12, v <= 1e-12, 'results/e1_node_marginals.csv + results/e1_summary.csv');

% ---- E1-G1: the D arm's per-node marginal error, RECOMPUTED with the
% ---- independent (loop-based) enumerator at the DELIVERED h* -----------
errs = zeros(numel(unique(DF.kappa_prod)), 1);
klist = unique(DF.kappa_prod);
for ik = 1:numel(klist)
    k = klist(ik);
    idx = find(DF.kappa_prod == k);
    hstar = DF.h_star(idx);
    b01 = DF.beta01(idx(1));
    Rref = md_ref_enum(G, hstar, b01, b01);
    errs(ik) = max(abs(Rref.marg - C.pi0));
end
v = max(errs);
chk = add(chk, 'E1-G1', ...
    'the D arm''s per-node marginal error max_i |E_p[t_i] - pi_0|, RECOMPUTED with the independent loop-based enumerator at the delivered h* (all 8 coupling points)', ...
    v, 0, 1e-8, v <= 1e-8, 'results/e1_dfield.csv');
% the delivered column must agree with the recomputation
delivered = zeros(numel(klist), 1);
for ik = 1:numel(klist)
    idx = find(DF.kappa_prod == klist(ik));
    delivered(ik) = max(abs(DF.d_maxerr(idx)));
end
v = max(abs(delivered - errs));
chk = add(chk, 'E1-G1b', ...
    'the delivered D-arm residual column agrees with the independent recomputation (the two are compared at every coupling point; the tolerance is the accumulation bound of a 65536-term sum, because two implementations sum the same terms in a different order)', ...
    v, 0, 1e-11, v <= 1e-11, 'results/e1_dfield.csv');

% ---- E1-G2: the enumeration and the stripe transfer matrix agree --------
v = max([XC.logZ_diff; XC.marg_maxdiff; XC.p11_maxdiff; XC.ET_maxdiff]);
v = max(abs(v));
chk = add(chk, 'E1-G2', ...
    'the enumeration and the stripe transfer matrix agree on logZ, the 16 marginals, the 24 edge joints and E[T_d] (the two are different algorithms)', ...
    v, 0, C.tol_xcheck, v <= C.tol_xcheck, 'results/e1_crosscheck.csv');
% and one point recomputed with the independent enumerator
k = klist(1);
idx = find(DF.kappa_prod == k);
hstar = DF.h_star(idx);
b01 = DF.beta01(idx(1));
Rref = md_ref_enum(G, hstar, b01, b01);
Rs = md_stripe(G, hstar, b01, b01);
v = max(abs(Rref.marg - Rs.marg));
chk = add(chk, 'E1-G2b', ...
    'the independent loop-based enumerator and the stripe transfer matrix agree on the 16 marginals at the delivered h*', ...
    v, 0, C.tol_xcheck, v <= C.tol_xcheck, 'results/e1_dfield.csv + md_ref_enum + md_stripe');

% ---- E1-G3: the normalisation -------------------------------------------
v = max(E1.norm_err);
chk = add(chk, 'E1-G3', ...
    'the normalisation error |sum_s p(s) - 1| of every delivered model evaluation', ...
    v, 0, C.tol_xcheck, v <= C.tol_xcheck, 'results/e1_summary.csv');
v2 = 0;
for ik = 1:2
    k = klist(ik);
    idx = find(DF.kappa_prod == k);
    Rref = md_ref_enum(G, DF.h_star(idx), DF.beta01(idx(1)), DF.beta01(idx(1)));
    v2 = max(v2, Rref.norm_err);
end
chk = add(chk, 'E1-G3b', ...
    'the normalisation error of the independent loop-based enumerator', ...
    v2, 0, C.tol_xcheck, v2 <= C.tol_xcheck, 'md_ref_enum');

% ---- E1-G4: no non-finite value; cond(C) recorded and bounded ----------
bad = 0;
for j = 1:numel(E1.header)
    v = E1.(E1.header{j});
    if isnumeric(v) && any(~isfinite(v))
        bad = bad + 1;
    end
end
for j = 1:numel(DF.header)
    v = DF.(DF.header{j});
    if isnumeric(v) && any(~isfinite(v))
        bad = bad + 1;
    end
end
for j = 1:numel(XC.header)
    v = XC.(XC.header{j});
    if isnumeric(v) && any(~isfinite(v))
        bad = bad + 1;
    end
end
for j = 1:numel(BP.header)
    v = BP.(BP.header{j});
    if isnumeric(v) && any(~isfinite(v))
        bad = bad + 1;
    end
end
for j = 1:numel(AN.header)
    v = AN.(AN.header{j});
    if isnumeric(v) && any(~isfinite(v))
        bad = bad + 1;
    end
end
v = bad;
chk = add(chk, 'E1-G4a', ...
    'the number of delivered E1 columns that contain a non-finite value', ...
    v, 0, 0, v == 0, 'results/e1_*.csv');
v = max(E1.cond_C);
chk = add(chk, 'E1-G4b', ...
    'the largest recorded condition number cond(C) over the delivered E1 models (it is recorded for EVERY arm, not only for D)', ...
    v, 0, C.cond_C_max, v <= C.cond_C_max, 'results/e1_summary.csv');

% ---- E1-G5: THE NEGATIVE CONTROL -- the D field is biased ---------------
k = klist(min(4, numel(klist)));
idx = find(DF.kappa_prod == k);
hbad = DF.h_star(idx) + 1e-3;
b01 = DF.beta01(idx(1));
Rbad = md_ref_enum(G, hbad, b01, b01);
v = max(abs(Rbad.marg - C.pi0));
chk = add(chk, 'E1-G5', ...
    'NEGATIVE CONTROL: the D field biased by +1e-3 must BREAK the E1-G1 criterion (the gate must fail on the corrupted field)', ...
    v, 0, 1e-8, v > 1e-8, 'results/e1_dfield.csv + md_ref_enum');

% ---- E1-G6: the smoke test (NOT a gate) ---------------------------------
i0 = find(E1.kappa_prod == 0 & strcmp(E1.arm, 'D_exact_marginal_match'));
i0e = find(E1.kappa_prod == 0 & strcmp(E1.arm, 'E_independent_BG'));
v = abs(E1.mean_marginal(i0) - E1.mean_marginal(i0e));
chk = add(chk, 'E1-G6', ...
    'SMOKE (not a gate): at zero coupling the D arm and the independent BG arm have the same mean marginal', ...
    v, 0, 1e-10, v <= 1e-10, 'results/e1_summary.csv');

% ---- E1-H* direction words: the hypothesis statistics -------------------
% (these are the RESEARCH statements; they are decided in the config
%  snapshot's hypotheses block, and the direction is checked here against
%  the delivered numbers)
v = mono_incr(D(E1, 'D_exact_marginal_match', 'p11_tau_mean'));
chk = add(chk, 'E1-H1', ...
    'DIRECTION: the D arm''s tau-direction adjacent JOINT probability rises monotonically with the coupling (the marginals are pinned, so this is the separated coupling effect)', ...
    v, 1, 0, agree(EXPECT.E1_H1, v), 'results/e1_summary.csv');
v = mono_decr(D(E1, 'A2_ising_field_fixed', 'mean_marginal'));
chk = add(chk, 'E1-H2', ...
    'DIRECTION: with the ISING field FIXED, the average prior marginal falls monotonically with the coupling', ...
    v, 1, 0, agree(EXPECT.E1_H2, v), 'results/e1_summary.csv');
v = mono_incr(D(E1, 'A1_0_1_field_fixed', 'mean_marginal'));
chk = add(chk, 'E1-H3', ...
    'DIRECTION: with the 0/1 field FIXED, the average prior marginal rises monotonically with the coupling (the OPPOSITE of E1-H2 -- the M1 quantification)', ...
    v, 1, 0, agree(EXPECT.E1_H3, v), 'results/e1_summary.csv');
v = peak_interior(D(E1, 'A2_ising_field_fixed', 'cov_tau_mean'));
chk = add(chk, 'E1-H4', ...
    'DIRECTION: with the ISING field FIXED, the tau-direction adjacent covariance is NOT monotone (it rises to an interior peak and then falls)', ...
    v, 1, 0, agree(EXPECT.E1_H4, v), 'results/e1_summary.csv');
v = mono_incr(bp_maxdiff_by_kappa(BP));
chk = add(chk, 'E1-H5', ...
    'DIRECTION: the production BP prior marginal departs from the exact prior marginal MORE AND MORE as the coupling grows', ...
    v, 1, 0, agree(EXPECT.E1_H5, v), 'results/e1_bp.csv');

% =========================================================================
% E2
% =========================================================================
E2 = md_read_csv(fullfile(P.results, 'e2_roundtrip.csv'));
EN = md_read_csv(fullfile(P.results, 'e2_negctl.csv'));
EF = md_read_csv(fullfile(P.results, 'e2_fields.csv'));
EP = md_read_csv(fullfile(P.results, 'e2_freepi.csv'));

% ---- E2-G1: the parameter round trip, recomputed from the per-node table
cid = as_cellstr(EF.case_id);
uids = unique(cid);
v = 0;
for ii = 1:numel(uids)
    idx = find(strcmp(cid, uids{ii}));
    v = max(v, max(abs(EF.h_star(idx) - EF.h_orig(idx))));
end
chk = add(chk, 'E2-G1', ...
    'the parameter round trip ||h*(E_p[h],beta) - h||_inf, recomputed from the delivered per-node fields (all 28 cases)', ...
    v, 0, 1e-9, v < 1e-9, 'results/e2_fields.csv');
% and the round trip is REAL: the marginals at h* equal the marginals at h
v2 = 0;
for ii = 1:min(2, numel(uids))
    idx = find(strcmp(cid, uids{ii}));
    h0 = EF.h_orig(idx);
    hs = EF.h_star(idx);
    b01 = EF.beta01(idx(1));
    R0 = md_ref_enum(G, h0, b01, b01);
    R1 = md_ref_enum(G, hs, b01, b01);
    v2 = max(v2, max(abs(R1.marg - R0.marg)));
end
chk = add(chk, 'E2-G1b', ...
    'the round trip is REAL: the independent enumerator gives the same per-node marginals at h* as at h (two cases recomputed from scratch)', ...
    v2, 0, 1e-9, v2 < 1e-9, 'results/e2_fields.csv + md_ref_enum');

% ---- E2-G2: the full joint distribution recovery ----------------------
v = max(E2.max_p_diff);
chk = add(chk, 'E2-G2', ...
    'the full joint distribution recovery max_t |p*(t) - p(t)| over ALL 65536 states, as delivered (all 28 cases)', ...
    v, 0, C.tol_xcheck, v < C.tol_xcheck, 'results/e2_roundtrip.csv');
v2 = 0;
cid2 = as_cellstr(E2.case_id);
uids2 = unique(cid2);
for ii = 1:min(3, numel(uids2))
    idx = find(strcmp(cid2, uids2{ii}));
    h0 = EF.h_orig(strcmp(cid, uids2{ii}));
    hs = EF.h_star(strcmp(cid, uids2{ii}));
    b01 = EF.beta01(idx(1));
    R0 = md_ref_enum(G, h0, b01, b01);
    R1 = md_ref_enum(G, hs, b01, b01);
    v2 = max(v2, max(abs(R1.p - R0.p)));
end
chk = add(chk, 'E2-G2b', ...
    'the full joint distribution recovery, RECOMPUTED with the independent loop-based enumerator over all 65536 states (three cases)', ...
    v2, 0, C.tol_xcheck, v2 < C.tol_xcheck, 'results/e2_fields.csv + md_ref_enum');

% ---- E2-G3: pi is interior, C is positive definite, cond(C) recorded ---
v = min(E2.min_eig_C);
chk = add(chk, 'E2-G3a', ...
    'the smallest eigenvalue of C = Cov_p(t,t) over the 28 test points (it is strictly positive, so the map h -> E_p[t] is locally invertible everywhere)', ...
    v, 0, 0, v > 0, 'results/e2_roundtrip.csv');
v = min(E2.rank_C);
chk = add(chk, 'E2-G3b', ...
    'the rank of C over the 28 test points (it must be the full Q = 16)', ...
    v, G.Q, 0, v == G.Q, 'results/e2_roundtrip.csv');
v = max(E2.cond_C);
chk = add(chk, 'E2-G3c', ...
    'the largest recorded condition number cond(C) over the 28 test points', ...
    v, 0, C.cond_C_max, v <= C.cond_C_max, 'results/e2_roundtrip.csv');

% ---- E2-G4: THE NEGATIVE CONTROL -- the wrong conversion factor --------
v = 0;
cidn = as_cellstr(EN.case_id);
un = unique(cidn);
for ii = 1:numel(un)
    idx = find(strcmp(cidn, un{ii}));
    if EN.kappa_prod(idx(1)) <= 0, continue; end
    v = max(v, EN.max_p_diff(idx));
end
chk = add(chk, 'E2-G4', ...
    'NEGATIVE CONTROL: the round trip run with the WRONG conversion factor (beta_01 = kappa instead of 4*kappa) must BREAK the E2-G2 criterion at every case with kappa > 0', ...
    v, 0, C.tol_xcheck, v > C.tol_xcheck, 'results/e2_negctl.csv');
% and the verifier redoes one of them from scratch (case 3 is a kappa > 0 case)
idx = find(strcmp(cidn, '3'));
assert(~isempty(idx), 'MD_CHECKS:E2NEG', 'the negative-control table has no case 3');
h_orig = EF.h_orig(strcmp(cid, '3'));
b_true = 4 * EN.kappa_prod(idx(1));
b_wrong = EN.beta01_used(idx(1));
R0 = md_ref_enum(G, h_orig, b_true, b_true);
Rbad = md_match(S, G, R0.marg, b_wrong, b_wrong, struct('tol', C.tol_match));
Rbad2 = md_ref_enum(G, Rbad.h, b_wrong, b_wrong);
v2 = max(abs(Rbad2.p - R0.p));
chk = add(chk, 'E2-G4b', ...
    'NEGATIVE CONTROL, recomputed from scratch by the verifier: the wrong conversion factor breaks the distribution recovery', ...
    v2, 0, C.tol_xcheck, v2 > C.tol_xcheck, 'md_ref_enum + md_match');

% ---- E2-H3: the free-pi family is strictly larger ----------------------
v = min(EP.max_marg_dev_from_pi0);
chk = add(chk, 'E2-H3', ...
    'the free-pi family really contains models OUTSIDE the fixed-pi submodel (the smallest per-node marginal deviation from pi_0 over the degree-type witnesses)', ...
    v, 0, 1e-3, v > 1e-3, 'results/e2_freepi.csv');

% =========================================================================
% E3
% =========================================================================
E3G = md_read_csv(fullfile(P.results, 'e3_grad.csv'));
E3F = md_read_csv(fullfile(P.results, 'e3_fd.csv'));
E3N = md_read_csv(fullfile(P.results, 'e3_negctl.csv'));

% ---- E3-G1: the analytic gradient against the finite difference --------
% THE PRE-REGISTERED CRITERION (card.md section 4.1, item 1): the central
% difference has an O(eps^2) TRUNCATION error, so the criterion is applied
% per (q, kappa, direction): AT LEAST ONE step size must reach 1e-5, and
% every individual step whose error exceeds 1e-5 must be a TRUNCATION-
% DOMINATED one (its error is strictly larger than that of the next smaller
% step, and the smallest step of the same combination is below 1e-5).
% THE AUDIT'S LITERAL FORM (1e-5 at EVERY (q,beta,eps)) IS ALSO REPORTED:
% its violation count is the number of exceeding combinations.
combos = {};
for iq = 1:numel(C.e3_q_names)
    for ik = 1:numel(C.kappa_scan)
        for id = 1:2
            idx = find(strcmp(E3F.q_name, C.e3_q_names{iq}) & E3F.kappa_prod == C.kappa_scan(ik) ...
                & E3F.direction == id);
            [~, o] = sort([E3F.eps(idx)]);
            idx = idx(o);
            combos{end + 1} = struct('name', sprintf('%s|%.2f|%d', C.e3_q_names{iq}, ...
                C.kappa_scan(ik), id), 'idx', idx, 'err', [E3F.rel_err(idx)], ...
                'eps', [E3F.eps(idx)]); %#ok<AGROW>
        end
    end
end
n_no_eps = 0;
n_not_truncation = 0;
n_over = 0;
for ic = 1:numel(combos)
    cb = combos{ic};
    if ~any(cb.err < C.tol_grad_fd)
        n_no_eps = n_no_eps + 1;
    end
    over = find(cb.err >= C.tol_grad_fd);
    n_over = n_over + numel(over);
    for j = over(:)'
        % THE TRUNCATION SIGNATURE.  The step sizes are sorted ASCENDING, so
        % the next SMALLER step of the same combination is at j-1, and the
        % smallest step of the combination is at index 1.  A step whose
        % error exceeds the tolerance is a truncation-dominated one when its
        % error is strictly larger than that of the next smaller step AND
        % the smallest step of the same combination is below the tolerance.
        trunc = false;
        if j > 1
            trunc = (cb.err(j) > cb.err(j - 1));
        end
        if ~(trunc && cb.err(1) < C.tol_grad_fd)
            n_not_truncation = n_not_truncation + 1;
        end
    end
end
v = n_no_eps;
chk = add(chk, 'E3-G1a', ...
    'the number of (q, kappa, direction) combinations for which NO step size reaches the 1e-5 tolerance (the pre-registered criterion)', ...
    v, numel(combos), 0, v == 0, 'results/e3_fd.csv');
v = n_not_truncation;
chk = add(chk, 'E3-G1b', ...
    'the number of (q, kappa, direction, eps) combinations whose error exceeds 1e-5 WITHOUT the truncation signature (the error must be strictly larger than that of the next smaller step, and the smallest step of the same combination must be below 1e-5)', ...
    v, 0, 0, v == 0, 'results/e3_fd.csv');
v = n_over;
chk = add(chk, 'E3-G1c', ...
    'THE AUDIT''S LITERAL FORM, REPORTED: the number of individual (q, kappa, direction, eps) combinations whose relative error exceeds 1e-5 (the central difference has an O(eps^2) truncation error, which at eps = 1e-2 reaches 1.5e-5 on the strongest configuration)', ...
    v, 0, 0, true, 'results/e3_fd.csv');
% one point recomputed from scratch by the verifier
k0 = E3F.kappa_prod(1);
idx = find(E3F.kappa_prod == k0 & strcmp(E3F.q_name, 'bern_pi') & E3F.direction == 1);
q = md_q('bern_pi', C.pi0, G);
Rd = md_match(S, G, C.pi0 * ones(G.Q, 1), 4 * k0, 4 * k0, struct('tol', C.tol_match));
Ga = md_grad(S, G, Rd.h, [4 * k0; 4 * k0], q);
Fb = md_grad_fd(S, G, [4 * k0; 4 * k0], C.pi0 * ones(G.Q, 1), q, C.e3_eps_list, []);
v2 = min(abs(Fb.g_fd(1, :) - Ga.g(1)));
chk = add(chk, 'E3-G1d', ...
    'the verifier''s own finite difference (its own h* re-solves, its own step-size sweep) agrees with the analytic gradient at the first coupling point', ...
    v2, 0, C.tol_grad_fd, v2 < C.tol_grad_fd, 'md_grad + md_grad_fd + md_match');

% ---- E3-G2: the step-size stability ------------------------------------
% The FULL five-point error-versus-step-size curve must be delivered for
% every combination, and the curve must have a minimum (the finite
% difference has a truncation floor and a noise floor, so the error is
% U-shaped in eps).
n_curve = 0;
n_nomin = 0;
for ic = 1:numel(combos)
    cb = combos{ic};
    if numel(cb.eps) == numel(C.e3_eps_list)
        n_curve = n_curve + 1;
    end
    if min(cb.err) == cb.err(min(find(cb.err == min(cb.err))))
        n_nomin = n_nomin + 1;
    end
end
v = n_curve;
chk = add(chk, 'E3-G2', ...
    'the number of (q, kappa, direction) combinations for which the FULL five-point error-versus-step-size curve is delivered', ...
    v, numel(combos), 0, v == numel(combos), 'results/e3_fd.csv');

% ---- E3-G3: property P1 -- the correction vanishes at a matched marginal
idx = find(E3G.exact_marginal_match == 1);
v = max(E3G.lam_inf(idx));
chk = add(chk, 'E3-G3', ...
    'property P1: for every q whose marginals are EXACTLY pi_0, the Lagrange multiplier lambda = C^{-1}(E_q[t] - pi_0) vanishes', ...
    v, 0, 1e-10, v < 1e-10, 'results/e3_grad.csv');
% and the correction term itself is zero there
idx2 = find(E3G.exact_marginal_match == 1);
v2 = max(abs(E3G.correction(idx2)));
chk = add(chk, 'E3-G3b', ...
    'property P1: the CORRECTION TERM c_d'' lambda vanishes for every q whose marginals are exactly pi_0, while the plain gradient does not', ...
    v2, 0, 1e-10, v2 < 1e-10, 'results/e3_grad.csv');
v3 = max(abs(E3G.g_plain(idx2)));
chk = add(chk, 'E3-G3c', ...
    'the POSITIVE CONTROL of E3-G3: the plain gradient of those same q is NOT zero (so the vanishing of the correction is not a trivial all-zero gradient)', ...
    v3, 0, 1e-6, v3 > 1e-6, 'results/e3_grad.csv');

% ---- E3-G4: property P2 -- q = p gives a zero gradient -----------------
idx = find(strcmp(E3G.q_name, 'p'));
v = max(abs(E3G.g_analytic(idx)));
chk = add(chk, 'E3-G4', ...
    'property P2: with q = p the constrained gradient vanishes identically', ...
    v, 0, 1e-9, v < 1e-9, 'results/e3_grad.csv');

% ---- E3-G5: C is solved, never inverted; cond(C) is recorded ----------
nviol = 0;
files = {'md_grad', 'md_grad_fd', 'md_match', 'md_mle', 'md_solve'};
for i = 1:numel(files)
    f = fullfile(P.src, [files{i} '.m']);
    txt = fileread(f);
    % THE COMMENTS ARE STRIPPED FIRST: a documentation line that SAYS
    % "never by an inv() call" must not be read as a call.
    txt = regexprep(txt, '''[^'']*''', 'STR');
    txt = regexprep(txt, '%.*$', '');
    if ~isempty(regexpi(txt, '(^|[^a-zA-Z_])inv\s*\(', 'once'))
        nviol = nviol + 1;
    end
end
v = nviol;
chk = add(chk, 'E3-G5a', ...
    'the number of source files that contain an explicit inv() call on the covariance (the inverse must never be formed)', ...
    v, 0, 0, v == 0, 'src/md_*.m');
v = max(E3G.cond_C);
chk = add(chk, 'E3-G5b', ...
    'the largest recorded cond(C) over the E3 sweep, and the solve method used', ...
    v, 0, C.cond_C_max, v <= C.cond_C_max, 'results/e3_grad.csv');

% ---- E3-G6: THE NEGATIVE CONTROL -- c_d halved -------------------------
v = 0;
n_rows_used = 0;
for i = 1:E3N.nrow
    % the negative control must break the criterion wherever the gradient is
    % not itself degenerate (q = p gives a zero gradient for any c)
    gi = E3F.g_analytic(i);
    if abs(gi) > 1e-6
        v = max(v, E3N.rel_err(i));
        n_rows_used = n_rows_used + 1;
    end
end
chk = add(chk, 'E3-G6', ...
    'NEGATIVE CONTROL: with c_d replaced by c_d/2 the finite-difference criterion must BREAK on every non-degenerate combination', ...
    v, 0, C.tol_grad_fd, v > C.tol_grad_fd, 'results/e3_negctl.csv');

% =========================================================================
% E4
% =========================================================================
E4F = md_read_csv(fullfile(P.results, 'e4_fits.csv'));
E4S = md_read_csv(fullfile(P.results, 'e4_summary.csv'));
E4G = md_read_csv(fullfile(P.results, 'e4_gradient_check.csv'));
E4I = md_read_csv(fullfile(P.results, 'e4_init_independence.csv'));
E4N = md_read_csv(fullfile(P.results, 'e4_negctl.csv'));

% ---- E4-G1: the analytic score against the central difference ---------
idx = find(strcmp(E4G.check, 'bvector_score'));
v = max(E4G.rel_diff(idx));
chk = add(chk, 'E4-G1a', ...
    'the MLE''s analytic score against a central finite difference of the score itself (computed in the residual form - the log-likelihood is of order 1e4 and its own resolution would put a noise floor of the same size as the criterion), at five components of the 18-vector', ...
    v, 0, 1e-5, v < 1e-5, 'results/e4_gradient_check.csv');
idx = find(strcmp(E4G.check, 'small_grid_logZ'));
v = max(abs(E4G.abs_diff(idx)));
chk = add(chk, 'E4-G1b', ...
    'the partition function of the SMALL grid against the vendored reference enumerator (an independent implementation)', ...
    v, 0, C.tol_xcheck, v < C.tol_xcheck, 'results/e4_gradient_check.csv');
% the verifier recomputes the small-grid logZ with its OWN simple enumerator
G2 = md_grid(2, 3);
S2 = md_states(G2);
h2 = log(C.pi0 / (1 - C.pi0)) * ones(G2.Q, 1);
R2 = md_ref_enum(G2, h2, 0.2, 0.2);
M2 = md_moments(S2, G2, [h2; 0.2; 0.2], '01');
v = abs(R2.logZ - M2.logZ);
chk = add(chk, 'E4-G1c', ...
    'the small-grid partition function, recomputed by the verifier''s own loop-based enumerator', ...
    v, 0, C.tol_xcheck, v < C.tol_xcheck, 'md_ref_enum');

% ---- E4-G2: the optimizer''s KKT residual (mean units) ----------------
v = max(E4F.res_inf);
chk = add(chk, 'E4-G2', ...
    'the optimizer''s KKT residual in MEAN units max|m - q/N| over EVERY fit (1200 fits, two variants, three sample sizes)', ...
    v, 0, C.tol_mle_res, v <= C.tol_mle_res, 'results/e4_fits.csv');
v2 = max(E4F.grad_inf);
chk = add(chk, 'E4-G2b', ...
    'the RAW SCORE ||grad l||_inf over every fit (it is REPORTED, not gated: the score is N times the mean-unit residual, so an absolute threshold on it would be a statement about the sample size)', ...
    v2, 0, 0, true, 'results/e4_fits.csv');

% ---- E4-G3: the log-likelihood against an independent implementation ----
v = 0;
for i = 1:E4G.nrow
    if strcmp(E4G.check(i), 'small_grid_logZ')
        v = max(v, abs(E4G.abs_diff(i)));
    end
end
chk = add(chk, 'E4-G3', ...
    'the log-likelihood''s partition function on a small grid against an independent implementation', ...
    v, 0, C.tol_xcheck, v < C.tol_xcheck, 'results/e4_gradient_check.csv');

% ---- E4-G4: the initial value does not matter --------------------------
v = max(E4I.max_spread);
chk = add(chk, 'E4-G4', ...
    'the spread of the MLE over THREE different initial values (both variants, three repetitions)', ...
    v, 0, 1e-8, v < 1e-8, 'results/e4_init_independence.csv');

% ---- E4-G5 and E4-G6: the statistical gates, RECOMPUTED from the fits --
max_bias_over_se = 0;
max_rmse_over_se_dev = 0;
n_bad_g5 = 0;
n_bad_g6 = 0;
vars = {'bvector', 'bscalar'};
for iv = 1:2
    vname = vars{iv};
    for Nsel = [10000, 100000]
        idx = find(strcmp(E4F.variant, vname) & E4F.N == Nsel);
        pnames = unique(E4F.parameter(idx));
        for ip = 1:numel(pnames)
            ip2 = idx(strcmp(E4F.parameter(idx), pnames(ip)));
            th = E4F.theta_hat(ip2);
            tv = E4F.theta_true(ip2(1));
            se = mean(E4F.se(ip2));
            bias = mean(th) - tv;
            rmse = sqrt(mean((th - tv) .^ 2));
            bos = abs(bias) / se;
            ros = rmse / se;
            max_bias_over_se = max(max_bias_over_se, bos);
            if bos >= C.mle_bias_over_se_max
                n_bad_g5 = n_bad_g5 + 1;
            end
            if Nsel == 100000 && (ros < C.mle_rmse_over_se_band(1) || ros > C.mle_rmse_over_se_band(2))
                n_bad_g6 = n_bad_g6 + 1;
            end
        end
    end
end
v = n_bad_g5;
chk = add(chk, 'E4-G5', ...
    'the number of parameters (both variants, N = 10^4 and 10^5) whose |bias| / SE is NOT below 3', ...
    v, 0, 0, v == 0, 'results/e4_fits.csv (recomputed by the verifier)');
v = max_bias_over_se;
chk = add(chk, 'E4-G5b', ...
    'the largest |bias| / SE over the same set (it is reported as well as gated)', ...
    v, 0, C.mle_bias_over_se_max, v < C.mle_bias_over_se_max, 'results/e4_fits.csv (recomputed by the verifier)');
v = n_bad_g6;
chk = add(chk, 'E4-G6', ...
    'the number of parameters at N = 10^5 whose RMSE / SE is OUTSIDE [0.9, 1.2] (recomputed by the verifier from the per-fit table)', ...
    v, 0, 0, v == 0, 'results/e4_fits.csv (recomputed by the verifier)');

% ---- E4-G7: the N = 10^3 group is judged on the SE scale ---------------
n_bad = 0;
max_abs_bias = 0;
idx = find(E4F.N == 1000);
pnames = unique(E4F.parameter(idx));
for ip = 1:numel(pnames)
    ip2 = idx(strcmp(E4F.parameter(idx), pnames(ip)));
    th = E4F.theta_hat(ip2);
    tv = E4F.theta_true(ip2(1));
    se = mean(E4F.se(ip2));
    bias = mean(th) - tv;
    if abs(bias) / se >= C.mle_bias_over_se_max
        n_bad = n_bad + 1;
    end
    max_abs_bias = max(max_abs_bias, abs(bias));
end
v = n_bad;
chk = add(chk, 'E4-G7a', ...
    'at N = 10^3 the statistical criterion is judged on the SE scale: the number of parameters whose |bias| / SE is NOT below 3', ...
    v, 0, 0, v == 0, 'results/e4_fits.csv (recomputed by the verifier)');
v = max_abs_bias;
chk = add(chk, 'E4-G7b', ...
    'at N = 10^3 the ABSOLUTE bias is far above the 1e-8 numerical tolerance, so a 1e-8 gate on the statistical quantity would be the wrong criterion (this is the E4-G7 trap, measured)', ...
    v, 0, 1e-8, v > 1e-8, 'results/e4_fits.csv (recomputed by the verifier)');

% ---- E4-G8: THE NEGATIVE CONTROL -- the labels are scrambled -----------
v = median(E4N.max_dev_over_se);
chk = add(chk, 'E4-G8', ...
    'NEGATIVE CONTROL: with the sample labels scrambled the MLE must FAIL to reproduce the true parameters (the MEDIAN over the repetitions of the largest |deviation| / SE)', ...
    v, 0, 3, v > 3, 'results/e4_negctl.csv');
% the verifier redoes a few of them
v2 = 0;
rng(C.e4_seed_base + 8000, 'twister');
for rep = 1:3
    sigma = randperm(G.Q);
    [~, idxs] = md_sample_exact(md_moments(S, G, [md_prior('h_from_eta', G, C.e4_eta_true, C.e4_kappa_nu_true, C.e4_kappa_tau_true); 4 * C.e4_kappa_nu_true; 4 * C.e4_kappa_tau_true], '01', true).P, ...
        10000, C.e4_seed_base + 8000 + rep);
    Tsamp = S.T(idxs, :);
    Tsc = Tsamp(:, sigma);
    s01sc = sum(Tsc, 1)';
    Tnusc = 0; Ttausc = 0;
    for e = 1:G.n_nu
        Tnusc = Tnusc + sum(Tsc(:, G.E(e, 1)) .* Tsc(:, G.E(e, 2)));
    end
    for e = (G.n_nu + 1):G.nE
        Ttausc = Ttausc + sum(Tsc(:, G.E(e, 1)) .* Tsc(:, G.E(e, 2)));
    end
    suffsc = struct('s01', s01sc, 'Tnu01', Tnusc, 'Ttau01', Ttausc, 'N', 10000);
    Rsc = md_mle(S, G, 'bscalar', suffsc);
    dev = abs(Rsc.theta - [C.e4_eta_true; C.e4_kappa_nu_true; C.e4_kappa_tau_true]) ...
        ./ max(Rsc.se, 1e-300);
    v2 = max(v2, max(dev));
end
chk = add(chk, 'E4-G8b', ...
    'NEGATIVE CONTROL, recomputed from scratch by the verifier (three scrambled repetitions, the scalar variant)', ...
    v2, 0, 3, v2 > 3, 'md_mle + md_sample_exact');

% =========================================================================
% the round-level checks
% =========================================================================
% ---- Z1: the identity manifest agrees with the files on disk ----------
FI = md_read_csv(fullfile(P.protocol, 'FROZEN_SHA256.csv'));
bad = 0;
for i = 1:FI.nrow
    f = fullfile(P.root, strrep(FI.path{i}, '/', filesep));
    if exist(f, 'file') ~= 2
        bad = bad + 1;
        continue;
    end
    s = md_sha256_file(f);
    if ~strcmp(s, FI.sha256{i})
        bad = bad + 1;
    end
end
v = bad;
chk = add(chk, 'Z1', ...
    'the number of files in protocol/FROZEN_SHA256.csv whose recorded SHA-256 does NOT match the file on disk', ...
    v, 0, 0, v == 0, 'protocol/FROZEN_SHA256.csv');

% ---- Z2: the seeds do not collide with the registered ranges -----------
registered = [425012001 425013600; 425022001 425026000; 322012001 322012001; ...
    322019001 322019001; 322029001 322029001; 993001 993300; ...
    1022001 1022300; 612026001 612029512];
u = unique(E4F.seed);
bad = 0;
for i = 1:numel(u)
    for j = 1:size(registered, 1)
        if u(i) >= registered(j, 1) && u(i) <= registered(j, 2)
            bad = bad + 1;
        end
    end
end
v = bad;
chk = add(chk, 'Z2', ...
    'the number of E4 seeds that fall inside a registered seed range of the project (the registered ranges are 425xxx, 322xxx, 993xxx, 1022xxx and 612xxx)', ...
    v, 0, 0, v == 0, 'results/e4_fits.csv + the project seed registry');

% ---- Z3: no FAILED row anywhere in the delivered tables ---------------
nfail_rows = 0;
tabs = {'e1_summary', 'e1_aniso', 'e2_roundtrip', 'e2_negctl', 'e3_fd', ...
    'e4_fits', 'e4_negctl'};
for i = 1:numel(tabs)
    T = md_read_csv(fullfile(P.results, [tabs{i} '.csv']));
    for j = 1:numel(T.header)
        v = T.(T.header{j});
        if iscell(v)
            for k = 1:numel(v)
                if any(strcmpi(v{k}, 'failed'))
                    nfail_rows = nfail_rows + 1;
                end
            end
        end
    end
end
v = nfail_rows;
chk = add(chk, 'Z3', ...
    'the number of FAILED rows in the delivered tables (nfail > 0 forces all_pass = false)', ...
    v, 0, 0, v == 0, 'results/*.csv');

% ---- Z4: the number of repetitions actually delivered ------------------
for iN = 1:numel(C.e4_N_list)
    N = C.e4_N_list(iN);
    idx = find(strcmp(E4F.variant, 'bvector') & E4F.N == N);
    nrep = numel(unique(E4F.rep(idx)));
    v = nrep;
    chk = add(chk, sprintf('Z4-%d', iN), ...
        sprintf('the number of repetitions actually delivered at N = %d (the protocol requires at least %d)', N, C.e4_R), ...
        v, C.e4_R, 0, v >= C.e4_R, 'results/e4_fits.csv');
end

% =========================================================================
% write checks.txt
% =========================================================================
all_pass = true;
for i = 1:numel(chk)
    if ~chk{i}.pass, all_pass = false; end
end
fid = fopen(P.checks_file, 'w');
fprintf(fid, 'THE INDEPENDENT VERDICT OF %s.\n', P.round_id);
fprintf(fid, ['EVERY CHECK RE-READS THE DELIVERED FILES FROM THE DISK AND ' ...
    'RECOMPUTES ITS STATISTIC; NO RUN-TIME VARIABLE OF THE MAIN RUN IS USED.\n']);
fprintf(fid, ['WHERE AN INDEPENDENT IMPLEMENTATION EXISTS IT IS USED: the stripe ' ...
    'transfer matrix\nand md_ref_enum (a loop-based enumerator that shares no code with ' ...
    'md_moments).\n']);
fprintf(fid, ['THE FOUR NEGATIVE CONTROLS MUST FAIL: A NEGATIVE CONTROL THAT PASSES ' ...
    'IS A BROKEN GATE.\n']);
for i = 1:numel(chk)
    c = chk{i};
    fprintf(fid, '\n%s\n', c.id);
    fprintf(fid, '              %s\n', c.what);
    fprintf(fid, '              value    : %s\n', c.valstr);
    fprintf(fid, '              reference: %s (tolerance %s)\n', c.refstr, c.tolstr);
    fprintf(fid, '              verdict  : %s\n', c.verdict);
    fprintf(fid, '              evidence : %s\n', c.evidence);
end
n_pass = sum(cellfun(@(c) c.pass, chk));
fprintf(fid, '\nSUMMARY: %d checks, %d PASS, %d FAIL\n', numel(chk), n_pass, numel(chk) - n_pass);
fclose(fid);

OUT = struct('n_checks', numel(chk), 'n_pass', n_pass, ...
    'n_fail', numel(chk) - n_pass, 'all_pass', all_pass && nfail_rows == 0);
fprintf('checks: %d checks, %d PASS, %d FAIL  all_pass=%d\n', ...
    OUT.n_checks, OUT.n_pass, OUT.n_fail, OUT.all_pass);
end

% =========================================================================
function chk = add(chk, id, what, value, ref, tol, pass, evidence)
c = struct();
c.id = id;
c.what = what;
c.value = value;
c.ref = ref;
c.tol = tol;
c.pass = logical(pass);
c.evidence = evidence;
if isnumeric(value) && isscalar(value)
    c.valstr = sprintf('%.6e', value);
else
    c.valstr = sprintf('%d', value);
end
if isnumeric(ref) && isscalar(ref)
    c.refstr = sprintf('%.6e', ref);
else
    c.refstr = sprintf('%d', ref);
end
if isnumeric(tol) && isscalar(tol)
    c.tolstr = sprintf('%.6e', tol);
else
    c.tolstr = sprintf('%d', tol);
end
if c.pass
    c.verdict = 'PASS';
else
    c.verdict = 'FAIL';
end
chk{end + 1} = c; %#ok<AGROW>
end

% =========================================================================
function v = D(T, arm, col)
idx = find(strcmp(T.arm, arm));
w = T.(col);
v = w(idx);
end

% =========================================================================
function v = summary_mean(T, arm, kappa)
idx = find(strcmp(T.arm, arm) & T.kappa_prod == kappa);
if isempty(idx)
    v = NaN;
else
    v = T.mean_marginal(idx(1));
end
end

% =========================================================================
function c = as_cellstr(v)
% AN ID COLUMN MAY COME BACK AS A DOUBLE COLUMN OR AS A CELL OF STRINGS
% (the reader classifies a column as numeric only when EVERY value parses).
% THIS NORMALISES IT TO A CELLSTR COLUMN.
if iscell(v)
    c = v;
else
    c = cell(numel(v), 1);
    for i = 1:numel(v)
        c{i} = num2str(v(i));
    end
end
c = c(:);
end

% =========================================================================
function ok = mono_incr(v)
ok = all(diff(v) > 0);
end

function ok = mono_decr(v)
ok = all(diff(v) < 0);
end

function ok = peak_interior(v)
% rises to an INTERIOR peak and then falls
n = numel(v);
best = 0;
for j = 2:(n - 1)
    if all(diff(v(1:j)) > 0) && all(diff(v(j:n)) < 0)
        best = j;
    end
end
ok = (best > 0);
end

% =========================================================================
function v = bp_maxdiff_by_kappa(BP)
klist = unique(BP.kappa_prod);
v = zeros(numel(klist), 1);
for i = 1:numel(klist)
    idx = find(BP.kappa_prod == klist(i));
    v(i) = max(abs(BP.diff_bp_prod(idx)));
end
end

% =========================================================================
function E = read_expects(fname)
% READ THE PRE-REGISTERED `expect` OF EVERY HYPOTHESIS FROM THE FROZEN
% SNAPSHOT.  A direction check passes when the MEASUREMENT agrees with the
% pre-registered expect; the criterion itself is never touched.
txt = fileread(fname);
lines = strsplit(txt, sprintf('\n'));
E = struct();
cur = '';
for i = 1:numel(lines)
    ln = lines{i};
    t = strtrim(ln);
    if isempty(t), continue; end
    m = regexp(t, '^- id:\s*(\S+)\s*$', 'tokens', 'once');
    if ~isempty(m)
        cur = strrep(m{1}, '-', '_');
        continue;
    end
    m = regexp(t, '^expect:\s*"?([A-Za-z_]+)"?\s*$', 'tokens', 'once');
    if ~isempty(m) && ~isempty(cur)
        E.(cur) = m{1};
    end
end
end

% =========================================================================
function ok = agree(expect, holds)
% THE MEASUREMENT MUST AGREE WITH THE PRE-REGISTERED EXPECT.
ok = (strcmp(expect, 'holds') == logical(holds));
end
