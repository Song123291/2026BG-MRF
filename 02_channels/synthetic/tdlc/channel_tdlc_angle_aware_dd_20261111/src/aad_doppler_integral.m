function [P, meta] = aad_doppler_integral(A, fd, dnu, N, ntheta)
% AAD_DOPPLER_INTEGRAL  THE DOPPLER SPECTRUM OF EVERY TAP, OBTAINED BY
% INTEGRATING THE ANGULAR POWER DISTRIBUTION OVER THE INTEGER DOPPLER
% INTERVALS.
%
% IDENTITY: channel_tdlc_angle_aware_dd_20261111
%
% THE PATH DOPPLER IS CLAUSE 7.5, EQUATION (7.5-25):
%     nu(phi,theta) = (r^rx)^T . v / lambda
% with r^rx = [sin(ZOA)cos(AOA); sin(ZOA)sin(AOA); cos(ZOA)] (equation
% (7.5-23)).  With a horizontal UT velocity (theta_v = 90 deg) and the
% velocity azimuth phi_v:
%     nu = fd * sin(theta) * cos(phi - phi_v),   |v|/lambda = fd
%
% FOR EVERY TAP AND EVERY INTEGER DOPPLER BIN k THE POWER IS THE INTEGRAL
% OVER THE BIN, NOT A POINT SAMPLE:
%     P(n,k) = INT INT_{nu in [(k-1/2)dnu, (k+1/2)dnu)}  p_n(phi,theta) dphi dtheta
% Because the angular power distribution is CONTINUOUS, no Doppler row can
% be empty merely because a finite number of rays happened to miss it.
%
% ------------------------------------------------------------------------
% THE PERIODIC NYQUIST CELL (THE CORRECTION AGAINST THE READ-ONLY SOURCE)
% ------------------------------------------------------------------------
% THE INTEGER DOPPLER AXIS IS PERIODIC with the period N*dnu.  THE BIN
% k = +N/2 AND THE BIN k = -N/2 ARE THE SAME CELL: THE NATIVE ROW OF A
% SIGNED BIN k IS mod(k,N)+1, SO BOTH LAND ON ROW 33 OF N = 64.  THE
% CONTINUOUS SPECTRUM IS THEREFORE EVALUATED ON THE N+1 = 65 HALF OPEN
% BANDS k = -N/2 .. +N/2, WHICH TILE [-32.5*dnu, +32.5*dnu) WITHOUT
% OVERLAP, AND THE TWO HALF BANDS OF THE NYQUIST CELL ARE ADDED INTO THE
% SINGLE NATIVE ROW THAT CARRIES IT.
%
% THE TWO HALF BANDS ARE DISJOINT PHYSICAL BANDS (ONE NEGATIVE, ONE
% POSITIVE), SO THE SUM IS NOT A DOUBLE COUNTING AND THE CLOSURE OF THE
% 65 BANDS IS THE FULL PHYSICAL POWER.  THE READ-ONLY SOURCE OF THIS
% ROUTINE (channel_tdlc_tapdoppler_integral_20261110/tap_doppler_
% integral.m) EVALUATES ONLY THE 64 BANDS k = -N/2 .. N/2-1 AND THEREFORE
% DROPS THE BAND [31.5*dnu, 32.5*dnu), WHICH CARRIES REAL POWER AS SOON
% AS fd EXCEEDS 31.5*dnu = 7382.8125 Hz.  THAT IS THE DEFECT THIS ROUND
% FIXES, AND THE AMOUNT IS MEASURED, NOT ASSUMED.
%
% ------------------------------------------------------------------------
% THE ARC LENGTH OF AN AZIMUTH PIECE
% ------------------------------------------------------------------------
% INSIDE ONE ANGULAR CELL cos(phi) IS MONOTONE ONLY BETWEEN TWO CONSECUTIVE
% TURNING POINTS (THE MULTIPLES OF 180 deg), SO A CELL THAT CROSSES A
% TURNING POINT IS SPLIT THERE.  ON A MONOTONE PIECE THE MAP phi -> cos(phi)
% IS A BIJECTION ONTO [cmin,cmax] AND THE ARC LENGTH OF THE SUB-INTERVAL
% WHOSE COSINE LIES IN [tlo,thi] IS
%     len = acos(tlo) - acos(thi)          (IN RADIANS, THEN CONVERTED)
% ON THE DECREASING PIECE phi = acos(c) GIVES acos(tlo)-acos(thi); ON THE
% INCREASING PIECE phi = 360 deg - acos(c) GIVES THE SAME VALUE.  SO ONE
% FORMULA SERVES BOTH PIECES, AND A DISJOINT INTERVAL (tlo > thi) GIVES A
% NEGATIVE LENGTH THAT IS TRUNCATED TO ZERO ELEMENTWISE.  THE BRANCH MUST
% NOT BE TAKEN ON A WHOLE MATRIX: A MATRIX CONDITION IN MATLAB IS EVALUATED
% AS all(cond(:)), SO A SINGLE PAIR THAT OVERLAPS WOULD SWITCH THE WHOLE
% ARRAY TO THE OTHER BRANCH.
%
% THE ZENITH INTEGRAL USES COMPOSITE SIMPSON OVER THE UNIFORM ZENITH
% DENSITY; THE NODE COUNT IS A PARAMETER AND ITS EFFECT IS MEASURED, NOT
% ASSUMED.
%
% OUTPUT
%   P        n_taps x N, the SIGNED layout (row r <-> k = r - N/2 - 1);
%            THE ROW r = 1 IS THE PERIODIC NYQUIST CELL AND CARRIES THE
%            SUM OF THE TWO HALF BANDS k = -N/2 AND k = +N/2
%   meta     the support, the closure and the node count

if nargin < 4 || isempty(ntheta), ntheta = 3201; end
ncl = A.n_taps;

% THE PERIODIC NYQUIST CELL IS INCLUDED: k = -N/2 .. +N/2, N+1 BANDS.
k_all = (-N/2:N/2).';
nk = numel(k_all);
lo = (k_all-0.5)*dnu;
hi = (k_all+0.5)*dnu;

Pbins = zeros(ncl,nk);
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

    % the bin edges in units of cos(phi), for every node and every bin.
    % THE ELEMENT-WISE DIVISION IS USED ON PURPOSE: the matrix right division
    % A/B does NOT expand implicitly in MATLAB.
    assert(all(C>0),'AAD:INT:CSIGN', ...
        'a zenith node gives a non-positive velocity projection');
    xlo = lo(:).' ./ C;                      % ntheta x nk
    xhi = hi(:).' ./ C;
    xlo = max(min(xlo,1),-1);
    xhi = max(min(xhi,1),-1);

    Lphi = zeros(ntheta,nk);
    for u = 1:nc
        dens = w(u)/wid_of(e,u);             % the probability per degree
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
            % acos IS DECREASING, SO acos(tlo)-acos(thi) IS THE ARC LENGTH
            % OF THE OVERLAP IN RADIANS ON EITHER MONOTONE PIECE, AND IT IS
            % NEGATIVE (HENCE TRUNCATED TO ZERO) WHEN THE INTERVALS ARE
            % DISJOINT.  acos RETURNS RADIANS WHILE THE DENSITY IS PER
            % DEGREE, SO THE FACTOR 180/pi IS NEEDED.
            len = (acos(tlo) - acos(thi)) * 180/pi;
            Lphi = Lphi + max(len,0)*dens;
        end
    end

    % composite Simpson over the uniform zenith density
    sw = ones(ntheta,1);
    sw(2:2:end-1) = 4;
    sw(3:2:end-1) = 2;
    Pbins(n,:) = (1/dth)*(h/3)*(sw.'*Lphi);

    nz = find(Pbins(n,:) > 0);
    if isempty(nz)
        supp_lo(n) = NaN;  supp_hi(n) = NaN;
    else
        supp_lo(n) = k_all(nz(1));
        supp_hi(n) = k_all(nz(end));
    end
    closure(n) = sum(Pbins(n,:));
end

% ---- the periodic Nyquist cell: THE TWO HALF BANDS SHARE ONE NATIVE ROW ---
% THE NATIVE ROW OF A SIGNED BIN k IS mod(k,N)+1, SO k = -N/2 AND k = +N/2
% LAND ON THE SAME ROW AND THEIR POWERS ARE ADDED.  THE SIGNED LAYOUT IS THE
% fftshift OF THE NATIVE ONE, SO THE NYQUIST ROW BECOMES THE FIRST ROW.
P_native = zeros(ncl,N);
P_signed = zeros(ncl,N);
for j = 1:nk
    kk = k_all(j);
    row = mod(kk,N)+1;                       % the NATIVE row
    P_native(:,row) = P_native(:,row) + Pbins(:,j);
    srow = mod(row-1+N/2, N)+1;              % the SIGNED row of that native row
    P_signed(:,srow) = P_signed(:,srow) + Pbins(:,j);
end
P = P_signed;

meta = struct();
meta.k_axis = (-N/2:N/2-1).';
meta.k_all = k_all;
meta.P_bins = Pbins;
meta.fd_hz = fd;
meta.dnu_hz = dnu;
meta.N = N;
meta.n_theta_nodes = ntheta;
meta.supp_lo = supp_lo;
meta.supp_hi = supp_hi;
meta.closure = closure;              % the sum over the bands = the cluster power
meta.cluster_power = A.P_cluster(:);
meta.theta_v_deg = A.theta_v_deg;
meta.phi_v_deg = A.phi_v_deg;
meta.nyquist_row_native = mod(N/2,N)+1;
meta.nyquist_row_signed = 1;
meta.P_native = P_native;
% the two half bands of the periodic Nyquist cell, kept apart for the report
meta.nyq_neg_half = Pbins(:,1);              % the band k = -N/2
meta.nyq_pos_half = Pbins(:,end);            % the band k = +N/2
meta.nyq_edge_hz = (N/2-0.5)*dnu;           % 31.5*dnu
end

% =====================================================================
function w = wid_of(e,u)
w = e(u+1)-e(u);
end
