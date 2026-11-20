function out = uamp_likelihood_paper_local(R, A, lambda, h_hat, vh, tau_w, prm)
% UAMP_LIKELIHOOD_PAPER_LOCAL -- paper-faithful UAMP likelihood module.
% PDF source equations (V5.4.9.1 binding mapping -- ORIGINAL-PAGE layout
% evidence results/logs/tmp_v5491_page2_layout.txt, pdftotext -layout p.2;
% SUPERSEDES the V5.4.7 raw-stream mapping, which mis-numbered Eq.(6)-(8)
% from scrambled two-column extraction order; errata:
% docs/Fig2_V5491_equation_number_errata.md):
%   Eq.(5)  Y = Phi*h + W,  W ~ CN(0, sigma^(-1) I_P)  [ideal sensing
%           matrix Phi; NOT a pilot-restricted A_n; single column]
%   (unnumbered display above Eq.(6)): Phi = U*Lambda*V^H
%   Eq.(6)  R = A*h + W_tilde, with unnumbered prose definitions
%           R := U^H*Y, A := U^H*Phi = Lambda*V^H, W_tilde := U^H*W
%   (unnumbered inline def) z := A*h,  z_k = sum_q A_kq h_q
%   Eq.(7)  p(R,z|h) = p(R|z)p(z|h)
%   Eq.(8)  ONE tag covering BOTH product rows:
%           p(R|z) = prod_k CN(r_k; z_k, sigma^(-1));
%           p(z|h) = prod_k delta(z_k - sum_q A_kq h_q).
% The UAMP update steps 5-12 are NOT shown in the template; their source
% is the UAMP paper (Algorithm 1 Part I, "UAMP-Based Hierarchical Sparse
% Channel Estimation for Massive MIMO with Antenna Delay Correlation";
% extraction evidence results/logs/tmp_uamp_alg1.txt) -- never attribute
% them to the template.  V5.4.1 formula fix applied (commander order):
% sigma = 1/tau_w = noise PRECISION enters steps 7-8 (NOT tau_w),
% lambda = real(diag(S*S')) has length P, and the trace mode returns real
% per-step trajectories.
%
% Notation contract (V5.4.1 + V5.4.6.2 unify, binding):
%   tau_w   -- noise VARIANCE (paper dot-symbol, prose "noise variance").
%              MATH formulas write sigma with sigma = 1/tau_w,
%              sigma^(-1) = tau_w; step 7-8 use sigma, step 9 uses
%              sigma^(-1). The CODE keeps the input argument tau_w and sets
%              sigma_inv = tau_w directly (never recomputes 1/sigma) so the
%              arithmetic is bitwise unchanged.
%   lambda  -- paper Input: "lambda := Lambda Lambda^H", Lambda = P x P
%              left-singular diagonal of Phi = U Lambda V^H. Hence
%              lambda = real(diag(S*S')) is P x 1 (asserted). vp, vz,
%              tau_g, g, R, z_hat are all P x 1; q_hat is Q x 1; vq scalar.
%   R       -- TRANSFORMED observation (P x 1 complex) [PDF Eq. (6):
%              R := U^H*Y,
%              computed by the OUTER module; this function receives R, NOT
%              the raw Y]
%   A       -- transformed matrix A = U^H*Phi = Lambda*V^H (P x Q complex,
%              PDF Eq. (6) prose definition); z=A*h (unnumbered PDF
%              definition, z_k = sum_q A_kq h_q) and p(z|h)=prod delta(...)
%              in Eq.(8)
%   vh      -- SCALAR h belief variance (faithful scalar-UAMP interface;
%              element-wise vectors are REJECTED -- caller must explicitly
%              apply vh = mean(vh_vector) and register the adaptation).
%              DECLARATION (V5.4.7 order 6.4): vh = mean(vh_vec) is NOT a
%              full reproduction of the PDF element-wise v_h^(t) .* lambda;
%              it is a registered scalar-interface adaptation, NOT an
%              equivalence.
%   q_hat uses A' (conjugate transpose A^H); A.' is FORBIDDEN.
%
% Steps (paper line numbers; elementwise where vector; time markers per
% V5.4.6.2: incoming g = g^(t-1), outgoing g = g^(t)):
%   5:  vp^(t)    = vh * lambda                     (P x 1; vh SCALAR)
%   6:  p_hat^(t) = A*h_hat - vp^(t).*g^(t-1)       (extrapolation)
%   7:  den^(t)   = 1 + sigma*vp^(t);  vz^(t) = vp^(t)./den^(t)
%   8:  z_hat^(t) = (sigma.*vp^(t).*R + p_hat^(t))./den^(t)
%   9:  tau_g^(t) = 1./(vp^(t) + sigma^(-1))        (sigma^(-1)=tau_w)
%   10: g^(t)     = tau_g^(t) .* (R - p_hat^(t))
%   11: vq_inv^(t) = (1/Q) * real(lambda' * tau_g^(t))   (D = Q)
%   12: q_hat^(t) = h_hat + vq^(t) * (A^H * g^(t))  [CONJUGATE transpose;
%                                                     A.' is FORBIDDEN]
%
% Output message (paper): m_UAMP->h(h) = CN(h; q_hat^(t), vq^(t) * I_Q),
% vq SCALAR. vq^(t) is the UAMP EXTRINSIC likelihood-message variance --
% NOT the BG posterior variance; the two objects must not be conflated
% (V5.4.1 instruction 4 / V5.4.6.2 order 6).
%
% prm fields:
%   .mode   'faithful' (single pass, vh scalar) | 'trace'
%   .g_init initial g (P x 1; default zeros)
%   .q_ref  optional exact reference for the diagnostic err_vs_ref field

if ~isfield(prm, 'mode'),   prm.mode = 'faithful'; end
if ~isfield(prm, 'g_init'), prm.g = zeros(numel(R), 1); else, prm.g = prm.g_init; end

% ---------- input validation (fails fast, honest errors) ----------
validateattributes(R,      {'numeric'}, {'vector', 'finite'}, mfilename, 'R', 1);
validateattributes(A,      {'numeric'}, {'2d', 'finite'},     mfilename, 'A', 2);
P = size(A, 1); Q = size(A, 2);
assert(isscalar(tau_w) && isfinite(tau_w) && tau_w > 0, ...
    'UAMP:TAUW', 'tau_w must be a positive finite scalar (noise VARIANCE)');
assert(numel(R) == P, "UAMP:DIM_R", "R must be %d x 1", P);
assert(isscalar(vh) && isfinite(vh) && vh >= 0, ...
    'UAMP:VH_SCALAR', ['vh must be a nonnegative SCALAR (scalar-UAMP ' ...
    'interface; element-wise variance vectors are rejected, caller must ' ...
    'explicitly apply vh = mean(vh_vector) and register the adaptation)']);
assert(numel(lambda) == P && all(isfinite(lambda)) && all(lambda >= 0), ...
    'UAMP:LAMBDA_P', 'lambda must be a finite nonnegative P x 1 vector (P = %d)', P);
assert(all(size(h_hat) == [Q 1]), 'UAMP:HAT_DIM', 'h_hat must be %d x 1', Q);
assert(numel(prm.g) == P, 'UAMP:G_DIM', 'g must be %d x 1', P);

sigma     = 1/tau_w;                 % noise PRECISION (paper sigma symbol)
sigma_inv = tau_w;                   % sigma^(-1) := tau_w EXACTLY (order 4:
                                     % set, never recomputed, bitwise-safe)
g = prm.g;
tr = struct('vp', {}, 'p_hat', {}, 'vz', {}, 'z_hat', {}, 'tau_g', {}, ...
            'g', {}, 'vq', {}, 'q_hat', {});

% ---------- step 5 ----------
vp = vh * lambda;                          % P x 1 (scalar * vector)
% ---------- step 6: Onsager extrapolation of z = A*h_hat (PDF: z := A*h) ----------
p_hat = A*h_hat - vp.*g;
% ---------- step 7 ----------
den = 1 + sigma*vp;
vz = vp ./ den;
% ---------- step 8 ----------
z_hat = (sigma*vp.*R + p_hat) ./ den;
% ---------- step 9 ----------
tau_g = 1 ./ (vp + sigma_inv);             % sigma^(-1) := tau_w (order 4)
% ---------- step 10 ----------
g = tau_g .* (R - p_hat);
% ---------- step 11 ----------
vq_inv = (1/Q) * real(lambda' * tau_g);    % 1 x P * P x 1 -> scalar
assert(vq_inv > 0, 'UAMP:VQ_INV', 'vq_inv = %.6g <= 0', vq_inv);
vq = 1/vq_inv;
% ---------- step 12 ----------
q_hat = h_hat + vq * (A' * g);             % A^H CONJUGATE transpose

assert(all(isfinite(q_hat)) && isfinite(vq), 'UAMP:FINITE');
assert(isequal(size(q_hat), [Q 1]) && isscalar(vq), 'UAMP:OUT_DIM', ...
    'q_hat must be Q x 1 and vq scalar');
assert(isequal(size(vp,1), P) && isscalar(vq) && numel(tau_g) == P, ...
    'UAMP:DIM_CONTRACT', 'vp/vz/tau_g/g/R are P x 1; q_hat Q x 1; vq scalar');

out = struct('q_hat', q_hat, 'vq', vq, 'vp', vp, 'p_hat', p_hat, ...
    'vz', vz, 'z_hat', z_hat, 'tau_g', tau_g, 'g', g, 'vq_inv', vq_inv, ...
    'sigma', sigma, 'P', P, 'Q', Q);
if strcmp(prm.mode, 'trace')
    out.trace = tr;                        % single-sweep module: one row is
    out.trace(1) = struct('vp', vp, 'p_hat', p_hat, 'vz', vz, 'z_hat', z_hat, ...
        'tau_g', tau_g, 'g', g, 'vq', vq, 'q_hat', q_hat);
end
if isfield(prm, 'q_ref') && ~isempty(prm.q_ref)
    out.err_vs_ref = norm(out.q_hat - prm.q_ref)/max(norm(prm.q_ref), eps);
end
end
