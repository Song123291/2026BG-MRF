function reg = ep5_register_geometry()
% EP5_REGISTER_GEOMETRY -- freeze and register everything the formal test
% depends on, BEFORE the formal test runs.
%
% Registers, with SHA-256:
%   * the 14 FROZEN source files (identity + content hash) and the `which`
%     resolution path of every one of them;
%   * this round's own sources (src/*.m, scripts/*.m) and the protocol file;
%   * the geometry: pilot band, candidate grid, node order, observation set
%     (cell list + hash), MRF edge list (hash), obs_meta;
%   * the arm parameter set and where it came from.
%
% Cross-checks (independent of the round's own construction):
%   * geom.obs_meta is validated by aniso_obs_meta_v1 (the anisotropy side's
%     own validator);
%   * the MRF edge list is re-derived by aniso_build_edges from the
%     COORDINATES and compared entry by entry (rows and direction labels).
%
% Outputs: registry/GEOMETRY_REGISTRY.txt (human readable) and
%          registry/geometry_registry.mat (machine readable).
%
% 2026-10-29
here = fileparts(mfilename('fullpath'));
root = fileparts(here);
addpath(fullfile(root, 'src'));

info = ep5_paths();                     % asserts every frozen resolution path
C    = ep5_config();
geom = ep5_geom(C);
par  = ep5_params(C, geom);

% ------------------------------------------------ 1. frozen code registry ---
nF = numel(info.names);
frozen_name = info.names;
frozen_path = info.resolved;
frozen_sha  = cell(nF,1);
for i = 1:nF
    assert(strcmp(frozen_path{i}, info.expected{i}), 'EP5:REG_PATH', ...
        'frozen file %s resolves to an unexpected path', frozen_name{i});
    frozen_sha{i} = ep5_sha256_file(frozen_path{i});
end

% also the shared frozen assets the arms read at run time
shared = { fullfile(info.frozen_root, 'config', 'uamp5_config_v1.m'), ...
           fullfile(info.frozen_root, 'common', 'cand_grid_local.m') };
shared_sha = cell(numel(shared),1);
for i = 1:numel(shared)
    if isfile(shared{i}), shared_sha{i} = ep5_sha256_file(shared{i}); end
end

% ------------------------------------------------- 2. own asset registry ---
own = local_list_m(fullfile(root, 'src'));
own = [own; local_list_m(fullfile(root, 'scripts'))];
own = [own; local_list_m(fullfile(root, 'protocol'))];
own_sha = cell(numel(own),1);
for i = 1:numel(own)
    own_sha{i} = ep5_sha256_file(own{i});
end

% ------------------------------------------- 3. independent graph check ---
ROOT = aniso_root();
meta = aniso_obs_meta_v1(ROOT, geom.obs_meta);      % anisotropy-side validator
G    = aniso_build_edges(meta, geom.E, geom.Ed);     % validate + label our list
assert(isequal(G.E, geom.E), 'EP5:REG_EDGE_MISMATCH', ...
    'edge list differs from the one aniso_build_edges derives from the coordinates');
assert(isequal(G.Ed, geom.Ed), 'EP5:REG_EDIR_MISMATCH', ...
    'edge direction labels differ from the coordinate-derived ones');
assert(G.n_doppler == geom.n_doppler && G.n_delay == geom.n_delay, ...
    'EP5:REG_EDCOUNT', 'edge counts differ');
% Independent RE-DERIVATION of the whole list from the coordinates alone
% (aniso_build_edges with no input list uses a different construction path).
G0 = aniso_build_edges(meta, [], []);
assert(isequal(G0.E, geom.E), 'EP5:REG_EDGE_REDERIVE', ...
    'the registered edge list is not the one derived from the coordinates');

% -------------------------------------------------------- 4. hashes -------
h_obs   = local_sha_int(geom.obsIndex(:));
h_E     = local_sha_int(geom.E(:));
h_nodes = local_sha_int([geom.node_k(:) geom.node_l(:)]);
h_pilot = local_sha_int(geom.pilot_cols(:));

% ------------------------------------------------------ 5. write it out ---
regdir = fullfile(root, 'registry');
if ~isfolder(regdir), mkdir(regdir); end

fid = fopen(fullfile(regdir, 'GEOMETRY_REGISTRY.txt'), 'w');
assert(fid >= 0, 'EP5:REG_OPEN', 'cannot write the registry');
c = onCleanup(@() fclose(fid));

fprintf(fid, 'EP5 GEOMETRY AND FROZEN-CODE REGISTRY\n');
fprintf(fid, 'round          : EVA_PQ_FIVE_ARM_20261028\n');
fprintf(fid, 'registered     : %s\n', datestr(now, 'yyyy-mm-dd HH:MM:SS'));
fprintf(fid, 'protocol file  : protocol/GEOMETRY_ZH.md (sha256 %s)\n', local_sha_of(own, own_sha, 'GEOMETRY_ZH.md'));
fprintf(fid, '\n');
fprintf(fid, '== PHYSICS (fixed by the task, not changeable) ==\n');
fprintf(fid, '  N=%d  M=%d  cp=%d  df=%.0f Hz  fc=%.4g Hz  v=%.0f km/h\n', ...
    C.N, C.M, C.cp, C.df, C.fc, C.speed_kmh);
fprintf(fid, '  Fs=%.6g Hz  fd_max=%.6f Hz  frame=%d samples (%.6f ms)\n', ...
    C.Fs, C.fd, C.ns, 1000*C.frame_s);
fprintf(fid, '  dnu_bin=%.6f Hz  dtau_bin=%.6f ns  fd_bins=%.4f\n', ...
    C.dnu_bin, C.dtau_bin*1e9, C.fd_bins);
fprintf(fid, '  path_delay_ns = %s\n', mat2str(C.path_delay_ns));
fprintf(fid, '  path_power_db = %s\n', mat2str(C.path_power_db));
fprintf(fid, '  snr_grid_dB   = %s   sigma2 = 10^(-SNR/10), pilot symbol power 1\n', ...
    mat2str(C.snr_grid_dB));
fprintf(fid, '  noise         : time domain, one frame per trial (L=1), tau_w = tau_eff = sigma2\n');
fprintf(fid, '\n');
fprintf(fid, '== GEOMETRY (EP5_GEOM_V1) ==\n');
fprintf(fid, '  pilot band           : %d DD-Doppler columns %s (sha256 %s)\n', ...
    geom.pilot_band, mat2str(geom.pilot_cols), h_pilot);
fprintf(fid, '  pilot seed           : %d\n', geom.pilot_seed);
fprintf(fid, '  candidate grid       : k = %d..%d (%d), l = %d..%d (%d), Q = %d\n', ...
    min(geom.cand_k), max(geom.cand_k), geom.K_grid, ...
    min(geom.cand_l), max(geom.cand_l), geom.L_grid, geom.Q);
fprintf(fid, '  node order           : q = (k_idx-1)*L_grid + l_idx  (LAG fastest, the frozen production''s order)\n');
fprintf(fid, '  node coordinate hash : %s\n', h_nodes);
fprintf(fid, '  observation design   : %s, P = %d, seed = %d, columns %s\n', ...
    geom.obs_design, geom.P, geom.obs_seed, mat2str(geom.obs_cols));
fprintf(fid, '  observation set hash : %s  (256 cells)\n', h_obs);
fprintf(fid, '  MRF graph            : %d edges (DOPPLER %d, DELAY %d), hash %s\n', ...
    size(geom.E,1), geom.n_doppler, geom.n_delay, h_E);
fprintf(fid, '  graph cross-check    : aniso_obs_meta_v1 VALID; aniso_build_edges labels E/Ed identically;\n');
fprintf(fid, '                        aniso_build_edges re-derives the SAME list from the coordinates\n');
fprintf(fid, '  closure threshold    : mean|e|^2 <= %.3e (= %.2f * sigma2(30 dB))\n', ...
    C.closure_abs_thresh, C.closure_frac_of_noise30);
fprintf(fid, '\n');
fprintf(fid, '== SEEDS ==\n');
fprintf(fid, '  dev  channels : %d .. %d (%d)\n', min(C.dev_chan_seeds), max(C.dev_chan_seeds), numel(C.dev_chan_seeds));
fprintf(fid, '  test channels : %d .. %d (%d)\n', min(C.test_chan_seeds), max(C.test_chan_seeds), numel(C.test_chan_seeds));
fprintf(fid, '  noise bases   : dev %d, test %d\n', C.dev_noise_base, C.test_noise_base);
fprintf(fid, '  pilot / obs   : %d / %d\n', C.pilot_seed, C.obs_seed);
fprintf(fid, '\n');
fprintf(fid, '== ARM PARAMETERS (source: %s) ==\n', par.source);
fprintf(fid, '  Tmax_outer = %d (common budget for all five arms)\n', par.Tmax);
fprintf(fid, '  pc.nD = %d, hb.nL = %d (both = L_grid, the fast/LAG axis; the flat\n', par.pc.nD, par.hb.nL);
fprintf(fid, '                coupling therefore runs along the DOPPLER axis, as in the production)\n');
fprintf(fid, '  aniso: v_act=%.6g eta=%.6g kappa=%.6g beta_nu=%.6g beta_tau=%.6g mode=%s\n', ...
    par.aniso.v_act, par.aniso.eta, par.aniso.kappa, par.aniso.beta_nu, par.aniso.beta_tau, par.aniso.mode);
if ~isempty(par.frozen_sha256)
    fprintf(fid, '  DEV-frozen parameter file : %s\n  sha256 : %s\n', par.frozen_file, par.frozen_sha256);
end
fprintf(fid, '\n');
fprintf(fid, '== FROZEN SOURCES (which-resolution + SHA-256) ==\n');
for i = 1:nF
    fprintf(fid, '  %-32s %s\n', frozen_name{i}, frozen_sha{i});
    fprintf(fid, '      %s\n', frozen_path{i});
end
for i = 1:numel(shared)
    if ~isempty(shared_sha{i})
        fprintf(fid, '  %-32s %s\n', ['shared:' short_name(shared{i})], shared_sha{i});
    end
end
fprintf(fid, '\n');
fprintf(fid, '== THIS ROUND''S OWN ASSETS (SHA-256) ==\n');
for i = 1:numel(own)
    fprintf(fid, '  %-44s %s\n', short_name(own{i}), own_sha{i});
end
fprintf(fid, '\n== END OF REGISTRY ==\n');

reg = struct();
reg.round = 'EVA_PQ_FIVE_ARM_20261028';
reg.registered_at = datestr(now, 'yyyy-mm-dd HH:MM:SS');
reg.C = C;
reg.geom = geom;
reg.par = par;
reg.frozen_name = frozen_name;
reg.frozen_path = frozen_path;
reg.frozen_sha  = frozen_sha;
reg.shared_path = shared;
reg.shared_sha  = shared_sha;
reg.own_path = own;
reg.own_sha  = own_sha;
reg.hash_obs = h_obs;
reg.hash_E = h_E;
reg.hash_nodes = h_nodes;
reg.hash_pilot = h_pilot;
reg.graph_crosscheck = 'aniso_build_edges: E and Ed identical to the coordinate-derived list';
reg.meta_validated = true;
save(fullfile(regdir, 'geometry_registry.mat'), 'reg');

fprintf('registry written: %s\n', fullfile(regdir, 'GEOMETRY_REGISTRY.txt'));
fprintf('  Q = %d, P = %d (P<Q: %s), edges = %d\n', geom.Q, geom.P, ...
    mat2str(geom.P < geom.Q), size(geom.E,1));
fprintf('  obs hash %s\n  edge hash %s\n', h_obs, h_E);
end

% =======================================================================
function files = local_list_m(folder)
d = dir(fullfile(folder, '*.m'));
files = cell(numel(d),1);
for i = 1:numel(d)
    files{i} = fullfile(folder, d(i).name);
end
if isfolder(folder)
    md = dir(fullfile(folder, '*.md'));
    for i = 1:numel(md)
        files{end+1,1} = fullfile(folder, md(i).name);
    end
end
files = files(:);
end

function h = local_sha_int(a)
h = ep5_sha256_bytes(typecast(a(:), 'uint8'));
end

function h = local_sha_of(paths, shas, name)
h = '';
for i = 1:numel(paths)
    if strcmp(short_name(paths{i}), name), h = shas{i}; return; end
end
end

function n = short_name(p)
[~, b, e] = fileparts(p);
n = [b e];
end
