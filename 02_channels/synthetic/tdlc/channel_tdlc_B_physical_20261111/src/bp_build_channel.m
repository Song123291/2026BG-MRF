function out = bp_build_channel(C, G, caseIdx)
% BP_BUILD_CHANNEL  THE INTEGER DD CHANNEL OF ONE CASE.
%
% IDENTITY: channel_tdlc_B_physical_20261111
%
% THE CHAIN OF THIS ROUND:
%   TDL-C PDP (24 taps)
%   -> CDL-C cluster angles and the standard 20 rays per cluster
%   -> the LOCAL Doppler of every ray from the terminal motion
%   -> the PUBLIC satellite Doppler (TR 38.811 subclause 6.9.2)
%   -> the IDEAL compensation of that public shift
%   -> the integer DD equivalent channel.
%
% PER RAY:
%     nu_total,nm = nu_sat,common + nu_local,nm
%     nu_res,nm   = nu_total,nm - nu_sat,common
% The ideal compensation is a REGISTERED ASSUMPTION: it does not claim
% that every real synchronisation method leaves the same residual.
%
% THE QUANTISATION IS THE GRID'S:
%     l_n = round(tau_n / dtau) ,   k_nm = round(nu_res,nm / dnu)
% THERE IS NO FRACTIONAL-DOPPLER LEAKAGE, NO DIFFUSE COMPONENT, NO
% BACKGROUND AND NO NOISE ON THE ZERO CELLS.
%
% THE RAY COEFFICIENTS OF ONE CELL ARE ADDED COHERENTLY:
%     H[k,l] = sum over the rays that land on that cell of
%              sqrt(P_n/20) * exp(j psi_{n,m})
% and the expected power is accumulated INDEPENDENTLY.
% THE REALISATION IS NOT NORMALISED.

c = C.cases{caseIdx};
N = c.N;  M = c.M;
dtau_ns = c.dtau_s*1e9;
ncl = G.n_clusters;  nr = G.n_rays;

% ---- 1 the delays (clause 7.7.3 equation (7.7-1)) ----------------------------
tau_ns = G.tau_norm * C.ds_ns;
l_n = round(tau_ns/dtau_ns);
delay_err_ns = tau_ns - l_n*dtau_ns;
assert(max(abs(delay_err_ns)) <= dtau_ns/2 + 1e-9,'BP:CH:DQ','a delay quantisation error exceeded dtau/2');
assert(all(l_n>=0 & l_n<M),'BP:CH:L','a delay cell left the grid');
assert(all(l_n==fix(l_n)),'BP:CH:LI','a delay cell is not an integer');

% ---- 2 the local Doppler of every ray ----------------------------------------
nu_local = c.fd_hz * G.rho;
assert(max(abs(nu_local(:))) <= c.fd_hz + 1e-9,'BP:CH:LOC','a local Doppler exceeded fd');

% ---- 3 the public satellite Doppler and the ideal compensation ----------------
nu_sat = c.f_sat_hz;
nu_total = nu_sat + nu_local;            % the public shift is added ONCE
nu_res = nu_total - nu_sat;              % the ideal compensation, ONCE
% THE ALGEBRAIC CANCELLATION IS EXACT, BUT THE FLOATING POINT SUBTRACTION
% LEAVES THE ROUNDING ERROR OF THE PUBLIC SHIFT ITSELF (a few times
% 1e-11 Hz for the 296 kHz shift of P2).  THAT IS RECORDED, AND IT IS FAR
% BELOW THE DOPPLER CELL.
comp_residual_err_hz = max(abs(nu_res(:)-nu_local(:)));
assert(comp_residual_err_hz < 1e-6,'BP:CH:COMP', ...
    'the ideal compensation left a residual of %.3e Hz', comp_residual_err_hz);

% the UNCOMPENSATED indices, for the diagnostic only (they are NEVER used)
k_uncomp = round(nu_total/c.dnu_hz);
k_uncomp_max_abs = max(abs(k_uncomp(:)));

% ---- 4 the quantisation of the RESIDUAL Doppler --------------------------------
k_nm = round(nu_res/c.dnu_hz);
doppler_err_hz = nu_res - k_nm*c.dnu_hz;
assert(max(abs(doppler_err_hz(:))) <= c.dnu_hz/2 + 1e-9,'BP:CH:KQ','a Doppler quantisation error exceeded dnu/2');
assert(all(k_nm(:)==fix(k_nm(:))),'BP:CH:KI','a Doppler bin is not an integer');
% THE SIGNED BIN IS CHECKED FIRST, AND ONLY THEN IS IT MAPPED TO THE NATIVE ROW:
% a mod() must never hide an out-of-range bin.
assert(all(all(abs(k_nm) <= floor(N/2))),'BP:CH:KB', ...
    'a signed Doppler bin left the grid (aliasing): the largest |k| is %d', max(abs(k_nm(:))));

% ---- 5 the coherent accumulation -------------------------------------------------
H_native = zeros(N,M);
P_exp = zeros(N,M);
n_rays_cell = zeros(N,M);
g_ray = zeros(ncl,nr);
for n = 1:ncl
    ccol = l_n(n)+1;
    for m = 1:nr
        rrow = mod(k_nm(n,m),N)+1;          % the NATIVE row, AFTER the check
        g = sqrt(G.ray_power(n,m))*exp(1i*G.phase_rad(n,m));
        g_ray(n,m) = g;
        H_native(rrow,ccol) = H_native(rrow,ccol) + g;
        P_exp(rrow,ccol) = P_exp(rrow,ccol) + G.ray_power(n,m);
        n_rays_cell(rrow,ccol) = n_rays_cell(rrow,ccol) + 1;
    end
end
assert(abs(sum(P_exp(:))-1) < 1e-12,'BP:CH:PE','the expected cell energies do not sum to one');
assert(sum(n_rays_cell(:)) == ncl*nr,'BP:CH:NR','not every ray landed on a cell');

pre_energy = sum(abs(H_native(:)).^2);
assert(pre_energy>0,'BP:CH:EMPTY','the channel came out empty');
H_final = H_native;                      % NOT normalised
post_energy = sum(abs(H_final(:)).^2);

% ---- 6 the delay statistics ---------------------------------------------------------
p_tap = G.P_cluster;
mean_tau = sum(p_tap.*tau_ns);
mean_tau_q = sum(p_tap.*(l_n*dtau_ns));
rms_original_ns = sqrt(sum(p_tap.*(tau_ns-mean_tau).^2));
rms_quantised_ns = sqrt(sum(p_tap.*(l_n*dtau_ns-mean_tau_q).^2));

% ---- 7 the structure, measured in the SIGNED row order (the order of the figure) ----
P_signed = fftshift(P_exp,1);
H_signed = fftshift(H_final,1);
k_axis = (1:N)' - N/2 - 1;
row_pow_exp = sum(P_signed,2);
col_pow_exp = sum(P_exp,1);
rows_nz = find(row_pow_exp > 0);
cols_nz = find(col_pow_exp > 0);
S = struct();
S.k_axis = k_axis;
S.rows_nz = rows_nz;   S.n_rows_nz = numel(rows_nz);
S.cols_nz = cols_nz;   S.n_cols_nz = numel(cols_nz);
S.k_min_global = k_axis(rows_nz(1));
S.k_max_global = k_axis(rows_nz(end));
S.k_set = k_axis(rows_nz).';
if numel(rows_nz)>1
    inner = rows_nz(1):rows_nz(end);
    S.empty_rows_inside_exp = sum(row_pow_exp(inner) <= 0);
    S.empty_row_bins_inside_exp = k_axis(inner(row_pow_exp(inner) <= 0)).';
else
    S.empty_rows_inside_exp = 0;  S.empty_row_bins_inside_exp = [];
end
if numel(cols_nz)>1
    inner = cols_nz(1):cols_nz(end);
    S.empty_cols_inside_exp = sum(col_pow_exp(inner) <= 0);
    S.empty_col_cells_inside_exp = (inner(col_pow_exp(inner) <= 0))-1;
else
    S.empty_cols_inside_exp = 0;  S.empty_col_cells_inside_exp = [];
end
row_pow_real = sum(abs(H_signed).^2,2);
col_pow_real = sum(abs(H_signed).^2,1);
S.rows_nz_real = find(row_pow_real > 0);
S.cols_nz_real = find(col_pow_real > 0);
S.n_rows_nz_real = numel(S.rows_nz_real);
S.n_cols_nz_real = numel(S.cols_nz_real);
if numel(S.rows_nz_real)>1
    inner = S.rows_nz_real(1):S.rows_nz_real(end);
    S.empty_rows_inside_real = sum(row_pow_real(inner) <= 0);
    S.empty_row_bins_inside_real = k_axis(inner(row_pow_real(inner) <= 0)).';
else
    S.empty_rows_inside_real = 0;  S.empty_row_bins_inside_real = [];
end
if numel(S.cols_nz_real)>1
    inner = S.cols_nz_real(1):S.cols_nz_real(end);
    S.empty_cols_inside_real = sum(col_pow_real(inner) <= 0);
else
    S.empty_cols_inside_real = 0;
end

% the per-column Doppler range and the normalised profile
nc = numel(cols_nz);
S.col = cols_nz-1;
S.col_power_exp = col_pow_exp(cols_nz).';
S.col_n_bins_exp = zeros(1,nc);
S.col_k_min = zeros(1,nc);
S.col_k_max = zeros(1,nc);
S.col_centroid_k = zeros(1,nc);
S.col_rms_bins = zeros(1,nc);
S.col_k99_lo = zeros(1,nc);
S.col_k99_hi = zeros(1,nc);
S.col_norm_exp = zeros(N,nc);
for j = 1:nc
    p = P_signed(:,cols_nz(j));
    nz = find(p > 0);
    kk = k_axis(nz);  pp = p(nz);
    [kk,o] = sort(kk);  pp = pp(o);
    tot = sum(pp);
    S.col_n_bins_exp(j) = numel(kk);
    S.col_k_min(j) = kk(1);
    S.col_k_max(j) = kk(end);
    S.col_centroid_k(j) = sum(kk.*pp)/tot;
    S.col_rms_bins(j) = sqrt(sum(((kk-S.col_centroid_k(j)).^2).*pp)/tot);
    S.col_norm_exp(:,j) = p/tot;
    cum0 = [0; cumsum(pp)];
    need = 0.99*tot;
    best = Inf; blo = kk(1); bhi = kk(end);
    for a = 1:numel(pp)
        j2 = find(cum0 >= cum0(a)+need, 1, 'first');
        if isempty(j2), break; end
        b = j2-1;
        if b < a, break; end
        if (kk(b)-kk(a)) < best
            best = kk(b)-kk(a); blo = kk(a); bhi = kk(b);
        end
    end
    S.col_k99_lo(j) = blo;
    S.col_k99_hi(j) = bhi;
end
if nc >= 2
    D = zeros(nc);
    for a = 1:nc
        for b = a+1:nc
            D(a,b) = sum(abs(S.col_norm_exp(:,a)-S.col_norm_exp(:,b)));
            D(b,a) = D(a,b);
        end
    end
    off = D(~eye(nc)>0);
    S.pairwise_l1_max = max(off);
    S.pairwise_l1_mean = mean(off);
    S.pairwise_l1_min = min(off);
    S.n_identical_column_pairs = sum(abs(off) < 1e-12)/2;
else
    S.pairwise_l1_max = 0; S.pairwise_l1_mean = 0; S.pairwise_l1_min = 0;
    S.n_identical_column_pairs = 0;
end

out = struct();
out.case_name = c.name;
out.case_info = c;
out.H_native = H_final;
out.H_centred = fftshift(H_final,1);
out.P_exp_native = P_exp;
out.P_exp_centred = fftshift(P_exp,1);
out.n_rays_per_cell_native = n_rays_cell;
out.g_ray = g_ray;
out.k_nm = k_nm;
out.l_n = l_n;
out.tau_ns = tau_ns;
out.delay_err_ns = delay_err_ns;
out.nu_local = nu_local;
out.nu_total = nu_total;
out.nu_res = nu_res;
out.doppler_err_hz = doppler_err_hz;
out.f_sat_hz = nu_sat;
out.comp_residual_err_hz = comp_residual_err_hz;
out.k_uncomp_max_abs = k_uncomp_max_abs;
out.dnu = c.dnu_hz;  out.dtau = c.dtau_s;  out.dtau_ns = dtau_ns;
out.N = N;  out.M = M;
out.ds_ns = C.ds_ns;  out.df_hz = c.df_hz;  out.fd_hz = c.fd_hz;
out.fc_hz = c.fc_hz;  out.v_UE_kmh = c.v_UE_kmh;
out.frame_s = c.frame_s;
out.nu_drift_in_frame_hz = c.nu_drift_in_frame_hz;
out.nu_drift_in_frame_ratio = c.nu_drift_in_frame_ratio;
out.pre_energy = pre_energy;
out.post_energy = post_energy;
out.normalise_realisation = false;
out.mean_tau_ns = mean_tau;
out.rms_original_ns = rms_original_ns;
out.rms_quantised_ns = rms_quantised_ns;
out.pdp_tap = p_tap;
out.pdp_quantised = col_pow_exp;
out.n_cells_exp = nnz(P_exp);
out.n_cells_real = nnz(abs(H_final) > 0);
out.n_rays_total = ncl*nr;
out.S = S;
end
