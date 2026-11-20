function out = build_ray_dd_channel(G, opts)
% BUILD_RAY_DD_CHANNEL  QUANTISE THE PHYSICAL CDL-C RAYS ONTO THE INTEGER
% DELAY-DOPPLER GRID AND ADD THE COMPLEX COEFFICIENTS COHERENTLY.
%
% THE DELAY SCALING IS CLAUSE 7.7.3, EQUATION (7.7-1):
%     tau_{n,scaled} = tau_{n,model} * DS_desired
% and the quantisation is the grid's:
%     l = round(tau / dtau),   k = round(nu / dnu)
% with dtau = 1/(M*df) and dnu = df/N.  THERE IS NO FRACTIONAL-DOPPLER
% LEAKAGE, NO DIFFUSE COMPONENT AND NO BACKGROUND FILL.
%
% THE RAY COEFFICIENTS OF ONE DD CELL ARE ADDED COHERENTLY, so the realised
% cell energy is NOT the expected cell energy; both are returned.
%
% opts fields
%   .N, .M, .df_hz, .ds_ns
%   .normalise_realisation  true -> unit realised energy (the project rule)
%
% OUTPUT
%   .H_native     N x M complex channel, NATIVE row order (row r <-> k =
%                  mod(k,N)+1, so row 1 is k = 0)
%   .H_centred   fftshift of the above (row r <-> k = r - N/2 - 1)
%   .P_exp_native / .P_exp_centred   expected energy per cell
%   .k_nm, .l_n, the continuous values and the quantisation errors

if nargin < 2 || isempty(opts), error('RAY:DD:OPTS','opts struct is required'); end
if ~isfield(opts,'normalise_realisation'), opts.normalise_realisation = true; end

N = opts.N; M = opts.M; df = opts.df_hz;
dtau = 1/(M*df);
dnu  = df/N;
ncl = G.n_clusters; nr = G.n_rays;

% ---- clause 7.7.3 : the delay scaling -------------------------------------
tau_ns = G.tau_norm * opts.ds_ns;                 % 24 x 1, ns
dtau_ns = dtau*1e9;                               % the delay cell in ns
l_n = round(tau_ns/dtau_ns);
delay_err_ns = tau_ns - l_n*dtau_ns;              % signed quantisation error
assert(max(abs(delay_err_ns)) <= dtau_ns/2 + 1e-9, 'RAY:DD:DQ', ...
    'a delay quantisation error exceeded dtau/2');
assert(all(all(l_n>=0 & l_n<M)), 'RAY:DD:L', 'a delay cell left the grid');

% ---- the Doppler quantisation --------------------------------------------
k_nm = round(G.nu_hz/dnu);
doppler_err_hz = G.nu_hz - k_nm*dnu;
assert(max(abs(doppler_err_hz(:))) <= dnu/2 + 1e-9, 'RAY:DD:KQ', ...
    'a Doppler quantisation error exceeded dnu/2');
assert(all(abs(k_nm(:)) <= N/2), 'RAY:DD:K', 'a Doppler bin left the grid');

% ---- the coherent accumulation --------------------------------------------
Hm = zeros(N,M);
P_exp = zeros(N,M);
n_per_cell = zeros(N,M);
for n = 1:ncl
    c = l_n(n)+1;
    for m = 1:nr
        r = mod(k_nm(n,m),N)+1;                   % NATIVE row order
        g = sqrt(G.ray_power(n,m))*exp(1i*G.phase_rad(n,m));
        Hm(r,c) = Hm(r,c) + g;
        P_exp(r,c) = P_exp(r,c) + G.ray_power(n,m);
        n_per_cell(r,c) = n_per_cell(r,c) + 1;
    end
end
assert(abs(sum(P_exp(:))-1) < 1e-12, 'RAY:DD:PE', ...
    'the expected cell energies do not sum to one');

% ---- the realised energy --------------------------------------------------
pre_energy = sum(abs(Hm(:)).^2);
assert(pre_energy>0,'RAY:DD:EMPTY','the channel came out empty');
scale = 1;
if opts.normalise_realisation
    scale = sqrt(pre_energy);
    Hm = Hm/scale;
end

out = struct();
out.H_native = Hm;
out.H_centred = fftshift(Hm,1);
out.P_exp_native = P_exp;
out.P_exp_centred = fftshift(P_exp,1);
out.n_rays_per_cell_native = n_per_cell;
out.n_rays_per_cell_centred = fftshift(n_per_cell,1);
out.scale = scale;
out.pre_energy = pre_energy;
out.post_energy = sum(abs(Hm(:)).^2);
out.k_nm = k_nm;
out.l_n = l_n;
out.tau_ns = tau_ns;
out.delay_err_ns = delay_err_ns;
out.doppler_err_hz = doppler_err_hz;
out.dnu = dnu;
out.dtau = dtau;
out.dtau_ns = dtau_ns;
out.N = N;  out.M = M;
out.ds_ns = opts.ds_ns;
out.df_hz = df;
out.fd_hz = G.fd_hz;
out.normalise_realisation = opts.normalise_realisation;
end
