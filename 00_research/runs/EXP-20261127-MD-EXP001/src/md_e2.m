function OUT = md_e2(C, G, S)
%MD_E2  The parameter map and the full-distribution recovery (E2).
%
% THE QUESTION: is (h, beta) -> (pi, beta) a BIJECTION, and is D only a
% reparameterisation?
%
% FOR EVERY TEST POINT (h, beta):
%     pi      = E_p[t]                     (exact, over all 65536 states)
%     h*      = the solution of E_{p(h*,beta)}[t] = pi   (the D solver)
% and then TWO comparisons:
%     the PARAMETER round trip   ||h* - h||_inf
%     the DISTRIBUTION round trip, over ALL 65536 states:
%         max_t |p*(t) - p(t)|   and   max_t |log p*(t) - log p(t)|
%
% THE TWO PARAMETERISATIONS MUST BE STATED SEPARATELY (the audit's M3 / E2):
%   FREE pi  : pi is a free 16-vector; (h, beta) and (pi, beta) are two
%              COORDINATES OF THE SAME DISTRIBUTION FAMILY.  The round trip
%              therefore reproduces the distribution EXACTLY, and this is a
%              NOVELTY-FREE reparameterisation (E2-H2).
%   FIXED pi : pi is PINNED to pi_0; then h is no longer free, the family
%              has 2 free parameters (beta_nu, beta_tau) instead of 18, and
%              it is a STRICTLY SMALLER submodel (E2-H3).
%
% THE NEGATIVE CONTROL (E2-G4): the same round trip run with the WRONG
% conversion factor (beta_01 = kappa instead of 4*kappa) MUST FAIL.

rt_rows = {};
nc_rows = {};
free_rows = {};
field_rows = {};
n_fail = 0;

% ---- the test points ------------------------------------------------------
cases = {};
for ih = 1:numel(C.e2_uniform_fields)
    for ik = 1:numel(C.e2_uniform_kappas)
        cases{end + 1} = struct('type', 'uniform', ...
            'h', C.e2_uniform_fields(ih) * ones(G.Q, 1), ...
            'kappa', C.e2_uniform_kappas(ik)); %#ok<AGROW>
    end
end
for ih = 1:size(C.e2_degree_fields, 1)
    for ik = 1:numel(C.e2_degree_kappas)
        h = C.e2_degree_fields(ih, 1) * ones(G.Q, 1) ...
            + C.e2_degree_fields(ih, 2) * (G.deg - 3);
        cases{end + 1} = struct('type', 'degree_type', 'h', h, ...
            'kappa', C.e2_degree_kappas(ik)); %#ok<AGROW>
    end
end

for ic = 1:numel(cases)
    cs = cases{ic};
    h = cs.h;
    kap = cs.kappa;
    b01 = 4 * kap;
    b = [b01; b01];

    M0 = md_moments(S, G, [h; b], '01', true);
    pi = M0.marg;

    R = md_match(S, G, pi, b01, b01, struct('tol', C.tol_match));
    if ~R.converged, n_fail = n_fail + 1; end
    M1 = md_moments(S, G, [R.h; b], '01', true);

    dh = max(abs(R.h - h));
    dp = max(abs(M1.P - M0.P));
    lp0 = log(M0.P);
    lp1 = log(M1.P);
    dlp = max(abs(lp1 - lp0));
    dmarg = max(abs(M1.marg - pi));

    % the local invertibility certificate: C = Cov_p(t,t) must be positive
    % definite, and the map h -> E_p[t] has Jacobian C.
    ev = sort(eig(M0.C));
    min_ev = ev(1);
    rk = rank(M0.C);

    rt_rows{end + 1} = {ic, cs.type, kap, b01, dh, dp, dlp, dmarg, ...
        min_ev, rk, cond(M0.C), R.iter, R.stop_rule, ...
        ternary(R.converged, 'ok', 'FAILED')}; %#ok<AGROW>

    % ---- the fields, delivered so that the verifier can recompute the
    % ---- distribution difference with an INDEPENDENT enumerator ---------
    for iq = 1:G.Q
        field_rows{end + 1} = {ic, cs.type, kap, b01, iq, G.deg(iq), h(iq), ...
            R.h(iq), pi(iq), M1.marg(iq)}; %#ok<AGROW>
    end

    % ---- the NEGATIVE CONTROL: the wrong conversion factor ---------------
    % The truth is generated with beta_01 = 4*kappa (the production
    % convention).  The round trip is then run with beta_01 = kappa, which
    % is the factor the P0 audit identified as the M2 error.
    Rbad = md_match(S, G, pi, kap, kap, struct('tol', C.tol_match));
    Mbad = md_moments(S, G, [Rbad.h; kap; kap], '01', true);
    dh_bad = max(abs(Rbad.h - h));
    dp_bad = max(abs(Mbad.P - M0.P));
    lpb0 = log(M0.P);
    lpb1 = log(Mbad.P);
    dlp_bad = max(abs(lpb1 - lpb0));
    nc_rows{end + 1} = {ic, cs.type, kap, b01, kap, dh_bad, dp_bad, dlp_bad, ...
        ternary(Rbad.converged, 'ok', 'FAILED')}; %#ok<AGROW>
end

% ---- E2-H3: the fixed-pi submodel versus the free-pi family ---------------
% THE WITNESS: a FREE-pi model whose per-node marginals DIFFER from pi_0 by
% far more than the 1e-3 the criterion demands.  The degree-type
% non-uniform field of the test set provides it.
for ic = 1:numel(cases)
    cs = cases{ic};
    if strcmp(cs.type, 'degree_type')
        kap = cs.kappa;
        b01 = 4 * kap;
        M = md_moments(S, G, [cs.h; b01; b01], '01');
        dev = max(abs(M.marg - C.pi0));
        % the dimension accounting
        free_rows{end + 1} = {ic, kap, b01, dev, 18, 2, G.Q, ...
            ternary(dev > 1e-3, 'free_family_strictly_larger', 'NOT_ESTABLISHED')}; %#ok<AGROW>
    end
end

P = md_paths();
md_write_csv(fullfile(P.results, 'e2_roundtrip.csv'), ...
    {'case_id', 'h_type', 'kappa_prod', 'beta01', 'max_h_inf_err', 'max_p_diff', ...
     'max_logp_diff', 'max_marg_diff', 'min_eig_C', 'rank_C', 'cond_C', 'iters', ...
     'stop_rule', 'status'}, rt_rows);
md_write_csv(fullfile(P.results, 'e2_negctl.csv'), ...
    {'case_id', 'h_type', 'kappa_prod', 'beta01_true', 'beta01_used', ...
     'max_h_inf_err', 'max_p_diff', 'max_logp_diff', 'status'}, nc_rows);
md_write_csv(fullfile(P.results, 'e2_freepi.csv'), ...
    {'case_id', 'kappa_prod', 'beta01', 'max_marg_dev_from_pi0', 'free_family_dof', ...
     'fixed_pi_family_dof', 'Q', 'verdict'}, free_rows);
md_write_csv(fullfile(P.results, 'e2_fields.csv'), ...
    {'case_id', 'h_type', 'kappa_prod', 'beta01', 'node', 'degree', 'h_orig', ...
     'h_star', 'pi_from_h', 'marg_at_h_star'}, field_rows);

OUT = struct();
OUT.n_fail = n_fail;
OUT.n_cases = numel(cases);
OUT.rt_rows = rt_rows;
OUT.nc_rows = nc_rows;
end

% -------------------------------------------------------------------------
function s = ternary(c, a, b)
if c, s = a; else, s = b; end
end
