function out = jc_build_channel(C, G, opts)
% JC_BUILD_CHANNEL  THE JOINT DELAY-DOPPLER CHANNEL OF THIS ROUND.
%
% IDENTITY: channel_tdlc_joint_cluster_20261111
%
% THE CHAIN
%   the 24 TDL-C taps (Table 7.7.2-3, scaled by clause 7.7.3 equation
%   (7.7-1) to DS = 1000 ns)  ->  the CLUSTER CENTRE delay of every tap,
%   and the INTRA-CLUSTER delay of every ray (clause 7.6.2.2 equation
%   (7.6-2), c_DS from TR 38.811 Table 6.7.2-1b)  ->  the delay cell of
%   every ray  ->  the arrival direction of every ray (the CDL-C cluster
%   angles of Table 7.7.1-3 and the ray offset angles of Table 7.5-3)  ->
%   the DOPPLER of every ray, FROM THE SAME ARRIVAL DIRECTION (clause 7.5
%   equation (7.5-25))  ->  the ray power (clause 7.6.2.2 equation (7.6-6))
%   ->  THE TWO-DIMENSIONAL EXPECTED POWER MAP P_DD(k,l)  ->  ONE
%   INDEPENDENT COMPLEX CIRCULAR GAUSSIAN GAIN PER OCCUPIED CELL.
%
% THE DELAY, THE ANGLE AND THE DOPPLER OF A RAY COME FROM THE SAME DRAW:
% THERE IS NO DELAY TEMPLATE AND NO DOPPLER TEMPLATE AND NO OUTER PRODUCT.
%
% opts fields
%   .c_ds_ns       the intra-cluster delay spread (default 1.6 ns)
%   .n_theta_nodes, .n_theta_nodes_ref
%   .seed_realisation

if nargin < 3 || isempty(opts), opts = struct(); end
if ~isfield(opts,'n_theta_nodes'),     opts.n_theta_nodes = 3201; end
if ~isfield(opts,'n_theta_nodes_ref'),opts.n_theta_nodes_ref = 1601; end
if ~isfield(opts,'seed_realisation'), opts.seed_realisation = 20261121; end
if ~isfield(opts,'c_ds_ns'),          opts.c_ds_ns = 1.6; end

M = G.M;  N = G.N;  df = G.df_hz;
dtau = 1/(M*df);  dnu = df/N;
dtau_ns = dtau*1e9;
fd = C.fc_hz*(C.v_kmh/3.6)/C.c0_mps;

% ---- the 24 TDL-C taps, read from the specification table -------------------
T = jc_spec_tables(C.tables_dir);
tau_norm = T.norm_delay(:);
P_tap = 10.^(T.tap_power_db/10);
P_tap = P_tap/sum(P_tap);

% ---- clause 7.7.3 equation (7.7-1): the delay scaling of the CLUSTER CENTRES
mu_norm = sum(P_tap.*tau_norm);
rms_norm = sqrt(sum(P_tap.*(tau_norm-mu_norm).^2));
scale_ns = C.ds_ns/rms_norm;
tau_ns = tau_norm*scale_ns;                 % the cluster centre delays

% ---- the joint ray model (the angles, the ray delays, the ray powers) ------
aopts = struct('tables_dir',C.tables_dir,'seed_geometry',C.seed_geometry, ...
    'n_rays',C.n_rays,'theta_v_deg',C.theta_v_deg,'phi_v_deg',C.phi_v_deg, ...
    'c_ds_ns',opts.c_ds_ns);
A = jc_angle_distributions(aopts);

% ---- the delay of every ray and its delay cell ------------------------------
ncl = A.n_taps;  nr = A.n_rays;
ray_delay_ns = zeros(ncl,nr);
for n = 1:ncl
    ray_delay_ns(n,:) = tau_ns(n) + A.tau_rel_ns(n,:);
end
assert(min(ray_delay_ns(:))>=0,'JC:CAUS','a ray delay is negative (the first cluster)');
ray_cell = round(ray_delay_ns/dtau_ns);
assert(all(ray_cell(:)>=0 & ray_cell(:)<M),'JC:CELL','a ray delay cell left the grid');

% ---- the Doppler spectrum of every ray --------------------------------------
[Prof, meta] = jc_doppler_sectors(A, fd, dnu, N, opts.n_theta_nodes);

% the closure: the spectrum of every ray must carry the ray's own power
w_ray_power = zeros(ncl,nr);
for n = 1:ncl
    for u = 1:numel(A.phi_weight(n,:))
        w_ray_power(n,A.sector_ray(n,u)) = A.phi_weight(n,u);
    end
end
e_clos = max(abs(meta.closure(:)-w_ray_power(:)));
assert(e_clos<1e-12,'JC:CLOS','a ray spectrum does not carry the ray power');

% ---- the two-dimensional expected power map ---------------------------------
P = zeros(N,M);
for n = 1:ncl
    for m = 1:nr
        P(:,ray_cell(n,m)+1) = P(:,ray_cell(n,m)+1) + reshape(Prof(n,m,:),N,1);
    end
end
assert(abs(sum(P(:))-1)<1e-12,'JC:PE','the expected power does not sum to one');

% ---- the node-count convergence (the reference node count) ------------------
[Prof_ref, meta_ref] = jc_doppler_sectors(A, fd, dnu, N, opts.n_theta_nodes_ref);
L1 = sum(abs(Prof(:)-Prof_ref(:)));
L1_rel = L1/sum(Prof(:));
supp_ident = isequal(find(sum(reshape(Prof,ncl*nr,N),1)>0), ...
    find(sum(reshape(Prof_ref,ncl*nr,N),1)>0));

% ---- the complex channel ------------------------------------------------------
sreal = RandStream('mt19937ar','Seed',opts.seed_realisation);
Zr = randn(sreal,N,M);  Zi = randn(sreal,N,M);
H_signed = sqrt(P/2).*(Zr + 1i*Zi);
H_native = ifftshift(H_signed,1);
raw_energy = sum(abs(H_signed(:)).^2);
H_signed_unit = H_signed/sqrt(raw_energy);
assert(abs(sum(abs(H_signed_unit(:)).^2)-1)<1e-12,'JC:UNIT', ...
    'the unit-energy realisation does not have unit energy');

% ---- the cluster statistics ---------------------------------------------------
% THE POWER-WEIGHTED MEAN OF THE RAY DELAYS IS THE ACTUAL CLUSTER CENTRE; IT
% DIFFERS FROM THE NOMINAL CLUSTER DELAY (THE BIAS) BECAUSE THE RAY WEIGHTS
% OF (7.6-6) FAVOUR THE LEADING RAYS.
centroid_ns = zeros(ncl,1);
delay_std_ns = zeros(ncl,1);
delay_p99_lo = zeros(ncl,1);
delay_p99_hi = zeros(ncl,1);
for n = 1:ncl
    w = A.P_ray(n,:);
    d = ray_delay_ns(n,:);
    sw = sum(w);
    centroid_ns(n) = sum(w.*d)/sw;
    delay_std_ns(n) = sqrt(sum(w.*(d-centroid_ns(n)).^2)/sw);
    [blo,bhi] = local_window99(d,w);
    delay_p99_lo(n) = blo;  delay_p99_hi(n) = bhi;
end
bias_ns = centroid_ns - tau_ns;

% the ACTUAL full-channel RMS delay spread, from the CONTINUOUS ray delays
w_all = reshape(A.P_ray.',[],1);
d_all = reshape(ray_delay_ns.',[],1);
mu_all = sum(w_all.*d_all);
rms_ds_ns = sqrt(sum(w_all.*(d_all-mu_all).^2));
% the quantised one (the delay cells that carry the power)
pl = zeros(1,M);
for i = 1:numel(w_all), pl(ray_cell(i)+1) = pl(ray_cell(i)+1) + w_all(i); end
occ = find(pl>0)-1;
mu_q = sum(pl(occ+1).*(occ*dtau_ns));
rms_ds_quant_ns = sqrt(sum(pl(occ+1).*((occ*dtau_ns)-mu_q).^2));

% ---- the support: the strict one and the main-energy one, SEPARATELY ---------
rowpow = sum(P,2);
colpow = sum(P,1);
peak = max(P(:));
n_rows_strict = sum(rowpow>0);
n_cols_strict = sum(colpow>0);
n_cells_strict = nnz(P>0);
% the interior empty rows and columns (inside the occupied support)
rows_used = find(rowpow>0);
cols_used = find(colpow>0);
interior_empty_rows = 0;
if numel(rows_used)>2
    interior_empty_rows = (rows_used(end)-rows_used(1)-1) ...
        - sum(rowpow(rows_used(1)+1:rows_used(end)-1)>0);
end
interior_empty_cols = 0;
if numel(cols_used)>2
    interior_empty_cols = (cols_used(end)-cols_used(1)-1) ...
        - sum(colpow(cols_used(1)+1:cols_used(end)-1)>0);
end
% the 99 % energy support (over the cells, sorted by power)
sp = sort(P(:),'descend');
c99 = cumsum(sp);
i99 = find(c99 >= 0.99*sum(P(:)), 1, 'first');
n_cells_99 = i99;
% the visible support above -40 dB and -60 dB relative to the global peak
Db = 10*log10(max(P,realmin)/peak);
n_cells_m40 = nnz(Db >= -40);
n_cells_m60 = nnz(Db >= -60);

% ---- the frequency range and the margin ---------------------------------------
% THE CONTINUOUS DOPPLER EXTENT: THE PATH DOPPLER IS fd*sin(theta)*cos(phi),
% SO |nu| <= fd, AND fd MUST STAY INSIDE THE ALIAS-FREE RANGE +-N*dnu/2.
nu_max = fd;
alias_free = N*dnu/2;
margin_hz = alias_free - nu_max;
% THE DRIFT OVER ONE FRAME: THE TERMINAL MOVES v*T AND THE ANGLE OF A RAY
% CHANGES BY (v*T/R); THE DOPPLER THEREFORE DRIFTS BY fd*v*T/R.
frame_s = N/df;
v_mps = C.v_kmh/3.6;
drift_per_m = fd*v_mps*frame_s;          % the Doppler drift per metre of range
range_min_m = drift_per_m/margin_hz;      % the range beyond which the drift fits

out = struct();
out.model_name = C.model_name;
out.grid_name = G.name;
out.M = M;  out.N = N;  out.df_hz = df;
out.dtau_s = dtau;  out.dtau_ns = dtau_ns;  out.dnu_hz = dnu;
out.bandwidth_hz = M*df;  out.frame_s = frame_s;
out.fd_hz = fd;  out.fc_hz = C.fc_hz;  out.v_kmh = C.v_kmh;  out.c0_mps = C.c0_mps;
out.theta_v_deg = C.theta_v_deg;  out.phi_v_deg = C.phi_v_deg;
out.tau_norm = tau_norm;  out.tau_ns = tau_ns;
out.P_tap = P_tap;
out.rms_norm_model = rms_norm;  out.scale_ns = scale_ns;
out.A = A;
out.ray_delay_ns = ray_delay_ns;  out.ray_cell = ray_cell;
out.P_ray = A.P_ray;
out.centroid_ns = centroid_ns;  out.bias_ns = bias_ns;
out.delay_std_ns = delay_std_ns;
out.delay_p99_lo = delay_p99_lo;  out.delay_p99_hi = delay_p99_hi;
out.rms_ds_ns = rms_ds_ns;  out.rms_ds_quant_ns = rms_ds_quant_ns;
out.pl = pl;  out.occupied_cells = occ;
out.P_exp_signed = P;  out.P_exp_native = ifftshift(P,1);
out.H_signed = H_signed;  out.H_native = H_native;
out.H_signed_unit = H_signed_unit;  out.H_native_unit = ifftshift(H_signed_unit,1);
out.raw_energy = raw_energy;
out.Prof = Prof;  out.meta = meta;
out.closure_error = e_clos;
out.L1 = L1;  out.L1_rel = L1_rel;  out.support_identical = supp_ident;
out.n_rows_strict = n_rows_strict;  out.n_cols_strict = n_cols_strict;
out.n_cells_strict = n_cells_strict;
out.interior_empty_rows = interior_empty_rows;
out.interior_empty_cols = interior_empty_cols;
out.n_cells_99 = n_cells_99;
out.n_cells_m40 = n_cells_m40;  out.n_cells_m60 = n_cells_m60;
out.peak = peak;
out.nu_max = nu_max;  out.alias_free_hz = alias_free;  out.margin_hz = margin_hz;
out.drift_per_m = drift_per_m;  out.range_min_m = range_min_m;
out.c_ds_ns = opts.c_ds_ns;
out.n_theta_nodes = opts.n_theta_nodes;
out.n_theta_nodes_ref = opts.n_theta_nodes_ref;
end

% =====================================================================
function [blo,bhi] = local_window99(x,w)
% THE SHORTEST INTERVAL THAT CARRIES 99 % OF THE WEIGHT
w = w(:);  x = x(:);
[xs,o] = sort(x);  w = w(o);
cw = [0; cumsum(w)];
need = 0.99*cw(end);
best = Inf;  blo = xs(1);  bhi = xs(end);
for a = 1:numel(xs)
    j = find(cw >= cw(a)+need, 1, 'first');
    if isempty(j), break; end
    b = j-1;
    if b < a, break; end
    if (xs(b)-xs(a)) < best
        best = xs(b)-xs(a);  blo = xs(a);  bhi = xs(b);
    end
end
end
