function G = bp_ray_geometry(C)
% BP_RAY_GEOMETRY  THE SHARED CDL-C RAYS AND THE LOCAL DOPPLER PROJECTION.
%
% IDENTITY: channel_tdlc_B_physical_20261111
%
% THE THREE CASES (R0, P1, P2) SHARE EVERYTHING THAT IS RANDOM OR
% GEOMETRICAL:
%   * the 24 TDL-C taps and their powers,
%   * the 24 CDL-C cluster angles (Table 7.7.1-3),
%   * the 20 rays per cluster, their angles and the random coupling
%     (clause 7.7.1 Step 1 and Step 2, Table 7.5-3),
%   * the initial phases (clause 7.5 Step 10),
%   * the seeds 2026111101 (the angle pairing) and 2026111102 (the phases).
% ONLY THE DOPPLER SCALE fd AND THE GRID RESOLUTION DIFFER BETWEEN THE
% CASES, so the three channels are a PARAMETRIC FAMILY and not three
% unrelated drawings.
%
% THE DOPPLER PROJECTION (clause 7.5, equations (7.5-23) and (7.5-25)):
%     nu_local,nm = fd_case * (r^rx_{n,m} . v_hat) ,
%     r^rx_{n,m}  = [sin(ZOA)cos(AOA); sin(ZOA)sin(AOA); cos(ZOA)] ,
% so |nu_local| <= fd_case for every ray.  THE FACTOR
%     rho_{n,m} = (r^rx_{n,m} . v_hat)
% IS THE CASE-INDEPENDENT PART AND IS STORED HERE; THE CASE-DEPENDENT
% SCALE fd IS APPLIED BY THE CHANNEL BUILDER.
%
% THE MOVEMENT CONVENTION (theta_v = 90 deg, phi_v = 0 deg) IS AN
% IMPLEMENTATION CONVENTION AND IS REGISTERED AS A RESEARCH ASSUMPTION:
% the standards fix the projection, not the direction of the terminal.

T = bp_spec_tables(C.tables_dir);
ncl = numel(T.tap_index);
nr = C.n_rays;
assert(ncl==24,'BP:GEO:NC','the TDL-C profile does not have 24 taps');
assert(nr==20,'BP:GEO:NR','the standard ray programme has 20 rays');

% ---- the two random streams (the global rng is NEVER touched) ---------------
sgeom  = RandStream('mt19937ar','Seed',C.seed_angle_pair);
sphase = RandStream('mt19937ar','Seed',C.seed_phase);
rs_before = RandStream('mt19937ar','Seed',1);
state_before = rand(rs_before,1);      % a probe of the global-independent path

% ---- 7.7.1 Step 2 : the random coupling inside a cluster ---------------------
perm_aoa = zeros(ncl,nr);
perm_zoa = zeros(ncl,nr);
for n = 1:ncl
    perm_aoa(n,:) = randperm(sgeom,nr);
    perm_zoa(n,:) = randperm(sgeom,nr);
end
alpha_aoa = zeros(ncl,nr);
alpha_zoa = zeros(ncl,nr);
for n = 1:ncl
    for m = 1:nr
        alpha_aoa(n,m) = T.alpha_signed(perm_aoa(n,m));
        alpha_zoa(n,m) = T.alpha_signed(perm_zoa(n,m));
    end
end

% ---- 7.7.1 Step 1 : the ray angles -------------------------------------------
aoa_raw = zeros(ncl,nr);
zoa_raw = zeros(ncl,nr);
for n = 1:ncl
    for m = 1:nr
        aoa_raw(n,m) = T.aoa_deg(n) + T.c_asa_deg(n)*alpha_aoa(n,m);
        zoa_raw(n,m) = T.zoa_deg(n) + T.c_zsa_deg(n)*alpha_zoa(n,m);
    end
end

% ---- the angle handling --------------------------------------------------------
% Azimuth: wrapped into [-180,180) (clause 7.7.5.1 note).
% Zenith: clause 7.5 after equation (7.5-18): wrapped into [0,360] and, when
% it lies in [180,360], SET TO 360-theta (a reflection, not a clipping).
n_az_wrap = 0;  n_zen_reflect = 0;
aoa_deg = zeros(ncl,nr);
zoa_deg = zeros(ncl,nr);
for n = 1:ncl
    for m = 1:nr
        a = aoa_raw(n,m);
        w = mod(a+180,360)-180;
        if abs(w-a) > 1e-12, n_az_wrap = n_az_wrap + 1; end
        aoa_deg(n,m) = w;
        t = mod(zoa_raw(n,m),360);
        if t >= 180
            t = 360 - t;
            n_zen_reflect = n_zen_reflect + 1;
        end
        zoa_deg(n,m) = t;
    end
end
assert(all(all(aoa_deg>=-180 & aoa_deg<180)),'BP:GEO:AZ','an azimuth left [-180,180)');
assert(all(all(zoa_deg>=0 & zoa_deg<=180)),'BP:GEO:ZEN','a zenith left [0,180]');

% ---- the Doppler projection factor (clause 7.5 equation (7.5-25)) -------------
tv = C.theta_v_deg;  pv = C.phi_v_deg;
vv = [sind(tv)*cosd(pv); sind(tv)*sind(pv); cosd(tv)];
rho = zeros(ncl,nr);
rx_unit = zeros(ncl,nr,3);
for n = 1:ncl
    for m = 1:nr
        rx = [sind(zoa_deg(n,m))*cosd(aoa_deg(n,m)); ...
              sind(zoa_deg(n,m))*sind(aoa_deg(n,m)); ...
              cosd(zoa_deg(n,m))];
        rx_unit(n,m,:) = rx.';
        rho(n,m) = rx.'*vv;
    end
end
assert(max(abs(rho(:))) <= 1 + 1e-12,'BP:GEO:RHO','a projection factor exceeded one');

% ---- the cluster and the ray powers (clause 7.5 equation (7.5-22)) --------------
P_cluster = 10.^(T.tap_power_db/10);
P_cluster = P_cluster/sum(P_cluster);
ray_power = P_cluster*ones(1,nr)/nr;
for n = 1:ncl
    assert(abs(sum(ray_power(n,:))-P_cluster(n))<1e-15,'BP:GEO:RAYP', ...
        'the ray powers of cluster %d do not sum to the cluster power',n);
end

% ---- the initial phases (clause 7.5 Step 10) -----------------------------------
phase_rad = 2*pi*rand(sphase,ncl,nr) - pi;
assert(all(phase_rad(:)>=-pi & phase_rad(:)<=pi),'BP:GEO:PHASE','a phase left (-pi,pi)');

G = struct();
G.tables = T;
G.n_clusters = ncl;
G.n_rays = nr;
G.tap_index = T.tap_index;
G.tau_norm = T.norm_delay;
G.tap_power_db = T.tap_power_db;
G.aoa_cluster_deg = T.aoa_deg;
G.zoa_cluster_deg = T.zoa_deg;
G.c_asa_deg = T.c_asa_deg;
G.c_zsa_deg = T.c_zsa_deg;
G.P_cluster = P_cluster;
G.ray_power = ray_power;
G.perm_aoa = perm_aoa;
G.perm_zoa = perm_zoa;
G.alpha_aoa = alpha_aoa;
G.alpha_zoa = alpha_zoa;
G.aoa_raw_deg = aoa_raw;
G.zoa_raw_deg = zoa_raw;
G.aoa_deg = aoa_deg;
G.zoa_deg = zoa_deg;
G.rx_unit = rx_unit;
G.rho = rho;                 % the case-independent Doppler projection factor
G.v_hat = vv;
G.theta_v_deg = tv;
G.phi_v_deg = pv;
G.phase_rad = phase_rad;
G.seed_angle_pair = C.seed_angle_pair;
G.seed_phase = C.seed_phase;
G.counters = struct('azimuth_wraps',n_az_wrap,'zenith_reflections',n_zen_reflect);
G.source = T.source;
G.rng_probe = state_before;
end
