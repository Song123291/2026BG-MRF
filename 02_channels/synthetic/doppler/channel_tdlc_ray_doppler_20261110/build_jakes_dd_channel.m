function J = build_jakes_dd_channel(opts)
% BUILD_JAKES_DD_CHANNEL  THE ORIGINAL PUBLIC CONSTRUCTION, AS THE CONTROL.
%
% ONE common Jakes Doppler spectrum is shared by every tap, so the expected
% power is the separable product wk*pl.' :
%
%   w_k = (asin(clip((k+1/2)dnu/fd)) - asin(clip((k-1/2)dnu/fd)))/pi
%   expected_power(k,l) = w_k * pl(l)
%   every occupied DD cell carries ONE independent circular complex
%   Gaussian gain whose variance is that cell's expected power.
%
% The TDL-C power delay profile is the one of Table 7.7.2-3, scaled by
% clause 7.7.3 equation (7.7-1) to the requested RMS delay spread, and the
% physical delay is rounded to the nearest delay cell with colliding tap
% powers added.
%
% THIS IS THE CONTROL FOR THE RAY MODEL: SAME delay profile, SAME delay
% scaling, SAME grid, SAME unit-realised-energy normalisation.  ONLY THE
% DOPPLER STRUCTURE DIFFERS.
%
% opts fields
%   .N, .M, .df_hz, .ds_ns, .fd_hz, .seed, .normalise_realisation

if nargin < 1 || isempty(opts), error('RAY:JAKES:OPTS','opts struct is required'); end
if ~isfield(opts,'normalise_realisation'), opts.normalise_realisation = true; end

N = opts.N; M = opts.M; df = opts.df_hz;
dtau = 1/(M*df); dnu = df/N;

% Table 7.7.2-3, TDL-C (the same 24 values the ray model uses)
% THE DELAY EXPRESSION IS THE HISTORICAL ONE VERBATIM (seconds), so that the
% control is bit-for-bit identical to integer_tdl_channel.m.
delay = [0 .2099 .2219 .2329 .2176 .6366 .6448 .6560 .6584 ...
    .7935 .8213 .9336 1.2285 1.3083 2.1704 2.7105 4.2589 ...
    4.6003 5.4902 5.6077 6.3065 6.6374 7.0427 8.6523]*opts.ds_ns*1e-9;   % s
pdb = [-4.4 -1.2 -3.5 -5.2 -2.5 0 -2.2 -3.9 -7.4 -7.1 -10.7 ...
    -11.1 -5.1 -6.8 -8.7 -13.2 -13.9 -13.9 -15.8 -17.1 ...
    -16 -15.7 -21.6 -22.8];
power = 10.^(pdb/10); power = power/sum(power);

l = round(delay/dtau);
assert(all(l>=0 & l<M),'RAY:JAKES:L','a delay cell left the grid');
pl = accumarray(l(:)+1,power(:),[M 1],@sum,0);

k = (-N/2:N/2-1).';
if opts.fd_hz==0
    wk = double(k==0);
else
    lo = max(-1,min(1,(k-.5)*dnu/opts.fd_hz));
    hi = max(-1,min(1,(k+.5)*dnu/opts.fd_hz));
    wk = (asin(hi)-asin(lo))/pi;
end
assert(all(wk>=0) && abs(sum(wk)-1)<1e-12,'RAY:JAKES:W','the Jakes spectrum does not sum to one');
P_signed = wk*pl.';

st = RandStream('mt19937ar','Seed',opts.seed);
Gfield = randn(st,N,M) + 1i*randn(st,N,M);
H_signed = sqrt(P_signed/2).*Gfield;
H_native = ifftshift(H_signed,1);
scale = 1;
if opts.normalise_realisation
    scale = norm(H_native(:));
    H_native = H_native/scale;
end

J = struct();
J.H_native = H_native;
J.H_centred = fftshift(H_native,1);
J.P_exp_native = ifftshift(P_signed,1);
J.P_exp_centred = P_signed;
J.k = k;  J.wk = wk;  J.pl = pl;  J.l = l;  J.delay_s = delay;  J.power = power;
J.scale = scale;
J.post_energy = sum(abs(H_native(:)).^2);
J.dnu = dnu;  J.dtau = dtau;
J.N = N;  J.M = M;  J.df_hz = df;  J.fd_hz = opts.fd_hz;  J.ds_ns = opts.ds_ns;
J.seed = opts.seed;
J.normalise_realisation = opts.normalise_realisation;
end
