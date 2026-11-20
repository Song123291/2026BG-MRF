function G = build_ray_geometry(opts)
% BUILD_RAY_GEOMETRY  THE PHYSICAL CDL-C RAYS, BEFORE ANY QUANTISATION.
%
% Implements the procedure of ETSI TR 138 901 V18.0.0 clause 7.7.1 (CDL
% models) together with the coefficient generation of clause 7.5:
%
%   Clause 7.7.1 Step 1, equation (7.7-0a):
%       alpha_{n,m,AOA} = alpha_{n,AOA} + cASA * alpha_m
%       alpha_{n,m,ZOA} = alpha_{n,ZOA} + cZSA * alpha_m
%     with alpha_m the ray offset angles of Table 7.5-3.
%   Clause 7.7.1 Step 2: the ray angles are COUPLED RANDOMLY within a
%     cluster.  The permutation is drawn and recorded, never chosen.
%   Clause 7.5 equation (7.5-25): the path Doppler is
%       nu_{n,m} = (r^rx_{n,m})^T . v / lambda
%     with r^rx_{n,m} = [sin(ZOA)cos(AOA); sin(ZOA)sin(AOA); cos(ZOA)]
%     (equation (7.5-23)) and v the UT velocity vector.
%   Clause 7.7.1 Step 4: every cluster is treated as a "weaker cluster", so
%     NO sub-cluster delay spread is generated: all M rays of a cluster sit
%     at the cluster delay and carry the equal power P_n/M of equation
%     (7.5-22).
%   Clause 7.5 Step 10: the initial phases are uniform on (-pi, pi).
%
% THE GEOMETRY IS INDEPENDENT OF THE DELAY SCALING AND OF THE DOPPLER
% RESOLUTION, so the DS and N sensitivity runs share one geometry.
%
% opts fields
%   .tables_dir    folder holding the extracted specification tables
%   .fd_hz        maximum Doppler; |v|/lambda is taken equal to it, so the
%                 continuous Doppler needs no carrier frequency
%   .seed_geometry / .seed_phase   the two seeds
%   .n_rays       rays per cluster (20)
%   .theta_v_deg  UT velocity elevation (90 = horizontal motion, the ground
%                 UE convention; THIS IS AN IMPLEMENTATION CONVENTION)
%   .phi_v_deg    UT velocity azimuth (0, fixed by the task)

if nargin < 1 || isempty(opts), error('RAY:GEO:OPTS','opts struct is required'); end
if ~isfield(opts,'n_rays'),      opts.n_rays = 20;      end
if ~isfield(opts,'theta_v_deg'), opts.theta_v_deg = 90; end
if ~isfield(opts,'phi_v_deg'),   opts.phi_v_deg = 0;    end

T = ray_spec_tables(opts.tables_dir);
cl = T.clusters;
ncl = 24; nr = opts.n_rays;

% ---- the two random streams ----------------------------------------------
sgeom  = RandStream('mt19937ar','Seed',opts.seed_geometry);
sphase = RandStream('mt19937ar','Seed',opts.seed_phase);

% ---- clause 7.7.1 Step 2 : the random coupling inside a cluster ----------
% AOA and ZOA get INDEPENDENT random permutations of the 20 signed ray
% offsets, which is what "couple randomly ... using the same procedure"
% amounts to once the AOD/ZOD angles are coupled in turn.  The permutation
% also decides WHICH ray of a Table 7.5-3 pair takes the plus sign, which
% the specification does not fix.
perm_aoa = zeros(ncl,nr);
perm_zoa = zeros(ncl,nr);
for n = 1:ncl
    perm_aoa(n,:) = randperm(sgeom,nr);
    perm_zoa(n,:) = randperm(sgeom,nr);
end
alpha_signed = T.offsets.alpha_signed;                 % 1x20, each base +/- once
alpha_aoa = zeros(ncl,nr);
alpha_zoa = zeros(ncl,nr);
for n = 1:ncl
    for m = 1:nr
        alpha_aoa(n,m) = alpha_signed(perm_aoa(n,m));
        alpha_zoa(n,m) = alpha_signed(perm_zoa(n,m));
    end
end

% ---- clause 7.7.1 Step 1 : the ray angles ---------------------------------
aoa_raw = zeros(ncl,nr);
zoa_raw = zeros(ncl,nr);
for n = 1:ncl
    for m = 1:nr
        aoa_raw(n,m) = cl.aoa_deg(n) + cl.c_asa_deg(1)*alpha_aoa(n,m);
        zoa_raw(n,m) = cl.zoa_deg(n) + cl.c_zsa_deg(1)*alpha_zoa(n,m);
    end
end

% ---- the angle handling ---------------------------------------------------
% Azimuth: wrap into [-180, 180).  This is the azimuth rule stated in
% clause 7.7.5.1 and the standard spherical convention.
n_wrap = 0;
aoa_deg = zeros(ncl,nr);
for n = 1:ncl
    for m = 1:nr
        a = aoa_raw(n,m);
        w = mod(a+180,360)-180;
        if abs(w-a) > 1e-12, n_wrap = n_wrap + 1; end
        aoa_deg(n,m) = w;
    end
end
% Zenith: clause 7.5, after equation (7.5-18): "Assuming that theta_{n,m,ZOA}
% is wrapped within [0,360], if theta_{n,m,ZOA} is in [180,360], then
% theta_{n,m,ZOA} is set to (360 - theta_{n,m,ZOA})".  That is a reflection
% into [0,180], NOT a clipping.
n_zen_reflect = 0;
zoa_deg = zeros(ncl,nr);
for n = 1:ncl
    for m = 1:nr
        t = mod(zoa_raw(n,m),360);
        if t >= 180
            t = 360 - t;
            n_zen_reflect = n_zen_reflect + 1;
        end
        zoa_deg(n,m) = t;
    end
end
assert(all(all(zoa_deg>=0 & zoa_deg<=180)),'RAY:GEO:ZEN','a zenith angle left [0,180]');
assert(all(all(aoa_deg>=-180 & aoa_deg<180)),'RAY:GEO:AZ','an azimuth angle left [-180,180)');

% ---- clause 7.5 equation (7.5-25) : the continuous path Doppler ----------
% v = |v| * [sin(theta_v)cos(phi_v); sin(theta_v)sin(phi_v); cos(theta_v)]
% nu = (r^rx)^T . v / lambda,  and |v|/lambda is the maximum Doppler.
tv = opts.theta_v_deg;  pv = opts.phi_v_deg;
nu_hz = zeros(ncl,nr);
for n = 1:ncl
    for m = 1:nr
        rx = [sind(zoa_deg(n,m))*cosd(aoa_deg(n,m));
              sind(zoa_deg(n,m))*sind(aoa_deg(n,m));
              cosd(zoa_deg(n,m))];
        vv = [sind(tv)*cosd(pv); sind(tv)*sind(pv); cosd(tv)];
        nu_hz(n,m) = opts.fd_hz * (rx.'*vv);
    end
end
assert(max(abs(nu_hz(:))) <= opts.fd_hz + 1e-9, 'RAY:GEO:FD', ...
    'a continuous Doppler exceeded fd');

% ---- the cluster and ray powers ------------------------------------------
% Equation (7.5-22) gives every ray of cluster n the power P_n/M.
P_cluster = 10.^(cl.power_db/10);
P_cluster = P_cluster/sum(P_cluster);
% 24 x 20: every row holds the nr ray powers of one cluster, so that the row
% sums to the cluster power and the entry (n,m) is the power of ray m.
ray_power = P_cluster*ones(1,nr)/nr;
for n = 1:ncl
    assert(abs(sum(ray_power(n,:))-P_cluster(n))<1e-15,'RAY:GEO:RAYP', ...
        'the ray powers of cluster %d do not sum to the cluster power',n);
end

% ---- clause 7.5 Step 10 : the initial phases ------------------------------
phase_rad = 2*pi*rand(sphase,ncl,nr) - pi;
assert(all(phase_rad(:)>=-pi & phase_rad(:)<=pi),'RAY:GEO:PHASE','a phase left (-pi,pi)');

G = struct();
G.clusters = cl;
G.n_clusters = ncl;
G.n_rays = nr;
G.tau_norm = cl.norm_delay;          % normalised delays, scaled by DS later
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
G.nu_hz = nu_hz;
G.phase_rad = phase_rad;
G.fd_hz = opts.fd_hz;
G.theta_v_deg = tv;
G.phi_v_deg = pv;
G.v_over_lambda_hz = opts.fd_hz;
G.seed_geometry = opts.seed_geometry;
G.seed_phase = opts.seed_phase;
G.counters = struct('azimuth_wraps',n_wrap,'zenith_reflections',n_zen_reflect);
G.source = T.source;
end
