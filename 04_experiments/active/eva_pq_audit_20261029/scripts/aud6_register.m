function reg = aud6_register()
% AUD6_REGISTER -- freeze and register everything the formal test depends on.
%
% Registers, with SHA-256:
%   * the frozen algorithm sources (identity + which-resolution path);
%   * the shared frozen assets they read at run time;
%   * this round's own code (src/, scripts/) and its protocol documents;
%   * the geometry (pilot band, candidate grid, node order, observation set,
%     MRF edge list) and its hashes;
%   * the DEV-frozen arm parameters (params/frozen_params.mat) and the
%     convergence-acceptance file it was selected under;
%   * the seeds and the acceptance results.
%
% Output: registry/AUDIT_REGISTRY.txt, registry/audit_registry.mat
%
% 2026-10-29
here = fileparts(mfilename('fullpath'));
root = fileparts(here);
addpath(fullfile(root, 'src'));

info = ep5_paths();                     % asserts every frozen resolution path
C    = ep5_config();
geom = ep5_geom(C);

% ------------------------------------------------------- the frozen params
pf = fullfile(root, 'params', 'frozen_params.mat');
assert(isfile(pf), 'AUD6:NOPARAMS', 'no frozen parameter file at %s', pf);
S = load(pf); F = S.F;
parFrozen = F.selected;

% ------------------------------------------------------------- the geometry
regdir = fullfile(root, 'registry');
if ~isfolder(regdir), mkdir(regdir); end

% ------------------------------------------------- 1. the frozen algorithm code
nF = numel(info.names);
frozen_name = info.names; frozen_path = info.resolved;
frozen_sha = cell(nF,1);
for i = 1:nF
    assert(strcmp(frozen_path{i}, info.expected{i}), 'AUD6:REG_PATH', ...
        '%s resolves to %s, expected %s', frozen_name{i}, frozen_path{i}, info.expected{i});
    frozen_sha{i} = ep5_sha256_file(frozen_path{i});
end

% the shared assets the arms read at run time
shared = { fullfile(info.frozen_root, 'config', 'uamp5_config_v1.m'), ...
           fullfile(info.frozen_root, 'common', 'cand_grid_local.m'), ...
           fullfile(info.frozen_root, 'common', 'case_builder_v1.m'), ...
           fullfile(info.frozen_root, 'algorithms', 'gmd_gamp_sbl', 'validate_inputs.m') };
shared_sha = cell(numel(shared),1);
for i = 1:numel(shared)
    if isfile(shared{i}), shared_sha{i} = ep5_sha256_file(shared{i}); end
end

% ------------------------------------------------------- 2. this round's assets
own = local_list_m(fullfile(root, 'src'));
own = [own; local_list_m(fullfile(root, 'scripts'))];
own = [own; local_list_m(fullfile(root, 'protocol'))];
own_sha = cell(numel(own),1);
for i = 1:numel(own)
    own_sha{i} = ep5_sha256_file(own{i});
end

% --------------------------------------------------------- 3. the geometry hash
h_obs   = local_sha_int(geom.obsIndex(:));
h_E     = local_sha_int(geom.E(:));
h_nodes = local_sha_int([geom.node_k(:) geom.node_l(:)]);
h_pilot = local_sha_int(geom.pilot_cols(:));

% --------------------------------------- 4. the anisotropy-side cross-check
ROOT = aniso_root();
meta = aniso_obs_meta_v1(ROOT, geom.obs_meta);
G = aniso_build_edges(meta, geom.E, geom.Ed);
assert(isequal(G.E, geom.E) && isequal(G.Ed, geom.Ed), 'AUD6:REG_EDGE', ...
    'the registered edge list disagrees with the anisotropy-side derivation');
G0 = aniso_build_edges(meta, [], []);
assert(isequal(G0.E, geom.E), 'AUD6:REG_EDGE2', ...
    'the registered edge list is not the coordinate-derived one');

% ------------------------------------------------------------- 5. write it out
fid = fopen(fullfile(regdir, 'AUDIT_REGISTRY.txt'), 'w');
assert(fid >= 0, 'AUD6:REG_OPEN', 'cannot write the registry');
c = onCleanup(@() fclose(fid));

fprintf(fid, 'EVA P<Q FIVE-ARM ROUND -- AUDIT-PHASE REGISTRY\n');
fprintf(fid, 'round      : EVA_PQ_AUDIT_20261029\n');
fprintf(fid, 'registered : %s\n', datestr(now, 'yyyy-mm-dd HH:MM:SS'));
fprintf(fid, 'root       : %s\n\n', root);

fprintf(fid, '== PHYSICS (task-fixed, unchanged) ==\n');
fprintf(fid, '  N=%d M=%d cp=%d | df=%.0f Hz fc=%.4g Hz v=%.0f km/h | Fs=%.6g Hz\n', ...
    C.N, C.M, C.cp, C.df, C.fc, C.speed_kmh, C.Fs);
fprintf(fid, '  fd=%.4f Hz | frame=%d samples (%.4f ms) | dnu=%.4f Hz dtau=%.2f ns\n', ...
    C.fd, C.ns, 1000*C.frame_s, C.dnu_bin, C.dtau_bin*1e9);
fprintf(fid, '  path delay ns : %s\n', mat2str(C.path_delay_ns));
fprintf(fid, '  path power dB : %s\n', mat2str(C.path_power_db));
fprintf(fid, '  SNR grid %s dB, sigma2=10^(-SNR/10), pilot symbol power 1, one frame\n', ...
    mat2str(C.snr_grid_dB));
fprintf(fid, '  noise in the time domain, no per-channel energy normalisation\n\n');

fprintf(fid, '== GEOMETRY ==\n');
fprintf(fid, '  pilot band      : %d DD-Doppler columns %s (sha %s)\n', ...
    geom.pilot_band, mat2str(geom.pilot_cols), h_pilot);
fprintf(fid, '  candidate grid  : k = %d..%d (%d) x l = %d..%d (%d), Q = %d\n', ...
    min(geom.cand_k), max(geom.cand_k), geom.K_grid, ...
    min(geom.cand_l), max(geom.cand_l), geom.L_grid, geom.Q);
fprintf(fid, '  node order      : q = (k_idx-1)*L_grid + l_idx  (LAG fastest = the frozen production''s order)\n');
fprintf(fid, '  node coord hash : %s\n', h_nodes);
fprintf(fid, '  observation     : %s, P = %d, seed = %d, columns %s\n', ...
    geom.obs_design, geom.P, geom.obs_seed, mat2str(geom.obs_cols));
fprintf(fid, '  observation hash: %s\n', h_obs);
fprintf(fid, '  MRF graph       : %d edges (DOPPLER %d, DELAY %d), hash %s\n', ...
    size(geom.E,1), geom.n_doppler, geom.n_delay, h_E);
fprintf(fid, '  cross-check     : aniso_obs_meta_v1 VALID; aniso_build_edges agrees on E and Ed;\n');
fprintf(fid, '                   aniso_build_edges re-derives the SAME list from the coordinates\n');
fprintf(fid, '  closure gate    : mean|e|^2 <= %.2e (= %.2f x sigma2 at 30 dB)\n\n', ...
    C.closure_abs_thresh, C.closure_frac_of_noise30);

fprintf(fid, '== SEEDS (DEV / TEST strictly separated) ==\n');
fprintf(fid, '  DEV channels  : %d..%d (%d)\n', min(C.dev_chan_seeds), max(C.dev_chan_seeds), numel(C.dev_chan_seeds));
fprintf(fid, '  TEST channels : %d..%d (%d)\n', min(C.test_chan_seeds), max(C.test_chan_seeds), numel(C.test_chan_seeds));
fprintf(fid, '  noise bases   : dev %d, test %d ; pilot %d ; obs %d\n', ...
    C.dev_noise_base, C.test_noise_base, C.pilot_seed, C.obs_seed);
fprintf(fid, '  noise formula : %s\n\n', geom.obs_meta.noise.noise_seed_formula);

fprintf(fid, '== DEV-FROZEN ARM PARAMETERS (selected under the pre-registered rules) ==\n');
fprintf(fid, '  acceptance file : protocol/CONVERGENCE_ACCEPTANCE_ZH.md (sha %s)\n', ...
    local_sha_of(own, own_sha, 'CONVERGENCE_ACCEPTANCE_ZH.md'));
fprintf(fid, '  frozen_params   : params/frozen_params.mat (sha %s)\n', ...
    ep5_sha256_file(pf));
fprintf(fid, '  frozen at       : %s\n', F.frozen_at);
fprintf(fid, '  all arms converged under the acceptance rules : %d\n\n', F.all_converged);
for id = {'GMD_GAMP_SBL','UAMP_PC_SBL','UAMP_HB_VBI','UAMP_NIG_SBL','BG_ANISO_MRF'}
    c1 = parFrozen.(id{1});
    if isempty(c1)
        fprintf(fid, '  %-16s : NO CONFIGURATION CONVERGED\n', id{1});
    else
        fprintf(fid, '  %-16s : %s\n', id{1}, c1.tag);
    end
    if isfield(F,'bestConfig') && isfield(F.bestConfig, id{1}) && ~isempty(F.bestConfig.(id{1}))
        fprintf(fid, '  %-16s   best DEV NMSE (DIAGNOSTIC only, not converged): %s\n', ...
            '', F.bestConfig.(id{1}).tag);
    end
end
fprintf(fid, '\n');

fprintf(fid, '== FROZEN ALGORITHM SOURCES (which-resolution + SHA-256) ==\n');
for i = 1:nF
    fprintf(fid, '  %-34s %s\n', frozen_name{i}, frozen_sha{i});
    fprintf(fid, '      %s\n', frozen_path{i});
end
for i = 1:numel(shared)
    if ~isempty(shared_sha{i})
        fprintf(fid, '  %-34s %s\n', ['shared:' local_name(shared{i})], shared_sha{i});
    end
end
fprintf(fid, '\n== THIS ROUND''S OWN ASSETS (SHA-256) ==\n');
for i = 1:numel(own)
    fprintf(fid, '  %-44s %s\n', local_name(own{i}), own_sha{i});
end
fprintf(fid, '\n== END OF REGISTRY ==\n');

reg = struct();
reg.round = 'EVA_PQ_AUDIT_20261029';
reg.registered_at = datestr(now, 'yyyy-mm-dd HH:MM:SS');
reg.C = C; reg.geom = geom; reg.F = F;
reg.frozen_name = frozen_name; reg.frozen_path = frozen_path; reg.frozen_sha = frozen_sha;
reg.shared_path = shared; reg.shared_sha = shared_sha;
reg.own_path = own; reg.own_sha = own_sha;
reg.hash_obs = h_obs; reg.hash_E = h_E; reg.hash_nodes = h_nodes; reg.hash_pilot = h_pilot;
reg.params_sha = ep5_sha256_file(pf); reg.all_converged = F.all_converged;
save(fullfile(regdir, 'audit_registry.mat'), 'reg');
fprintf('audit registry written: %s\n', fullfile(regdir, 'AUDIT_REGISTRY.txt'));
end

% =======================================================================
function files = local_list_m(folder)
d = dir(fullfile(folder, '*.m'));
files = cell(numel(d),1);
for i = 1:numel(d), files{i} = fullfile(folder, d(i).name); end
if isfolder(folder)
    md = dir(fullfile(folder, '*.md'));
    for i = 1:numel(md), files{end+1,1} = fullfile(folder, md(i).name); end
end
files = files(:);
end

function h = local_sha_int(a)
h = ep5_sha256_bytes(typecast(a(:), 'uint8'));
end

function h = local_sha_of(paths, shas, name)
h = '';
for i = 1:numel(paths)
    if strcmp(local_name(paths{i}), name), h = shas{i}; return; end
end
end

function n = local_name(p)
[~, b, e] = fileparts(p);
n = [b e];
end
