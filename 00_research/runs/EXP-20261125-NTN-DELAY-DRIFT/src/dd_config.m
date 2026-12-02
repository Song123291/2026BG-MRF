% identity_group: EST

function C = dd_config(round_dir)
%DD_CONFIG  Resolve the round configuration into a numeric struct.
%   C = dd_config(round_dir)
%
%   Two inputs are read:
%     protocol/CONFIG_DRIFT.json    this round's own design and conventions
%     protocol/UPSTREAM_CONFIG.json a byte-identical copy of the upstream
%                                   round's frozen configuration, pinned by
%                                   SHA-256
%
%   The upstream's OWN resolver (ns_config) is used for the upstream
%   numbers, so this round does not carry a second implementation of the
%   configuration expressions. The upstream src directory is added to the
%   path READ-ONLY; its files are recorded in protocol/FROZEN_SHA256.csv
%   as upstream inputs and are NOT part of this round's identity.

if nargin < 1 || isempty(round_dir)
    round_dir = fileparts(fileparts(mfilename('fullpath')));
end

C = struct();
C.dir = round_dir;

drift_path = fullfile(round_dir, 'protocol', 'CONFIG_DRIFT.json');
if exist(drift_path, 'file') ~= 2
    error('DD:CONFIG:MISSING', 'CONFIG_DRIFT.json not found at %s', drift_path);
end
D = jsondecode(fileread(drift_path));

up_cfg_path = fullfile(round_dir, 'protocol', 'UPSTREAM_CONFIG.json');
if exist(up_cfg_path, 'file') ~= 2
    error('DD:CONFIG:UPSTREAM', 'UPSTREAM_CONFIG.json not found at %s', up_cfg_path);
end
sha = dd_sha256_file(up_cfg_path);
if ~strcmp(sha, D.upstream.config_sha256)
    error('DD:CONFIG:SHAMISMATCH', ...
        'UPSTREAM_CONFIG.json SHA-256 %s does not match the pinned %s.', ...
        sha, D.upstream.config_sha256);
end
C.upstream_config_sha256 = sha;

up_src = D.upstream.src_dir;
if exist(up_src, 'dir') <= 0
    error('DD:CONFIG:UPDIR', 'Upstream src directory not found: %s', up_src);
end
addpath(up_src);
up_round_dir = fileparts(up_src);            % .../channel_gen
C.up = ns_config(up_round_dir);

% ---- the round's identity ---------------------------------------------
C.round_id = D.round.id;
C.frozen_on = D.round.created;
C.algorithm_version = D.round.baseline;
C.matlab_version = D.round.matlab_version;
C.max_num_comp_threads = D.round.max_num_comp_threads;

% ---- waveform (a copy, so that a variant can override M) --------------
C.waveform = C.up.waveform;

% ---- geometry -----------------------------------------------------------
C.geom = struct();
C.geom.fc_hz          = C.up.geometry.fc_hz;
C.geom.c_light_mps    = C.up.geometry.c_light_mps;
C.geom.r_earth_m      = C.up.geometry.r_earth_m;
C.geom.altitude_m     = C.up.geometry.altitude_m;
C.geom.v_sat_mps      = C.up.geometry.v_sat_mps;
C.geom.elevation_deg  = C.up.geometry.elevation_deg;
C.geom.slant_range_m  = C.up.geometry.slant_range_m;
C.geom.f_sat_hz       = C.up.common.f_sat_hz;
C.geom.sign_convention = C.up.common.sign_convention;

% ---- the central quantity: the common delay rate ------------------------
% Invert the TR 38.811 Sec.5.3.4.3 common-Doppler closed form through the
% round's sign convention nu = -fc*tau_dot.
C.tau_dot_common_s = -C.geom.f_sat_hz / C.geom.fc_hz;

% ---- interpolation ------------------------------------------------------
C.interp = struct();
C.interp.F    = D.interp.frac_delay_filter_taps;
C.interp.beta = D.interp.frac_delay_beta;

% ---- design, fit, metrics, tolerances, seeds ---------------------------
C.design = D.design;
C.fit    = D.fit_static;
C.metrics_cfg = D.metrics;
C.tol    = D.tolerances;
C.seeds = D.seeds;
C.model  = D.model;
C.upstream = D.upstream;
C.upstream_files_used = D.upstream.files_used;

% ---- derived numbers for the primary design point ----------------------
M = C.waveform.M; N = C.waveform.N; df = C.waveform.df_hz;
C.prim = struct();
C.prim.M = M; C.prim.N = N; C.prim.df_hz = df;
C.prim.fs_hz   = M * df;
C.prim.ts_s    = 1 / (M * df);
C.prim.dtau_s  = 1 / (M * df);
C.prim.dnu_hz  = df / N;
C.prim.useful_samples = M * N;
C.prim.T_obs_s  = N / df;
C.prim.cp_samples = C.waveform.cp_samples;
C.prim.delta_tau_in_frame_s = C.tau_dot_common_s * C.prim.T_obs_s;
C.prim.eta_delay_cells = abs(C.tau_dot_common_s) * C.prim.T_obs_s / C.prim.dtau_s;
C.prim.squint_hz = C.prim.fs_hz * C.tau_dot_common_s;
C.prim.eta_doppler_cells = abs(C.prim.squint_hz) / C.prim.dnu_hz;
% the per-ray bound: |tau_dot| <= |v|/c (far-field first order)
C.prim.v_ue_mps = C.up.mobility.v_ue_kmh_main / 3.6;
C.prim.tau_dot_ray_max_s = C.prim.v_ue_mps / C.geom.c_light_mps;
C.prim.eta_ray_max = abs(C.prim.tau_dot_ray_max_s) * C.prim.T_obs_s / C.prim.dtau_s;
% the DSE significance metric of arXiv:2310.07200 Sec.III.2: (N+2)*M*|tau_dot|
C.prim.dse_significance = (N + 2) * M * abs(C.tau_dot_common_s);
C.prim.dse_significance_ray = (N + 2) * M * abs(C.prim.tau_dot_ray_max_s);

% ---- the aliases the freeze tool uses ----------------------------------
C.delta_tau_in_frame_s = C.prim.delta_tau_in_frame_s;
C.eta_delay_cells      = C.prim.eta_delay_cells;
C.squint_hz            = C.prim.squint_hz;
C.eta_doppler_cells    = C.prim.eta_doppler_cells;
C.dse_significance     = C.prim.dse_significance;
C.guard_samples        = C.metrics_cfg.guard_samples;
end
