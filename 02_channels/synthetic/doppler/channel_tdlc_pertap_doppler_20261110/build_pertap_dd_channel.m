function out = build_pertap_dd_channel(opts)
% BUILD_PERTAP_DD_CHANNEL  TDL-C integer-grid delay-Doppler channel, two models.
%
% Independent re-implementation in a new experiment directory.  The original
% generators (channel_research_integer_20261026/integer_tdl_channel.m and
% channel_heatmaps_20261028/build_dd_channel.m) are NOT modified and are not
% called here; they are used read-only, only in the fidelity check.
%
% Grid / PDP / quantisation are IDENTICAL to the original integer-grid
% generator:
%   N = 64 Doppler rows, M = 128 delay columns, df = 15 kHz,
%   dtau = 1/(M*df) = 520.833333 ns, dnu = df/N = 234.375 Hz,
%   fd  = 1875 Hz = 8*dnu  ->  integer Doppler bins k = -8:8,
%   physical delay -> l = round(tau/dtau), collided tap powers add.
%
% MODEL A : ONE common Jakes Doppler spectrum shared by every tap.
%           expected_power(k,l) = wk(k) * pl(l)      (the public separable
%           construction wk*pl.' of the original generator).
%
% MODEL B : a DIFFERENT discrete Gaussian Doppler spectrum per tap.
%           RESEARCHER ASSUMPTION - NOT a 3GPP TDL-C specification.
%           Per tap q: integer centre cp_q in {-5,...,5}, width
%           sp_q ~ U[1.2,2.8] (both in Doppler-bin units of dnu).
%           g_q(k) = exp(-(k-cp_q)^2/(2*sp_q^2)) on k = -8:8, normalised to
%           unit sum; zero outside that range.  Taps sharing a delay cell
%           ACCUMULATE their 2-D expected power in that cell, and every
%           occupied DD cell then gets ONE independent circularly symmetric
%           complex Gaussian coefficient with that expected power.
%           No public wk*pl.' separability is used or allowed.
%
% Both models use the SAME underlying complex Gaussian field (common random
% numbers) and the SAME power normalisation rule.
%
% opts fields
%   .pdp        'TDL-C'
%   .ds_ns      target RMS delay spread, ns
%   .fd_hz      maximum Doppler, Hz
%   .seed_gauss seed of the complex Gaussian field (shared by A and B)
%   .seed_spec  seed of the per-tap spectrum parameters (model B only)
%   .normalise_realisation  true -> unit realised energy (the original rule)

if nargin < 1 || isempty(opts)
    error('BUILD_PERTAP:OPTS','opts struct is required');
end
if ~isfield(opts,'normalise_realisation'), opts.normalise_realisation = true; end

N = 64; M = 128; df = 15e3; dtau = 1/(M*df); dnu = df/N;
ds_ns = opts.ds_ns; fd = opts.fd_hz;

%% ---- TDL-C power delay profile (3GPP TR 38.901 V18.0.0, 7.7.2) ---------
delay = [0 .2099 .2219 .2329 .2176 .6366 .6448 .6560 .6584 ...
    .7935 .8213 .9336 1.2285 1.3083 2.1704 2.7105 4.2589 ...
    4.6003 5.4902 5.6077 6.3065 6.6374 7.0427 8.6523]*ds_ns*1e-9;
pdb = [-4.4 -1.2 -3.5 -5.2 -2.5 0 -2.2 -3.9 -7.4 -7.1 -10.7 ...
    -11.1 -5.1 -6.8 -8.7 -13.2 -13.9 -13.9 -15.8 -17.1 ...
    -16 -15.7 -21.6 -22.8];
n_taps = numel(delay);
power = 10.^(pdb/10); power = power/sum(power);

%% ---- physical delay -> integer delay cell (the original method) ---------
l = round(delay/dtau);
assert(all(l>=0 & l<M),'Delay exceeds the full grid');
pl = accumarray(l(:)+1, power(:), [M 1], @sum, 0);
n_per_col = accumarray(l(:)+1, ones(n_taps,1), [M 1], @sum, 0);

%% ---- signed Doppler row index: row r of the signed layout <-> k = r-33 --
k = (-N/2:N/2-1).';

%% ---- MODEL A : one common Jakes Doppler spectrum ------------------------
lo = max(-1, min(1, (k-.5)*dnu/fd));
hi = max(-1, min(1, (k+.5)*dnu/fd));
wk = (asin(hi)-asin(lo))/pi;
assert(all(wk>=0) && abs(sum(wk)-1)<1e-12);
PA_signed = wk*pl.';                       % the public separable construction

%% ---- MODEL B : per-tap discrete Gaussian Doppler spectra ----------------
% Seeds fixed a priori; they are NOT searched or tuned for appearance.
ss = RandStream('mt19937ar','Seed',opts.seed_spec);
cp = randi(ss, 11, n_taps, 1) - 6;          % integer centre in {-5..5}, Doppler-bin units
sp = 1.2 + (2.8-1.2)*rand(ss, n_taps, 1);  % width, Doppler-bin units
kk = (-8:8).';
G = exp(-(kk-cp.').^2 ./ (2*sp.'.^2));     % 17 x n_taps, un-normalised
G = G./sum(G,1);                           % each tap normalised to unit power
assert(max(abs(sum(G,1)-1)) < 1e-15);

PB_signed = zeros(N,M);
rows_kk = kk + 33;                         % signed-layout rows of k = -8:8
for q = 1:n_taps
    PB_signed(rows_kk, l(q)+1) = PB_signed(rows_kk, l(q)+1) + power(q)*G(:,q);
end

%% ---- shared complex Gaussian field (common random numbers) --------------
% Same seed, same draw order and same expression form as the original
% generator, so model A is bit-for-bit identical to it.
st = RandStream('mt19937ar','Seed',opts.seed_gauss);
Gfield = randn(st,N,M) + 1i*randn(st,N,M);     % signed layout

HA_signed = sqrt(PA_signed/2).*Gfield;
HB_signed = sqrt(PB_signed/2).*Gfield;

% ---- to the native generator layout (row r <-> k = mod(k,64)+1) ----------
HA_native = ifftshift(HA_signed,1);
HB_native = ifftshift(HB_signed,1);
sA = norm(HA_native(:));  sB = norm(HB_native(:));
if opts.normalise_realisation
    HA_native = HA_native/sA;  HB_native = HB_native/sB;
else
    sA = 1; sB = 1;
end

% ---- centred layout for plotting (row r <-> k = r-33) -------------------
HA_centred = fftshift(HA_native,1);
HB_centred = fftshift(HB_native,1);
PA_centred = PA_signed;                  % row r <-> k = r-33 (the plotted layout)
PB_centred = PB_signed;
PA_native  = ifftshift(PA_signed,1);
PB_native  = ifftshift(PB_signed,1);

Z_native = ifftshift(Gfield,1);

%% ---- structural facts ---------------------------------------------------
active_k_A = k(wk>0);
active_l = reshape(find(pl>0),1,[])-1;
% model B occupies the same Doppler rows as A (k = -8:8) and the same delay
% cells (a tap with zero power never occurs: all pdb are finite).
active_k_B = k(any(PB_signed>0,2));
assert(isequal(active_k_A, active_k_B));
active_l_B = reshape(find(any(PB_signed>0,1)),1,[])-1;
assert(isequal(active_l, active_l_B));

% column power is preserved: sum over k of PB(:,l) equals pl(l)
colA = sum(PA_signed,1);  colB = sum(PB_signed,1);
assert(max(abs(colA-pl.')) < 1e-15);
assert(max(abs(colB-pl.')) < 1e-12);

% model A is a rank-1 (separable) expected power; model B must not be
rA = svd(PA_signed,'econ');  rB = svd(PB_signed,'econ');
rankA = sum(rA > 1e-14*max(rA));
rankB = sum(rB > 1e-14*max(rB));
assert(rankA == 1, 'Model A must stay the separable wk*pl construction');
assert(rankB > 1, 'Model B must not be separable');

mean_tau   = sum(power.*delay);
mean_tau_q = sum(power.*(l*dtau));

meta = struct( ...
    'pdp','TDL-C','ds_requested_ns',ds_ns,'fd_hz',fd, ...
    'N',N,'M',M,'df',df,'T',1/df,'delta_tau_s',dtau,'delta_nu_hz',dnu, ...
    'seed_gauss',opts.seed_gauss,'seed_spec',opts.seed_spec, ...
    'n_taps',n_taps, ...
    'tap_delay_s',delay,'tap_power_db',pdb,'tap_power',power, ...
    'tap_delay_bins',l,'taps_per_delay_cell',n_per_col, ...
    'tap_cp',cp,'tap_sp',sp,'tap_spectrum_k',kk,'tap_spectra',G, ...
    'active_k_A',active_k_A,'active_k_B',active_k_B,'active_l',active_l, ...
    'delay_power',pl,'jakes_doppler_power',wk, ...
    'PA_signed',PA_signed,'PB_signed',PB_signed, ...
    'scale_A',sA,'scale_B',sB, ...
    'normalise_realisation',opts.normalise_realisation, ...
    'rank_PA',rankA,'rank_PB',rankB, ...
    'rms_original_ns',sqrt(sum(power.*(delay-mean_tau).^2))*1e9, ...
    'rms_quantised_ns',sqrt(sum(power.*(l*dtau-mean_tau_q).^2))*1e9, ...
    'max_delay_original_ns',max(delay)*1e9, ...
    'max_delay_quantised_ns',max(l*dtau)*1e9, ...
    'notes_model_B',['per-tap discrete Gaussian Doppler spectra: cp in {-5..5}, ' ...
        'sp ~ U[1.2,2.8] in Doppler-bin units. RESEARCHER ASSUMPTION, not a 3GPP specification']);

out = struct( ...
    'H_A_native',HA_native,'H_B_native',HB_native, ...
    'H_A_centred',HA_centred,'H_B_centred',HB_centred, ...
    'P_A_native',PA_native,'P_B_native',PB_native, ...
    'P_A_centred',PA_centred,'P_B_centred',PB_centred, ...
    'H_A_raw_signed',HA_signed,'H_B_raw_signed',HB_signed, ...
    'Z_native',Z_native,'meta',meta);
end
