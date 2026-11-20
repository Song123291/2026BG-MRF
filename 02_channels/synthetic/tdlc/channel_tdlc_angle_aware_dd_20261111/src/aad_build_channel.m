function out = aad_build_channel(C, opts)
% AAD_BUILD_CHANNEL  THE ANGLE-AWARE INTEGER DD CHANNEL OF THIS ROUND.
%
% IDENTITY: channel_tdlc_angle_aware_dd_20261111
%
% THE CHAIN
%   the 24 TDL-C taps (Table 7.7.2-3, scaled by clause 7.7.3 equation
%   (7.7-1) to DS = 1000 ns)  ->  the delay cells l = round(tau/dtau),
%   the colliding taps merged in power  ->  the per-tap ANGULAR power
%   distribution (the CDL-C cluster angles of Table 7.7.1-3, the 20 rays
%   of clause 7.7.1)  ->  the INTEGER DOPPLER INTERVAL INTEGRATION of
%   clause 7.5 equation (7.5-25)  ->  the 2-D expected power map
%   P_DD(k,l)  ->  ONE INDEPENDENT COMPLEX CIRCULAR GAUSSIAN GAIN per
%   occupied cell.
%
% THE COMMON JAKES CONSTRUCTION (wk*pl.') OF THE BASELINE
% (channel_research_integer_20261026/integer_tdl_channel.m) IS NOT USED:
% EVERY TAP HAS ITS OWN ANGULAR POWER DISTRIBUTION AND THEREFORE ITS OWN
% DOPPLER SPECTRUM.
%
% THE MAXIMUM DOPPLER IS COMPUTED FROM THE PHYSICAL QUANTITIES AND IS NOT
% ROUNDED TO AN INTEGER NUMBER OF CELLS:
%     fd = fc * (v/3.6) / c
% (the rounding would move the Nyquist cell and would change the support).
%
% opts fields
%   .n_theta_nodes    the composite-Simpson node count (default 3201)
%   .n_theta_nodes_ref  the reference count for the convergence check (1601)
%   .seed_geometry, .seed_realisation
%   .model_name

if nargin < 2 || isempty(opts), opts = struct(); end
if ~isfield(opts,'n_theta_nodes'),     opts.n_theta_nodes = 3201; end
if ~isfield(opts,'n_theta_nodes_ref'),opts.n_theta_nodes_ref = 1601; end
if ~isfield(opts,'seed_geometry'),    opts.seed_geometry = 20261120; end
if ~isfield(opts,'seed_realisation'), opts.seed_realisation = 20261121; end

M = C.M;  N = C.N;  df = C.df_hz;
dtau = 1/(M*df);  dnu = df/N;
dtau_ns = dtau*1e9;
fd = C.fc_hz*(C.v_kmh/3.6)/C.c0_mps;

% ---- the 24 TDL-C taps, read from the specification table -------------------
T = aad_spec_tables(C.tables_dir);
tau_norm = T.norm_delay(:);
P_tap = 10.^(T.tap_power_db/10);
P_tap = P_tap/sum(P_tap);

% ---- clause 7.7.3 equation (7.7-1): the delay scaling ----------------------
% tau_scaled = tau_model * ( DS_desired / RMS(tau_model) ).
% The normalised delays of Table 7.7.2-3 have a power-weighted RMS of
% 0.999995822, so the factor is 1000.0042 ns.
mu_norm = sum(P_tap.*tau_norm);
rms_norm = sqrt(sum(P_tap.*(tau_norm-mu_norm).^2));
scale_ns = C.ds_ns/rms_norm;
tau_ns = tau_norm*scale_ns;

% ---- the delay cells and the merged (quantised) PDP -------------------------
l_n = round(tau_ns/dtau_ns);
delay_err_ns = tau_ns - l_n*dtau_ns;
assert(max(abs(delay_err_ns)) <= dtau_ns/2 + 1e-9,'AAD:DQ','a delay quantisation error exceeded dtau/2');
assert(all(l_n>=0 & l_n<M),'AAD:L','a delay cell left the grid');
pl = zeros(1,M);
for n = 1:numel(l_n)
    pl(l_n(n)+1) = pl(l_n(n)+1) + P_tap(n);
end
assert(abs(sum(pl)-1)<1e-12,'AAD:PL','the merged PDP does not sum to one');
occupied_l = find(pl>0)-1;

% ---- the per-tap angular power distributions -------------------------------
aopts = struct('tables_dir',C.tables_dir,'seed_geometry',opts.seed_geometry, ...
    'n_rays',C.n_rays,'theta_v_deg',C.theta_v_deg,'phi_v_deg',C.phi_v_deg);
A = aad_angle_distributions(aopts);

% ---- the integer Doppler interval integration --------------------------------
[P_signed, meta] = aad_doppler_integral(A, fd, dnu, N, opts.n_theta_nodes);
closure = meta.closure(:);
assert(max(abs(closure - A.P_cluster(:))) < 1e-12,'AAD:CLOS', ...
    'the spectrum of a tap does not close to its cluster power (the largest deficit %.3e)', ...
    max(abs(closure - A.P_cluster(:))));

% the reference node count, for the CONVERGENCE CHECK (not for the result)
[P_ref, meta_ref] = aad_doppler_integral(A, fd, dnu, N, opts.n_theta_nodes_ref);
L1 = sum(abs(P_signed(:)-P_ref(:)));
L1_rel = L1/sum(P_signed(:));

% ---- the 2-D expected power map ---------------------------------------------
% P_DD(row,l) = the sum of the spectra of the taps that fall in column l.
P_exp_signed = zeros(N,M);
for n = 1:numel(l_n)
    P_exp_signed(:,l_n(n)+1) = P_exp_signed(:,l_n(n)+1) + P_signed(n,:).';
end
assert(abs(sum(P_exp_signed(:))-1)<1e-12,'AAD:PE','the expected power does not sum to one');
% EVERY COLUMN MUST KEEP THE QUANTISED TAP POWER OF THE ORIGINAL PDP
col_err = max(abs(sum(P_exp_signed,1) - pl));
assert(col_err < 1e-12,'AAD:PCOL','a delay column does not keep its quantised PDP power');

% ---- the complex channel ------------------------------------------------------
% ONE INDEPENDENT COMPLEX CIRCULAR GAUSSIAN GAIN PER OCCUPIED CELL:
%     H = sqrt(P_DD/2) .* (Zr + 1i*Zi),   Zr, Zi ~ N(0,1)
% so that E{|H|^2} = P_DD.
sreal = RandStream('mt19937ar','Seed',opts.seed_realisation);
Zr = randn(sreal,N,M);  Zi = randn(sreal,N,M);
H_signed = sqrt(P_exp_signed/2).*(Zr + 1i*Zi);
H_native = ifftshift(H_signed,1);

% ---- the two normalisations -----------------------------------------------------
% (a) THE RAW REALISATION: the energies of its cells are NOT forced anywhere.
% (b) THE UNIT-ENERGY REALISATION: the baseline convention of
%     integer_tdl_channel.m (normalise_realisation = true), i.e. the
%     realisation is divided by its own total energy.  IT IS DELIVERED
%     ALONGSIDE THE RAW ONE AND THE NORMALISATION IS STATED, NOT ASSUMED.
raw_energy = sum(abs(H_signed(:)).^2);
H_signed_unit = H_signed/sqrt(raw_energy);
assert(abs(sum(abs(H_signed_unit(:)).^2)-1)<1e-12,'AAD:UNIT', ...
    'the unit-energy realisation does not have unit energy');

out = struct();
out.model_name = C.model_name;
out.fd_hz = fd;
out.fc_hz = C.fc_hz;  out.v_kmh = C.v_kmh;  out.c0_mps = C.c0_mps;
out.dtau_s = dtau;  out.dtau_ns = dtau_ns;  out.dnu_hz = dnu;
out.tau_norm = tau_norm;  out.tau_ns = tau_ns;
out.P_tap = P_tap;  out.l_n = l_n;  out.delay_err_ns = delay_err_ns;
out.pl = pl;  out.occupied_l = occupied_l;
out.P_exp_signed = P_exp_signed;
out.P_exp_native = ifftshift(P_exp_signed,1);
out.H_signed = H_signed;
out.H_native = H_native;
out.H_signed_unit = H_signed_unit;
out.H_native_unit = ifftshift(H_signed_unit,1);
out.raw_energy = raw_energy;
out.P_signed = P_signed;            % the per-tap spectra (signed rows)
out.P_ref = P_ref;                  % the reference node count
out.L1 = L1;  out.L1_rel = L1_rel;
out.closure = closure;
out.supp_lo = meta.supp_lo;  out.supp_hi = meta.supp_hi;
out.n_theta_nodes = opts.n_theta_nodes;
out.n_theta_nodes_ref = opts.n_theta_nodes_ref;
out.nyquist_row_signed = meta.nyquist_row_signed;
out.nyquist_row_native = meta.nyquist_row_native;
out.A = A;  out.meta = meta;
out.col_err = col_err;
out.rms_norm_model = rms_norm;
out.scale_ns = scale_ns;

% ---- the per-tap Doppler statistics -----------------------------------------
nt = numel(l_n);
kk = meta.k_axis;
out.tap_k_min = zeros(1,nt);  out.tap_k_max = zeros(1,nt);
out.tap_centroid = zeros(1,nt);  out.tap_rms = zeros(1,nt);
out.tap_k99_lo = zeros(1,nt);  out.tap_k99_hi = zeros(1,nt);
out.tap_n_bins = zeros(1,nt);
for n = 1:nt
    p = P_signed(n,:).';                  % A COLUMN: a row indexed by a
    nz = find(p>0);                      % column index gives a matrix
    ks = kk(nz);  ps = p(nz);
    [ks,o] = sort(ks);  ps = ps(o);
    tot = sum(ps);
    out.tap_k_min(n) = ks(1);  out.tap_k_max(n) = ks(end);
    out.tap_n_bins(n) = numel(ks);
    out.tap_centroid(n) = sum(ks.*ps)/tot;
    out.tap_rms(n) = sqrt(sum(((ks-out.tap_centroid(n)).^2).*ps)/tot);
    [blo,bhi] = aad_window99(ks,ps);
    out.tap_k99_lo(n) = blo;  out.tap_k99_hi(n) = bhi;
end

% ---- the node-count convergence, per column ---------------------------------
out.col_L1 = zeros(1,numel(occupied_l));
for j = 1:numel(occupied_l)
    out.col_L1(j) = sum(abs(P_signed(:,occupied_l(j)+1)-P_ref(:,occupied_l(j)+1)));
end
out.support_identical = isequal(find(sum(P_signed,1)>0), find(sum(P_ref,1)>0)) ...
    && isequal(find(sum(P_signed,2)>0), find(sum(P_ref,2)>0));
out.support_cells_identical = isequal(find(P_signed>0), find(P_ref>0));

% the per-column Doppler support
nc = numel(occupied_l);
out.col_k_min = zeros(1,nc);  out.col_k_max = zeros(1,nc);
out.col_centroid = zeros(1,nc);  out.col_rms = zeros(1,nc);
out.col_n_bins = zeros(1,nc);
out.col_k99_lo = zeros(1,nc);  out.col_k99_hi = zeros(1,nc);
kk = meta.k_axis;
for j = 1:nc
    p = P_exp_signed(:,occupied_l(j)+1);
    nz = find(p>0);
    ks = kk(nz);  ps = p(nz);
    [ks,o] = sort(ks);  ps = ps(o);
    tot = sum(ps);
    out.col_k_min(j) = ks(1);  out.col_k_max(j) = ks(end);
    out.col_n_bins(j) = numel(ks);
    out.col_centroid(j) = sum(ks.*ps)/tot;
    out.col_rms(j) = sqrt(sum(((ks-out.col_centroid(j)).^2).*ps)/tot);
    [blo,bhi] = aad_window99(ks,ps);
    out.col_k99_lo(j) = blo;  out.col_k99_hi(j) = bhi;
end
end

% =====================================================================
function [blo,bhi] = aad_window99(ks,ps)
% AAD_WINDOW99  THE SHORTEST INTERVAL THAT CARRIES 99 % OF THE POWER.
% THE ENERGY OF THE WINDOW a..b IS cum0(b+1)-cum0(a) AND IT MUST REACH
% need; THE SHORTEST SUCH WINDOW IN THE BIN INDEX IS RETURNED.
cum0 = [0; cumsum(ps)];
tot = cum0(end);
need = 0.99*tot;
best = Inf;  blo = ks(1);  bhi = ks(end);
for a = 1:numel(ps)
    j2 = find(cum0 >= cum0(a)+need, 1, 'first');
    if isempty(j2), break; end
    b = j2-1;
    if b < a, break; end
    if (ks(b)-ks(a)) < best
        best = ks(b)-ks(a);  blo = ks(a);  bhi = ks(b);
    end
end
end
