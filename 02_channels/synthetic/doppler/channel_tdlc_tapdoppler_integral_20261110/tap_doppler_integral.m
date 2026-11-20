function [P, meta] = tap_doppler_integral(A, fd, dnu, N, ntheta)
% TAP_DOPPLER_INTEGRAL  THE DOPPLER SPECTRUM OF EVERY TAP, OBTAINED BY
% INTEGRATING THE ANGULAR POWER DISTRIBUTION OVER THE INTEGER DOPPLER
% INTERVALS.
%
% THE PATH DOPPLER IS CLAUSE 7.5, EQUATION (7.5-25):
%     nu(phi,theta) = (r^rx)^T . v / lambda
% with r^rx = [sin(ZOA)cos(AOA); sin(ZOA)sin(AOA); cos(ZOA)] (equation
% (7.5-23)).  With a horizontal UT velocity (theta_v = 90 deg) and the
% velocity azimuth phi_v, this is
%     nu = fd * sin(theta) * cos(phi - phi_v),   |v|/lambda = fd
%
% FOR EVERY TAP AND EVERY INTEGER DOPPLER BIN k THE POWER IS THE INTEGRAL
% OVER THE BIN, NOT A POINT SAMPLE:
%     P(n,k) = INT INT_{nu in [(k-1/2)dnu, (k+1/2)dnu)}  p_n(phi,theta) dphi dtheta
% Because the angular power distribution is CONTINUOUS, no Doppler row can
% be empty merely because a finite number of rays happened to miss it.
%
% THE AZIMUTH INTEGRAL IS EXACT: inside one angular cell cos(phi) is
% monotone, so the sub-interval that falls in the bin is found in closed
% form from acos.  THE ZENITH INTEGRAL USES COMPOSITE SIMPSON over the
% uniform zenith density.
%
% OUTPUT
%   P        n_taps x N, the signed layout (row r <-> k = r - N/2 - 1)
%   meta     the per-tap support and the closure check

if nargin < 4 || isempty(ntheta), ntheta = 201; end
ncl = A.n_taps;

k = (-N/2:N/2-1).';                       % the signed Doppler bins
nk = numel(k);
lo = (k-0.5)*dnu;
hi = (k+0.5)*dnu;

P = zeros(ncl,N);
supp_lo = zeros(ncl,1);
supp_hi = zeros(ncl,1);
closure = zeros(ncl,1);

for n = 1:ncl
    e = A.phi_edges(n,:);
    w = A.phi_weight(n,:);
    nc = numel(w);
    t1 = A.theta_lo(n);  t2 = A.theta_hi(n);
    dth = t2-t1;
    h = dth/(ntheta-1);
    th = t1 + (0:ntheta-1)'*h;             % the Simpson nodes
    C = fd*sind(th);                        % |v|/lambda * sin(theta)

    % the azimuth cells; a cell that crosses a multiple of 180 deg is split
    % at the turning point, because cos is not monotone across one
    cs = cosd(e(1:end-1));
    ce = cosd(e(2:end));
    wid = diff(e);

    % the bin edges in units of cos(phi), for every node and every bin.
    % THE ELEMENT-WISE DIVISION IS USED ON PURPOSE: the matrix right division
    % A/B does NOT expand implicitly in MATLAB.
    assert(all(C>0),'RAY:INT:CSIGN', ...
        'a zenith node gives a non-positive velocity projection');
    xlo = lo(:).' ./ C;                      % ntheta x nk
    xhi = hi(:).' ./ C;
    xlo = max(min(xlo,1),-1);
    xhi = max(min(xhi,1),-1);

    Lphi = zeros(ntheta,nk);
    for u = 1:nc
        dens = w(u)/wid(u);                   % the probability per degree
        cuts = [e(u) e(u+1)];
        kk = ceil(e(u)/180)*180;
        while kk < e(u+1)
            cuts = [cuts kk]; %#ok<AGROW>
            kk = kk+180;
        end
        cuts = sort(cuts);
        for q = 1:numel(cuts)-1
            c1 = cosd(cuts(q));  c2 = cosd(cuts(q+1));
            cmin = min(c1,c2);  cmax = max(c1,c2);
            tlo = max(cmin, xlo);
            thi = min(cmax, xhi);
            % acos IS DECREASING, so the length of the sub-interval whose
            % cosine lies in [tlo,thi] is acos(tlo)-acos(thi); it is negative
            % when the two do not overlap.  acos RETURNS RADIANS while the
            % density is per DEGREE, so the factor 180/pi is needed.
            len = (acos(tlo) - acos(thi)) * 180/pi;
            Lphi = Lphi + max(len,0)*dens;
        end
    end

    % composite Simpson over the uniform zenith density
    sw = ones(ntheta,1);
    sw(2:2:end-1) = 4;
    sw(3:2:end-1) = 2;
    P(n,:) = (1/dth)*(h/3)*(sw.'*Lphi);

    nz = find(P(n,:) > 0);
    if isempty(nz)
        supp_lo(n) = NaN;  supp_hi(n) = NaN;
    else
        supp_lo(n) = k(nz(1));
        supp_hi(n) = k(nz(end));
    end
    closure(n) = sum(P(n,:));
end

meta = struct();
meta.k = k;
meta.fd_hz = fd;
meta.dnu_hz = dnu;
meta.N = N;
meta.n_theta_nodes = ntheta;
meta.supp_lo = supp_lo;
meta.supp_hi = supp_hi;
meta.closure = closure;              % the sum over the bins = the cluster power
meta.cluster_power = A.P_cluster(:);
meta.theta_v_deg = A.theta_v_deg;
meta.phi_v_deg = A.phi_v_deg;
end
