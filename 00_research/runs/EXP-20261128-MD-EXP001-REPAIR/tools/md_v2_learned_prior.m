function OUT = md_v2_learned_prior()
%MD_V2_LEARNED_PRIOR  V2: the EXACT prior marginal at the LEARNED parameters.
%
% IDENTITY: EXP-20261128-MD-EXP001-REPAIR (the V2 close-out of the P0 audit
% item V2).  THE LEGACY ROUND IS READ-ONLY.
%
% WHY THIS EXISTS.  The attribution round EXP-20261126-NTN-MRF-ATTRIB recorded
% a "the_prior_marginal_mean" for every (case, SNR, arm) slot, but that
% column is (a) the prior marginal at the INITIAL parameters, not at the
% learned ones, and (b) the zero-evidence BELIEF-PROPAGATION marginal, not
% the exact one.  The open item OI-015 asks for the exact prior marginal at
% the learned parameters.  THIS TOOL DELIVERS IT, AND IT SEPARATES THE TWO
% EFFECTS:
%     recorded    = BP(initial parameters)     (what the attribution round wrote)
%     bp_init     = BP(initial parameters)     (recomputed here: the control)
%     bp_learned  = BP(learned parameters)
%     exact_learned = EXACT(learned parameters)
% so that the initial->learned shift and the BP's own error can be read off
% separately.
%
% THE GRID (the crux).  The attribution round's grid is
%   00_research/runs/EXP-20261126-NTN-MRF-ATTRIB/src/nt6_grid.m:26-60:
%     K = 17 doppler rows, Lg = 20 delay columns, Q = 340 nodes,
%     the node id is DELAY-FAST:  q = (k-k_min)*Lg + (l-l_min) + 1
%     doppler_edges : q <-> q+Lg   (320 edges)   THE DOPPLER AXIS IS LINEAR
%     delay_edges   : q <-> q+1    (323 edges)   (ITS ENDS ARE NOT NEIGHBOURS)
%   The dimensions come from 00_research/runs/EXP-20261126-NTN-MRF-ATTRIB/
%   src/attr_config.m:89-94:  k_min=-8, k_max=8 (K=17), l_min=0, l_max=19
%   (Lg=20), Q=340.
%
% THE EXACT METHOD (and why this orientation).  The model is the Ising model
%     p(s) propto exp[ -eta*sum_i s_i
%                       + kappa_nu  * sum_{e in E_nu} s_i s_j
%                       + kappa_del * sum_{e in E_tau} s_i s_j ],  s in {-1,+1}
% (the production convention: the attribution round's own src/attr_mcl_step.m
% :203-205 sets h0 = -2*eta and kapE = [beta_nu...; beta_delay...]; the
% continuous repair round's src/v3_mrf_bp.m:42,125 fixes abar = h0/2).
%
% STRIPING.  A STRIPE IS ONE DELAY COLUMN (all K=17 doppler spins), so the
% stripe width is 17 and the state space is 2^17 = 131072.  (The other
% orientation -- one doppler row per stripe -- would need a 2^20 = 1048576
% state space and a transfer matrix of that size, which is not buildable.)
% INSIDE a stripe the DOPPLER coupling acts (a path over k); BETWEEN two
% stripes the DELAY coupling acts.
%
% THE BETWEEN-STRIPE FACTOR IS KRUMNER-STRUCTURED:
%     D(b,b') = prod_{k=1..K} exp(kappa_del * s_{b_k} s_{b'_k})
% and the SAME 2x2 factor acts on every dimension, so the sum over b is a
% sequence of K tensor contractions of a 2^17 array -- O(K*2^K) per stripe
% step, and no 2^17 x 2^17 matrix is ever formed.  THE COMPUTATION IS EXACT.
%
% THE STRIPE FACTOR (the within-stripe doppler path) is built by K successive
% extensions of a 2^k vector, each an elementwise multiply against a
% 2x1x2 factor (the last spin fastest) -- also exact and O(K*2^K).

here = fileparts(mfilename('fullpath'));
root = fileparts(here);
addpath(fullfile(root, 'src'));
P = md_paths();

LOGF = fullfile(P.logs, 'v2_learned_prior.log');
fid = fopen(LOGF, 'w');
fclose(fid);
say = @(varargin) local_say(LOGF, sprintf(varargin{:}));

say('MD_V2_LEARNED_PRIOR -- the EXACT prior marginal at the LEARNED parameters');
say('round: %s', P.round_id);
say('');

% ---- the grid (rebuilt here; it is VERIFIED against the attribution round's
%      own nt6_grid.m in the verification step below) -----------------------
K = 17;      % the doppler rows
Lg = 20;     % the delay columns
Q = K * Lg;  % 340
E_nu = zeros((K - 1) * Lg, 2);
E_tau = zeros(K * (Lg - 1), 2);
idn = 0; il = 0;
for k = 1:K
    for l = 1:Lg
        q = (k - 1) * Lg + l;
        if k < K
            idn = idn + 1;  E_nu(idn, :) = [q, q + Lg];
        end
        if l < Lg
            il = il + 1;  E_tau(il, :) = [q, q + 1];
        end
    end
end
E = [E_nu; E_tau];
say('grid: K=%d (doppler rows)  Lg=%d (delay columns)  Q=%d  n_doppler=%d  n_delay=%d', ...
    K, Lg, Q, size(E_nu, 1), size(E_tau, 1));
say('the stripe is ONE DELAY COLUMN: the stripe width is %d, so 2^%d = %d states.', ...
    K, K, 2 ^ K);

% ---- THE SELF-TEST: THE TRANSFER MATRIX AGAINST THE ROUND'S OWN EXACT
%      ENUMERATION AND AGAINST THE VENDORED STRIPE MATRIX -------------------
% THE TRANSFER MATRIX IS A NEW IMPLEMENTATION, SO IT MUST BE CERTIFIED
% BEFORE IT IS USED ON THE 340-NODE GRID.  THE CERTIFICATION IS DONE ON THE
% 4x4 TOY GRID, WHERE THE ROUND'S OWN FLAT ENUMERATION (md_moments over all
% 2^16 STATES) IS ALSO EXACT.  THREE INDEPENDENT ALGORITHMS MUST AGREE.
say('');
say('THE SELF-TEST (the 4x4 grid, three independent algorithms):');
try
    local_selftest(say);
catch err
    say('THE SELF-TEST FAILED: %s', err.message);
    for k = 1:numel(err.stack)
        say('   at %s line %d', err.stack(k).name, err.stack(k).line);
    end
    rethrow(err);
end

% ---- read the attribution round's per-slot records -----------------------
SLOTDIR = fullfile(root, '..', 'EXP-20261126-NTN-MRF-ATTRIB', 'results', 'diag_slot');
lst = dir(fullfile(SLOTDIR, '*.csv'));
say('');
say('source: %s (%d files)', SLOTDIR, numel(lst));

ETA_INIT = 0.4; KNU_INIT = 0.3; KDEL_INIT = 0.3;   % the attribution round's INITIAL values
% THE INITIAL COUPLING IS **PER ARM**, NOT GLOBAL.  THE ATTRIBUTION ROUND'S
% OWN PRIOR-MARGINAL FUNCTION (attr_run.m:179-205) USES:
%     UAMP_BG_EMV          : a PURE BERNOULLI, p = sigmoid(-2*eta)  (NO coupling)
%     MCL_NOCPL_LEARN/FIXED: a PURE BERNOULLI, p = sigmoid(-2*eta)  (NO coupling)
%     the other arms        : tud_prior_marginal(Ct, S.G) with Ct = tud_config()
%                            (i.e. beta_nu = beta_tau = 0.3)
% SO THE CONTROL MUST REPRODUCE **THAT ARM'S OWN** INITIAL PRIOR.  A GLOBAL
% 0.3 WOULD "FAIL" THE CONTROL ON THE THREE UNCOUPLED ARMS FOR THE WRONG
% REASON (their prior genuinely has NO coupling).
ARM_NOCOUPLING = {'BG', 'MCL_fixed_nocpl', 'MCL_learn_nocpl'};
kapE_init = [KNU_INIT * ones(size(E_nu, 1), 1); KDEL_INIT * ones(size(E_tau, 1), 1)];
kapE_init_nocpl = zeros(size(E_nu, 1) + size(E_tau, 1), 1);

% ---- THE GRID'S IDENTITY (so that every row says WHICH graph it used) ---
GRID_ID = 'attrib_17x20_delayfast_nt6_grid';
GRID_SHA = local_grid_sha(E_nu, E_tau);
say('');
say('the graph used: %s', GRID_ID);
say('  Q=%d  n_doppler=%d  n_delay=%d  edge-list SHA-256: %s', ...
    Q, size(E_nu, 1), size(E_tau, 1), GRID_SHA);

% ---- the EXACT prior marginal at the INITIAL parameters (a constant) -----
MINIT = local_prior_marginals(E_nu, E_tau, K, Lg, Q, ETA_INIT, KNU_INIT, KDEL_INIT);
say('  the EXACT prior marginal at the INITIAL parameters (eta=%.2f, knu=%.2f, kdel=%.2f): mean %.9f  min %.9f  max %.9f', ...
    ETA_INIT, KNU_INIT, KDEL_INIT, MINIT.mean, MINIT.min, MINIT.max);

rows = {};
cache = containers.Map('KeyType', 'char', 'ValueType', 'any');
CACHEF = fullfile(P.results, 'v2_exact_cache.csv');
dcache = containers.Map('KeyType', 'char', 'ValueType', 'any');
if exist(CACHEF, 'file')
    C = readtable(CACHEF, 'Delimiter', ',', 'ReadVariableNames', true, 'TextType', 'string');
    for i = 1:size(C, 1)
        dcache(char(C.the_triple{i})) = [C.the_mean(i), C.the_min(i), C.the_max(i)];
    end
    say('the on-disk cache already holds %d triples (%s)', numel(dcache.keys), CACHEF);
end
n_rows = 0; n_usable = 0; n_missing = 0;

for i = 1:numel(lst)
    T = readtable(fullfile(SLOTDIR, lst(i).name), 'Delimiter', ',', ...
        'ReadVariableNames', true, 'TextType', 'string');
    for r = 1:size(T, 1)
        n_rows = n_rows + 1;
        if mod(n_rows, 200) == 0
            say('  ... %d rows, %d usable, %d distinct triples', ...
                n_rows, n_usable, numel(cache.keys));
        end
        eta = T.the_theta_eta_final(r);
        knu = T.the_theta_beta_nu_final(r);
        kdel = T.the_theta_beta_delay_final(r);
        rec = T.the_prior_marginal_mean(r);
        arm = char(T.the_arm(r));
        alg = char(T.the_algorithm_id(r));
        cid = char(T.the_case_id(r));
        snr = T.the_snr_dB(r);
        usable = ~(isnan(eta) || isnan(knu) || isnan(kdel) ...
            || isempty(eta) || isempty(knu) || isempty(kdel));
        if ~usable
            n_missing = n_missing + 1;
            rows{end + 1} = {cid, snr, alg, arm, 'MISSING', 'MISSING', 'MISSING', ...
                rec, NaN, NaN, MINIT.mean, NaN, NaN, NaN, 'MISSING', 'MISSING', ...
                GRID_ID, Q, size(E_nu, 1), size(E_tau, 1), GRID_SHA, ...
                lst(i).name, 'NA'}; %#ok<AGROW>
            continue;
        end
        n_usable = n_usable + 1;
        ck = sprintf('%.17g|%.17g|%.17g', eta, knu, kdel);
        if isKey(cache, ck)
            M = cache(ck);
        elseif isKey(dcache, ck)
            % THE ON-DISK CACHE: the exact marginal is EXPENSIVE (563 distinct
            % triples on the 340-node grid), so it is written to disk as it is
            % computed and REUSED on a re-run.  A re-run must NOT silently
            % recompute (and must not change the numbers).
            c = dcache(ck);
            M = struct('mean', c(1), 'min', c(2), 'max', c(3));
            cache(ck) = M;
        else
            M = local_prior_marginals(E_nu, E_tau, K, Lg, Q, eta, knu, kdel);
            cache(ck) = M;
            dcache(ck) = [M.mean, M.min, M.max];
            local_cache_append(CACHEF, ck, M);
        end
        kapE = [knu * ones(size(E_nu, 1), 1); kdel * ones(size(E_tau, 1), 1)];
        bp_learned = local_bp_mean(E, kapE, Q, eta);
        if any(strcmp(arm, ARM_NOCOUPLING))
            bp_init = local_bp_mean(E, kapE_init_nocpl, Q, ETA_INIT);
            init_cpl = 'nocoupling';
        else
            bp_init = local_bp_mean(E, kapE_init, Q, ETA_INIT);
            init_cpl = '0.3/0.3';
        end
        rows{end + 1} = {cid, snr, alg, arm, eta, knu, kdel, ...
            rec, bp_init, bp_learned, MINIT.mean, M.mean, M.min, M.max, ...
            sprintf('%.6e', M.mean - rec), 'ok', ...
            GRID_ID, Q, size(E_nu, 1), size(E_tau, 1), GRID_SHA, ...
            lst(i).name, init_cpl}; %#ok<AGROW>
    end
end

say('');
say('rows processed             : %d', n_rows);
say('rows with usable params    : %d', n_usable);
say('rows MISSING a field       : %d', n_missing);
say('distinct parameter triples : %d  (the exact marginal was computed once per triple)', ...
    numel(cache.keys));

% ---- the outputs ----------------------------------------------------------
hdr = {'the_case_id', 'the_snr_dB', 'the_algorithm_id', 'the_arm', ...
    'eta_final', 'kappa_nu_final', 'kappa_delay_final', ...
    'recorded_prior_marginal_mean', 'bp_prior_marginal_mean_initial', ...
    'bp_prior_marginal_mean_learned', 'exact_prior_marginal_mean_initial', ...
    'exact_prior_marginal_mean_learned', 'exact_marginal_min', 'exact_marginal_max', ...
    'exact_learned_minus_recorded', 'status', ...
    'the_graph', 'the_graph_n_nodes', 'the_graph_n_doppler_edges', ...
    'the_graph_n_delay_edges', 'the_graph_edge_list_sha256', 'source_file', ...
    'the_arm_initial_coupling'};
% EVERY ROW MUST HAVE EXACTLY THE HEADER'S FIELD COUNT.  A MISMATCH MUST BE
% REPORTED HERE AND NOT INSIDE THE CSV WRITER (WHOSE MESSAGE DOES NOT SAY
% WHICH ROW OR WHICH COLUMN).
for i = 1:numel(rows)
    assert(numel(rows{i}) == numel(hdr), 'MD_V2:ROWLEN', ...
        'row %d has %d fields, the header has %d', i, numel(rows{i}), numel(hdr));
end
md_write_csv(fullfile(P.results, 'learned_parameter_prior.csv'), hdr, rows);

% ---- the coverage table (per arm and per source file, AND per arm and SNR)
grp = containers.Map('KeyType', 'char', 'ValueType', 'any');
grp_snr = containers.Map('KeyType', 'char', 'ValueType', 'any');
for i = 1:numel(rows)
    k = sprintf('%s|%s', rows{i}{4}, rows{i}{22});
    g = local_grp_get(grp, k);
    g.n = g.n + 1;
    if strcmp(rows{i}{16}, 'MISSING'), g.miss = g.miss + 1; else, g.ok = g.ok + 1; end
    grp(k) = g;
    ks = sprintf('%s|%g', rows{i}{4}, rows{i}{2});
    gs = local_grp_get(grp_snr, ks);
    gs.n = gs.n + 1;
    if strcmp(rows{i}{16}, 'MISSING'), gs.miss = gs.miss + 1; else, gs.ok = gs.ok + 1; end
    grp_snr(ks) = gs;
end
cov = {};
kk = grp.keys;
for i = 1:numel(kk)
    parts = strsplit(kk{i}, '|');
    g = grp(kk{i});
    % NB: EVERY FIELD MUST BE A NON-EMPTY SCALAR (an empty char is NOT a
    % scalar as far as the CSV writer is concerned), so the unused axis of a
    % grouping row carries the placeholder 'ALL'.
    cov{end + 1} = {parts{1}, parts{2}, 'ALL', g.n, g.ok, g.miss, ...
        g.ok / max(1, g.n)}; %#ok<AGROW>
end
kk = grp_snr.keys;
for i = 1:numel(kk)
    parts = strsplit(kk{i}, '|');
    g = grp_snr(kk{i});
    cov{end + 1} = {parts{1}, 'ALL', parts{2}, g.n, g.ok, g.miss, ...
        g.ok / max(1, g.n)}; %#ok<AGROW>
end
md_write_csv(fullfile(P.results, 'learned_parameter_prior_coverage.csv'), ...
    {'the_arm', 'source_file', 'the_snr_dB', 'n_rows_found', ...
     'n_rows_with_usable_parameters', 'n_rows_missing_a_field', 'coverage_fraction'}, cov);

% ---- the summary of the differences --------------------------------------
d_ex_rec = []; d_bp_init_rec = []; d_bp_learn_rec = []; d_bp_learn_init = [];
d_ex_learn_init = [];
for i = 1:numel(rows)
    if strcmp(rows{i}{16}, 'MISSING'), continue; end
    d_ex_rec(end + 1) = rows{i}{12} - rows{i}{8}; %#ok<AGROW>
    d_bp_init_rec(end + 1) = rows{i}{9} - rows{i}{8}; %#ok<AGROW>
    d_bp_learn_rec(end + 1) = rows{i}{10} - rows{i}{8}; %#ok<AGROW>
    d_bp_learn_init(end + 1) = rows{i}{10} - rows{i}{9}; %#ok<AGROW>
    d_ex_learn_init(end + 1) = rows{i}{12} - rows{i}{11}; %#ok<AGROW>
end
say('');
say('the differences over the %d usable rows:', numel(d_ex_rec));
say('  |exact(learned)  - recorded|          : median %.6e   max %.6e', ...
    median(abs(d_ex_rec)), max(abs(d_ex_rec)));
say('  |exact(learned)  - exact(initial)|     : median %.6e   max %.6e', ...
    median(abs(d_ex_learn_init)), max(abs(d_ex_learn_init)));
say('  |BP(initial)     - recorded|          : median %.6e   max %.6e', ...
    median(abs(d_bp_init_rec)), max(abs(d_bp_init_rec)));
say('  |BP(learned)     - BP(initial)|       : median %.6e   max %.6e', ...
    median(abs(d_bp_learn_init)), max(abs(d_bp_learn_init)));
say('  |BP(learned)     - recorded|          : median %.6e   max %.6e', ...
    median(abs(d_bp_learn_rec)), max(abs(d_bp_learn_rec)));
say('');
say('outputs:');
say('  results/learned_parameter_prior.csv');
say('  results/learned_parameter_prior_coverage.csv');
say('  logs/v2_learned_prior.log');

OUT = struct('n_rows', n_rows, 'n_usable', n_usable, 'n_missing', n_missing, ...
    'n_distinct', numel(cache.keys), 'Q', Q, 'K', K, 'Lg', Lg);
end

% =========================================================================
function local_cache_append(fname, key, M)
% APPEND ONE COMPUTED TRIPLE TO THE ON-DISK CACHE, SO THAT A RE-RUN DOES
% NOT REPEAT THE EXPENSIVE EXACT EVALUATION.
newfile = ~exist(fname, 'file');
fid = fopen(fname, 'a');
if fid < 0, return; end
if newfile
    fprintf(fid, 'the_triple,the_mean,the_min,the_max\n');
end
fprintf(fid, '%s,%.17g,%.17g,%.17g\n', key, M.mean, M.min, M.max);
fclose(fid);
end

% =========================================================================
function g = local_grp_get(grp, key)
if isKey(grp, key)
    g = grp(key);
else
    g = struct('n', 0, 'ok', 0, 'miss', 0);
end
end

% =========================================================================
function sha = local_grid_sha(E_nu, E_tau)
% A CANONICAL DIGEST OF THE EDGE LIST, SO THAT EVERY ROW SAYS EXACTLY
% WHICH GRAPH WAS USED.  THE SERIALISATION IS THE EDGE LIST IN THE ORDER
% [E_nu; E_tau], ONE EDGE PER LINE, "a b".
parts = {};
for e = 1:size(E_nu, 1)
    parts{end + 1} = sprintf('nu %d %d', E_nu(e, 1), E_nu(e, 2)); %#ok<AGROW>
end
for e = 1:size(E_tau, 1)
    parts{end + 1} = sprintf('tau %d %d', E_tau(e, 1), E_tau(e, 2)); %#ok<AGROW>
end
sha = md_sha256_text(strjoin(parts, sprintf('\n')));
end

% =========================================================================
function local_selftest(say)
% THE THREE-WAY CERTIFICATION OF THE TRANSFER MATRIX.
%
%   (1) THIS tool's stripe transfer matrix;
%   (2) the round's own FLAT ENUMERATION over all 2^16 states (md_moments);
%   (3) the VENDORED stripe transfer matrix from the production lineage
%       (md_stripe, a different implementation with a different stripe
%       orientation).
%
% ALL THREE MUST AGREE ON THE PER-NODE 0/1 MARGINALS.
K = 4; Lg = 4; Q = 16;
E_nu = zeros((K - 1) * Lg, 2);
E_tau = zeros(K * (Lg - 1), 2);
idn = 0; il = 0;
for k = 1:K
    for l = 1:Lg
        q = (k - 1) * Lg + l;
        if k < K, idn = idn + 1; E_nu(idn, :) = [q, q + Lg]; end
        if l < Lg, il = il + 1; E_tau(il, :) = [q, q + 1]; end
    end
end
dnu = zeros(Q, 1); dtau = zeros(Q, 1);
for e = 1:size(E_nu, 1)
    dnu(E_nu(e, 1)) = dnu(E_nu(e, 1)) + 1;  dnu(E_nu(e, 2)) = dnu(E_nu(e, 2)) + 1;
end
for e = 1:size(E_tau, 1)
    dtau(E_tau(e, 1)) = dtau(E_tau(e, 1)) + 1;  dtau(E_tau(e, 2)) = dtau(E_tau(e, 2)) + 1;
end

eta = 0.4; knu = 0.2; kdel = 0.35;
% (1) THIS tool's transfer matrix
M1 = local_prior_marginals(E_nu, E_tau, K, Lg, Q, eta, knu, kdel);
% (2) the round's own flat enumeration (the 0/1 field of the SAME model)
G4 = md_grid(K, Lg);
S4 = md_states(G4);
h01 = -2 * eta - 2 * (dnu * knu + dtau * kdel);
M2 = md_moments(S4, G4, [h01; 4 * knu; 4 * kdel], '01');
d12 = max(abs(M1.marg - M2.marg(:)));
% (3) the vendored stripe matrix (the production lineage).  ITS STRIPE IS
% ONE DOPPLER ROW (the opposite orientation from this tool's) AND IT IS A
% DIFFERENT IMPLEMENTATION, so the agreement is a real cross-check.
R3 = md_stripe(G4, h01, 4 * knu, 4 * kdel);
d13 = max(abs(M1.marg - R3.marg(:)));
say('  the transfer matrix against the flat enumeration : max diff %.6e', d12);
say('  the transfer matrix against the vendored stripe : max diff %.6e', d13);
assert(d12 < 1e-10, 'MD_V2:SELFTEST', ...
    'the transfer matrix does NOT agree with the exact enumeration (%.3e)', d12);
assert(d13 < 1e-10, 'MD_V2:SELFTEST', ...
    'the transfer matrix does NOT agree with the vendored stripe (%.3e)', d13);
say('  THE SELF-TEST PASSED.');
end

% =========================================================================
function M = local_prior_marginals(E_nu, E_tau, K, Lg, Q, eta, knu, kdel)
% THE EXACT per-node prior marginal, by the Kronecker-structured stripe
% transfer matrix described in the header.
%
% THE MODEL (Ising scale):  p(s) propto exp[ -eta*sum_i s_i
%                + knu * sum_{E_nu} s_i s_j + kdel * sum_{E_tau} s_i s_j ]
% and the 0/1 marginal is E[t_i] = (1 + E[s_i]) / 2.

S = [-1; 1];
% ---- the within-stripe factor (the doppler path) -------------------------
% THE INDEX CONVENTION IS MADE EXPLICIT HERE, BECAUSE IT IS THE ONE THING
% THAT CAN SILENTLY SCRAMBLE A TENSOR CONTRACTION:
%   the state index i (0 .. 2^K-1) has b_k = bitget(i, K-k+1), so b_K IS THE
%   FASTEST-VARYING SPIN AND TENSOR DIMENSION 1 IS b_K.  WITH THIS
%   CONVENTION EVERY OPERATION BELOW IS A **FREE RESHAPE** PLUS A SCALED
%   SUM: NO 17-DIMENSIONAL permute IS EVER NEEDED (A permute of a
%   17-dimensional 2^17 array costs tens of milliseconds, and there are
%   hundreds of them per parameter triple).
%   THE NODE ID OF SPIN k (THE DOPPLER ROW) IN STRIPE l IS q = (k-1)*Lg + l
%   (DELAY-FAST, as nt6_grid.m), AND ITS TENSOR DIMENSION IS K-k+1.
nS = 2 ^ K;
ii = (0:(nS - 1)).';
bits = zeros(nS, K);
for k = 1:K
    bits(:, k) = bitget(ii, K - k + 1);
end
sb = 2 * bits - 1;                       % the +-1 spins
w = exp(-eta * sum(sb, 2) ...
    + knu * sum(sb(:, 1:(K - 1)) .* sb(:, 2:K), 2));
% THE STRIPE FACTOR IS THE SAME FOR EVERY STRIPE: THE ISING FIELD IS
% UNIFORM (-eta FOR EVERY NODE) AND THE DOPPLER STRUCTURE IS THE SAME IN
% EVERY COLUMN.
%
% THE OVERFLOW SAFEGUARD.  THE RAW FORWARD/BACKWARD WEIGHTS OVERFLOW FOR
% THE STRONGEST LEARNED PARAMETERS (eta ~ 1.2 WITH A COUPLING AT THE BOX
% BOUND 0.6): THE UNSCALED FORWARD PASS PRODUCED Inf AND THEREFORE NaN IN
% SIX OF THE 1120 USABLE ROWS.  THE FIX IS TO NORMALISE EVERY PASS; THE
% MARGINAL IS THEN COMPUTED AS A **RATIO**, IN WHICH EVERY SCALING FACTOR
% CANCELS EXACTLY:
%     E[s] = sum_b Fwd(b) Q(b) s(b)  /  sum_b Fwd(b) Q(b)
% (THE PARTITION FUNCTION ITSELF IS NOT NEEDED, AND ANY CONSTANT RESCALING
% OF Fwd OR Q LEAVES THE RATIO UNCHANGED).
w = w / max(w);

% ---- the between-stripe factor (the delay coupling) ---------------------
Pd = exp(kdel * (S * S.'));              % the same 2x2 on every dimension

% ---- the forward pass (over the delay columns) --------------------------
% EVERY PASS IS NORMALISED, SO THAT NO INTERMEDIATE OVERFLOWS (SEE THE
% OVERFLOW SAFEGUARD ABOVE).  THE SCALING IS IRRELEVANT TO THE MARGINALS,
% WHICH ARE COMPUTED AS A RATIO.
Fwd = cell(Lg, 1);
Fwd{1} = w;
for l = 1:(Lg - 1)
    T = reshape(Fwd{l}, [2 * ones(1, K)]);
    for k = 1:K
        T = local_contract_dim(T, Pd, k);
    end
    Fw = w .* reshape(T, [], 1);
    Fw = Fw / max(abs(Fw));                 % keep it O(1)
    Fwd{l + 1} = Fw;
end
Z = sum(Fwd{Lg});                           % the (scaled) partition function

% ---- the backward pass and the marginals --------------------------------
% THE BACKWARD WEIGHT R[l](b) IS THE WEIGHT OF THE STRIPES l+1..Lg GIVEN
% STRIPE l = b:
%     R[Lg](b) = 1
%     R[l](b) = sum_{b'} D(b,b') * w(b') * R[l+1](b')
% SO THE FACTOR w MUST BE APPLIED **BEFORE** THE CONTRACTION (it belongs to
% THE STRIPE l+1, WHICH IS THE ONE BEING SUMMED OVER).  APPLYING IT AFTER
% THE CONTRACTION IS A SILENT ERROR: THE SUM STILL LOOKS PLAUSIBLE BUT
% sum_b Fwd[l]*R[l] IS NO LONGER Z.
Qb = ones(2 ^ K, 1);
marg = zeros(Q, 1);
Sg = diag(S);
for l = Lg:-1:1
    if l < Lg
        X = Qb .* w;                      % THE STRIPE FACTOR OF STRIPE l+1
        T = reshape(X, [2 * ones(1, K)]);
        for k = 1:K
            T = local_contract_dim(T, Pd, k);
        end
        Qb = reshape(T, [], 1);
        Qb = Qb / max(abs(Qb));            % keep it O(1)
    end
    % the marginal of the spin k of this stripe:
    %   E[s] = sum_b Fwd{l}(b) * s(b_k) * R[l](b)  /  sum_b Fwd{l}(b) * R[l](b)
    %   (THE RATIO FORM: EVERY SCALING FACTOR CANCELS, SO THE PARTITION
    %   FUNCTION IS NOT NEEDED AND NO PASS CAN OVERFLOW)
    %   THE SIGN IS APPLIED TO THE FORWARD FACTOR **ONLY**: APPLYING IT TO
    %   BOTH FACTORS SQUARES IT AND THE MARGINAL COMES OUT AS 1.
    %   (TENSOR DIMENSION d IS SPIN K-d+1 -- SEE THE INDEX CONVENTION ABOVE)
    for k = 1:K
        d = K - k + 1;
        Ft = reshape(Fwd{l}, [2 * ones(1, K)]);
        A = local_sign_dim(Ft, S, d);
        B = reshape(Qb, [2 * ones(1, K)]);
        num = sum(A(:) .* B(:));
        den = sum(Ft(:) .* B(:));
        es = num / den;
        q = (k - 1) * Lg + l;            % the node id: DELAY-FAST (k row, l column)
        marg(q) = (1 + es) / 2;           % the 0/1 marginal
    end
end

M = struct('marg', marg, 'mean', mean(marg), 'min', min(marg), 'max', max(marg), ...
    'Z', Z);
end

% =========================================================================
function B = local_contract_dim(A, M, dim)
% CONTRACT A 2x2 MATRIX ALONG ONE DIMENSION OF A TENSOR:
%     B(..., v, ...) = sum_u A(..., u, ...) * M(u, v)
%
% IT IS DONE WITH A **FREE RESHAPE** AND TWO SCALED SUMS, WITH NO permute AT
% ALL.  IT RELIES ON THE INDEX CONVENTION OF THE CALLER: dimension 1 IS THE
% FASTEST-VARYING SPIN, SO THE FLAT INDEX OF THE ARRAY IS
%     1 + sum_e (idx_e - 1) * 2^(e-1)
% AND THE GROUPING (low, idx_dim, high) IS EXACTLY reshape(A, [pre 2 post]).
nd = ndims(A);
pre = 2 ^ (dim - 1);
post = 2 ^ (nd - dim);
B = reshape(A, [pre, 2, post]);
B1 = reshape(B(:, 1, :), [pre * post, 1]);
B2 = reshape(B(:, 2, :), [pre * post, 1]);
C1 = M(1, 1) * B1 + M(2, 1) * B2;
C2 = M(1, 2) * B1 + M(2, 2) * B2;
out = zeros(pre, 2, post);
out(:, 1, :) = reshape(C1, [pre, 1, post]);
out(:, 2, :) = reshape(C2, [pre, 1, post]);
B = reshape(out, [2 * ones(1, nd)]);
end

% =========================================================================
function B = local_sign_dim(A, S, dim)
% MULTIPLY ONE DIMENSION OF A TENSOR BY THE SIGN VECTOR S (= [-1; +1]).
% ALSO A FREE RESHAPE (NO permute).
nd = ndims(A);
pre = 2 ^ (dim - 1);
post = 2 ^ (nd - dim);
B = reshape(A, [pre, 2, post]);
out = zeros(pre, 2, post);
out(:, 1, :) = S(1) * B(:, 1, :);
out(:, 2, :) = S(2) * B(:, 2, :);
B = reshape(out, [2 * ones(1, nd)]);
end

% =========================================================================
function m = local_bp_mean(E, kapE, Q, eta)
% THE ZERO-EVIDENCE BP PRIOR MARGINAL.
%
% IT IS THE VENDORED COPY OF THE PRODUCTION'S OWN BP (md_bp_ref, a copy of
% tud_bp, which is itself a copy of bp_core_field_local), AND IT IS THE
% MODULE THE ATTRIBUTION ROUND ACTUALLY USED FOR ITS PRIOR MARGINAL:
%   00_research/runs/EXP-20261126-NTN-MRF-ATTRIB/src/attr_run.m:189,192,202
%       p = tud_prior_marginal(Ct, S.G);
%   项目迁移/experiments/BGMRF_TDLC_UAMP_BP_EM_DIAG_20261029/src/
%       tud_prior_marginal.m:18-23
%           bp = tud_bp(logLR, E, kapE, Q, h0, C.bp_damping, C.bp_maxit, C.bp_tol);
% SO THE BP AT THE INITIAL PARAMETERS HERE MUST REPRODUCE THE ATTRIBUTION
% ROUND'S RECORDED VALUE -- that is the control for the whole table.
% NB: h0 MUST BE A Q-VECTOR (the upstream writes h0 = -2*C.eta*ones(Q,1),
% tud_prior_marginal.m:21); A SCALAR h0 MAKES h0(src) AN INDEX ERROR.
bp = md_bp_ref(zeros(Q, 1), E, kapE, Q, (-2 * eta) * ones(Q, 1), 0.1, 30, 1e-6);
m = mean(bp.rho);
end

% =========================================================================
function local_say(logf, varargin)
txt = sprintf(varargin{:});
fprintf('%s\n', txt);
fid = fopen(logf, 'a');
fprintf(fid, '%s\n', txt);
fclose(fid);
end
