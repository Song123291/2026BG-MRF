function D = etu_channel(N, M, T, df, fD, seed, model, npath)
%ETU_CHANNEL  A delay-Doppler channel matrix built from the ETU tapped-delay
% profile of 3GPP TS 36.104 (see CONFIG_PROVENANCE.md for the provenance of
% every number).
%
%   model : 'ongrid'     the path is placed on ONE delay-Doppler cell
%                         (the nearest cell in both axes)
%           'fracdop'    fractional Doppler -> the TRUE Dirichlet kernel of
%                         order N along the Doppler axis (leakage)
%           'fracdelay'  fractional delay   -> the TRUE Dirichlet kernel of
%                         order M along the delay axis (leakage)
%           'fracboth'
%   npath : how many of the ETU taps are used (default 8 = the full ETU table)
%
%   The channel is returned UNNORMALISED; the normalisation is a separate,
%   explicit step by the caller.
%
%   The Doppler of each path is drawn as fD*cos(theta), theta ~ U(0,pi), and
%   is CONSTANT over the frame (the quasi-static-per-path assumption).  This
%   is an ASSUMPTION: the paper does not state how it generates the channel.
%   See CONFIG_PROVENANCE.md.
%
%   The Dirichlet kernel is evaluated WITHOUT any modular reduction of its
%   argument: D_L(x) = (1/L) sum_{n=0}^{L-1} exp(-j 2 pi n x / L) is periodic
%   with period L but NOT invariant under x -> x - round(x).  Only the exact
%   integer offsets give the Kronecker delta.
if nargin < 7, model = 'ongrid'; end
if nargin < 8, npath = 8; end
% ---- the ETU table (TS 36.104, extended typical urban) -------------------
tau_us = [0 0.2 0.4 0.6 0.8 1.2 1.6 2.3];
pw_db  = [0 -2 -4 -7 -8 -9 -11 -12];
np = min(npath, numel(tau_us));
tau_us = tau_us(1:np); pw_db = pw_db(1:np);
rng(seed, 'twister');
dtau = 1/(M*df); dnu = 1/(N*T);
pw = 10.^(pw_db/10); pw = pw/sum(pw);
use_fd = any(strcmpi(model,{'fracdelay','fracboth'}));
use_fk = any(strcmpi(model,{'fracdop','fracboth'}));
D = complex(zeros(N,M));
for ip = 1:np
    tau_s = tau_us(ip)*1e-6;
    nu = fD*cos(pi*rand());
    amp = sqrt(pw(ip)/2)*(randn+1i*randn);
    xd = tau_s/dtau; xn = nu/dnu;
    if use_fd
        l0 = floor(xd); lrange = max(0,l0-4) : min(M-1,l0+4);
    else
        lrange = max(0,min(M-1,round(xd)));        % ONE cell
    end
    if use_fk
        k0 = floor(xn); krange = mod(k0-4 : k0+4, N);
    else
        krange = mod(round(xn), N);                % ONE cell
    end
    for ii = 1:numel(krange)
        for jj = 1:numel(lrange)
            w = 1;
            if use_fd, w = w*dd_dirichlet(M, lrange(jj)-xd); end
            if use_fk, w = w*dd_dirichlet(N, krange(ii)-xn); end
            D(krange(ii)+1, lrange(jj)+1) = D(krange(ii)+1, lrange(jj)+1) + amp*w;
        end
    end
end
end


% =========================================================================
function w = dd_dirichlet(L, x)
%DD_DIRICHLET  The TRUE Dirichlet kernel of order L evaluated at the offset x:
%     D_L(x) = (1/L) * sum_{n=0}^{L-1} exp(-j*2*pi*n*x/L)
% It is periodic with period L; the integer-offset convention
% D_L(integer) = delta_{0 mod L} is the exact special case.
if abs(x - round(x)) < 1e-12
    if mod(round(x), L) == 0
        w = 1;
    else
        w = 0;
    end
    return;
end
n = (0:L-1)';
w = sum(exp(-1i*2*pi*n*x/L))/L;
end
