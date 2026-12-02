function Ck = md_grid_check(G)
%MD_GRID_CHECK  The directed-edge consistency gate.
%
% WHY THIS EXISTS.  The upstream PRIOR_MATCH_DIAG_20261015 helper pmed_grid
% builds E and Ed and then calls sortrows(E) WITHOUT reordering Ed.  Under an
% ISOTROPIC coupling the defect is invisible; under an ANISOTROPIC one the
% per-node marginals move by up to 2.2e-1.  This round IS an anisotropic
% scenario, so the gate is mandatory (P0 audit, section 4.1).
%
% WHAT IS CHECKED (each item is reported separately; ALL must be true):
%   (1) every edge has two distinct endpoints inside 1..Q;
%   (2) no unordered node pair occurs twice in E;
%   (3) E_nu and E_tau are disjoint as unordered pairs, and their sizes are
%       the declared ones;
%   (4) the DIRECTION LABEL of every edge agrees with its COORDINATES:
%       same k and adjacent l => tau, same l and adjacent k => nu;
%   (5) the node degrees recomputed from the edge list equal the coordinate
%       degrees, and the degree histogram equals the declared one;
%   (6) the canonical sort of E (by the unordered pair) carries the direction
%       labels with it -- the exact upstream failure mode.
%
% The function NEVER modifies G.  A corrupted copy of G is fed to it by the
% negative control (tests/t_edge_direction.m).

assert(isstruct(G) && isfield(G, 'E') && isfield(G, 'E_nu') && isfield(G, 'E_tau') ...
    && isfield(G, 'node_k') && isfield(G, 'node_l') && isfield(G, 'edge_dir') ...
    && isfield(G, 'dnu') && isfield(G, 'dtau') && isfield(G, 'deg') ...
    && isfield(G, 'degree_hist') && isfield(G, 'n_nu') && isfield(G, 'n_tau'), ...
    'MD_GRID_CHECK:SHAPE', 'the grid struct is missing a field');

E = G.E;
Q = numel(G.node_k);
nE = size(E, 1);
ck = struct();
ck.n_checks = 6;
ck.ok = false(6, 1);
ck.detail = cell(6, 1);

% ---- (1) endpoint sanity --------------------------------------------------
bad = 0;
for e = 1:nE
    a = E(e, 1);
    b = E(e, 2);
    if a == b || a < 1 || a > Q || b < 1 || b > Q || a ~= fix(a) || b ~= fix(b)
        bad = bad + 1;
    end
end
ck.ok(1) = (bad == 0);
ck.detail{1} = sprintf('%d malformed edges', bad);

% ---- (2) no duplicated unordered pair -------------------------------------
key = zeros(nE, 1);
for e = 1:nE
    lo = min(E(e, 1), E(e, 2));
    hi = max(E(e, 1), E(e, 2));
    key(e) = lo * (Q + 1) + hi;
end
ck.ok(2) = (numel(unique(key)) == nE);
ck.detail{2} = sprintf('%d edges, %d distinct unordered pairs', nE, numel(unique(key)));

% ---- (3) the two direction sub-lists are disjoint and correctly sized -----
kn = zeros(G.n_nu, 1);
for e = 1:G.n_nu
    lo = min(G.E_nu(e, 1), G.E_nu(e, 2));
    hi = max(G.E_nu(e, 1), G.E_nu(e, 2));
    kn(e) = lo * (Q + 1) + hi;
end
kt = zeros(G.n_tau, 1);
for e = 1:G.n_tau
    lo = min(G.E_tau(e, 1), G.E_tau(e, 2));
    hi = max(G.E_tau(e, 1), G.E_tau(e, 2));
    kt(e) = lo * (Q + 1) + hi;
end
ck.ok(3) = (numel(unique(kn)) == G.n_nu) && (numel(unique(kt)) == G.n_tau) ...
    && (numel(intersect(kn, kt)) == 0) ...
    && (G.n_nu + G.n_tau == nE) ...
    && isequal(sort([kn; kt]), sort(key));
ck.detail{3} = sprintf('nu=%d tau=%d total=%d overlap=%d', ...
    G.n_nu, G.n_tau, nE, numel(intersect(kn, kt)));

% ---- (4) the direction label agrees with the coordinates ------------------
mismatch = 0;
for e = 1:nE
    a = E(e, 1);
    b = E(e, 2);
    ka = G.node_k(a); la = G.node_l(a);
    kb = G.node_k(b); lb = G.node_l(b);
    if ka == kb && abs(la - lb) == 1
        want = 2;                                  % tau
    elseif la == lb && abs(ka - kb) == 1
        want = 1;                                  % nu
    else
        want = 0;                                  % not a grid edge at all
    end
    if G.edge_dir(e) ~= want
        mismatch = mismatch + 1;
    end
end
ck.ok(4) = (mismatch == 0);
ck.detail{4} = sprintf('%d edges whose label disagrees with the coordinates', mismatch);

% ---- (5) degrees recomputed from the edge list ---------------------------
dnu = zeros(Q, 1);
dtau = zeros(Q, 1);
for e = 1:G.n_nu
    dnu(G.E_nu(e, 1)) = dnu(G.E_nu(e, 1)) + 1;
    dnu(G.E_nu(e, 2)) = dnu(G.E_nu(e, 2)) + 1;
end
for e = 1:G.n_tau
    dtau(G.E_tau(e, 1)) = dtau(G.E_tau(e, 1)) + 1;
    dtau(G.E_tau(e, 2)) = dtau(G.E_tau(e, 2)) + 1;
end
deg = dnu + dtau;
hist = zeros(5, 1);
for d = 0:4
    hist(d + 1) = sum(deg == d);
end
ck.ok(5) = isequal(dnu, G.dnu) && isequal(dtau, G.dtau) && isequal(deg, G.deg) ...
    && isequal(hist, G.degree_hist);
ck.detail{5} = sprintf('degree histogram [%s]', strtrim(sprintf('%d ', hist)));

% ---- (6) the canonical sort carries the direction labels ------------------
% THE EXACT UPSTREAM FAILURE MODE: pmed_grid calls sortrows(E) on the edge
% list WITHOUT reordering the per-edge coupling vector, so after the sort
% the labels no longer describe the edges.  The check therefore sorts the
% edges, permutes the labels WITH them, and then asks whether the permuted
% labels still agree with the coordinates of the SORTED edges.
[~, ord] = sortrows([min(E(:, 1), E(:, 2)), max(E(:, 1), E(:, 2))]);
labels_sorted = G.edge_dir(ord);
Es = E(ord, :);
labels_direct = zeros(nE, 1);
for e = 1:nE
    a = Es(e, 1);
    b = Es(e, 2);
    if G.node_k(a) == G.node_k(b)
        labels_direct(e) = 2;
    elseif G.node_l(a) == G.node_l(b)
        labels_direct(e) = 1;
    else
        labels_direct(e) = 0;
    end
end
ck.ok(6) = isequal(labels_sorted, labels_direct);
ck.detail{6} = sprintf('%d of %d labels survive the canonical sort', ...
    sum(labels_sorted == labels_direct), nE);

ck.all_ok = all(ck.ok);
Ck = ck;
end
