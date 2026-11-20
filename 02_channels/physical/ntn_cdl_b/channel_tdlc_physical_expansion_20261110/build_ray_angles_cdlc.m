function A = build_ray_angles_cdlc(opts)
% BUILD_RAY_ANGLES_CDLC  THE STANDARD 20-RAY PROGRAMME OF CLAUSE 7.7.1.
%
% THIS IS THE REFERENCE GROUP OF THIS ROUND: the rays are generated exactly
% as the specification prescribes and each of them will be placed on ONE
% integer Doppler bin, which is the standard integer delay-Doppler
% approximation.  It is NOT the continuous model.
%
%   Clause 7.7.1 Step 1, equation (7.7-0a):
%       alpha_{n,m,AOA} = alpha_{n,AOA} + cASA * alpha_m
%       alpha_{n,m,ZOA} = alpha_{n,ZOA} + cZSA * alpha_m
%     with alpha_m the ray offsets of Table 7.5-3.
%   Clause 7.7.1 Step 2: the azimuth and the zenith offsets are COUPLED
%       RANDOMLY inside the cluster; the permutation is drawn and recorded.
%   Azimuth wrapping: [-180,180) (clause 7.7.5.1 note).
%   Zenith handling: wrapped into [0,360) and reflected by 360-theta if it
%       lands in [180,360) (clause 7.5, after equation (7.5-18)).
%
% opts fields: .tables_dir .seed_geometry .n_rays

if nargin < 1 || isempty(opts), error('EXP:ANG:OPTS','opts struct is required'); end
if ~isfield(opts,'n_rays'), opts.n_rays = 20; end

T = ray_spec_tables(opts.tables_dir);
cl = T.clusters;
ncl = 24; nr = opts.n_rays;

sgeom = RandStream('mt19937ar','Seed',opts.seed_geometry);

% ---- clause 7.7.1 Step 2 : the random coupling inside a cluster ----------
perm_aoa = zeros(ncl,nr);
perm_zoa = zeros(ncl,nr);
for n = 1:ncl
    perm_aoa(n,:) = randperm(sgeom,nr);
    perm_zoa(n,:) = randperm(sgeom,nr);
end
alpha_signed = T.offsets.alpha_signed;        % 1x20, each base magnitude +/- once
alpha_aoa = zeros(ncl,nr);
alpha_zoa = zeros(ncl,nr);
for n = 1:ncl
    for m = 1:nr
        alpha_aoa(n,m) = alpha_signed(perm_aoa(n,m));
        alpha_zoa(n,m) = alpha_signed(perm_zoa(n,m));
    end
end

% ---- clause 7.7.1 Step 1 : the ray angles -------------------------------
aoa_raw = zeros(ncl,nr);
zoa_raw = zeros(ncl,nr);
aoa_deg = zeros(ncl,nr);
zoa_deg = zeros(ncl,nr);
n_wrap = 0;  n_reflect = 0;
for n = 1:ncl
    for m = 1:nr
        aoa_raw(n,m) = cl.aoa_deg(n) + cl.c_asa_deg(1)*alpha_aoa(n,m);
        zoa_raw(n,m) = cl.zoa_deg(n) + cl.c_zsa_deg(1)*alpha_zoa(n,m);
        a = aoa_raw(n,m);
        w = mod(a+180,360)-180;
        if abs(w-a) > 1e-12, n_wrap = n_wrap + 1; end
        aoa_deg(n,m) = w;
        t = mod(zoa_raw(n,m),360);
        if t >= 180
            t = 360 - t;
            n_reflect = n_reflect + 1;
        end
        zoa_deg(n,m) = t;
    end
end
assert(all(all(aoa_deg>=-180 & aoa_deg<180)),'EXP:ANG:AZ','an azimuth left [-180,180)');
assert(all(all(zoa_deg>=0 & zoa_deg<=180)),'EXP:ANG:ZEN','a zenith left [0,180]');

% ---- the cluster and ray powers (the TDL-C / CDL-C power delay profile) --
P_cluster = 10.^(cl.power_db/10);
P_cluster = P_cluster/sum(P_cluster);
% EVERY RAY OF A CLUSTER CARRIES P_n/M, SO THE ARRAY IS n_clusters x n_rays:
% P_cluster/nr WOULD STAY A COLUMN AND A TWO-INDEX ACCESS WOULD THEN RUN
% OFF THE END OF IT.
ray_weight = P_cluster*ones(1,nr)/nr;

A = struct();
A.clusters = cl;
A.n_taps = ncl;
A.n_rays = nr;
A.tau_norm = cl.norm_delay;
A.P_cluster = P_cluster;
A.ray_weight = ray_weight;
A.perm_aoa = perm_aoa;
A.perm_zoa = perm_zoa;
A.alpha_aoa = alpha_aoa;
A.alpha_zoa = alpha_zoa;
A.aoa_deg = aoa_deg;
A.zoa_deg = zoa_deg;
A.aoa_raw_deg = aoa_raw;
A.zoa_raw_deg = zoa_raw;
A.seed_geometry = opts.seed_geometry;
A.counters = struct('azimuth_wraps',n_wrap,'zenith_reflections',n_reflect);
A.source = T.source;
end
