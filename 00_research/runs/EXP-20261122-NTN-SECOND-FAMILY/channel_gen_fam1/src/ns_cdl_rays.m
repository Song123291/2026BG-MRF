% identity_group: EST

function R = ns_cdl_rays(P, seed, cfg)
%NS_CDL_RAYS  CDL ray generation from the tabulated cluster profile.
%   R = ns_cdl_rays(P, seed, cfg)
%
%   TR 38.901 V14.0.0 Sec.7.7.1 (printed p61-62), the CDL procedure:
%
%   Step 1 - generate departure and arrival angles
%       phi_{n,m,AOA} = phi_{n,AOA} + c_ASA * alpha_m          (7.7-0a)
%       with alpha_m the ray offset angles of Table 7.5-3 (p34).
%       "The generation of AOD, ZOA and ZSD follows a procedure similar
%        to AOA as described above."
%       The zenith ray angle follows (7.5-18): the same alpha_m scaled by
%       c_ZSA, then wrapped to [0,360) and, if it lands in [180,360),
%       reflected as 360 - theta.
%
%   Step 2 - coupling of rays within a cluster for both azimuth and
%       elevation: the AOD azimuth is coupled RANDOMLY to the AOA
%       azimuth, the ZOD to the ZOA, and the AOD azimuth to the ZOD.
%       The couplings are drawn from the seeded stream, so the same seed
%       reproduces the same pairing. For THIS profile c_ASD = c_ZSD = 0,
%       so every ray of a cluster carries the same AoD azimuth and the
%       same ZoD: the coupling cannot change any observable quantity. It
%       is still drawn and recorded.
%
%   Step 3 - cross polarisation power ratio: kappa_{n,m} = 10^(X/10)
%       with X the per-cluster XPR of the profile. For NTN-CDL-B this is
%       X = 10 dB, i.e. kappa = 10 for EVERY ray (7.7-0b). It is NOT the
%       random XPR distribution of Sec.6.7.2.
%
%   Step 4 - coefficient generation: "all clusters are treated as 'weaker
%       cluster', i.e. no further sub-clusters in delay should be
%       generated". Hence every ray of a cluster sits exactly at the
%       cluster delay: the CDL profile carries NO intra-cluster delay
%       spread.
%
%   RAY OFFSET SIGN CONVENTION (DECLARED, research_convention): TR 38.901
%   tabulates the offsets as "+/- value" per pair of rays and never says
%   which ray of the pair takes the plus sign, nor whether the azimuth
%   and zenith planes use the same assignment. This implementation uses
%   ray 2k-1 -> -alpha_k and ray 2k -> +alpha_k, identically for azimuth
%   and zenith. The +/- pairs are symmetric, so this choice cannot bias
%   the Annex-A angular spreads.
%
%   R fields: aoa_az_deg, zoa_deg, aod_az_deg, zod_deg, ray_power,
%   cluster, ray, perm_aoa_aod, perm_zoa_zod, perm_aod_zod, pol_factor.

rs = RandStream('mt19937ar','Seed',seed);
psum = sum(10.^(P.cluster_power_db/10));

nc = numel(P.cluster_delay_norm);
nr = cfg.scenario.rays_per_cluster;
off = ns_cdl_offsets().alpha(:);
if numel(off) ~= nr
    error('NS:RAYS:OFFSETCOUNT', 'Table 7.5-3 provides %d offsets for %d rays.', ...
        numel(off), nr);
end

R = struct();
R.aoa_az_deg = zeros(nc, nr);
R.zoa_deg    = zeros(nc, nr);
R.aod_az_deg = zeros(nc, nr);
R.zod_deg    = zeros(nc, nr);
R.ray_power  = zeros(nc, nr);
R.cluster    = zeros(nc, nr);
R.ray        = zeros(nc, nr);
R.perm_aoa_aod = zeros(nc, nr);
R.perm_zoa_zod = zeros(nc, nr);
R.perm_aod_zod = zeros(nc, nr);
R.zoa_wrapped_count = 0;

for n = 1:nc
    % ---- Step 2: three independent random couplings within the cluster --
    p1 = randperm(rs, nr);      % AOD azimuth  <-> AOA azimuth
    p2 = randperm(rs, nr);      % ZOD         <-> ZOA
    p3 = randperm(rs, nr);      % AOD azimuth <-> ZOD
    R.perm_aoa_aod(n,:) = p1;
    R.perm_zoa_zod(n,:) = p2;
    R.perm_aod_zod(n,:) = p3;

    % ---- Step 1: angles -------------------------------------------------
    R.aoa_az_deg(n,:) = P.aoa_az_deg(n) + cfg.scenario.c_asa_deg * off(p1).';
    zoa = P.zoa_deg(n) + cfg.scenario.c_zsa_deg * off(p2).';
    % (7.5-18) zenith wrap rule: wrap to [0,360), then reflect [180,360).
    zoa = mod(zoa, 360);
    idx = zoa >= 180;
    zoa(idx) = 360 - zoa(idx);
    R.zoa_deg(n,:) = zoa;
    R.zoa_wrapped_count = R.zoa_wrapped_count + sum(idx);

    R.aod_az_deg(n,:) = P.aod_az_deg(n) + cfg.scenario.c_asd_deg * off(p1(p3)).';
    R.zod_deg(n,:)    = P.zod_deg(n)    + cfg.scenario.c_zsd_deg * off(p3).';

    % ---- ray powers (Sec.7.7.1 Step 4 -> Sec.7.5 Step 10 power law) ----
    x = -log(rand(rs, nr, 1));                       % Exp(1)
    % the AVERAGE path power of the profile is normalised to sum to one
    % (TR 38.811 Sec.4.1 / the round's rule); the random realisation is
    % NOT re-normalised afterwards.
    pm = 10^(P.cluster_power_db(n)/10) / psum;
    pm = pm * x / sum(x);
    R.ray_power(n,:) = pm(:).';

    R.cluster(n,:) = n;
    R.ray(n,:)     = 1:nr;
end

% ---- Step 3/4: polarisation matrix and the coefficient phase -------------
R.pol_factor = complex(zeros(nc, nr));
R.phase0 = zeros(nc, nr);
for n = 1:nc
    [a_m, polmodel] = ns_polarization(rs, nr, cfg.scenario.xpr_db);
    R.pol_factor(n,:) = a_m(:).';
    R.phase0(n,:) = angle(a_m(:)).';
end
R.polarization_model = polmodel;

R.seed = seed;
R.xpr_db = cfg.scenario.xpr_db;
R.kappa = 10^(cfg.scenario.xpr_db/10);
R.coupling_is_noop = (cfg.scenario.c_asd_deg == 0 && cfg.scenario.c_zsd_deg == 0);
R.offset_sign_convention = 'ray 2k-1 -> -alpha_k, ray 2k -> +alpha_k (DECLARED)';
end
