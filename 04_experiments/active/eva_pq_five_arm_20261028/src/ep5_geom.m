function geom = ep5_geom(C)
% EP5_GEOM -- FROZEN geometry of the EVA physical round (schema EP5_GEOM_V1).
%
% The geometry fixes every degree of freedom of the linear system:
%   * pilot band     : which DD cells carry the pilot (and the pilot seed),
%   * candidate grid : which (lag, Doppler) pairs may be non-zero,
%   * observation set: which DD cells are read out (and the selection seed),
%   * MRF graph      : the 4-neighbour edges on the candidate grid,
%   * obs_meta       : the ANISO_OBS_META_V1 struct published to the
%                      anisotropy side.
%
% Nothing here may be tuned from the formal-test curves: the file is
% registered with SHA-256 by scripts/ep5_register_geometry.m BEFORE the
% formal run, and the registration is part of the deliverable.
%
% NODE ORDER (contract with ep5_dict / ep5_truth / the frozen arms)
%   q = (k_idx-1)*L_grid + l_idx  ->  the LAG (delay) axis varies FASTEST
%   inside each Doppler row, the DOPPLER axis is the slow one.  This is
%   EXACTLY the order of the frozen production's cand_grid_local
%   (cand_l fastest, cand_k slowest; production: 6 lag values x 17 Doppler
%   values), and it is what makes the frozen arms reproduce their
%   production behaviour here:
%     * the PC arm shifts the flat log-odds by nD = the fast-axis length, so
%       a shift of L_grid couples the SAME lag at ADJACENT Doppler values.
%       In production nD = 6 = the lag count, so the shift of 6 couples
%       (k,l) with (k-1,l) -- the coupling axis is the DOPPLER axis;
%     * the HB arm keeps its hyper-parameter matrix as [nL x nK] with the
%       fast axis (lag) as the ROWS and the slow axis (Doppler) as the
%       COLUMNS, and its column coupling therefore runs along the Doppler
%       axis.  In production that matrix is [6 x 17] = [lag x Doppler].
%   So nD = nL = L_grid here and both block couplings act along the
%   DOPPLER axis, as they do in the frozen production.
%   The MRF edge directions are derived from the COORDINATES (node_k, node_l)
%   by the anisotropy side, so they do not depend on this ordering.
%
% 2026-10-29

geom = struct();
geom.schema_version = 'EP5_GEOM_V1';

% ------------------------------------------------------- pilot band ---------
geom.pilot_band        = 9;                    % occupied DD-Doppler columns
geom.pilot_seed        = C.pilot_seed;
geom.pilot_symbol_power = C.pilot_symbol_power; % unit power per occupied cell
c0 = floor(C.M/2);
geom.pilot_cols = (c0 - floor(geom.pilot_band/2)) + (0:geom.pilot_band-1);

% --------------------------------------------------- candidate grid ---------
% k : fine Doppler index of the frame DFT (1/C.frame_s = 98.6943 Hz per bin).
%     The physical Jakes support is +-C.fd_bins = +-3.004 bins; +-8 covers it
%     with margin.  l : lag in samples (the FIR tap index of the channel).
geom.cand_k = -8:8;
geom.cand_l = 0:24;
geom.K_grid = numel(geom.cand_k);
geom.L_grid = numel(geom.cand_l);
geom.Q      = geom.K_grid * geom.L_grid;       % 425
geom.dnu_bin_hz = C.dnu_bin;
geom.dtau_bin_ns = C.dtau_bin;
geom.fd_bins     = C.fd_bins;

% ------------------------------------------- node coordinates (lag fastest) --
[kg, lg] = meshgrid(geom.cand_k, geom.cand_l);
geom.node_k = kg(:);
geom.node_l = lg(:);
assert(numel(geom.node_k) == geom.Q, 'EP5:GEOM_Q');
assert(size(unique([geom.node_k geom.node_l], 'rows'), 1) == geom.Q, 'EP5:GEOM_BIJ');

% --------------------------------------------------- observation set --------
geom.P         = C.P;
geom.obs_design = 'random';
geom.obs_seed   = C.obs_seed;
geom.obs_cols   = geom.pilot_cols;   % read-out confined to the pilot band
geom.obsIndex   = ep5_pick_obs(C, geom.P, geom.obs_design, geom.obs_seed, geom.obs_cols);
assert(numel(unique(geom.obsIndex)) == geom.P, 'EP5:GEOM_OBSDUP');
assert(geom.P < geom.Q, 'EP5:GEOM_PLTQ', 'P must be strictly smaller than Q');

% --------------------------------------------- MRF graph (4-neighbour) ------
[E, Ed] = local_edges(geom.node_k, geom.node_l, geom.K_grid, geom.L_grid);
geom.E  = E;
geom.Ed = Ed;                       % 2 = DOPPLER (|dk|=1, dl=0); 1 = DELAY
geom.n_doppler = sum(Ed == 2);
geom.n_delay   = sum(Ed == 1);
assert(geom.n_doppler == (geom.K_grid-1)*geom.L_grid, 'EP5:GEOM_EDOP');
assert(geom.n_delay   ==  geom.K_grid*(geom.L_grid-1), 'EP5:GEOM_EDEL');

% ------------------------------- published observation metadata ------------
% Schema ANISO_OBS_META_V1 (see 项目迁移/experiments/*/src/aniso_obs_meta_v1.m).
% The anisotropy side validates this struct; it must therefore describe THIS
% round exactly, not the frozen production grid.
geom.obs_meta = struct();
geom.obs_meta.schema_version = 'ANISO_OBS_META_V1';
geom.obs_meta.Q = geom.Q;
geom.obs_meta.P = geom.P;
geom.obs_meta.node_k = geom.node_k;
geom.obs_meta.node_l = geom.node_l;
geom.obs_meta.K_grid = geom.K_grid;
geom.obs_meta.L_grid = geom.L_grid;
% Set explicitly.  The derive-heuristic inside aniso_obs_meta_v1 compares the
% NUMBER of distinct first differences, which is 2 for BOTH coordinates on a
% rectangular grid and therefore misreports the layout.  In this round the
% LAG coordinate is the fastest-varying one (the frozen production's order).
geom.obs_meta.l_is_fastest = true;
geom.obs_meta.noise = struct( ...
    'convention',   'time_domain_single_frame', ...
    'snrp_db_var',  'snr_db', ...
    'sigma2_expr',  'sigma2 = 10^(-snr_db/10)  [variance per time sample; the RX chain is unitary, so the same variance holds per DD cell]', ...
    'tau_arg_expr', 'tau_w_est = sigma2  [one frame per trial, no L-averaging: L = 1]', ...
    'n_snapshots',  1, ...
    'noise_seed_formula', 'sd = noise_base + (c_index-1)*7 + (s_index-1)', ...
    'noise_base_dev',  C.dev_noise_base, ...
    'noise_base_test', C.test_noise_base, ...
    'unit_modulus_A',  false);
geom.obs_meta.provenance = struct( ...
    'round', 'EVA_PQ_FIVE_ARM_20261028', ...
    'note', ['Published by the physical EVA round.  The noise is added in the ' ...
             'TIME domain with variance sigma2 = 10^(-snr_db/10); one frame per ' ...
             'trial and no historical L-averaging, so the estimator receives ' ...
             'tau_w = sigma2.  The DD dictionary A is NOT unit modulus (it is ' ...
             'the physical CP-OTFS response).']);
geom.obs_meta.source = struct('files', {{}}, 'sha256', {{}});
end

% =======================================================================
function [E, Ed] = local_edges(k, l, Kg, Lg)
% Canonical construction: for every 4-neighbour pair of COORDINATES emit
% (min node id, max node id), doppler direction first, then delay, then sort
% the rows lexicographically.  This is the order the frozen production E4
% asset uses; scripts/ep5_register_geometry.m cross-checks it against
% aniso_build_edges (an independent implementation).
kv = unique(k); lv = unique(l);
acc = zeros(2, (Kg-1)*Lg + Kg*(Lg-1));
Ed  = zeros(size(acc,2), 1);
n = 0;
for a = 1:(Kg-1)                          % doppler: k varies, l fixed
    for b = 1:Lg
        i1 = find(k == kv(a)   & l == lv(b), 1);
        i2 = find(k == kv(a+1) & l == lv(b), 1);
        n = n + 1; acc(:, n) = [min(i1,i2); max(i1,i2)]; Ed(n) = 2;
    end
end
for a = 1:Kg                              % delay: l varies, k fixed
    for b = 1:(Lg-1)
        i1 = find(k == kv(a) & l == lv(b),   1);
        i2 = find(k == kv(a) & l == lv(b+1), 1);
        n = n + 1; acc(:, n) = [min(i1,i2); max(i1,i2)]; Ed(n) = 1;
    end
end
% Sort ONCE, carrying the direction label with the pair.  Sorting the pairs
% alone and permuting the labels separately scrambles half of them.
A2 = [acc(:, 1:n).' Ed(1:n)];
A2 = sortrows(A2, [1 2]);                 % lexicographic in (node1, node2)
E  = A2(:, 1:2);
Ed = A2(:, 3);
end