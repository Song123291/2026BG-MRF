function OUT = md_e1(C, G, S)
%MD_E1  The prior-marginal and adjacency-statistics sweep (E1).
%
% THE SIX ARMS (P0 audit section 5.1) -- AND THE FIX OF M1:
%   A1 : the 0/1 FIELD IS FIXED at h_i = logit(pi_0).  The 0/1 coupling is
%        4*kappa.  Under this arm the average marginal RISES with the
%        coupling.
%   A2 : the ISING FIELD IS FIXED at a_i = -eta (the PRODUCTION convention,
%        tud_solve.m:39-46).  The 0/1 field is then h_i = -2*eta - 2 d^kappa_i
%        and the average marginal FALLS with the coupling.
%        A1 AND A2 ARE THE SAME PHYSICS READ IN TWO DIRECTIONS; THE PAIR IS
%        THE POINT (M1).
%   C  : the centred model h_i = logit(pi_0) - pi_0 (dnu_i b_nu + dtau_i b_tau).
%        Its marginals are NOT pi_0 in general (the audit section 3.3) and the
%        deviation is reported as measured, with no presumption.
%   D  : the exact per-node marginal matching arm (md_match).
%   E  : the independent BG (kappa = 0, h_i = logit(pi_0)).
%   BP : the A2 model with the marginal computed by the PRODUCTION BP
%        (md_bp_ref, a vendored tud_bp), against the exact A2 marginal.
%
% THE COUPLING SCAN IS ON THE PRODUCTION SCALE (M2):
%     kappa in {0, .05, .10, .15, .20, .30, .45, .60}, beta01 = 4*kappa.
%
% EVERY NUMBER IS EXACT: the enumeration is over all 65536 states and the
% stripe transfer matrix (a DIFFERENT algorithm) cross-checks it at every
% point.

arms = {'A1_0_1_field_fixed', 'A2_ising_field_fixed', 'C_centred', ...
        'D_exact_marginal_match', 'E_independent_BG', 'BP_production_bp'};
logit_pi0 = log(C.pi0 / (1 - C.pi0));

node_rows = {};        % (arm, kappa_prod, beta01, node, marginal, degree)
sum_rows = {};         % one row per (arm, kappa)
xc_rows = {};          % the enumeration-vs-stripe cross check
bp_rows = {};          % the BP-vs-exact comparison
aniso_rows = {};       % the anisotropic mini-sweep
dfield_rows = {};      % the D arm's solved field (the verifier's input)

n_fail = 0;

for ik = 1:numel(C.kappa_scan)
    kap = C.kappa_scan(ik);
    b01 = C.beta01_scan(ik);
    b = [b01; b01];

    % ---------------- the arm parameterisations --------------------------
    hA1 = logit_pi0 * ones(G.Q, 1);
    hA2 = md_prior('h_from_eta', G, C.eta, kap, kap);
    hC = logit_pi0 * ones(G.Q, 1) - C.pi0 * (G.dnu * b01 + G.dtau * b01);
    hE = logit_pi0 * ones(G.Q, 1);

    % ---------------- D: the exact marginal matching ---------------------
    Rd = md_match(S, G, C.pi0 * ones(G.Q, 1), b01, b01, struct('tol', C.tol_match));
    if ~Rd.converged
        n_fail = n_fail + 1;
    end
    hD = Rd.h;

    % ---- the D arm's solved field, delivered so that the verifier can
    % ---- recompute the moments from it with an INDEPENDENT enumerator ---
    MD = md_moments(S, G, [hD; b], '01');
    for iq = 1:G.Q
        dfield_rows{end + 1} = {kap, b01, iq, G.deg(iq), hD(iq), MD.marg(iq), ...
            MD.marg(iq) - C.pi0, Rd.maxerr, Rd.iter, Rd.cond_C, Rd.stop_rule}; %#ok<AGROW>
    end

    % ---------------- the six arms ---------------------------------------
    arm_h = {hA1, hA2, hC, hD, hE, hA2};
    arm_b = {b, b, b, b, [0; 0], b};

    for ia = 1:numel(arms)
        name = arms{ia};
        M = md_moments(S, G, [arm_h{ia}; arm_b{ia}], '01');
        marg = M.marg;
        deg2 = mean(marg(G.deg == 2));
        deg3 = mean(marg(G.deg == 3));
        deg4 = mean(marg(G.deg == 4));
        inu = 1:(G.n_nu);
        itau = (G.n_nu + 1):(G.n_nu + G.n_tau);
        cov_nu = mean(M.cov01(inu));
        cov_tau = mean(M.cov01(itau));
        h_used = arm_h{ia};
        if strcmp(name, 'D_exact_marginal_match')
            iters = Rd.iter; condC = Rd.cond_C; stoprule = Rd.stop_rule;
            status = 'ok';
            if ~Rd.converged, status = 'FAILED'; end
        else
            iters = 1; condC = cond(M.C); stoprule = 'single_exact_evaluation'; status = 'ok';
        end
        sum_rows{end + 1} = {name, kap, b01, mean(marg), deg2, deg3, deg4, ...
            M.ET(1), M.ET(2), cov_nu, cov_tau, mean(M.p11_01(inu)), mean(M.p11_01(itau)), ...
            M.entropy, min(h_used), max(h_used), max(abs(marg - C.pi0)), M.norm_err, ...
            iters, condC, stoprule, status}; %#ok<AGROW>
        for iq = 1:G.Q
            node_rows{end + 1} = {name, kap, b01, iq, G.deg(iq), marg(iq), ...
                C.pi0, marg(iq) - C.pi0}; %#ok<AGROW>
        end
    end

    % ---------------- the BP arm (production BP vs the exact A2) ---------
    kapE = [kap * ones(G.n_nu, 1); kap * ones(G.n_tau, 1)];
    bp_prod = md_bp_ref(zeros(G.Q, 1), G.E, kapE, G.Q, -2 * C.eta * ones(G.Q, 1), 0.1, 30, 1e-6);
    bp_ref = md_bp_ref(zeros(G.Q, 1), G.E, kapE, G.Q, -2 * C.eta * ones(G.Q, 1), 0.5, 5000, 1e-13);
    MA2 = md_moments(S, G, [hA2; b], '01');
    % rho IS P(s_i = +1) AND P(t_i = 1) (since s = 2t - 1, t = 1 is the
    % event s = +1).  A first attempt used (1+rho)/2, which halved every
    % marginal and made the BP look 45 % wrong at zero coupling.
    m_bp_prod = bp_prod.rho;
    m_bp_ref = bp_ref.rho;
    for iq = 1:G.Q
        bp_rows{end + 1} = {kap, b01, iq, G.deg(iq), m_bp_prod(iq), m_bp_ref(iq), ...
            MA2.marg(iq), m_bp_prod(iq) - MA2.marg(iq), m_bp_ref(iq) - MA2.marg(iq), ...
            double(bp_prod.converged), bp_prod.final_res, double(bp_ref.converged), ...
            bp_ref.final_res}; %#ok<AGROW>
    end

    % ---------------- the enumeration-vs-stripe cross check --------------
    Rs = md_stripe(G, hA2, b01, b01);
    xc_rows{end + 1} = {kap, b01, MA2.logZ, Rs.logZ, MA2.logZ - Rs.logZ, ...
        max(abs(MA2.marg - Rs.marg)), max(abs(MA2.p11_01 - Rs.p11)), ...
        max(abs(MA2.ET - Rs.ET)), 'A2'}; %#ok<AGROW>
    RD = md_moments(S, G, [hD; b], '01');
    RsD = md_stripe(G, hD, b01, b01);
    xc_rows{end + 1} = {kap, b01, RD.logZ, RsD.logZ, RD.logZ - RsD.logZ, ...
        max(abs(RD.marg - RsD.marg)), max(abs(RD.p11_01 - RsD.p11)), ...
        max(abs(RD.ET - RsD.ET)), 'D'}; %#ok<AGROW>
end

% ---- the anisotropic mini-sweep (the directed-edge scenario) -------------
for ia2 = 1:size(C.aniso_points, 1)
    kn = C.aniso_points(ia2, 1);
    kt = C.aniso_points(ia2, 2);
    bn = 4 * kn;
    bt = 4 * kt;
    hA2 = md_prior('h_from_eta', G, C.eta, kn, kt);
    MA2 = md_moments(S, G, [hA2; bn; bt], '01');
    Rs = md_stripe(G, hA2, bn, bt);
    Rd = md_match(S, G, C.pi0 * ones(G.Q, 1), bn, bt, struct('tol', C.tol_match));
    if ~Rd.converged, n_fail = n_fail + 1; end
    MD = md_moments(S, G, [Rd.h; bn; bt], '01');
    RsD = md_stripe(G, Rd.h, bn, bt);
    aniso_rows{end + 1} = {kn, kt, bn, bt, mean(MA2.marg), ...
        max(abs(MA2.marg - Rs.marg)), MA2.logZ - Rs.logZ, ...
        max(abs(MA2.p11_01 - Rs.p11)), Rd.maxerr, ...
        max(abs(MD.marg - RsD.marg)), MD.logZ - RsD.logZ, ...
        max(abs(MD.p11_01 - RsD.p11)), Rd.stop_rule, ...
        ternary(Rd.converged, 'ok', 'FAILED')}; %#ok<AGROW>
end

% ---- write the tables -----------------------------------------------------
P = md_paths();
md_write_csv(fullfile(P.results, 'e1_node_marginals.csv'), ...
    {'arm', 'kappa_prod', 'beta01', 'node', 'degree', 'marginal', 'pi0', 'marg_minus_pi0'}, ...
    node_rows);
md_write_csv(fullfile(P.results, 'e1_summary.csv'), ...
    {'arm', 'kappa_prod', 'beta01', 'mean_marginal', 'marg_deg2', 'marg_deg3', ...
     'marg_deg4', 'ET_nu', 'ET_tau', 'cov_nu_mean', 'cov_tau_mean', ...
     'p11_nu_mean', 'p11_tau_mean', 'entropy', 'h_min', 'h_max', ...
     'max_marg_err', 'norm_err', 'iters', 'cond_C', 'stop_rule', 'status'}, ...
    sum_rows);
md_write_csv(fullfile(P.results, 'e1_crosscheck.csv'), ...
    {'kappa_prod', 'beta01', 'logZ_enum', 'logZ_stripe', 'logZ_diff', ...
     'marg_maxdiff', 'p11_maxdiff', 'ET_maxdiff', 'arm'}, xc_rows);
md_write_csv(fullfile(P.results, 'e1_bp.csv'), ...
    {'kappa_prod', 'beta01', 'node', 'degree', 'marg_bp_prod', 'marg_bp_ref', ...
     'marg_exact', 'diff_bp_prod', 'diff_bp_ref', 'bp_prod_converged', ...
     'bp_prod_final_res', 'bp_ref_converged', 'bp_ref_final_res'}, bp_rows);
md_write_csv(fullfile(P.results, 'e1_aniso.csv'), ...
    {'kappa_nu', 'kappa_tau', 'b_nu', 'b_tau', 'mean_marginal', ...
     'marg_maxdiff_enum_stripe', 'logZ_diff_enum_stripe', 'p11_maxdiff_enum_stripe', ...
     'd_maxerr', 'd_marg_maxdiff', 'd_logZ_diff', 'd_p11_maxdiff', 'd_stop_rule', 'status'}, ...
    aniso_rows);
md_write_csv(fullfile(P.results, 'e1_dfield.csv'), ...
    {'kappa_prod', 'beta01', 'node', 'degree', 'h_star', 'marginal_exact', ...
     'marginal_minus_pi0', 'd_maxerr', 'd_iters', 'd_cond_C', 'd_stop_rule'}, dfield_rows);

OUT = struct();
OUT.n_fail = n_fail;
OUT.n_node_rows = numel(node_rows);
OUT.n_summary_rows = numel(sum_rows);
end

% -------------------------------------------------------------------------
function s = ternary(c, a, b)
if c, s = a; else, s = b; end
end
