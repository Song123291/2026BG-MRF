function out = tb_build_channel(C, G)
% TB_BUILD_CHANNEL  THE INTEGER DELAY-DOPPLER CHANNEL OF THE B ROUND.
%
% IDENTITY: channel_tdlc_B_final_20261111
%
% CLAUSE 7.7.3 EQUATION (7.7-1) SCALES THE DELAYS:
%     tau_n = tau_{n,model} * DS ,
% and the quantisation is the grid's:
%     l_n = round(tau_n / dtau) ,   k_{n,m} = round(nu_{n,m} / dnu).
% THERE IS NO FRACTIONAL-DOPPLER LEAKAGE, NO DIFFUSE COMPONENT, NO
% BACKGROUND FILL AND NO NOISE ON THE ZERO CELLS.
%
% THE RAY COEFFICIENTS OF ONE CELL ARE ADDED COHERENTLY:
%     H[k,l] = sum over the rays that land on that cell of
%              sqrt(P_n/20) * exp(j psi_{n,m}) ,
% so the realised cell energy is NOT the expected cell energy; BOTH ARE
% DELIVERED.
%
% THE REALISATION IS NOT NORMALISED.  The baseline figure normalised every
% realisation to unit energy; that convention is CHANGED ON PURPOSE HERE
% (the raw complex channel is the deliverable), and the difference is
% recorded in parameters.csv.

N = C.N;  M = C.M;  df = C.df_hz;
dtau = 1/(M*df);  dnu = df/N;
dtau_ns = dtau*1e9;
ncl = G.n_clusters;  nr = G.n_rays;

% ---- 7.7.3 : the delay scaling and the quantisation ------------------------
tau_ns = G.tau_norm * C.ds_ns;
l_n = round(tau_ns/dtau_ns);
delay_err_ns = tau_ns - l_n*dtau_ns;
assert(max(abs(delay_err_ns)) <= dtau_ns/2 + 1e-9,'TB:CH:DQ','a delay quantisation error exceeded dtau/2');
assert(all(l_n>=0 & l_n<M),'TB:CH:L','a delay cell left the grid');
assert(all(l_n==fix(l_n)),'TB:CH:LI','a delay cell is not an integer');

% ---- the Doppler quantisation -------------------------------------------------
k_nm = round(G.nu_hz/dnu);
doppler_err_hz = G.nu_hz - k_nm*dnu;
assert(max(abs(doppler_err_hz(:))) <= dnu/2 + 1e-9,'TB:CH:KQ','a Doppler quantisation error exceeded dnu/2');
assert(all(all(k_nm==fix(k_nm))),'TB:CH:KI','a Doppler bin is not an integer');
assert(all(abs(k_nm(:)) <= floor(N/2)),'TB:CH:KB','a Doppler bin left the grid (aliasing)');

% ---- the coherent accumulation --------------------------------------------------
H_native = zeros(N,M);
P_exp = zeros(N,M);
n_rays_cell = zeros(N,M);
g_ray = zeros(ncl,nr);
for n = 1:ncl
    c = l_n(n)+1;
    for m = 1:nr
        r = mod(k_nm(n,m),N)+1;              % the NATIVE row order
        g = sqrt(G.ray_power(n,m))*exp(1i*G.phase_rad(n,m));
        g_ray(n,m) = g;
        H_native(r,c) = H_native(r,c) + g;
        P_exp(r,c) = P_exp(r,c) + G.ray_power(n,m);
        n_rays_cell(r,c) = n_rays_cell(r,c) + 1;
    end
end
assert(abs(sum(P_exp(:))-1) < 1e-12,'TB:CH:PE','the expected cell energies do not sum to one');
assert(sum(n_rays_cell(:)) == ncl*nr,'TB:CH:NR','not every ray landed on a cell');

% ---- the realised energy --------------------------------------------------------
pre_energy = sum(abs(H_native(:)).^2);
assert(pre_energy>0,'TB:CH:EMPTY','the channel came out empty');
H_final = H_native;                       % NOT normalised, on purpose
post_energy = sum(abs(H_final(:)).^2);

% ---- the delay statistics, before and after the quantisation --------------------
p_tap = G.P_cluster;
mean_tau = sum(p_tap.*tau_ns);
mean_tau_q = sum(p_tap.*(l_n*dtau_ns));
rms_original_ns = sqrt(sum(p_tap.*(tau_ns-mean_tau).^2));
rms_quantised_ns = sqrt(sum(p_tap.*(l_n*dtau_ns-mean_tau_q).^2));

% ---- the per-column and per-row structure ----------------------------------------
% THE STRUCTURE IS MEASURED IN THE SIGNED (CENTRED) ROW ORDER, THE ORDER OF
% THE FIGURE:  row r carries the Doppler bin k = r - N/2 - 1.  (MEASURING IT
% IN THE NATIVE ORDER WITH A SIGNED k AXIS WOULD SHIFT EVERY INDEX.)
P_signed = fftshift(P_exp,1);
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
    S.empty_rows_inside_exp = 0;
    S.empty_row_bins_inside_exp = [];
end
if numel(cols_nz)>1
    inner = cols_nz(1):cols_nz(end);
    S.empty_cols_inside_exp = sum(col_pow_exp(inner) <= 0);
    S.empty_col_cells_inside_exp = (inner(col_pow_exp(inner) <= 0))-1;
else
    S.empty_cols_inside_exp = 0;
    S.empty_col_cells_inside_exp = [];
end
% the realised channel has its own support, in the same signed row order
H_signed = fftshift(H_final,1);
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
    S.empty_rows_inside_real = 0;
    S.empty_row_bins_inside_real = [];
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
    % the shortest contiguous bin interval that carries 99 % of the column power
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
% the pairwise difference of the normalised column spectra (do the columns
% still look identical after the angle awareness is introduced?)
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
out.H_native = H_final;
out.H_centred = fftshift(H_final,1);
out.P_exp_native = P_exp;
out.P_exp_centred = fftshift(P_exp,1);
out.n_rays_per_cell_native = n_rays_cell;
out.n_rays_per_cell_centred = fftshift(n_rays_cell,1);
out.g_ray = g_ray;
out.k_nm = k_nm;
out.l_n = l_n;
out.tau_ns = tau_ns;
out.delay_err_ns = delay_err_ns;
out.doppler_err_hz = doppler_err_hz;
out.dnu = dnu;  out.dtau = dtau;  out.dtau_ns = dtau_ns;
out.N = N;  out.M = M;
out.ds_ns = C.ds_ns;  out.df_hz = df;  out.fd_hz = C.fd_hz;
out.pre_energy = pre_energy;
out.post_energy = post_energy;
out.normalise_realisation = false;
out.mean_tau_ns = mean_tau;
out.rms_original_ns = rms_original_ns;
out.rms_quantised_ns = rms_quantised_ns;
out.col_power_exp = col_pow_exp;
out.row_power_exp = row_pow_exp;
out.S = S;
% the number of occupied cells (the baseline filled EVERY Doppler bin of
% EVERY occupied delay column, so this number is much smaller here)
out.n_cells_exp = nnz(P_exp);
out.n_cells_real = nnz(abs(H_final) > 0);
out.n_rays_total = ncl*nr;
% the quantised delay power per column (the PDP AFTER the merging)
out.pdp_quantised = col_pow_exp;
out.pdp_tap = p_tap;
end
