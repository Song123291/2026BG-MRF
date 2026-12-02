% identity_group: EST

function S = ns_scale_profile(P, R, DS_desired_s, ASA_desired_deg, ZSA_desired_deg, elev_desired_deg)
%NS_SCALE_PROFILE  Scale the NTN-CDL-B profile to the scenario targets.
%   S = ns_scale_profile(P, R, DS_desired_s, ASA_desired_deg, ZSA_desired_deg, elev_desired_deg)
%
%   P : tabulated profile (ns_profile_cdl_b)
%   R : model ray set (ns_cdl_rays): the ray angles BEFORE scaling
%
%   Implements TR 38.811 V15.4.0 Sec.6.9.1 (p88-90):
%
%   (a) DELAY scaling, "according to subclause 7.7.3 of TR 38.901":
%       (7.7-1) states tau_scaled = tau_model * DS_desired, which assumes
%       the tabulated normalised delays already have an RMS delay spread
%       of exactly 1. The NTN-CDL-B table does NOT (its power-weighted
%       normalised RMS is recorded below), so the strict factor
%       DS_desired / RMS(tau_model) is applied instead and the achieved
%       RMS is recomputed from the scaled delays.
%
%   (b) AZIMUTH scaling, "according to subclause 7.7.5.1 of TR 38.901",
%       eq. (7.7-5):
%         phi_scaled = (AS_desired/AS_model)*(phi_model - mu_model) + mu_desired
%       applied to the RAY angles ("The angular scaling is applied on the
%       ray angles including offsets from the tabulated cluster angles"),
%       with AS_model computed with the Annex A (A-1) circular definition
%       (TR 38.901 p87) over the ray angles.
%       mu_azimuth_desired is set to mu_model (the elevation angle does
%       not move the azimuth mean): DECLARED.
%       The deviation (phi_model - mu_model) is taken on the CIRCULAR
%       branch (wrapped to (-180,180]) so that angles straddling the
%       +/-180 deg cut are not wrongly treated as 360 deg apart.
%
%   (c) ZENITH scaling, TR 38.811 eq. (6.9-2):
%         theta_scaled = (ZSA_desired/ZSA_model)*(theta_model - mu_model)
%                        + mu_desired - Delta_alpha
%       with Delta_alpha = alpha_desired - alpha_model (50 deg here, so
%       Delta_alpha = 0) and mu_zenith_desired = mu_model: DECLARED.
%       The wrap rule of TR 38.811 p89 is applied afterwards: an angle in
%       [180,360) is set to 360 - angle.
%
%   (d) DEPARTURE angles: all cluster AoD azimuths are 0 and all cluster
%       ZoDs are 90 + alpha_desired (eq. 6.9-1); the departure angle
%       spreads of a satellite link are zero (TR 38.811 Sec.6.7.2
%       NOTE 8), so no AoD/ZoD scaling is applied.
%
%   The average path power of the profile is normalised so that the
%   cluster powers sum to 1 (linear) before any scaling; the individual
%   random realisations are NOT re-normalised.

nc = size(R.aoa_az_deg, 1);
nr = size(R.aoa_az_deg, 2);

delay_raw = P.cluster_delay_norm(:);
pow_db    = P.cluster_power_db(:);
pow_lin   = 10.^(pow_db/10);
pow_sum_before = sum(pow_lin);
pow_lin   = pow_lin / pow_sum_before;      % average path power normalised to 1

% ---- (a) delay scaling ---------------------------------------------------
mu  = sum(pow_lin .* delay_raw) / sum(pow_lin);
ds_model_raw_s = sqrt(sum(pow_lin .* (delay_raw - mu).^2) / sum(pow_lin));
ds_scale = DS_desired_s / ds_model_raw_s;
delay_scaled = delay_raw * ds_scale;

mu2 = sum(pow_lin .* delay_scaled) / sum(pow_lin);
ds_recomputed_s = sqrt(sum(pow_lin .* (delay_scaled - mu2).^2) / sum(pow_lin));

% ---- weights used for the angular spread (A-1) --------------------------
% The angular spread of the tabulated CDL is a deterministic property of
% the PROFILE, so the ray weights are the (normalised) cluster power
% divided equally among the rays of the cluster. The realised ray powers
% of a random implementation are not used for the scaling.
w = repmat(pow_lin/nr, 1, nr);

% ---- (b) azimuth scaling -------------------------------------------------
[~, asa_model_deg, mu_aoa_model_deg, asa_lin_rms_deg] = ...
    ns_ang_spread(R.aoa_az_deg(:), w(:));
asa_scale = ASA_desired_deg / asa_model_deg;
mu_aoa_desired_deg = mu_aoa_model_deg;             % DECLARED
dev_aoa = wrap180(R.aoa_az_deg - mu_aoa_model_deg);
aoa_scaled = asa_scale * dev_aoa + mu_aoa_desired_deg;
aoa_scaled = mod(aoa_scaled, 360);

[~, asa_after_deg, mu_aoa_after_deg, asa_after_lin_rms_deg] = ...
    ns_ang_spread(aoa_scaled(:), w(:));

% ---- (c) zenith scaling --------------------------------------------------
[~, zsa_model_deg, mu_zoa_model_deg, zsa_lin_rms_deg] = ...
    ns_ang_spread(R.zoa_deg(:), w(:));
zsa_scale = ZSA_desired_deg / zsa_model_deg;
mu_zoa_desired_deg = mu_zoa_model_deg;             % DECLARED
elev_delta_deg = elev_desired_deg - P.reference_elevation_deg;
dev_zoa = R.zoa_deg - mu_zoa_model_deg;
zoa_scaled = zsa_scale * dev_zoa + mu_zoa_desired_deg - elev_delta_deg;

% TR 38.811 p89 wrap rule: an angle in [180,360) becomes 360 - angle.
idx = zoa_scaled >= 180 & zoa_scaled < 360;
n_wrap = sum(idx(:));
zoa_scaled(idx) = 360 - zoa_scaled(idx);

[~, zsa_after_deg, mu_zoa_after_deg, zsa_after_lin_rms_deg] = ...
    ns_ang_spread(zoa_scaled(:), w(:));

% ---- (d) departure angles -----------------------------------------------
aod_az_scaled = R.aod_az_deg;                      % cASD = 0 -> unchanged
zod_scaled    = 90 + elev_desired_deg;             % eq. (6.9-1), all clusters

S = struct();
S.delay_raw_s      = delay_raw;
S.pow_db           = pow_db;
S.pow_lin          = pow_lin;
S.cluster_power_sum_before_normalisation = pow_sum_before;
S.ds_model_raw_s   = ds_model_raw_s;
S.ds_scale         = ds_scale;
S.delay_scaled_s   = delay_scaled;
S.ds_recomputed_s  = ds_recomputed_s;
S.ds_desired_s     = DS_desired_s;

S.aoa_model_deg    = R.aoa_az_deg;
S.aoa_scaled_deg   = aoa_scaled;
S.aoa_mu_model_deg = mu_aoa_model_deg;
S.aoa_mu_desired_deg = mu_aoa_desired_deg;
S.aoa_mu_after_deg = mu_aoa_after_deg;
S.asa_model_deg    = asa_model_deg;
S.asa_model_lin_rms_deg = asa_lin_rms_deg;
S.asa_scale        = asa_scale;
S.asa_after_deg    = asa_after_deg;
S.asa_after_lin_rms_deg = asa_after_lin_rms_deg;
S.asa_desired_deg  = ASA_desired_deg;

S.zoa_model_deg    = R.zoa_deg;
S.zoa_scaled_deg   = zoa_scaled;
S.zoa_mu_model_deg = mu_zoa_model_deg;
S.zoa_mu_desired_deg = mu_zoa_desired_deg;
S.zoa_mu_after_deg = mu_zoa_after_deg;
S.zsa_model_deg    = zsa_model_deg;
S.zsa_model_lin_rms_deg = zsa_lin_rms_deg;
S.zsa_scale        = zsa_scale;
S.zsa_after_deg    = zsa_after_deg;
S.zsa_after_lin_rms_deg = zsa_after_lin_rms_deg;
S.zsa_desired_deg  = ZSA_desired_deg;
S.zoa_wrapped_count = n_wrap;
S.elevation_delta_deg = elev_delta_deg;

S.aod_az_scaled_deg = aod_az_scaled;
S.zod_scaled_deg    = zod_scaled;
S.angle_spread_definition = 'TR 38.901 V14.0.0 Annex A eq. (A-1), circular (mean-resultant)';
S.mu_desired_rule = 'mu_desired = mu_model for both azimuth and zenith (DECLARED)';
end

% =======================================================================
function y = wrap180(x)
y = mod(x + 180, 360) - 180;
end
