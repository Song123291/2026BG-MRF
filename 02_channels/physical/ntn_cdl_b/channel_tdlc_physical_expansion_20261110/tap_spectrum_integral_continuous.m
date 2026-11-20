function [Ptap, meta] = tap_spectrum_integral_continuous(P, fd, dnu, N, nphi, ntheta)
% TAP_SPECTRUM_INTEGRAL_CONTINUOUS  THE DOPPLER SPECTRUM OF EVERY TAP AS THE
% INTEGRAL OF ITS CONTINUOUS ANGULAR POWER DISTRIBUTION OVER THE INTEGER
% DOPPLER INTERVALS.
%
%   P_p(k) = INT INT_{nu(phi,theta) in [(k-1/2)dnu, (k+1/2)dnu)}  p_p(phi,theta) dphi dtheta
%   nu(phi,theta) = fd * sin(theta) * cos(phi - phi_v)          (clause 7.5-25)
%
% FOR EVERY ZENITH QUADRATURE NODE THE CONDITION nu IN THE BIN IS AN
% INTERVAL OF AZIMUTH, AND THE INTEGRAL OF THE CONTINUOUS AZIMUTH DENSITY
% OVER THAT INTERVAL IS TAKEN BY int_wrapped_normal.m.  THE ZENITH INTEGRAL
% USES GAUSS-LEGENDRE ON EVERY PIECE OF [0,180], THE PIECES BEING SPLIT AT
% THE FOLDING POINTS WHERE THE FOLDED LAPLACIAN IS NOT SMOOTH.
%
% THE RESULT IS THE PROBABILITY THAT THE CONTINUOUS DOPPLER OF THE TAP
% FALLS IN EACH BIN, SO ITS SUM OVER THE BINS IS ONE; THE TAP POWER IS
% APPLIED WHEN THE TAP IS PUT INTO THE DELAY-DOPPLER MAP.
%
% THERE IS NO POWER FLOOR, NO TAIL IS CUT TO ZERO AND NO BACKGROUND IS
% ADDED: a cell is zero only when the physics says so.

if nargin < 6 || isempty(nphi),   nphi   = 8;  end
if nargin < 7 || isempty(ntheta), ntheta = 24; end

ncl = numel(P.phi_c);
k = (-N/2:N/2-1).';
nk = numel(k);
lo = (k-0.5)*dnu;
hi = (k+0.5)*dnu;

Ptap = zeros(ncl,N);
support_lo = zeros(ncl,1);
support_hi = zeros(ncl,1);
closure = zeros(ncl,1);

for n = 1:ncl
    sig  = P.sigma_phi(n);
    phic = P.phi_c(n);
    b    = P.b_theta(n);
    thc  = P.theta_c(n);
    % ---- the zenith pieces: the folded Laplacian folds at theta_c and at
    %      180-theta_c, so the density is not smooth there
    cuts = unique([0 thc 180-thc 180]);
    cuts = cuts(cuts>=0 & cuts<=180);
    thv = [];  twv = [];  pthv = [];
    for q = 1:numel(cuts)-1
        [tx,tw] = gauss_legendre(ntheta,cuts(q),cuts(q+1));
        thv = [thv; tx]; %#ok<AGROW>
        twv = [twv; tw]; %#ok<AGROW>
        pthv = [pthv; local_folded_laplace(tx,thc,b)]; %#ok<AGROW>
    end
    nth = numel(thv);
    Lphi = zeros(nth,nk);
    for j = 1:nth
        C = fd*sind(thv(j));          % |v|/lambda * sin(theta), positive
        for kk = 1:nk
            xlo = max(min(lo(kk)/C,1),-1);
            xhi = max(min(hi(kk)/C,1),-1);
            a1 = -acosd(xlo);  b1 = -acosd(xhi);
            a2 =  acosd(xhi);  b2 =  acosd(xlo);
            Lphi(j,kk) = int_wrapped_normal(a1,b1,phic,sig,nphi) + ...
                         int_wrapped_normal(a2,b2,phic,sig,nphi);
        end
    end
    Ptap(n,:) = (twv.*pthv).'*Lphi;
    nz = find(Ptap(n,:) > 0);
    if isempty(nz)
        support_lo(n) = NaN;  support_hi(n) = NaN;
    else
        support_lo(n) = k(nz(1));
        support_hi(n) = k(nz(end));
    end
    closure(n) = sum(Ptap(n,:));      % the sum over the bins, which is one
end

meta = struct();
meta.k = k;
meta.fd_hz = fd;
meta.dnu_hz = dnu;
meta.N = N;
meta.n_phi = nphi;
meta.n_theta = ntheta;
meta.support_lo = support_lo;
meta.support_hi = support_hi;
meta.closure = closure;
end

% ===========================================================================
function p = local_folded_laplace(theta_deg, centre_deg, b_deg)
% THE TRUNCATED, RENORMALISED LAPLACIAN OF pas_zenith_density.m, THE SAME
% DENSITY THAT THE ANGLE AUDIT USES.
p = pas_zenith_density(theta_deg,centre_deg,b_deg);
end
