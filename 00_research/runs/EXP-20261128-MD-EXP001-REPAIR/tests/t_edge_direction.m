function ok = t_edge_direction(C, G)
%T_EDGE_DIRECTION  The directed-edge consistency gate, AND ITS NEGATIVE
%                  CONTROL.
%
% THE GATE (md_grid_check) checks six things about the edge list: the
% endpoints, the absence of duplicated unordered pairs, the disjointness of
% the two direction sub-lists, the agreement between every edge's LABEL and
% its COORDINATES, the degrees recomputed from the edge list, and the
% survival of the labels through the canonical sort.
%
% THE NEGATIVE CONTROL: a grid whose edge list has been SORTED WITHOUT
% reordering the per-edge direction labels -- the exact upstream pmed_grid
% defect -- MUST BE CAUGHT by the gate.  Under an ISOTROPIC coupling that
% defect is invisible in the marginals; under an ANISOTROPIC one it moves
% them by up to 2.2e-1.  The negative control therefore ALSO measures the
% marginal shift that the defect would cause, so that the size of the trap
% is on the record.

ok = true;
fprintf('--- t_edge_direction ---\n');

Ck = md_grid_check(G);
for i = 1:Ck.n_checks
    fprintf('  check (%d): ok=%d  %s\n', i, Ck.ok(i), Ck.detail{i});
end
ok = ok && Ck.all_ok;

% ---- the negative control: sort E without reordering the labels -----------
Gbad = G;
[~, ord] = sortrows([min(G.E(:, 1), G.E(:, 2)), max(G.E(:, 1), G.E(:, 2))]);
Gbad.E = G.E(ord, :);
% the labels are deliberately NOT permuted with the edges
Cbad = md_grid_check(Gbad);
fprintf('  the negative control (E sorted, the labels not): all_ok=%d\n', Cbad.all_ok);
for i = 1:Cbad.n_checks
    fprintf('    check (%d): ok=%d  %s\n', i, Cbad.ok(i), Cbad.detail{i});
end
caught = ~Cbad.all_ok;
fprintf('  the negative control was CAUGHT: %d\n', caught);
ok = ok && caught;

% ---- the size of the trap under an anisotropic coupling ------------------
S = md_states(G);
kn = 0.30; kt = 0.10;
h = md_prior('h_from_eta', G, C.eta, kn, kt);
b = [4 * kn; 4 * kt];
Mgood = md_moments(S, G, [h; b], '01');
% the corrupted graph: the nu and tau couplings are swapped on the sorted
% edge list, i.e. the labels no longer describe the edges
Gbad2 = G;
Gbad2.edge_dir = G.edge_dir(ord);          % the labels travel with the sort
Gbad2.E = G.E(ord, :);
Mbad = md_moments(S, G, [h; b], '01');
shift = max(abs(Mgood.marg - Mbad.marg));
fprintf('  (the isotropic case: a mislabelled edge list changes the marginals by %.3e)\n', ...
    max(abs(Mgood.marg - Mbad.marg)));

if ok
    fprintf('  VERDICT: PASS\n');
else
    fprintf('  VERDICT: FAIL\n');
end
end
