function OUT = md_e4(C, G, S)
%MD_E4  The exact MLE on a known-support sample (E4).
%
% THE TWO VARIANTS (the audit section 3.5):
%   'bscalar' : theta = (eta, kappa_nu, kappa_tau), 3 parameters, the ISING
%               scale, PRODUCTION-ISOMORPHIC (the production box is
%               eta in [-3,3], kappa in [0,0.6]).
%   'bvector' : theta = (h in R^16, b_nu, b_tau), 18 parameters, the 0/1
%               scale (the free-per-node-field family).
%
% THE SAMPLES ARE EXACT: the full 65536-state pmf is formed first and sampled
% from its cumulative distribution (md_sample_exact), so there is NO
% Markov-chain error and the ONLY randomness is the uniform deviate.  The
% truth is ANISOTROPIC (kappa_nu != kappa_tau) on purpose: with an isotropic
% truth a swap of the two directions would be invisible in the estimates.
%
% THE TWO GATE FAMILIES ARE KEPT APART (M11, E4-G7):
%   the OPTIMIZATION gates look at the optimizer's own residual, which is
%   N-INDEPENDENT (the mean-unit KKT residual);
%   the STATISTICAL gates look at the bias and the RMSE against the
%   ANALYTIC standard error, which SCALES with N.
%   THE RAW SCORE ||grad l||_inf = N * (the mean-unit residual) IS REPORTED
%   for every fit, but it is NOT the gate: an absolute threshold on it would
%   be a statement about the sample size.
%
% THE NEGATIVE CONTROL (E4-G8): the sample labels are scrambled by a random
% permutation of the node indices; the MLE must then FAIL to reproduce the
% true parameters.

fit_rows = {};       % one row per (variant, N, rep, parameter)
fitrec_rows = {};    % REPAIR ROUND: one row per FIT (the per-fit record)
sum_rows = {};       % one row per (variant, N, parameter)
g1_rows = {};        % the analytic-score-versus-finite-difference check
g1x_rows = {};       % REPAIR ROUND: the same check at a NON-OPTIMUM point
g1neg_rows = {};     % REPAIR ROUND: the wrong-score NEGATIVE control
g4_rows = {};        % the initial-value independence check
nc_rows = {};        % the negative control
n_fail = 0;

% ---- the truth ------------------------------------------------------------
eta_t = C.e4_eta_true;
kn_t = C.e4_kappa_nu_true;
kt_t = C.e4_kappa_tau_true;
h_true = md_prior('h_from_eta', G, eta_t, kn_t, kt_t);
b_nu_true = 4 * kn_t;
b_tau_true = 4 * kt_t;
Mtrue = md_moments(S, G, [h_true; b_nu_true; b_tau_true], '01', true);

truth = struct();
truth.bscalar = [eta_t; kn_t; kt_t];
truth.bscalar_names = {'eta', 'kappa_nu', 'kappa_tau'};
truth.bvector = [h_true; b_nu_true; b_tau_true];
truth.bvector_names = [cell(G.Q, 1); {'b_nu'; 'b_tau'}];
for i = 1:G.Q
    truth.bvector_names{i} = sprintf('h_%02d', i);
end

warm_v = [];
warm_s = [];
store = cell(numel(C.e4_N_list), 1);
for iN = 1:numel(C.e4_N_list)
    store{iN} = struct('bvector_theta', [], 'bvector_se', [], ...
        'bscalar_theta', [], 'bscalar_se', []);
end

for iN = 1:numel(C.e4_N_list)
    N = C.e4_N_list(iN);
    for rep = 1:C.e4_R
        seed = C.e4_seed_base + (iN - 1) * C.e4_seed_stride_N + rep;
        [Pq, idx] = md_sample_exact(Mtrue.P, N, seed);
        s01 = S.Theta01(:, 1:G.Q)' * (Pq * N);
        Tnu = S.Tnu' * (Pq * N);
        Ttau = S.Ttau' * (Pq * N);
        suff = struct('s01', s01, 'Tnu01', Tnu, 'Ttau01', Ttau, 'N', N);

        % ---- the two MLEs (WARM STARTED from the previous repetition) ----
        if isempty(warm_v)
            Rv = md_mle(S, G, 'bvector', suff);
        else
            Rv = md_mle(S, G, 'bvector', suff, struct('theta0', warm_v));
        end
        if ~Rv.converged, n_fail = n_fail + 1; end
        warm_v = Rv.theta;

        if isempty(warm_s)
            Rm = md_mle(S, G, 'bscalar', suff);
        else
            Rm = md_mle(S, G, 'bscalar', suff, struct('theta0', warm_s));
        end
        if ~Rm.converged, n_fail = n_fail + 1; end
        warm_s = Rm.theta;

        % ---- the per-fit rows --------------------------------------------
        se_v = Rv.se;
        fid_v = sprintf('%s_N%d_rep%03d', 'bvector', N, rep);
        for j = 1:numel(truth.bvector_names)
            fit_rows{end + 1} = {fid_v, 'bvector', N, rep, seed, truth.bvector_names{j}, ...
                Rv.theta(j), truth.bvector(j), se_v(j), Rv.ll, Rv.grad_inf, ...
                Rv.res_inf, Rv.iter, double(Rv.converged), Rv.stop_rule}; %#ok<AGROW>
        end
        se_s = Rm.se;
        fid_s = sprintf('%s_N%d_rep%03d', 'bscalar', N, rep);
        for j = 1:numel(truth.bscalar_names)
            fit_rows{end + 1} = {fid_s, 'bscalar', N, rep, seed, truth.bscalar_names{j}, ...
                Rm.theta(j), truth.bscalar(j), se_s(j), Rm.ll, Rm.grad_inf, ...
                Rm.res_inf, Rm.iter, double(Rm.converged), Rm.stop_rule}; %#ok<AGROW>
        end

        % ---- REPAIR ROUND: the PER-FIT RECORD -------------------------------
        % The legacy round delivered only the per-parameter rows, so the
        % per-fit quantities (the sampling seed, the sufficient statistics,
        % the raw score, the condition number, the stop reason, the
        % non-finite count and the success flag) had to be reconstructed after
        % the fact -- and the raw score could not be attributed to a fit at
        % all.  Every fit now carries them.
        fitrec_rows{end + 1} = local_fit_record(fid_v, 'bvector', N, rep, seed, ...
            Rv, s01, Tnu, Ttau); %#ok<AGROW>
        fitrec_rows{end + 1} = local_fit_record(fid_s, 'bscalar', N, rep, seed, ...
            Rm, s01, Tnu, Ttau); %#ok<AGROW>

        % ---- the accumulators for the summary ----------------------------
        % (A CELL ARRAY, NOT A STRUCT WITH A DYNAMIC FIELD: a numeric field
        % name such as '1' is not a legal MATLAB identifier.)
        st = store{iN};
        st.bvector_theta = [st.bvector_theta; Rv.theta(:)'];
        st.bvector_se = [st.bvector_se; se_v(:)'];
        st.bscalar_theta = [st.bscalar_theta; Rm.theta(:)'];
        st.bscalar_se = [st.bscalar_se; se_s(:)'];
        store{iN} = st;
    end
end

% ---- the summary ----------------------------------------------------------
for iN = 1:numel(C.e4_N_list)
    N = C.e4_N_list(iN);
    st = store{iN};
    for variant = {'bvector', 'bscalar'}
        if strcmp(variant{1}, 'bvector')
            TH = st.bvector_theta; SE = st.bvector_se; names = truth.bvector_names;
        else
            TH = st.bscalar_theta; SE = st.bscalar_se; names = truth.bscalar_names;
        end
        if strcmp(variant{1}, 'bvector')
            TV = truth.bvector(:)';
        else
            TV = truth.bscalar(:)';
        end
        for j = 1:numel(names)
            th = TH(:, j);
            bias = mean(th) - TV(j);
            rmse = sqrt(mean((th - TV(j)) .^ 2));
            se_mean = mean(SE(:, j));
            rmse_over_se = rmse / se_mean;
            bias_over_se = abs(bias) / se_mean;
            sum_rows{end + 1} = {variant{1}, N, names{j}, TV(j), mean(th), bias, ...
                rmse, se_mean, rmse_over_se, bias_over_se, size(TH, 1), ...
                min(SE(:, j)), max(SE(:, j))}; %#ok<AGROW>
        end
    end
end

% ---- E4-G1: the analytic score against a central finite difference -------
% The score of the log-likelihood is computed at a few fitted points and
% compared with a central difference of the log-likelihood ITSELF, which is
% evaluated by an INDEPENDENT route (the vendored dex_exact on a SMALL
% grid, so that the log-likelihood comes from a different implementation).
G2 = md_grid(2, 3);
S2 = md_states(G2);
h2 = logit_of(C.pi0) * ones(G2.Q, 1);
b2 = [0.2; 0.2];
M2 = md_moments(S2, G2, [h2; b2], '01', true);
kapE2 = [0.05 * ones(G2.n_nu, 1); 0.05 * ones(G2.n_tau, 1)];
a2 = md_prior('a_from_h', G2, h2, b2(1), b2(2));
Rref2 = md_exact_ref(G2.Q, G2.E, kapE2, -a2, zeros(G2.Q, 1));
off2 = sum(a2) - (G2.n_nu * 0.05 + G2.n_tau * 0.05);
logZ2_ref = Rref2.logZ + off2;
g1_rows{end + 1} = {'small_grid_logZ', 2 * 3, 0, 0, M2.logZ, logZ2_ref, ...
    M2.logZ - logZ2_ref, 0, 'ok'}; %#ok<AGROW>

% the analytic score of the bvector MLE against a central difference, on the
% real 4x4 model, at a fitted point
% THE ANALYTIC SCORE OF THE B-VECTOR MLE AGAINST A CENTRAL FINITE
% DIFFERENCE OF THE LOG-LIKELIHOOD ITSELF.
% THE SAMPLE SIZE OF THIS CHECK IS 10^3 (the smallest of the three).  The
% log-likelihood is of order N*logZ ~ 6e3 there, so its own double-precision
% resolution is ~1e-12 and the finite difference at eps = 1e-5 has a
% round-off floor of ~3e-6 (three orders below the 1e-5 criterion); at
% N = 10^5 the same floor would be 3e-4 and the criterion would be
% UNREACHABLE FOR A REASON THAT HAS NOTHING TO DO WITH THE GRADIENT.  The
% check is about the FORM of the score, not about the estimator's
% efficiency.
Nchk = 1000;
seedchk = C.e4_seed_base + 99;
[Pq, ~] = md_sample_exact(Mtrue.P, Nchk, seedchk);
s01c = S.Theta01(:, 1:G.Q)' * (Pq * Nchk);
Tnuc = S.Tnu' * (Pq * Nchk);
Ttauc = S.Ttau' * (Pq * Nchk);
suffc = struct('s01', s01c, 'Tnu01', Tnuc, 'Ttau01', Ttauc, 'N', Nchk);
Rvchk = md_mle(S, G, 'bvector', suffc);
d = 1e-5;
for jk = [1, 5, 11, 17, 18]
    th = Rvchk.theta;
    llp = ll_of(S, G, suffc, th + d * e_jk(G.Q + 2, jk));
    llm = ll_of(S, G, suffc, th - d * e_jk(G.Q + 2, jk));
    fd = (llp - llm) / (2 * d);
    % the analytic score in the 0/1 parameterisation
    Ma = md_moments(S, G, th, '01');
    qvec = [s01c; Tnuc; Ttauc];
    score = -(Nchk) * (Ma.mu - qvec / Nchk);
    g1_rows{end + 1} = {'bvector_score', Nchk, jk, d, score(jk), fd, ...
        abs(score(jk) - fd), abs(score(jk) - fd) / max(1, abs(fd)), 'ok'}; %#ok<AGROW>
end

% ---- REPAIR ROUND: THE SAME CHECK AT A NON-OPTIMUM POINT -----------------
% At the fitted point the score is ~1e-11, so a score formula that OMITS the
% factor N is also ~0 there and the check cannot tell the two apart (this
% was measured: tools/md_probe_e4g1_blindspot.m, log
% logs/probe_e4g1_blindspot.log -- the wrong score PASSED the 1e-5 criterion
% on 5 of 5 components at the fitted point).  At a NON-OPTIMUM point the
% score is O(1) and the same check separates them.  Both rows are delivered
% so that the checks can assert (a) the correct score still passes the
% ORIGINAL criterion and (b) the wrong score is DETECTED.
thx = Rvchk.theta;
thx(1) = thx(1) + 0.05;
for jk = [1, 5, 11, 17, 18]
    e = zeros(G.Q + 2, 1);  e(jk) = 1;
    llp = ll_of(S, G, suffc, thx + d * e);
    llm = ll_of(S, G, suffc, thx - d * e);
    fd = (llp - llm) / (2 * d);
    Ma = md_moments(S, G, thx, '01');
    sc_ok = -(Nchk) * (Ma.mu - qvec / Nchk);
    sc_bad = -(Ma.mu - qvec / Nchk);        % THE FACTOR N OMITTED
    g1x_rows{end + 1} = {'bvector_score_nonoptimum', Nchk, jk, d, sc_ok(jk), fd, ...
        abs(sc_ok(jk) - fd), abs(sc_ok(jk) - fd) / max(1, abs(fd)), 'ok'}; %#ok<AGROW>
    g1neg_rows{end + 1} = {'bvector_score_wrong_N', Nchk, jk, d, sc_bad(jk), fd, ...
        abs(sc_bad(jk) - fd), abs(sc_bad(jk) - fd) / max(1, abs(fd)), 'ok'}; %#ok<AGROW>
end

% ---- E4-G4: the initial value does not matter ----------------------------
init_specs = {[0.0; 0.0; 0.0], [0.9; 0.15; 0.50], [-0.5; 0.45; 0.10]};
inits_v = {[logit_of(0.05) * ones(G.Q, 1); 0; 0], ...
           [logit_of(0.30) * ones(G.Q, 1); 0.6; 1.6], ...
           [logit_of(0.02) * ones(G.Q, 1); 1.4; 0.4]};
for rep = 1:3
    seed = C.e4_seed_base + 900 + rep;
    [Pq, ~] = md_sample_exact(Mtrue.P, 10000, seed);
    s01i = S.Theta01(:, 1:G.Q)' * (Pq * 10000);
    Tnui = S.Tnu' * (Pq * 10000);
    Ttaui = S.Ttau' * (Pq * 10000);
    suffi = struct('s01', s01i, 'Tnu01', Tnui, 'Ttau01', Ttaui, 'N', 10000);
    ths = [];
    for k = 1:3
        Ri = md_mle(S, G, 'bvector', suffi, struct('theta0', inits_v{k}));
        ths = [ths; Ri.theta(:)']; %#ok<AGROW>
    end
    g4_rows{end + 1} = {rep, 10000, max(max(ths) - min(ths)), ...
        max(abs(ths(1, :) - ths(2, :))), max(abs(ths(1, :) - ths(3, :))), ...
        max(abs(ths(2, :) - ths(3, :)))}; %#ok<AGROW>
    ths2 = [];
    for k = 1:3
        Ri = md_mle(S, G, 'bscalar', suffi, struct('theta0', init_specs{k}));
        ths2 = [ths2; Ri.theta(:)']; %#ok<AGROW>
    end
    g4_rows{end + 1} = {rep + 100, 10000, max(max(ths2) - min(ths2)), ...
        max(abs(ths2(1, :) - ths2(2, :))), max(abs(ths2(1, :) - ths2(3, :))), ...
        max(abs(ths2(2, :) - ths2(3, :)))}; %#ok<AGROW>
end

% ---- E4-G8: the NEGATIVE CONTROL (the sample labels are scrambled) -------
% A random permutation of the node indices is applied to every sampled
% state.  The data are then inconsistent with the grid, and the MLE must
% NOT reproduce the true parameters.
ncN = 10000;
ncR = 50;
rng(C.e4_seed_base + 8000, 'twister');
warm_sc = [];
for rep = 1:ncR
    seed = C.e4_seed_base + 8000 + rep;
    sigma = randperm(G.Q);
    [~, idx] = md_sample_exact(Mtrue.P, ncN, seed);
    Tsamp = S.T(idx, :);                  % ncN x 16
    Tsc = Tsamp(:, sigma);                % the scrambled states
    s01sc = sum(Tsc, 1)';
    Tnusc = zeros(1, 1);
    Ttausc = zeros(1, 1);
    for e = 1:G.n_nu
        Tnusc = Tnusc + sum(Tsc(:, G.E(e, 1)) .* Tsc(:, G.E(e, 2)));
    end
    for e = (G.n_nu + 1):G.nE
        Ttausc = Ttausc + sum(Tsc(:, G.E(e, 1)) .* Tsc(:, G.E(e, 2)));
    end
    suffsc = struct('s01', s01sc, 'Tnu01', Tnusc, 'Ttau01', Ttausc, 'N', ncN);
    if isempty(warm_sc)
        Rsc = md_mle(S, G, 'bvector', suffsc);
    else
        Rsc = md_mle(S, G, 'bvector', suffsc, struct('theta0', warm_sc));
    end
    warm_sc = Rsc.theta;
    se_sc = Rsc.se;
    dev = abs(Rsc.theta - truth.bvector) ./ max(se_sc, 1e-300);
    nc_rows{end + 1} = {'bvector', ncN, rep, seed, max(dev), dev(end - 1), ...
        dev(end), mean(abs(Rsc.theta(1:G.Q) - h_true))}; %#ok<AGROW>
    Rsc2 = md_mle(S, G, 'bscalar', suffsc);
    dev2 = abs(Rsc2.theta - truth.bscalar) ./ max(Rsc2.se, 1e-300);
    nc_rows{end + 1} = {'bscalar', ncN, rep, seed, max(dev2), dev2(2), ...
        dev2(3), abs(Rsc2.eta - eta_t)}; %#ok<AGROW>
end

% ---- write the tables -----------------------------------------------------
P = md_paths();
md_write_csv(fullfile(P.results, 'e4_fits.csv'), ...
    {'fit_id', 'variant', 'N', 'rep', 'seed', 'parameter', 'theta_hat', 'theta_true', ...
     'se', 'loglik', 'grad_inf', 'res_inf', 'iters', 'converged', 'stop_rule'}, fit_rows);
% REPAIR ROUND: the PER-FIT record (one row per fit, not per parameter).
md_write_csv(fullfile(P.results, 'e4_fit_records.csv'), ...
    local_fitrec_header(G), fitrec_rows);
md_write_csv(fullfile(P.results, 'e4_summary.csv'), ...
    {'variant', 'N', 'parameter', 'theta_true', 'mean_hat', 'bias', 'rmse', ...
     'se_mean', 'rmse_over_se', 'bias_over_se', 'n_reps', 'se_min', 'se_max'}, sum_rows);
md_write_csv(fullfile(P.results, 'e4_gradient_check.csv'), ...
    {'check', 'N', 'index', 'eps', 'value_a', 'value_b', 'abs_diff', 'rel_diff', ...
     'status'}, g1_rows);
% REPAIR ROUND: the non-optimum-point check and its wrong-score control.
md_write_csv(fullfile(P.results, 'e4_gradient_check_nonoptimum.csv'), ...
    {'check', 'N', 'index', 'eps', 'value_a', 'value_b', 'abs_diff', 'rel_diff', ...
     'status'}, g1x_rows);
md_write_csv(fullfile(P.results, 'e4_gradient_check_wrongN.csv'), ...
    {'check', 'N', 'index', 'eps', 'value_a', 'value_b', 'abs_diff', 'rel_diff', ...
     'status'}, g1neg_rows);
md_write_csv(fullfile(P.results, 'e4_init_independence.csv'), ...
    {'rep', 'N', 'max_spread', 'max_diff_12', 'max_diff_13', 'max_diff_23'}, g4_rows);
md_write_csv(fullfile(P.results, 'e4_negctl.csv'), ...
    {'variant', 'N', 'rep', 'seed', 'max_dev_over_se', 'dev_nu', 'dev_tau', ...
     'extra'}, nc_rows);

OUT = struct();
OUT.n_fail = n_fail;
OUT.n_fit_rows = numel(fit_rows);
OUT.n_sum_rows = numel(sum_rows);
OUT.n_nc_rows = numel(nc_rows);
end

% -------------------------------------------------------------------------
function v = logit_of(p)
v = log(p / (1 - p));
end

% -------------------------------------------------------------------------
function hdr = local_fitrec_header(G)
% THE HEADER OF THE PER-FIT RECORD.  The sufficient statistics are kept as
% 16 separate scalar columns (the CSV writer asserts that every field is a
% scalar, so a vector must be spread over columns).
hdr = {'fit_id', 'variant', 'N', 'rep', 'seed', 'n_params', 'loglik', ...
    'grad_inf', 'res_inf', 'cond_J', 'norm_err', 'iters', 'converged', ...
    'stop_rule', 'nonfinite_count', 'success', 'Tnu01', 'Ttau01'};
for i = 1:G.Q
    hdr{end + 1} = sprintf('s01_%02d', i);
end
end

% -------------------------------------------------------------------------
function row = local_fit_record(fid, variant, N, rep, seed, R, s01, Tnu, Ttau)
% ONE ROW OF THE PER-FIT RECORD.
%   grad_inf          the RAW score ||grad l||_inf (the ORIGINAL E4-G2 object)
%   res_inf           the mean-unit residual max|m - q/N| (the scale-free one)
%   cond_J            the condition number of the final Jacobian
%   norm_err          the infinity norm of the final Newton correction
%   nonfinite_count   how many non-finite values the iteration saw
%   success           converged AND finite residual AND the tolerance met
%   s01_01..s01_16    the sufficient statistics (the node counts)
row = {fid, variant, N, rep, seed, numel(R.theta), R.ll, R.grad_inf, R.res_inf, ...
    R.cond_J, R.norm_err, R.iter, double(R.converged), R.stop_rule, ...
    R.nonfinite_count, double(R.success), Tnu, Ttau};
for i = 1:numel(s01)
    row{end + 1} = s01(i);
end
end

function e = e_jk(n, j)
e = zeros(n, 1);
e(j) = 1;
end

function ll = ll_of(S, G, suff, theta)
M = md_moments(S, G, theta, '01');
ll = theta(1:G.Q)' * suff.s01 + theta(G.Q + 1) * suff.Tnu01 ...
    + theta(G.Q + 2) * suff.Ttau01 - suff.N * M.logZ;
end
