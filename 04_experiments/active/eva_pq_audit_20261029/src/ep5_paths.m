function info = ep5_paths()
% EP5_PATHS -- put the FROZEN sources on the MATLAB path and record where every
% function actually resolved from.
%
% Exactly two source trees may be reachable:
%   * 项目迁移/current_program_r2          (the authoritative production copy:
%     the four frozen arms fun1/fun3/fun4/fun5, the shared UAMP likelihood
%     module, the GMD helpers, the unified config and the isotropic BG core)
%   * 项目迁移/experiments/ANISOTROPIC_ISING_FIXED_20261015/src
%     (the registered anisotropy experiment: the anisotropic engine and its
%     metadata / edge / coupling helpers)
%
% Other copies of the same file names exist in this project (current_program/,
% UPLOAD_TO_CHATGPT/, docs/) and MUST NOT be reachable -- the resolution paths
% returned here are part of the deliverable and are checked against the
% registered expected paths.
%
% 2026-10-29
persistent cached
if ~isempty(cached), info = cached; return; end

here    = fileparts(mfilename('fullpath'));
proj    = fileparts(fileparts(here));            % .../eva_pq_five_arm_20261028 -> project root
frozen  = fullfile(proj, '项目迁移', 'current_program_r2');
aniso   = fullfile(proj, '项目迁移', 'experiments', ...
                   'ANISOTROPIC_ISING_FIXED_20261015', 'src');

folders = { ...
    fullfile(frozen, 'common'), ...
    fullfile(frozen, 'config'), ...
    fullfile(frozen, 'algorithms', 'gmd_gamp_sbl'), ...
    fullfile(frozen, 'algorithms', 'pc_prior_uamp'), ...
    fullfile(frozen, 'algorithms', 'hb_prior_uamp'), ...
    fullfile(frozen, 'algorithms', 'nig_prior_uamp'), ...
    fullfile(frozen, 'algorithms', 'bgmrf'), ...
    aniso};
for i = 1:numel(folders)
    assert(isfolder(folders{i}), 'EP5:NOPATH', 'missing source folder %s', folders{i});
end

% prepend in reverse order so that 'common' ends up first (uamp_likelihood_paper_local)
for i = numel(folders):-1:1
    addpath(folders{i}, '-begin');
end

expect = { ...
    'fun1_gmd_gamp_sbl_v2',         fullfile(frozen, 'algorithms', 'gmd_gamp_sbl', 'fun1_gmd_gamp_sbl_v2.m'), ...
    'fun3_pcprior_uamp_v2',         fullfile(frozen, 'algorithms', 'pc_prior_uamp', 'fun3_pcprior_uamp_v2.m'), ...
    'fun4_hbprior_uamp_v2',         fullfile(frozen, 'algorithms', 'hb_prior_uamp', 'fun4_hbprior_uamp_v2.m'), ...
    'fun5_nigprior_uamp_v2',        fullfile(frozen, 'algorithms', 'nig_prior_uamp', 'fun5_nigprior_uamp_v2.m'), ...
    'gmd_decomp_v5361',             fullfile(frozen, 'algorithms', 'gmd_gamp_sbl', 'gmd_decomp_v5361.m'), ...
    'gmd_two_module_v5361',         fullfile(frozen, 'algorithms', 'gmd_gamp_sbl', 'gmd_two_module_v5361.m'), ...
    'uamp5_config_v1',              fullfile(frozen, 'config', 'uamp5_config_v1.m'), ...
    'uamp_likelihood_paper_local',  fullfile(frozen, 'common', 'uamp_likelihood_paper_local.m'), ...
    'uamp_bgmrf_eq13_bg_ctrl567_local', fullfile(frozen, 'algorithms', 'bgmrf', 'uamp_bgmrf_eq13_bg_ctrl567_local.m'), ...
    'aniso_uamp_bgmrf_fixed',       fullfile(aniso, 'aniso_uamp_bgmrf_fixed.m'), ...
    'aniso_build_edges',            fullfile(aniso, 'aniso_build_edges.m'), ...
    'aniso_beta_resolve',           fullfile(aniso, 'aniso_beta_resolve.m'), ...
    'aniso_obs_meta_v1',            fullfile(aniso, 'aniso_obs_meta_v1.m'), ...
    'aniso_phi_gate_inputs',        fullfile(aniso, 'aniso_phi_gate_inputs.m')};
% A brace literal is a ROW: the 28 entries above must be folded into 14x2.
expect = reshape(expect, 2, []).';

res = cell(size(expect, 1), 2);
for i = 1:size(expect, 1)
    w = which(expect{i, 1});
    res{i, 1} = expect{i, 1};
    res{i, 2} = w;
    assert(strcmp(w, expect{i, 2}), 'EP5:PATHRESOLVE', ...
        '%s resolves to %s but must resolve to %s', expect{i, 1}, w, expect{i, 2});
end

info = struct();
info.frozen_root = frozen;
info.aniso_root  = aniso;
info.folders     = folders;
info.names       = res(:, 1);
info.resolved    = res(:, 2);
info.expected    = expect(:, 2);
info.all_match   = true;

cached = info;
end
