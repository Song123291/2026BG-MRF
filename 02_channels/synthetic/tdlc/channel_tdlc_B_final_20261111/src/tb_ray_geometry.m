function G = tb_ray_geometry(C)
% TB_RAY_GEOMETRY  THE CDL-C CLUSTER ANGLES AND THE 20 RAYS PER CLUSTER.
%
% IDENTITY: channel_tdlc_B_final_20261111
%
% CLAUSE REFERENCES (ETSI TR 138 901 V18.0.0):
%   7.7.1 Step 1, equation (7.7-0a):
%       alpha_{n,m,AOA} = alpha_{n,AOA} + cASA * alpha_m
%       alpha_{n,m,ZOA} = alpha_{n,ZOA} + cZSA * alpha_m
%     with alpha_m the ray offsets of Table 7.5-3.
%   7.7.1 Step 2: the ray angles are COUPLED RANDOMLY inside the cluster.
%     The permutation is DRAWN with the fixed seed and RECORDED; it is never
%     chosen or searched.
%   7.5 equation (7.5-25): the path Doppler is
%       nu_{n,m} = (r^rx_{n,m})^T . v / lambda ,
%     with r^rx_{n,m} = [sin(ZOA)cos(AOA); sin(ZOA)sin(AOA); cos(ZOA)]
%     (equation (7.5-23)) and v the velocity vector.  THIS ROUND TAKES
%     |v|/lambda EQUAL TO THE INHERITED fd = 1875 Hz, SO NO CARRIER
%     FREQUENCY AND NO VELOCITY ARE INVENTED OR BACK-SOLVED.
%   7.5 equation (7.5-22): every ray of cluster n carries the power P_n/M.
%   7.5 Step 10: the initial phases are uniform on (-pi, pi).
%
% THE CLUSTER IS TREATED AS A "WEAKER CLUSTER" (clause 7.7.1 Step 4): NO
% SUB-CLUSTER DELAY SPREAD IS GENERATED, SO ALL 20 RAYS OF A CLUSTER SIT
% AT THE DELAY OF THE TDL-C TAP THAT THE CLUSTER CORRESPONDS TO.

T = tb_spec_tables(C.tables_dir);
ncl = numel(T.tap_index);
nr = C.n_rays;
assert(ncl==24,'TB:GEO:NC','the TDL-C profile does not have 24 taps');
assert(nr==20,'TB:GEO:NR','the standard ray programme has 20 rays');

% ---- the two random streams -------------------------------------------------
sgeom  = RandStream('mt19937ar','Seed',C.seed_angle_pair);
sphase = RandStream('mt19937ar','Seed',C.seed_phase);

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

% ---- the angle handling -------------------------------------------------------
% Azimuth: wrapped into [-180,180) (clause 7.7.5.1 note).
% Zenith: clause 7.5 after equation (7.5-18): the angle is wrapped into
% [0,360] and, if it lies in [180,360], it is SET TO (360 - theta).  That is
% a REFLECTION into [0,180], not a clipping.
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
assert(all(all(aoa_deg>=-180 & aoa_deg<180)),'TB:GEO:AZ','an azimuth left [-180,180)');
assert(all(all(zoa_deg>=0 & zoa_deg<=180)),'TB:GEO:ZEN','a zenith left [0,180]');

% ---- 7.5 equation (7.5-25) : the continuous path Doppler ---------------------
tv = C.theta_v_deg;  pv = C.phi_v_deg;
vv = [sind(tv)*cosd(pv); sind(tv)*sind(pv); cosd(tv)];
nu_hz = zeros(ncl,nr);
rx_unit = zeros(ncl,nr,3);
for n = 1:ncl
    for m = 1:nr
        rx = [sind(zoa_deg(n,m))*cosd(aoa_deg(n,m)); ...
              sind(zoa_deg(n,m))*sind(aoa_deg(n,m)); ...
              cosd(zoa_deg(n,m))];
        rx_unit(n,m,:) = rx.';
        nu_hz(n,m) = C.fd_hz * (rx.'*vv);
    end
end
assert(max(abs(nu_hz(:))) <= C.fd_hz + 1e-9,'TB:GEO:FD','a continuous Doppler exceeded fd');

% ---- the cluster and the ray powers -------------------------------------------
P_cluster = 10.^(T.tap_power_db/10);
P_cluster = P_cluster/sum(P_cluster);
ray_power = P_cluster*ones(1,nr)/nr;
for n = 1:ncl
    assert(abs(sum(ray_power(n,:))-P_cluster(n))<1e-15,'TB:GEO:RAYP', ...
        'the ray powers of cluster %d do not sum to the cluster power',n);
end

% ---- 7.5 Step 10 : the initial phases -----------------------------------------
phase_rad = 2*pi*rand(sphase,ncl,nr) - pi;
assert(all(phase_rad(:)>=-pi & phase_rad(:)<=pi),'TB:GEO:PHASE','a phase left (-pi,pi)');

% ---- the per-cluster Doppler statistics (the angle awareness is checked on) --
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
G.nu_hz = nu_hz;
G.phase_rad = phase_rad;
G.fd_hz = C.fd_hz;
G.theta_v_deg = tv;
G.phi_v_deg = pv;
G.v_hat = vv;
G.seed_angle_pair = C.seed_angle_pair;
G.seed_phase = C.seed_phase;
G.counters = struct('azimuth_wraps',n_az_wrap,'zenith_reflections',n_zen_reflect);
% the per-cluster Doppler centre and spread (they must DIFFER between clusters)
G.cluster_nu_mean = mean(nu_hz,2);
G.cluster_nu_min = min(nu_hz,[],2);
G.cluster_nu_max = max(nu_hz,[],2);
G.cluster_nu_std = std(nu_hz,0,2);
G.source = T.source;
end
