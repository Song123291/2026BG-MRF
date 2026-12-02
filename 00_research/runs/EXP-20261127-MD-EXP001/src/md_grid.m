function G = md_grid(K, L)
%MD_GRID  The 4x4 open-boundary four-neighbour grid with two labelled directions.
%
% DIRECTION NAMING (P0 audit item V5):
%   nu  : the k index changes (a "Doppler-like" direction)
%   tau : the l index changes (a "delay-like" direction)
%   THE NAMING IS A NAMING ONLY.  This round claims NO geometric equivalence
%   with the production TUD grid (17x6).  See card.md, items V4 and V5.
%
% NODE ID: q = (k-1)*L + l,  k = 1..K, l = 1..L.  The l index varies fastest,
%   exactly as in the vendored pmed_prior_marginals (node id q = k0*L + l0 + 1).
%
% EDGE ORDER: E = [E_nu; E_tau].  This mirrors the production convention
%   E = [G.doppler_edges; G.delay_edges] (tud_prior_marginal.m:18).
%
% THE DIRECTED-EDGE CONSISTENCY GATE is md_grid_check; it is deliberately a
%   SEPARATE function so that a deliberately corrupted grid can be fed to it
%   (the negative control of test t_edge_direction.m).

assert(nargin == 2, 'MD_GRID:ARGS', 'md_grid(K,L) needs exactly two arguments');
assert(isnumeric(K) && isnumeric(L) && K == fix(K) && L == fix(L), ...
    'MD_GRID:INT', 'K and L must be integers');
assert(K >= 2 && L >= 2, 'MD_GRID:SIZE', 'K and L must both be at least 2');
assert(K * L <= 16, 'MD_GRID:BIG', 'this round enumerates 2^Q states; Q must be <= 16');

Q = K * L;

% ---- node coordinates -----------------------------------------------------
nk = zeros(Q, 1);
nl = zeros(Q, 1);
q = 0;
for k = 1:K
    for l = 1:L
        q = q + 1;
        nk(q) = k;
        nl(q) = l;
    end
end

% ---- nu edges: k changes, l fixed ----------------------------------------
n_nu = (K - 1) * L;
E_nu = zeros(n_nu, 2);
a = 0;
for k = 1:(K - 1)
    for l = 1:L
        a = a + 1;
        E_nu(a, 1) = (k - 1) * L + l;
        E_nu(a, 2) = k * L + l;
    end
end

% ---- tau edges: l changes, k fixed ---------------------------------------
n_tau = K * (L - 1);
E_tau = zeros(n_tau, 2);
a = 0;
for k = 1:K
    for l = 1:(L - 1)
        a = a + 1;
        E_tau(a, 1) = (k - 1) * L + l;
        E_tau(a, 2) = (k - 1) * L + l + 1;
    end
end

E = [E_nu; E_tau];
nE = size(E, 1);

% ---- degrees --------------------------------------------------------------
dnu = zeros(Q, 1);
dtau = zeros(Q, 1);
for e = 1:n_nu
    dnu(E_nu(e, 1)) = dnu(E_nu(e, 1)) + 1;
    dnu(E_nu(e, 2)) = dnu(E_nu(e, 2)) + 1;
end
for e = 1:n_tau
    dtau(E_tau(e, 1)) = dtau(E_tau(e, 1)) + 1;
    dtau(E_tau(e, 2)) = dtau(E_tau(e, 2)) + 1;
end
deg = dnu + dtau;

% ---- direction label per edge (1 = nu, 2 = tau) ---------------------------
edge_dir = [ones(n_nu, 1); 2 * ones(n_tau, 1)];

% ---- degree histogram over degrees 0..4 -----------------------------------
hist = zeros(5, 1);
for d = 0:4
    hist(d + 1) = sum(deg == d);
end

G = struct();
G.K = K;
G.L = L;
G.Q = Q;
G.n_nu = n_nu;
G.n_tau = n_tau;
G.nE = nE;
G.node_k = nk;
G.node_l = nl;
G.E = E;
G.E_nu = E_nu;
G.E_tau = E_tau;
G.edge_dir = edge_dir;
G.dnu = dnu;
G.dtau = dtau;
G.deg = deg;
G.degree_hist = hist;
end
