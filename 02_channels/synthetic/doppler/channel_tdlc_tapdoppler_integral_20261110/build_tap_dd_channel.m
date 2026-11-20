function H = build_tap_dd_channel(A, opts)
% BUILD_TAP_DD_CHANNEL  THE DELAY-DOPPLER CHANNEL OF THE TAP SPECTRUM.
%
% The delay axis is the ORIGINAL TDL-C one: the 24 taps of Table 7.7.2-3,
% scaled by clause 7.7.3 equation (7.7-1) and rounded to the delay cell,
% with the colliding tap powers added.  The Doppler axis is the tap
% spectrum obtained by integrating each tap's angular power distribution
% over the integer Doppler intervals (see tap_doppler_integral.m).
%
%   P_DD(k,l) = sum over the taps n with l_n = l of  p_n * P_n(k)
%
% so the COLUMN power of the delay-Doppler map is EXACTLY the original PDP:
%   sum_k P_DD(k,l) = pl(l).
%
% THE SINGLE REALISATION puts ONE independent circular complex Gaussian in
% every occupied DD cell, with variance equal to that cell's expected power.
% Its realised power is therefore NOT the expected power, and both maps are
% delivered separately.
%
% opts fields
%   .N, .M, .df_hz, .ds_ns, .fd_hz, .seed, .n_theta, .normalise_realisation

if nargin < 2 || isempty(opts), error('RAY:TDD:OPTS','opts struct is required'); end
if ~isfield(opts,'normalise_realisation'), opts.normalise_realisation = true; end
if ~isfield(opts,'n_theta'), opts.n_theta = 201; end

N = opts.N; M = opts.M; df = opts.df_hz;
dtau = 1/(M*df);
dnu  = df/N;
ncl = A.n_taps;

% ---- the delay axis: the original TDL-C quantisation ----------------------
tau_ns = A.tau_norm * opts.ds_ns;                 % clause 7.7.3
dtau_ns = dtau*1e9;
l_n = round(tau_ns/dtau_ns);
delay_err_ns = tau_ns - l_n*dtau_ns;
assert(max(abs(delay_err_ns)) <= dtau_ns/2 + 1e-9,'RAY:TDD:DQ', ...
    'a delay quantisation error exceeded dtau/2');
assert(all(all(l_n>=0 & l_n<M)),'RAY:TDD:L','a delay cell left the grid');

% ---- the Doppler axis: the integrated tap spectra ------------------------
[Ptap, smeta] = tap_doppler_integral(A, opts.fd_hz, dnu, N, opts.n_theta);
% THE TAP SPECTRUM ALREADY CARRIES THE CLUSTER POWER (the angular cells hold
% the ray powers), so it is NOT multiplied by the cluster power again.
assert(max(abs(sum(Ptap,2)-A.P_cluster))<1e-9,'RAY:TDD:CLOSURE', ...
    'a tap spectrum does not carry its cluster power');

% ---- the delay-Doppler expected power ------------------------------------
P_signed = zeros(N,M);                           % row r <-> k = r - N/2 - 1
for n = 1:ncl
    c = l_n(n)+1;
    P_signed(:,c) = P_signed(:,c) + Ptap(n,:).';
end
assert(abs(sum(P_signed(:))-1)<1e-9,'RAY:TDD:PE', ...
    'the expected DD powers do not sum to one');

% ---- the single realisation ----------------------------------------------
% THE COMPLEX GAUSSIAN FIELD IS DRAWN ONCE AND SHARED BY EVERY DOPPLER
% RANGE, so the three runs differ by the tap spectrum alone and not by the
% random draw.  It is drawn in the SIGNED layout, like the power.
if isfield(opts,'Z') && ~isempty(opts.Z)
    Gfield = opts.Z;
    assert(isequal(size(Gfield),[N M]),'RAY:TDD:Z','the shared field has the wrong size');
else
    st = RandStream('mt19937ar','Seed',opts.seed);
    Gfield = randn(st,N,M) + 1i*randn(st,N,M);
end
Hs = sqrt(P_signed/2).*Gfield;
H_native = ifftshift(Hs,1);
pre_energy = sum(abs(H_native(:)).^2);
assert(pre_energy>0,'RAY:TDD:EMPTY','the channel came out empty');
scale = 1;
if opts.normalise_realisation
    scale = sqrt(pre_energy);
    H_native = H_native/scale;
end

H = struct();
H.H_native = H_native;
H.H_centred = fftshift(H_native,1);
H.P_exp_native = ifftshift(P_signed,1);
H.P_exp_centred = P_signed;
H.P_tap_signed = Ptap;                % n_taps x N, the signed layout
H.spectrum_meta = smeta;
H.l_n = l_n;
H.tau_ns = tau_ns;
H.delay_err_ns = delay_err_ns;
H.dnu = dnu;  H.dtau = dtau;  H.dtau_ns = dtau_ns;
H.N = N;  H.M = M;  H.df_hz = df;  H.fd_hz = opts.fd_hz;  H.ds_ns = opts.ds_ns;
H.seed = opts.seed;
H.scale = scale;
H.pre_energy = pre_energy;
H.post_energy = sum(abs(H_native(:)).^2);
H.normalise_realisation = opts.normalise_realisation;
end
