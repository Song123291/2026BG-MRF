function R = md_stripe(G, h, b_nu, b_tau)
%MD_STRIPE  Exact marginals and per-edge joint probabilities by STRIPE
%            TRANSFER MATRIX -- an algorithm COMPLETELY DIFFERENT from the
%            enumeration in md_moments.  It exists so that the two can
%            cross-check each other.
%
% PROVENANCE (vendored, upstream READ-ONLY):
%   项目迁移/experiments/PRIOR_MATCH_DIAG_20261015/src/pmed_prior_marginals.m
%   The forward / backward / gamma structure below is the upstream's; the
%   upstream's own header documents that its stripe is ONE DOPPLER ROW
%   holding the L delay spins, that the inside-stripe coupling is the delay
%   coupling and the between-stripe coupling is the Doppler coupling, and
%   that it accumulates logZ as an explicit running sum of the per-step
%   normalisers (an earlier version dropped them and desynchronised logZ
%   from the marginals).
%
% CHANGES WITH RESPECT TO THE UPSTREAM (the upstream file is NOT modified):
%   C1  The spin convention is 0/1, not +-1.  Consequently the per-node
%       "weight" is the 0/1 field h_i (upstream: u_i = ell_i/2 - alpha_i)
%       and the couplings are the 0/1-scale b_d (upstream: the Ising
%       kappa_d).  This is the SAME change as the one the production code
%       makes when it writes h0 = prior_logit - 2*C.eta.
%   C2  The per-node field is taken as a Q-vector in NODE-ID order
%       (q = (k-1)*L + l) and is scattered into a K x L matrix by an
%       EXPLICIT LOOP, so that no reshape/transpose convention can ever be
%       silently wrong (upstream does the same for its alpha/ell vectors).
%   C3  The per-EDGE JOINT probabilities E[t_a t_b] are returned in addition
%       to the per-node marginals.  The upstream stops at the marginals; the
%       edge joints need the adjacent-stripe joint, which is formed here
%       from the SAME forward/backward quantities.
%   C4  The couplings are scalar per direction (this round's grid has one
%       coupling per direction), so the per-step coupling vector is all ones.
%
% WHAT IS RETURNED
%   R.logZ, R.marg (Q x 1), R.p11 (nE x 1) = E[t_a t_b] per edge in the
%   order of G.E, R.ET (2 x 1) = [E[T_nu]; E[T_tau]], R.norm_err.

K = G.K;
L = G.L;
nS = 2 ^ L;

% ---- the stripe states: one state per row, one spin per column -----------
ws = zeros(nS, L);
idx = (0:(nS - 1)).';
for l = 1:L
    ws(:, l) = bitget(idx, l);
end

% ---- the per-node 0/1 field as a K x L matrix (explicit scatter) ----------
u = zeros(K, L);
h = h(:);
assert(numel(h) == K * L, 'MD_STRIPE:H', 'h must have K*L entries');
for q = 1:(K * L)
    k0 = floor((q - 1) / L);
    l0 = mod(q - 1, L);
    u(k0 + 1, l0 + 1) = h(q);
end

assert(all(isfinite(u(:))), 'MD_STRIPE:UFIN', 'the field has a non-finite entry');
assert(isfinite(b_nu) && isfinite(b_tau), 'MD_STRIPE:BFIN', 'the couplings must be finite');

% ---- inside-stripe products (tau edges) ----------------------------------
if L > 1
    Edel = ws(:, 1:(L - 1)) .* ws(:, 2:L);
else
    Edel = zeros(nS, 0);
end

% ---- per-stripe weight Ds (K x nS) ----------------------------------------
Ds = exp(u * ws.' + b_tau * sum(Edel, 2).');  % C1/C4: one coupling per direction
assert(isequal(size(Ds), [K nS]), 'MD_STRIPE:DS', 'Ds has the wrong shape');
assert(all(isfinite(Ds(:))), 'MD_STRIPE:DSFIN', 'a stripe weight overflowed');

% ---- the transfer matrix between consecutive stripes (nu edges) ----------
nSt = max(K - 1, 0);
M = zeros(nS, nS, nSt);
for k = 1:nSt
    M(:, :, k) = exp(b_nu * (ws * ws.'));
end
assert(all(isfinite(M(:))), 'MD_STRIPE:MFIN', 'the transfer matrix overflowed');

% ---- forward: f_k is the normalised weight of stripes 1..k --------------
Dr = Ds(1, :);
mx = max(Dr);
tf = sum(Dr .* exp(-mx));
logZ = mx + log(tf);
f = (Dr .* exp(-mx)) / tf;
fs = zeros(K, nS);
fs(1, :) = f;
for k = 1:nSt
    g = (permute(M(:, :, k), [2 1]) * reshape(f, nS, 1)) .* reshape(Ds(k + 1, :), nS, 1);
    tg = sum(g);
    assert(tg > 0, 'MD_STRIPE:TG', 'forward step %d produced a non-positive normaliser', k);
    logZ = logZ + log(tg);
    f = reshape(g / tg, 1, nS);
    fs(k + 1, :) = f;
end

% ---- backward: b_k is the normalised weight of stripes k..K --------------
b = ones(1, nS);
bs = zeros(K, nS);
bs(K, :) = b;
for k = nSt:-1:1
    b = reshape(sum(M(:, :, k) .* (Ds(k + 1, :) .* b), 2), 1, nS);
    bs(k, :) = b;
end

% ---- the stripe marginals, and the adjacent-stripe joints (C3) ----------
% IMPLICIT-EXPANSION TRAP (caught during development, 2026-11-27): the per-
% stripe vectors Ds(k+1,:) and bs(k+1,:) must stay ROW vectors.  A column
% vector broadcast against a square matrix is replicated ACROSS THE ROWS, so
% it would index the ROW instead of the COLUMN and would silently put the
% stripe-(k+1) weight on the wrong side of the transfer.  The symptom was a
% stripe marginal proportional to Ds^2 instead of Ds.
Pm = zeros(K, nS);
Gpair = zeros(nS, nS, nSt);
for k = 1:nSt
    g = reshape(fs(k, :), nS, 1) .* (M(:, :, k) .* (Ds(k + 1, :) .* bs(k + 1, :)));
    sg = sum(g(:));
    assert(sg > 0, 'MD_STRIPE:SG', 'the stripe %d weight vanished', k);
    Gpair(:, :, k) = g / sg;                 % the joint of stripes k and k+1
    Pm(k, :) = reshape(sum(g, 2), 1, nS);
    Pm(k, :) = Pm(k, :) / sum(Pm(k, :));
end
Pk = fs(K, :) .* bs(K, :);
Pm(K, :) = Pk / sum(Pk);
assert(max(abs(sum(Pm, 2) - 1)) < 1e-12, 'MD_STRIPE:STRIPENORM', ...
    'a stripe marginal does not sum to 1');

% ---- per-node marginals --------------------------------------------------
marg = zeros(K, L);
for l = 1:L
    sel = reshape(ws(:, l), 1, nS) == 1;
    marg(:, l) = Pm(:, sel) * ones(sum(sel), 1);
end
assert(all(marg(:) > 0 & marg(:) < 1), 'MD_STRIPE:RANGE', 'a marginal fell outside (0,1)');

% ---- per-edge joint probabilities, in the order of G.E -------------------
p11 = zeros(G.nE, 1);
% tau edges: both endpoints live in the SAME stripe
for k = 1:K
    for l = 1:(L - 1)
        e = (k - 1) * (L - 1) + l;
        eE = G.n_nu + e;
        sel = (reshape(ws(:, l), 1, nS) == 1) & (reshape(ws(:, l + 1), 1, nS) == 1);
        p11(eE) = sum(Pm(k, sel));
    end
end
% nu edges: the endpoints live in CONSECUTIVE stripes
for k = 1:(K - 1)
    for l = 1:L
        e = (k - 1) * L + l;
        selA = reshape(ws(:, l), nS, 1) == 1;
        selB = reshape(ws(:, l), 1, nS) == 1;
        p11(e) = sum(sum(Gpair(:, :, k) .* (selA * selB)));
    end
end
assert(all(p11 > 0 & p11 < 1), 'MD_STRIPE:P11RANGE', 'an edge joint probability is outside (0,1)');

ETnu = sum(p11(1:G.n_nu));
ETtau = sum(p11((G.n_nu + 1):end));

R = struct();
R.logZ = logZ;
% RESHAPE-TRAP (caught during development, 2026-11-27): the marginal matrix
% is K x L (row = the nu index k, column = the tau index l) while the node
% id is q = (k-1)*L + l, i.e. the L index must vary FASTEST.  A plain
% reshape(marg,[],1) flattens COLUMN-major and would therefore permute the
% nodes.  Under a uniform field the permutation is invisible; under an
% anisotropic coupling the per-node marginals move by up to 7e-3.  The
% transpose is applied FIRST so that the column-major flattening reproduces
% the node id order.
R.marg = reshape(marg.', [], 1);
R.p11 = p11;
R.ET = [ETnu; ETtau];
R.stripe_marg = Pm;
R.norm_err = abs(sum(Pm(K, :)) - 1);
end
