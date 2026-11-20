function out = bplus_build_channel(C, model, cDS_name, M, n_rays, delay_convention, verbose)
% BPLUS_BUILD_CHANNEL  ONE B+ CASE: THE INTRA-CLUSTER STRUCTURE AND THE
% INTEGER DD CHANNEL.
%
% IDENTITY: channel_tdlc_Bplus_cluster_20261111
%
% THE DELAY SCALING (clause 7.7.3, equation (7.7-1), printed p.76):
%     tau_{n,scaled} = tau_{n,model} * ( DS_desired / RMS(tau_model) )
% The LEGACY convention 'tau_model_times_DS' (the one used by the
% previous round) multiplies by DS only and therefore gives an ACTUAL
% RMS delay spread of 2108.387 ns instead of the wanted 1000 ns.  BOTH ARE
% AVAILABLE SO THAT THE DIFFERENCE IS QUANTIFIED.
%
% MODEL 'A'  THE SPECIFICATION AS IT STANDS (clause 7.5.2 Step 8,
%   printed p.40):
%   * the twenty rays of the TWO STRONGEST clusters are spread in delay
%     over three sub-clusters with the offsets of equation (7.5-26)
%     (0, 1.28 c_DS, 2.56 c_DS), the ray mapping and the powers
%     10/20, 6/20, 4/20 of Table 7.5-5;
%   * the other clusters keep NO intra-cluster delay spread and the
%     uniform ray power P_n/M of equation (7.5-22);
%   * the ray angles are the Table 7.5-3 offsets with the random coupling
%     of clause 7.7.1 Step 2 (the registered B seeds are reused, so the
%     angles are IDENTICAL to the B baseline).
%   IT APPLIES UNCONDITIONALLY, BUT IT TOUCHES ONLY TWO CLUSTERS.
%
% MODEL 'B'  THE JOINT DELAY-ANGLE MODEL OF CLAUSE 7.6.2.2 (printed p.50)
%   FOR EVERY CLUSTER:
%   * the angle offsets are drawn INDEPENDENTLY per cluster and ray as
%     unif(-2,2) (equation (7.6-5));
%   * the relative delay of a ray is unif(0, 2 c_DS) and the cluster
%     minimum is subtracted, so the SMALLEST relative delay of every
%     cluster is exactly ZERO (the first cluster therefore stays causal:
%     NO negative delay is ever clipped, zeroed or wrapped);
%   * the ray powers follow equation (7.6-6), the JOINT weight
%     exp(-(dtau/c_DS)^2) * exp(-(dAOA/cASA)^2) * exp(-(dZOA/cZSA)^2),
%     normalised so that the rays of a cluster sum to P_n;
%   * the sub-cluster mapping of (7.5-26) is NOT applied.
%   ITS CONDITION (bandwidth B > c/D, i.e. large bandwidth or large
%   arrays) IS NOT MET BY A SINGLE-ANTENNA TERMINAL AT A FEW MHz, SO IT
%   IS REGISTERED AS A RESEARCH EXTENSION, NOT AS A STANDARD-CONFIGURED
%   PARAMETER SET FOR THIS SCENARIO.
%
% THE PUBLIC SATELLITE DOPPLER AND THE IDEAL COMPENSATION ARE THE
% REGISTERED CONDITIONS OF THE PREVIOUS ROUND (TR 38.811 clause 6.9.2):
%     nu_total = nu_sat + nu_local ;  nu_res = nu_total - nu_sat.

if nargin<7 || isempty(verbose), verbose = true; end
if nargin<6 || isempty(delay_convention), delay_convention = C.delay_convention; end
T = bplus_spec_tables(C.tables_dir);
ncl = numel(T.tap_index);

% ---- the nominal cluster delays and the cluster powers (KEPT) ----------------
P_cluster = 10.^(T.tap_power_db/10);
P_cluster = P_cluster/sum(P_cluster);
% the power-weighted RMS of the NORMALISED delays (the denominator of (7.7-1))
mu_norm = sum(P_cluster.*T.norm_delay);
rms_norm = sqrt(sum(P_cluster.*(T.norm_delay-mu_norm).^2));
switch upper(delay_convention)
    case 'TR_7.7-1'
        scale_ns = C.ds_ns/rms_norm;
    case 'TAU_MODEL_TIMES_DS'
        scale_ns = C.ds_ns;
    otherwise
        error('BPLUS:DSC','unknown delay convention %s',delay_convention);
end
tau_nom_ns = T.norm_delay * scale_ns;

% ---- the grid ------------------------------------------------------------------
dtau_s = 1/(M*C.df_hz);  dtau_ns = dtau_s*1e9;
dnu = C.df_hz/C.N;

% ---- the cluster angles (KEPT) and the ray offsets ---------------------------
cASA = T.c_asa_deg(1);  cZSA = T.c_zsa_deg(1);
switch upper(model)
    case 'A'
        assert(n_rays==20,'BPLUS:AR','model A is defined by Table 7.5-5 for 20 rays');
        sgeom = RandStream('mt19937ar','Seed',C.seed_angle_pair);
        perm_aoa = zeros(ncl,20);  perm_zoa = zeros(ncl,20);
        for n = 1:ncl
            perm_aoa(n,:) = randperm(sgeom,20);
            perm_zoa(n,:) = randperm(sgeom,20);
        end
        alpha_aoa = zeros(ncl,20);  alpha_zoa = zeros(ncl,20);
        for n = 1:ncl
            for m = 1:20
                alpha_aoa(n,m) = T.alpha_signed(perm_aoa(n,m));
                alpha_zoa(n,m) = T.alpha_signed(perm_zoa(n,m));
            end
        end
    case 'P2REF'
        % THE PREVIOUS ROUND'S CASE P2: the twenty standard rays, NO
        % intra-cluster delay spread and the uniform ray power P_n/M.  IT
        % MUST REPRODUCE THE PREVIOUS ROUND BIT FOR BIT.
        assert(n_rays==20,'BPLUS:P2R','the P2 reference uses the 20 standard rays');
        sgeom = RandStream('mt19937ar','Seed',C.seed_angle_pair);
        perm_aoa = zeros(ncl,20);  perm_zoa = zeros(ncl,20);
        for n = 1:ncl
            perm_aoa(n,:) = randperm(sgeom,20);
            perm_zoa(n,:) = randperm(sgeom,20);
        end
        alpha_aoa = zeros(ncl,20);  alpha_zoa = zeros(ncl,20);
        for n = 1:ncl
            for m = 1:20
                alpha_aoa(n,m) = T.alpha_signed(perm_aoa(n,m));
                alpha_zoa(n,m) = T.alpha_signed(perm_zoa(n,m));
            end
        end
    case 'B'
        sgeom = RandStream('mt19937ar','Seed',C.seed_intra_angle);
        alpha_aoa = -2 + 4*rand(sgeom,ncl,n_rays);      % unif(-2,2), equation (7.6-5)
        alpha_zoa = -2 + 4*rand(sgeom,ncl,n_rays);
    otherwise
        error('BPLUS:MODEL','unknown model %s',model);
end

aoa_raw = T.aoa_deg*cASA + 0;                        % placeholder, filled below
aoa_raw = zeros(ncl,n_rays);
zoa_raw = zeros(ncl,n_rays);
for n = 1:ncl
    for m = 1:n_rays
        aoa_raw(n,m) = T.aoa_deg(n) + cASA*alpha_aoa(n,m);
        zoa_raw(n,m) = T.zoa_deg(n) + cZSA*alpha_zoa(n,m);
    end
end
n_az_wrap = 0;  n_zen_reflect = 0;
aoa_deg = zeros(ncl,n_rays);  zoa_deg = zeros(ncl,n_rays);
for n = 1:ncl
    for m = 1:n_rays
        a = aoa_raw(n,m);
        w = mod(a+180,360)-180;
        if abs(w-a) > 1e-12, n_az_wrap = n_az_wrap + 1; end
        aoa_deg(n,m) = w;
        t = mod(zoa_raw(n,m),360);
        if t >= 180
            t = 360 - t;  n_zen_reflect = n_zen_reflect + 1;
        end
        zoa_deg(n,m) = t;
    end
end
assert(all(all(aoa_deg>=-180 & aoa_deg<180)) && all(all(zoa_deg>=0 & zoa_deg<=180)), ...
    'BPLUS:ANG','an angle left its range');

% ---- the intra-cluster delay spread -------------------------------------------
cDS = C.cDS_candidates(strcmp({C.cDS_candidates.name},cDS_name)).ns * 1e-9;   % seconds
switch upper(model)
    case 'P2REF'
        dtau_intra = zeros(ncl,20);
    case 'A'
        % the two strongest clusters (by the cluster power) get the sub-clusters
        [~,ord] = sort(P_cluster,'descend');
        strong = ord(1:2);
        sub_map = [ones(1,10) 2*ones(1,6) 3*ones(1,4)];   % Table 7.5-5
        %   R1 = {1..8,19,20} (10 rays), R2 = {9..12,17,18} (6), R3 = {13..16} (4)
        sub_map = zeros(1,20);
        sub_map([1:8 19 20]) = 1;
        sub_map([9:12 17 18]) = 2;
        sub_map([13:16]) = 3;
        dtau_intra = zeros(ncl,20);
        for n = 1:ncl
            if any(strong==n)
                dtau_intra(n,:) = (sub_map-1)*1.28*cDS;   % equation (7.5-26)
            end
        end
    case 'B'
        sdel = RandStream('mt19937ar','Seed',C.seed_intra_delay);
        raw = 2*cDS*rand(sdel,ncl,n_rays);              % unif(0, 2 c_DS)
        dtau_intra = raw - min(raw,[],2);                % the cluster minimum is zero
end
tau_ray_ns = tau_nom_ns(:) + dtau_intra*1e9;         % equation (7.6-3) / (7.5-26)

% ---- the ray powers ---------------------------------------------------------------
% TABLE 7.5-5 GIVES THE SUB-CLUSTER POWERS 10/20, 6/20 AND 4/20.  WITH
% 10, 6 AND 4 RAYS IN THE THREE SUB-CLUSTERS, THAT IS EXACTLY THE UNIFORM
% RAY POWER P_n/M OF EQUATION (7.5-22): 10*(P_n/20) = 10/20*P_n, AND SO
% ON.  THE SUB-CLUSTER MECHANISM THEREFORE CHANGES THE DELAYS ONLY, NOT THE
% RAY POWERS, AND THE UNIFORM POWER IS USED FOR EVERY MODEL.  THE IDENTITY
% IS ASSERTED BELOW.
ray_power = P_cluster*ones(1,n_rays)/n_rays;
switch upper(model)
    case 'B'
        % equation (7.6-6): the JOINT delay-angle weight, normalised per cluster
        w = zeros(ncl,n_rays);
        for n = 1:ncl
            for m = 1:n_rays
                w(n,m) = exp(-(dtau_intra(n,m)/cDS)^2) ...
                       * exp(-(alpha_aoa(n,m)/2)^2) ...
                       * exp(-(alpha_zoa(n,m)/2)^2);
            end
        end
        ray_power = P_cluster(:)*ones(1,n_rays);
        for n = 1:ncl
            ray_power(n,:) = P_cluster(n)*w(n,:)/sum(w(n,:));
        end
end
for n = 1:ncl
    assert(abs(sum(ray_power(n,:))-P_cluster(n))<1e-15,'BPLUS:RP', ...
        'the ray powers of cluster %d do not sum to the cluster power',n);
end
% THE IDENTITY OF TABLE 7.5-5: the sub-cluster powers 10/20, 6/20, 4/20 with
% 10, 6 and 4 rays are the uniform P_n/M.  IT IS ASSERTED, NOT ASSUMED.
if strcmpi(model,'A')
    for n = 1:ncl
        if any(strong==n)
            assert(abs(sum(ray_power(n,sub_map==1))-P_cluster(n)*10/20)<1e-15,'BPLUS:SC', ...
                'the sub-cluster 1 power of cluster %d is wrong',n);
            assert(abs(sum(ray_power(n,sub_map==2))-P_cluster(n)*6/20)<1e-15,'BPLUS:SC', ...
                'the sub-cluster 2 power of cluster %d is wrong',n);
            assert(abs(sum(ray_power(n,sub_map==3))-P_cluster(n)*4/20)<1e-15,'BPLUS:SC', ...
                'the sub-cluster 3 power of cluster %d is wrong',n);
        end
    end
end

% ---- the Doppler of every ray (clause 7.5 equation (7.5-25)) --------------------
vv = [sind(C.theta_v_deg)*cosd(C.phi_v_deg); ...
      sind(C.theta_v_deg)*sind(C.phi_v_deg); cosd(C.theta_v_deg)];
rho = zeros(ncl,n_rays);
for n = 1:ncl
    for m = 1:n_rays
        rx = [sind(zoa_deg(n,m))*cosd(aoa_deg(n,m)); ...
              sind(zoa_deg(n,m))*sind(aoa_deg(n,m)); cosd(zoa_deg(n,m))];
        rho(n,m) = rx.'*vv;
    end
end
nu_local = C.fd_hz*rho;
nu_total = C.f_sat_hz + nu_local;
nu_res = nu_total - C.f_sat_hz;

% ---- the quantisation and the coherent accumulation -------------------------------
l_ray = round(tau_ray_ns/dtau_ns);
k_ray = round(nu_res/dnu);
assert(all(l_ray(:)>=0 & l_ray(:)<M),'BPLUS:L','a delay cell left the grid');
assert(all(abs(k_ray(:))<=floor(C.N/2)),'BPLUS:K','a signed Doppler bin left the grid');
H_native = zeros(C.N,M);
P_exp = zeros(C.N,M);
n_rays_cell = zeros(C.N,M);
sphase = RandStream('mt19937ar','Seed',C.seed_phase);
phase = 2*pi*rand(sphase,ncl,n_rays) - pi;
g_ray = zeros(ncl,n_rays);
for n = 1:ncl
    for m = 1:n_rays
        rrow = mod(k_ray(n,m),C.N)+1;
        g = sqrt(ray_power(n,m))*exp(1i*phase(n,m));
        g_ray(n,m) = g;
        H_native(rrow,l_ray(n,m)+1) = H_native(rrow,l_ray(n,m)+1) + g;
        P_exp(rrow,l_ray(n,m)+1) = P_exp(rrow,l_ray(n,m)+1) + ray_power(n,m);
        n_rays_cell(rrow,l_ray(n,m)+1) = n_rays_cell(rrow,l_ray(n,m)+1) + 1;
    end
end
assert(abs(sum(P_exp(:))-1)<1e-12,'BPLUS:PE','the expected cell energies do not sum to one');
assert(sum(n_rays_cell(:))==ncl*n_rays,'BPLUS:NR','not every ray landed on a cell');

% ---- the statistics ----------------------------------------------------------------
p_tap = P_cluster;
% the nominal and the ACTUAL power-weighted cluster centres
mu_actual = zeros(ncl,1);
var_actual = zeros(ncl,1);
for n = 1:ncl
    p = ray_power(n,:);
    mu_actual(n) = sum(p.*tau_ray_ns(n,:))/sum(p);
    var_actual(n) = sum(p.*(tau_ray_ns(n,:)-mu_actual(n)).^2)/sum(p);
end
mu_total = sum(p_tap.*mu_actual);
var_direct = sum(p_tap.*var_actual) + sum(p_tap.*(mu_actual-mu_total).^2);
tau_all = [];  p_all = [];
for n = 1:ncl
    tau_all = [tau_all tau_ray_ns(n,:)];  %#ok<AGROW>
    p_all = [p_all ray_power(n,:)];      %#ok<AGROW>
end
mu_direct = sum(p_all.*tau_all)/sum(p_all);
var_direct2 = sum(p_all.*(tau_all-mu_direct).^2)/sum(p_all);
rms_ds_ns = sqrt(var_direct2);

% the intra-cluster Doppler spread
mu_nu = zeros(ncl,1);  var_nu = zeros(ncl,1);
for n = 1:ncl
    p = ray_power(n,:);
    mu_nu(n) = sum(p.*nu_res(n,:))/sum(p);
    var_nu(n) = sum(p.*(nu_res(n,:)-mu_nu(n)).^2)/sum(p);
end
% the intra-cluster delay percentiles (the power-weighted 5 % and 95 %)
p05 = zeros(ncl,1);  p95 = zeros(ncl,1);
for n = 1:ncl
    p = ray_power(n,:);  t = tau_ray_ns(n,:);
    [t,o] = sort(t);  p = p(o);
    c0 = [0 cumsum(p)];
    p05(n) = interp1(c0,[0 t],0.05*sum(p),'linear');
    p95(n) = interp1(c0,[0 t],0.95*sum(p),'linear');
end

% ---- the structure in the SIGNED row order --------------------------------------------
P_signed = fftshift(P_exp,1);
H_signed = fftshift(H_native,1);
k_axis = (1:C.N)' - C.N/2 - 1;
row_pow_exp = sum(P_signed,2);
col_pow_exp = sum(P_exp,1);
rows_nz = find(row_pow_exp>0);
cols_nz = find(col_pow_exp>0);
S = struct();
S.k_axis = k_axis;
S.n_rows_nz = numel(rows_nz);  S.rows_nz = rows_nz;
S.n_cols_nz = numel(cols_nz);  S.cols_nz = cols_nz;
S.k_min_global = k_axis(rows_nz(1));  S.k_max_global = k_axis(rows_nz(end));
S.k_set = k_axis(rows_nz).';
if numel(rows_nz)>1
    inner = rows_nz(1):rows_nz(end);
    S.empty_rows_inside = sum(row_pow_exp(inner)<=0);
else
    S.empty_rows_inside = 0;
end
if numel(cols_nz)>1
    inner = cols_nz(1):cols_nz(end);
    S.empty_cols_inside = sum(col_pow_exp(inner)<=0);
    S.empty_col_cells_inside = (inner(col_pow_exp(inner)<=0))-1;
else
    S.empty_cols_inside = 0;  S.empty_col_cells_inside = [];
end
row_real = sum(abs(H_signed).^2,2);
S.n_rows_nz_real = sum(row_real>0);
S.n_cols_nz_real = sum(sum(abs(H_signed).^2,1)>0);
S.n_cells_exp = nnz(P_exp);
S.n_cells_real = nnz(abs(H_native)>0);

out = struct();
out.model = upper(model);
out.cDS_name = cDS_name;  out.cDS_s = cDS;
out.M = M;  out.N = C.N;  out.n_rays = n_rays;
out.dtau_ns = dtau_ns;  out.dnu = dnu;
out.tau_nom_ns = tau_nom_ns;
out.tau_ray_ns = tau_ray_ns;
out.dtau_intra_ns = dtau_intra*1e9;
out.mu_actual_ns = mu_actual;
out.mu_nominal_ns = tau_nom_ns;
out.centre_bias_ns = mu_actual - tau_nom_ns;
out.var_actual = var_actual;
out.mu_nu = mu_nu;  out.var_nu = var_nu;
out.intra_delay_p05_ns = p05;  out.intra_delay_p95_ns = p95;
out.ray_power = ray_power;
out.P_cluster = P_cluster;
out.aoa_deg = aoa_deg;  out.zoa_deg = zoa_deg;
out.alpha_aoa = alpha_aoa;  out.alpha_zoa = alpha_zoa;
out.nu_local = nu_local;  out.nu_total = nu_total;  out.nu_res = nu_res;
out.k_ray = k_ray;  out.l_ray = l_ray;
out.phase = phase;  out.g_ray = g_ray;
out.H_native = H_native;  out.H_centred = fftshift(H_native,1);
out.P_exp_native = P_exp;  out.P_exp_centred = fftshift(P_exp,1);
out.n_rays_per_cell = n_rays_cell;
out.post_energy = sum(abs(H_native(:)).^2);
out.rms_ds_ns = rms_ds_ns;
mean_tau_nom = sum(p_tap.*tau_nom_ns);        % the POWER-WEIGHTED mean
out.rms_ds_original_ns = sqrt(sum(p_tap.*((tau_nom_ns-mean_tau_nom).^2)));
l_nom_q = round(tau_nom_ns/dtau_ns)*dtau_ns;
mean_l_nom_q = sum(p_tap.*l_nom_q);          % the POWER-WEIGHTED mean
out.rms_quantised_ns = sqrt(sum(p_tap.*((l_nom_q-mean_l_nom_q).^2)));
out.delay_convention = delay_convention;
out.scale_ns = scale_ns;
out.rms_norm_model = rms_norm;
out.var_total_direct = var_direct2;
out.var_total_decomposition = var_direct;
out.var_decomposition_abs_diff = abs(var_direct2-var_direct);
out.mu_total_ns = mu_direct;
out.counters = struct('azimuth_wraps',n_az_wrap,'zenith_reflections',n_zen_reflect, ...
    'min_delay_ns',min(tau_all(:)));
out.S = S;
if verbose
    fprintf('  %s c_DS=%.2f ns M=%d rays=%d: rows %d cols %d cells %d, RMS DS %.3f ns\n', ...
        out.model, out.cDS_s*1e9, M, n_rays, S.n_rows_nz, S.n_cols_nz, S.n_cells_exp, rms_ds_ns);
end
end
