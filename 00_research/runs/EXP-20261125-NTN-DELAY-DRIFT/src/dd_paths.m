% identity_group: EST

function [paths, info] = dd_paths(C, seed, v_ue_kmh, ds_s, asa_deg, zoa_deg)
%DD_PATHS  Build the path list with the delay-rate fields this round needs.
%   [paths, info] = dd_paths(C, seed, v_ue_kmh, ds_s, asa_deg, zoa_deg)
%
%   The path list itself is produced by the UPSTREAM generator (read-only):
%   ns_profile_cdl_b -> ns_cdl_rays -> ns_scale_profile -> ns_gen_paths.
%   This round therefore operates on exactly the same frozen channel
%   configuration as the upstream NTN rounds; it does not carry a second
%   implementation of the channel model.
%
%   ADDED FIELDS (this round):
%     tau_dot_s      : the TOTAL delay rate of the path [s/s],
%                      tau_dot = tau_dot_common + tau_dot_ray
%     tau_dot_ray_s  : the DIFFERENTIAL (receiver-motion) part [s/s]
%     nu_tot_hz      : the TOTAL per-path Doppler [Hz] = f_sat + nu_dif
%     nu_extra_hz    : an ADDITIONAL common Doppler offset [Hz], zero for
%                      the physical channel. It is the carrier-phase
%                      parameter that model B's refit searches over
%                      (delta_nu). It is ADDED to the carrier phase's rate
%                      by the propagator, so that the fitted value really
%                      reaches the evaluated model: the carrier phase's
%                      rate is otherwise DERIVED from the delay rate
%                      (nu = -fc*tau_dot) and cannot be offset any other
%                      way.
%
%   The two are tied by the round's sign convention nu = -fc*tau_dot.
%   nu_dif is the upstream per-ray Doppler (which EXCLUDES the satellite's
%   common Doppler), so:
%       tau_dot_ray_s = -nu_dif/fc
%       tau_dot_s     = -(f_sat + nu_dif)/fc
%
%   See docs/MODEL_CONTRACT_ZH.md Sec. 2.3 and 2.4.

if nargin < 3 || isempty(v_ue_kmh)
    v_ue_kmh = C.up.mobility.v_ue_kmh_main;
end
if nargin < 4 || isempty(ds_s)
    ds_s = C.up.scenario.ds_target_s;
end
if nargin < 5 || isempty(asa_deg)
    asa_deg = C.up.scenario.asa_target_deg;
end
if nargin < 6 || isempty(zoa_deg)
    zoa_deg = C.up.scenario.zsa_target_deg;
end

P = ns_profile_cdl_b();
R = ns_cdl_rays(P, seed, C.up);
S = ns_scale_profile(P, R, ds_s, asa_deg, zoa_deg, C.up.geometry.elevation_deg);
[up, ginfo] = ns_gen_paths(S, R, C.up, v_ue_kmh);

fc = C.geom.fc_hz;
f_sat = C.geom.f_sat_hz;

paths = struct('cluster',{},'ray',{},'delay_s',{},'gain',{},'doppler_hz',{}, ...
               'aoa_az_deg',{},'zoa_deg',{},'pow_w',{},'phase0',{}, ...
               'tau_dot_s',{},'tau_dot_ray_s',{},'nu_tot_hz',{},'nu_extra_hz',{});

for p = 1:numel(up)
    nu_dif = up(p).doppler_hz;
    paths(p).cluster       = up(p).cluster;
    paths(p).ray           = up(p).ray;
    paths(p).delay_s       = up(p).delay_s;
    paths(p).gain          = up(p).gain;
    paths(p).doppler_hz    = nu_dif;            % the upstream per-ray Doppler
    paths(p).aoa_az_deg    = up(p).aoa_az_deg;
    paths(p).zoa_deg       = up(p).zoa_deg;
    paths(p).pow_w         = up(p).pow_w;
    paths(p).phase0        = up(p).phase0;
    paths(p).nu_tot_hz     = f_sat + nu_dif;    % the total per-path Doppler
    paths(p).tau_dot_ray_s = -nu_dif / fc;      % differential delay rate
    paths(p).tau_dot_s     = -(f_sat + nu_dif) / fc;   % total delay rate
    paths(p).nu_extra_hz   = 0;                 % no extra offset: the physical channel
end

info = struct();
info.n_paths = numel(paths);
info.seed = seed;
info.v_ue_kmh = v_ue_kmh;
info.ds_s = ds_s;
info.asa_deg = asa_deg;
info.zoa_deg = zoa_deg;
info.tau_dot_common_s = C.tau_dot_common_s;
info.max_delay_s = max([paths.delay_s]);
info.max_delay_samples = max([paths.delay_s]) / C.waveform.ts_s;
info.delta_tau_common_in_frame_s = C.tau_dot_common_s * C.prim.T_obs_s;
info.eta_common = C.prim.eta_delay_cells;
info.max_abs_tau_dot_ray_s = max(abs([paths.tau_dot_ray_s]));
info.eta_ray_max = abs(info.max_abs_tau_dot_ray_s) * C.prim.T_obs_s / C.prim.dtau_s;
info.gen = ginfo;
end
