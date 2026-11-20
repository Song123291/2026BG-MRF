function EK = stcs_isfft(N, M, mode)
%STCS_ISFFT  The ISFFT / SFFT operator pair of Eq.(7), with an explicit
% normalisation mode.
%
%   Paper Eq.(7):  H[n,m] = (1/(N*M)) * sum_{k,l} D[k,l] exp(j2pi(nk/N - ml/M))
%
%   mode = 'eq7_literal'  the coefficient is exactly 1/(N*M) as printed;
%                         SFFT is then the exact inverse (no coefficient).
%   mode = 'unitary'      the coefficient is 1/sqrt(N*M) (the standard OTFS
%                         ISFFT, energy preserving: ||H||_F = ||D||_F);
%                         SFFT is the exact inverse.
%   mode = 'none'         coefficient 1; DIAGNOSTIC ONLY, not a published
%                         convention.
%
%   In every case EK.sf(EK.isf(D)) == D to machine precision:
%   with T = Ek (x) Em acting on D,  Ek'*(Ek*D*Em)*Em' = N*M*D, hence
%       ISFFT(D) = c*T*D        and        SFFT(H) = Ek'*H*Em' / (c*N*M).
%
%   The mean transform and the variance bookkeeping must use the SAME mode:
%   the TF-domain observation Y = H.*X + V is built from EK.isf(D), so the
%   scale of H relative to the DD channel sets the operating point against
%   the TF noise variance sigma2_V.  See CONFIG_PROVENANCE.md.
persistent cache
if ~isempty(cache) && isfield(cache,'N') && cache.N==N && cache.M==M && ...
        strcmp(cache.mode, mode)
    EK = cache; return;
end
n = (0:N-1)'; k = (0:N-1);
m = (0:M-1)'; l = (0:M-1);
Ek = exp(1i*2*pi*(n*k)/N);      % (n,k) -> exp(j2pi n k / N)
Em = exp(-1i*2*pi*(m*l)/M);     % (m,l) -> exp(-j2pi m l / M)
switch lower(mode)
    case 'eq7_literal', c = 1/(N*M);
    case 'unitary',     c = 1/sqrt(N*M);
    case 'none',        c = 1;
    otherwise, error('STCS:ISFFT_MODE','unknown isfft mode %s', mode);
end
EK = struct('N', N, 'M', M, 'mode', mode, 'coef', c, 'Ek', Ek, 'Em', Em, ...
    'isf', @(D) c * (Ek * D * Em), ...
    'sf',  @(H) (Ek' * H * Em') / (c*N*M));
cache = EK;
end
