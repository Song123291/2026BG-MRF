function out = uamp_bgmrf_eq13_bg_ctrl567_local(Y, Phi, v_act, tau_w, eta, kappa, graph, prior_logit, prm)
% UAMP_BGMRF_EQ13_BG_CTRL567_LOCAL -- V567 derived production module for the
% V567 SEVEN-arm known-noise condition-number experiment. V567 derivation base =
% uamp_bgmrf_eq13_bg_ctrl_local.m (the frozen V567-PRIOR ctrl module, V567 untouched):
% V567 GATE-ONLY change, and the ONLY V567 functional change is the registered
% V567 construction version string of the ctrl contract gate:
%   V567-PRIOR gate: strcmp(C.version, 'V566_CTRL_V1')
%   V567 gate:       strcmp(C.version, 'V567_NOISEFIX_V1')
% V567 rationale: checkpoints and ctrl contracts must carry the NEW V567
% V567 experiment identity so old-experiment samples are structurally impossible
% V567 to reuse (enforced by the UBS13C:VERSION gate here and the V567:RESUME-MISMATCH
% V567 chunk gate in fig2_v567_cond_formal.m). Every V567 changed line carries a V567
% V567 marker; the line-level diff is frozen in results/V5.6.7/fig2_v567_diff.csv. The
% V567 numeric body (UAMP sweeps, BG evidence, BP, posterior moments, stop logic and
% V567 all local functions) is byte-identical to the frozen prior module; the legacy
% V567 phi_ref path and the test-only test_mode path are byte-identical. Behavioral
% V567 bitwise regression of V567-vs-prior module outputs (version metadata aside)
% V567 is re-proven in the V567 acceptance (fig2_v567_accept.m, A3).
% ----------------------- end V567 derivation header ---------------------------------
% V566 Gate contract (replaces, not removes, the V5.4.3 fingerprint gate):
%   - V566 legacy frozen-matrix path prm.phi_ref: UNCHANGED (bitwise);
%   - V566 test_mode=true: UNCHANGED, TEST ONLY, never a production channel;
%   - V566 NEW controlled-matrix path prm.ctrl (production): requires the registered
%     V566 contract struct with fields version/target_cond/actual_cond/uv_stream/
%     channels_segment/matrix_sha256/grid_id/normalization; the V566 module verifies
%     squareness, finiteness, the V566 matrix self-hash, the construction version, the
%     V566 grid->graph coordinate consistency, and (from the one-time SVD it already
%     computes) the V566 registered normalization and target/actual condition number.
%     V566 set membership in the registered experiment is enforced by the formal driver,
%     which builds matrices ONLY from the registered V566 construction recipe.
% V566: Original module stays READ-ONLY with its hash unchanged.
%
% --------------------------- V5.6.6 derivation header (marker-bearing) -----------
% V566 derivation: GATE-ONLY from uamp_bgmrf_eq13_bg_local.m (frozen); diff frozen in
% V566 results/V5.6.6/fig2_v566_ctrl_diff.csv; V566 R1 bitwise regression is the binding proof
% V566: that no numeric line changed. Registered tolerances: ACTUAL_COND rel 1e-6,
% V566 NORM abs 1e-9, TARGET_COND registration rel 1e-9 (see fig2_v566_prereg.csv).
% V566 derivation-header end.

if nargin < 9, prm = struct(); end
if ~isfield(prm, 'T'),          prm.T = 60; end
if ~isfield(prm, 'tol'),        prm.tol = 1e-7; end
if ~isfield(prm, 'damp'),       prm.damp = 0.1; end
if ~isfield(prm, 'bp_damping'), prm.bp_damping = 0.1; end
if ~isfield(prm, 'bp_maxit'),   prm.bp_maxit = 30; end
if ~isfield(prm, 'bp_tol'),     prm.bp_tol = 1e-6; end
if ~isfield(prm, 'h_ref'),      prm.h_ref = []; end
P = size(Phi, 1); Q = size(Phi, 2);
assert(P == size(Y, 1), 'UBS13:DIM_Y', ...
    'Y rows %d vs Phi rows %d', size(Y,1), P);
assert(isscalar(tau_w) && tau_w > 0 && isfinite(tau_w), 'UBS13:TAUW');
assert(isscalar(v_act) && v_act > 0 && isfinite(v_act), 'UBS13:VACT');
assert(isscalar(eta) && isfinite(eta), 'UBS13:ETA');
assert(isscalar(kappa) && isfinite(kappa), 'UBS13:KAPPA');
if nargin >= 8 && ~isempty(prior_logit)
    prior_logit = prior_logit(:);
    assert(numel(prior_logit) == Q, 'UBS13:LOGIT_DIM');
    use_logit = true;
else
    prior_logit = zeros(Q, 1);
    use_logit = false;
end

% ---------------- V566-CTRL gate (replaces the V5.4.3 fingerprint gate block) ------
% V566 paths: test_mode (unchanged, TEST ONLY) | prm.ctrl (NEW controlled-matrix
% V566 production channel) | prm.phi_ref (legacy frozen-matrix path, byte-identical).
ctrl_mode = false;   % V566-CTRL
if isfield(prm, 'test_mode') && prm.test_mode
    bypass = true;
elseif isfield(prm, 'ctrl') && ~isempty(prm.ctrl) && ~isfield(prm, 'phi_ref')   % V566-CTRL controlled-matrix production channel
    bypass = false; ctrl_mode = true;                                           % V566-CTRL
    C = prm.ctrl;                                                               % V566-CTRL
    reqf = {'version','target_cond','actual_cond','uv_stream','channels_segment','matrix_sha256','grid_id','normalization'};  % V566-CTRL input contract fields
    for kk566 = 1:numel(reqf)                                                   % V566-CTRL
        assert(isfield(C, reqf{kk566}) && ~isempty(C.(reqf{kk566})), ...        % V566-CTRL
            'UBS13C:CONTRACT_FIELD', 'missing or empty contract field %s', reqf{kk566});                           % V566-CTRL
    end                                                                         % V566-CTRL
    assert(strcmp(C.version, 'V567_NOISEFIX_V1'), 'UBS13C:VERSION', 'contract version not the registered V567_NOISEFIX_V1', char(C.version));              % V567 construction version must be the registered one (was V566_CTRL_V1 in the frozen V5.6.6 module)
    assert(strcmp(C.normalization, 'mean_s2_eq_1'), 'UBS13C:NORM_SPEC', 'normalization is not the registered mean_s2_eq_1', char(C.normalization)); % V566-CTRL registered normalization
    assert(P == Q, 'UBS13C:SQUARE', 'controlled matrices must be square, got %d x %d', P, Q);                                                % V566-CTRL square sensing matrix
    assert(all(isfinite(Phi(:))) && all(isfinite(Y(:))), 'UBS13C:NONFINITE', 'Phi or Y contains non-finite entries');                     % V566-CTRL finiteness
    assert(isscalar(C.target_cond) && C.target_cond >= 1 && isfinite(C.target_cond) && ...    % V566-CTRL
        isscalar(C.actual_cond) && C.actual_cond >= 1 && isfinite(C.actual_cond), 'UBS13C:COND_FIELDS', 'target_cond/actual_cond must be finite scalars >= 1'); % V566-CTRL
    if strcmp(C.grid_id, 'EVA_102'), assert(Q == 102, 'UBS13C:GRID', 'grid_id EVA_102 requires Q=102, got %d', Q); end                   % V566-CTRL graph/coefficient grid consistency
    re_u = typecast(real(Phi(:)), 'uint8'); im_u = typecast(imag(Phi(:)), 'uint8');               % V566-CTRL matrix self-hash
    raw8 = [re_u(:); im_u(:)];                                                                    % V566-CTRL
    md = java.security.MessageDigest.getInstance('SHA-256');                                      % V566-CTRL
    u = typecast(md.digest(typecast(raw8(:).', 'int8')), 'uint8');                                % V566-CTRL (typecast bit-reinterpretation, int8() saturation forbidden)
    assert(strcmp(lower(sprintf('%02x', u)), char(C.matrix_sha256)), 'UBS13C:MATRIX_HASH', 'Phi self-hash does not match the registered matrix_sha256');       % V566-CTRL
    ctrl_cond_tol = 1e-6; ctrl_norm_tol = 1e-9;                                                   % V566-CTRL declared in fig2_v566_prereg.csv
elseif isfield(prm, 'phi_ref') && ~isempty(prm.phi_ref)
    bypass = false;
    Mr = prm.phi_ref.M;
    tol_r = 1e-10;
    if isfield(prm.phi_ref, 'tol') && ~isempty(prm.phi_ref.tol)
        tol_r = prm.phi_ref.tol;
    end
    assert(isequal(size(Mr), [P Q]), 'UBS13:FP_DIM');
    if isfield(prm.phi_ref, 'sha256') && ~isempty(prm.phi_ref.sha256)
        re_u = typecast(real(Mr(:)), 'uint8');
        im_u = typecast(imag(Mr(:)), 'uint8');
        raw8 = [re_u(:); im_u(:)];
        md = java.security.MessageDigest.getInstance('SHA-256');
        % typecast reinterprets bits (int8() saturates bytes >= 128)
        u = typecast(md.digest(typecast(raw8(:).', 'int8')), 'uint8');
        assert(strcmp(lower(sprintf('%02x', u)), char(prm.phi_ref.sha256)), ...
            'UBS13:FP_REF_HASH');
    end
    if isfield(prm.phi_ref, 'nnz_pos') && ~isempty(prm.phi_ref.nnz_pos)
        [ri, ci] = find(Phi ~= 0);
        assert(isequal(sortrows([ri ci]), sortrows(prm.phi_ref.nnz_pos)), ...
            'UBS13:FP_NNZ');
    end
    assert(max(abs(Phi(:) - Mr(:))) <= tol_r, 'UBS13:FP_MISMATCH');
else
    error('UBS13C:CONTRACT_REQUIRED', ['V566 production calls MUST provide prm.phi_ref ' ...   % V566-CTRL (id updated; see diff CSV)
        '(frozen matrices) or prm.ctrl (registered controlled matrices); ' ...
        'V566: test_mode=true is the only bypass']);
end

% ---------------- graph gate (order 3): E must exist and participate ------
% An EMPTY edge list is legal (independent-BG degeneracy, B2); a MISSING
% field or an illegal non-empty list fails.
assert(isstruct(graph) && isfield(graph, 'E'), ...
    'UBS13:GRAPH_MISSING', ['graph.E is REQUIRED: the Ising pairwise sum ' ...
        '(Tang WCNC''25 Eq.(13) numbering, NOT this PDF''s Eq.(13)) runs over E']);
E = graph.E;
assert(isempty(E) || (size(E, 2) == 2 ...
    && all(E(:) >= 1 & E(:) <= Q) ...
    && all(E(:,1) ~= E(:,2)) ...
    && all(E(:,1) < E(:,2))), ...
    'UBS13:GRAPH_ILLEGAL', ['graph.E must be E x 2, node ids 1..Q, no ' ...
    'self-loops, each undirected edge stored ONCE as n<m']);
if ~isempty(E)
    key = E(:,1)*1e6 + E(:,2);
    assert(numel(key) == numel(unique(key)), 'UBS13:GRAPH_ILLEGAL', ...
        'duplicate edges in graph.E');
end
nE = size(E, 1);

% one-time SVD (order 4a): Phi = U*Lambda*V^H;  R = U^H*Y;
% A = U^H*Phi = Lambda*V^H;  W_tilde = U^H*W  =>  R = A*h + W_tilde.
[U, Lambda_, ~] = svd(Phi);
R = U' * Y;              % pre-transform: R = U^H*Y (V5.4.6.2 notation)
A = U' * Phi;            % A = U^H*Phi = Lambda*V^H
lambda = real(diag(Lambda_*Lambda_'));   % lambda := Lambda*Lambda^H diag

% ---------------- V566-CTRL svd-based contract checks (gate, not numerics) ---------
if ctrl_mode                                                                             % V566-CTRL
    sv566 = diag(Lambda_);                                                               % V566-CTRL singular values already computed by the one-time SVD
    assert(abs(mean(sv566.^2) - 1) <= ctrl_norm_tol, 'UBS13C:NORM', ...                  % V566-CTRL registered normalization mean(s^2)=1
        'mean(s^2)-1 = %.3e exceeds the registered 1e-9', abs(mean(sv566.^2) - 1));      % V566-CTRL
    cond566 = sv566(1)/sv566(end);                                                       % V566-CTRL measured condition number
    assert(abs(cond566 - C.actual_cond) <= ctrl_cond_tol*C.actual_cond, ...              % V566-CTRL
        'UBS13C:ACTUAL_COND', 'measured cond %.10e != registered %.10e (rel tol 1e-6)', cond566, C.actual_cond);  % V566-CTRL
    assert(abs(C.actual_cond - C.target_cond) <= 1e-9*C.target_cond, 'UBS13C:TARGET_COND', ... % V566-CTRL
        '|actual-target| exceeds the registered 1e-9 relative tolerance');               % V566-CTRL
end                                                                                      % V566-CTRL

nT = prm.T;
rec = nan(nT, 15);
bp_res_rec = nan(nT, 1);
stop_res = Inf; conv = false; iters = nT; stop_reason = 'maxiter';
yn2 = max(sum(abs(Y).^2), eps);
bp_conv_all = true;

% Ising support energy log p(S) -- Tang WCNC'25 Eq.(13) numbering, NOT the
% current PDF's Eq.(13) = p(h|S,Gamma)p(S) -- is evaluated on the CURRENT
% posterior support estimate
% (rho rounded at 0.5), giving the structural prior value each sweep.
h_hat = zeros(Q, 1); vh = v_act; g = zeros(P, 1); q_hat = zeros(Q, 1); vq = 0;
logS_prev = -Inf;
for t = 1:nT
    g_in = g;
    % (b) UAMP sweep
    prmU = struct('mode', 'trace', 'g_init', g);
    oU = uamp_likelihood_paper_local(R, A, lambda, h_hat, vh, tau_w, prmU);
    g = oU.g;
    q_hat = oU.q_hat; vq = oU.vq;

    % (d) BG evidence under the likelihood message
    logL = -log(vq + v_act) - abs(q_hat).^2/(vq + v_act) ...
           + log(vq) + abs(q_hat).^2/vq;

    % (5) MRF-BP fields: pairwise kappa on E, unary = prior_logit - 2*eta
    if use_logit
        h0 = prior_logit - 2*eta;          % explicit single merge
    else
        h0 = -2*eta * ones(Q, 1);
    end
    if nE > 0
        kapE = kappa * ones(nE, 1);
        bp = bp_core_field_local(logL, E, kapE, Q, h0, ...
            prm.bp_damping, prm.bp_maxit, prm.bp_tol);
        rho = bp.rho;
        bp_conv_all = bp_conv_all && bp.converged;
        bp_res_rec(t) = bp.final_res;
    else
        rho = sigmoid_local(logL + h0);
        bp_res_rec(t) = 0;
    end

    % (6) BG posterior moments (CENTERED second moment)
    mu_act  = (v_act/(vq + v_act)) .* q_hat;
    var_act = vq * v_act/(vq + v_act);
    h_new   = rho .* mu_act;
    vh_vec  = rho .* (var_act + abs(mu_act).^2) - abs(h_new).^2;
    vh_vec  = max(vh_vec, 1e-12);
    if t == 1, vh_prev = vh_vec; end
    vh_vec = max((1 - prm.damp)*vh_vec + prm.damp*vh_prev, 1e-12);
    vh_prev = vh_vec;

    rel = norm(h_new - h_hat)/max(norm(h_new), eps);
    h_hat = h_new;
    vh = mean(vh_vec);                     % scalar-UAMP interface adaptation

    % Ising support energy (Tang WCNC'25 Eq.(13) numbering, NOT this PDF's
    % Eq.(13) = p(h|S,Gamma)p(S)): production path evaluates on the CURRENT posterior
    % support estimate (rho rounded at 0.5). TEST-ONLY override: if
    % prm.s_eval is supplied, logS is computed DIRECTLY from that fixed
    % support against graph.E -- used by the B7 fixed-support graph-
    % sensitivity check. Production semantics unchanged (no s_eval).
    if isfield(prm, 's_eval') && ~isempty(prm.s_eval)
        s_est = double(prm.s_eval(:));
        assert(numel(s_est) == Q && all(s_est == 1 | s_est == -1), ...
            'UBS13:S_EVAL', 'prm.s_eval must be a Q x 1 {-1,+1} vector');
        s_eval_used = true;
    else
        s_est = 2*(rho > 0.5) - 1;
        s_eval_used = false;
    end
    logS_und = kappa * sum(s_est(E(:,1)) .* s_est(E(:,2))) - eta * sum(s_est);
    % directed double-count x 1/2 equivalence check
    logS_dir = 0.5 * (2 * kappa * sum(s_est(E(:,1)) .* s_est(E(:,2)))) ...
               - eta * sum(s_est);
    assert(abs(logS_und - logS_dir) < 1e-12, 'UBS13:SQRT_COUNT');
    % FULL actual support prior (V5.4.9.1 diagnostic): adds the node field
    % ell_n = prior_logit (zeros when not supplied => bitwise identical to
    % logS_und). out.logS remains the PURE Ising energy (semantics note in
    % the header); the solver path is unchanged.
    logS_full = logS_und + sum((prior_logit(:)./2) .* s_est);
    logS_prev = logS_und;

    stop_res = norm(Y - Phi*h_hat)/sqrt(yn2/P);
    rec(t, 1) = mean(oU.vp);   rec(t, 2) = norm(oU.p_hat);
    rec(t, 3) = mean(oU.vz);   rec(t, 4) = norm(oU.z_hat);
    rec(t, 5) = mean(oU.tau_g);rec(t, 6) = norm(oU.g);
    rec(t, 7) = norm(q_hat);   rec(t, 8) = vq;
    rec(t, 9) = vh;            rec(t, 10) = mean(rho);
    rec(t, 11) = mean(logL);   rec(t, 12) = bp_res_rec(t);
    rec(t, 13) = stop_res;     rec(t, 14) = norm(g_in);
    rec(t, 15) = rel;
    if rel < prm.tol && t >= 5
        conv = true; iters = t; stop_reason = 'tol'; break;
    end
end

h_out = h_hat;
nonfin = ~all(isfinite(h_out));
if nonfin
    h_out(:) = 0; conv = false; stop_reason = 'nonfinite-reset';
end

out = struct('h_hat', h_out, 'rho', rho, 'vh_vec', vh_vec, 'vh', vh, ...
    'vq', vq, 'q_hat', q_hat, 'conv', conv && bp_conv_all, ...
    'bp_conv', bp_conv_all, 'iters', iters, 'stop_reason', stop_reason, ...
    'stop_res', stop_res, 'rec', rec(1:iters, :), 'bp_res', bp_res_rec(1:iters), ...
    'nonfinite_reset', nonfin, ...
    'state', struct('g', g, 'h_hat', h_hat, 'vh', vh), ...
    'logS', logS_prev, 'logS_directed_form', logS_dir, ...
    'logS_full_prior', logS_full, ...
    's_eval_used', s_eval_used, ...
    'vh_vec_semantics', 'centered-posterior-second-moment', ...
    'fingerprint_bypass', bypass, 'n_edges', nE, ...
    'bp_fields', struct('pairwise', kappa, 'unary_field', -2*eta, ...
                        'logit_merged', use_logit));
if ~isempty(prm.h_ref)
    out.nmse_db = 10*log10(norm(prm.h_ref - h_out)^2/max(norm(prm.h_ref)^2, eps));
end
if ctrl_mode                                                                             % V566-CTRL contract audit (diagnostic output only)
    out.ctrl_audit = struct('version', char(C.version), 'grid_id', char(C.grid_id), ...  % V566-CTRL
        'target_cond', C.target_cond, 'actual_cond_registered', C.actual_cond, ...       % V566-CTRL
        'actual_cond_measured', cond566, 'mean_s2', mean(sv566.^2), ...                  % V566-CTRL
        'uv_stream', char(C.uv_stream), 'channels_segment', char(C.channels_segment), ...% V566-CTRL
        'matrix_sha256', char(C.matrix_sha256));                                         % V566-CTRL
end                                                                                      % V566-CTRL
end

function out = bp_core_field_local(logLR, E, kapE, Q, h0, damping, maxit, tol)
% VERBATIM copy of the production bp_core_field_local (read-only harness;
% source: fig2_bg_mrf_v531_mrf_contribution.m). NOT modified.
if isempty(h0), h0 = zeros(Q, 1); end
nE = size(E, 1);
if nE == 0
    rho = sigmoid_local(logLR + h0);
    out = struct('rho', rho, 'converged', true, 'iters', 0, 'final_res', 0);
    return;
end
src = E(:, 1); dst = E(:, 2);
mfw = zeros(nE, 1); mbk = zeros(nE, 1); msum = zeros(Q, 1);
converged = false; final_res = Inf; iters = maxit;
for it = 1:maxit
    Afw = logLR(src)+h0(src)+msum(src)-mbk;
    Abk = logLR(dst)+h0(dst)+msum(dst)-mfw;
    nfw = lse2_local(kapE+Afw, -kapE)-lse2_local(Afw-kapE, kapE);
    nbk = lse2_local(kapE+Abk, -kapE)-lse2_local(Abk-kapE, kapE);
    nfw = min(max(nfw, -40), 40); nbk = min(max(nbk, -40), 40);
    nfw = damping*mfw+(1-damping)*nfw;
    nbk = damping*mbk+(1-damping)*nbk;
    final_res = max(abs([nfw-mfw; nbk-mbk]));
    msum = msum+accumarray(dst, nfw-mfw, [Q 1])+accumarray(src, nbk-mbk, [Q 1]);
    mfw = nfw; mbk = nbk;
    if final_res <= tol, converged = true; iters = it; break; end
end
rho = sigmoid_local(logLR+h0+msum);
out = struct('rho', rho, 'converged', converged, 'iters', iters, 'final_res', final_res);
end

function s = sigmoid_local(x)
    s = 1./(1 + exp(-x));
end

function s = lse2_local(a, b)
    m = max(a, b);
    s = m + log(exp(a-m) + exp(b-m));
end
