% identity_group: EST

function [paths, info] = ns_gen_paths(S, R, cfg, v_ue_kmh)
%NS_GEN_PATHS  Assemble the per-ray path list from the scaled ray set.
%   [paths, info] = ns_gen_paths(S, R, cfg, v_ue_kmh)
%
%   S : output of ns_scale_profile (scaled delays and scaled ray angles)
%   R : output of ns_cdl_rays (ray powers, polarisation, couplings)
%   v_ue_kmh : the UE speed; defaults to cfg.mobility.v_ue_kmh_main
%
%   Each path carries:
%     delay_s     : the SCALED cluster delay (all rays of a cluster share
%                   it exactly: TR 38.901 Sec.7.7.1 Step 4 forbids
%                   intra-cluster delay spread for a CDL profile)
%     gain        : sqrt(ray_power) * pol_factor, the complex path gain
%     doppler_hz  : the per-ray projection (TR 38.901 eq. 7.5-25)
%     aoa_az_deg / zoa_deg : the SCALED ray angles

if nargin < 4 || isempty(v_ue_kmh)
    v_ue_kmh = cfg.mobility.v_ue_kmh_main;
end

nc = size(R.aoa_az_deg, 1);
nr = size(R.aoa_az_deg, 2);

paths = struct('cluster',{},'ray',{},'delay_s',{},'gain',{},'doppler_hz',{}, ...
               'aoa_az_deg',{},'zoa_deg',{},'aod_az_deg',{},'zod_deg',{}, ...
               'pow_w',{},'phase0',{},'pol_factor',{});

p = 0;
for n = 1:nc
    for m = 1:nr
        p = p + 1;
        paths(p).cluster    = n;
        paths(p).ray        = m;
        paths(p).delay_s    = S.delay_scaled_s(n);
        paths(p).aoa_az_deg = S.aoa_scaled_deg(n,m);
        paths(p).zoa_deg    = S.zoa_scaled_deg(n,m);
        paths(p).aod_az_deg = S.aod_az_scaled_deg(n,m);
        paths(p).zod_deg    = S.zod_scaled_deg;
        paths(p).pow_w      = R.ray_power(n,m);
        paths(p).phase0     = R.phase0(n,m);
        paths(p).pol_factor = R.pol_factor(n,m);
        paths(p).gain       = sqrt(R.ray_power(n,m)) * R.pol_factor(n,m);
    end
end

% --- per-ray Doppler: TR 38.901 eq. (7.5-25) -----------------------------
for p = 1:numel(paths)
    paths(p).doppler_hz = ns_doppler(paths(p).aoa_az_deg, paths(p).zoa_deg, ...
                                     v_ue_kmh, cfg.mobility.ue_azimuth_deg, cfg);
end

info = struct();
info.n_clusters = nc;
info.n_rays_per_cluster = nr;
info.n_paths = numel(paths);
info.coupling_is_noop = R.coupling_is_noop;
info.ray_power_sum = sum(R.ray_power(:));
info.cluster_power_sum = sum(S.pow_lin);
info.mean_pol_factor_power = mean(abs(R.pol_factor(:)).^2);
info.polarization_model = R.polarization_model;
info.xpr_kappa = R.kappa;
info.offset_sign_convention = R.offset_sign_convention;
info.seed = R.seed;
info.v_ue_kmh = v_ue_kmh;
end
