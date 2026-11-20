function [Prof, meta] = jc_doppler_sectors(A, fd, dnu, N, ntheta)
% JC_DOPPLER_SECTORS  THE DOPPLER SPECTRUM OF EVERY RAY OF EVERY CLUSTER.
%
% IDENTITY: channel_tdlc_joint_cluster_20261111
%
% THE PATH DOPPLER IS CLAUSE 7.5, EQUATION (7.5-25):
%     nu = fd * sin(theta) * cos(phi - phi_v),   |v|/lambda = fd
% WITH A HORIZONTAL UT MOTION (theta_v = 90 deg) AND THE VELOCITY AZIMUTH
% phi_v.  THE DOPPLER OF A RAY IS THEREFORE OBTAINED FROM THE VERY SAME
% ARRIVAL DIRECTION THAT THE RAY CARRIES: IT IS NOT DRAWN SEPARATELY.
%
% EVERY RAY OWNS ONE AZIMUTH SECTOR OF ITS CLUSTER (THE LADDER CELL OF THE
% ANGULAR POWER DISTRIBUTION) AND THE ZENITH RANGE OF ITS CLUSTER.  THE
% SPECTRUM OF THE RAY IS THE EXACT INTEGRAL OVER THAT SECTOR:
%     P_m(k) = INT INT_{nu in [(k-1/2)dnu, (k+1/2)dnu)} p_m(phi,theta) dphi dtheta
% AND IT IS THE INTEGRAL OVER THE BAND, NOT A POINT SAMPLE.
%
% THE PERIODIC NYQUIST CELL: THE INTEGER DOPPLER AXIS IS PERIODIC WITH THE
% PERIOD N*dnu, THE BANDS k = +N/2 AND k = -N/2 ARE THE SAME CELL (THE NATIVE
% ROW mod(k,N)+1) AND THE SPECTRUM IS EVALUATED ON THE N+1 HALF OPEN BANDS
% k = -N/2 .. +N/2, WHICH TILE THE AXIS WITHOUT OVERLAP.  THE TWO HALF BANDS
% ARE ADDED INTO THE ONE NATIVE ROW; THEY ARE DISJOINT PHYSICAL BANDS, SO THE
% SUM IS NOT A DOUBLE COUNTING.
%
% THE ARC LENGTH OF AN AZIMUTH PIECE: INSIDE ONE CELL cos(phi) IS MONOTONE
% ONLY BETWEEN TWO CONSECUTIVE TURNING POINTS (THE MULTIPLES OF 180 deg), SO
% A CELL THAT CROSSES A TURNING POINT IS SPLIT THERE.  ON A MONOTONE PIECE
% THE ARC LENGTH OF THE SUB-INTERVAL WHOSE COSINE LIES IN [tlo,thi] IS
%     len = acos(tlo) - acos(thi)          (IN RADIANS, THEN CONVERTED)
% ON THE DECREASING PIECE phi = acos(c) AND ON THE INCREASING PIECE
% phi = 360 deg - acos(c), AND BOTH GIVE THE SAME VALUE.  WITH
%     acos(tlo) = min(acos(cmin), acos(xlo))
%     acos(thi) = max(acos(cmax), acos(xhi))
% THE ARC LENGTH OF THE WHOLE ARRAY IS OBTAINED WITHOUT A SINGLE PER-PIECE
% ARCOSINE: THE TWO BIN-EDGE ARCOSINES PER (NODE, BIN) ARE COMPUTED ONCE.
%
% OUTPUT
%   Prof     n_taps x n_rays x N, the SIGNED layout (row r <-> k = r-33);
%            THE FIRST SIGNED ROW IS THE PERIODIC NYQUIST CELL
%   meta     the band powers, the closure and the support

if nargin < 5 || isempty(ntheta), ntheta = 3201; end
ncl = A.n_taps;  nr = A.n_rays;

k_all = (-N/2:N/2).';                    % the N+1 half open bands
nk = numel(k_all);
lo = (k_all-0.5)*dnu;
hi = (k_all+0.5)*dnu;

Prof_band2 = zeros(ncl*nr,nk);         % the flat (cluster,ray) x band table
Prof2 = zeros(ncl*nr,N);                % the flat (cluster,ray) x row table
closure = zeros(ncl,nr);
support_lo = zeros(ncl,nr);
support_hi = zeros(ncl,nr);

for n = 1:ncl
    e = A.phi_edges(n,:);
    wsec = A.phi_weight(n,:);
    ray_of_sector = A.sector_ray(n,:);
    nc = numel(wsec);

    % ---- the pieces of every sector, split at the turning points ------------
    for u = 1:nc
        cuts = [e(u) e(u+1)];
        kk = ceil(e(u)/180)*180;
        while kk < e(u+1)
            cuts = [cuts kk]; %#ok<AGROW>
            kk = kk+180;
        end
        cuts = sort(cuts);
        Acmin = [];  Acmax = [];
        for q = 1:numel(cuts)-1
            c1 = cosd(cuts(q));  c2 = cosd(cuts(q+1));
            % THE ARC LENGTHS ARE IN DEGREES: acos RETURNS RADIANS AND THE
            % DENSITY IS PER DEGREE.
            Acmin(q) = acos(min(c1,c2))*180/pi;
            Acmax(q) = acos(max(c1,c2))*180/pi;
        end
        pieces{u} = struct('Acmin',Acmin,'Acmax',Acmax,'cuts',cuts);
    end

    t1 = A.theta_lo(n);  t2 = A.theta_hi(n);
    dth = t2-t1;
    h = dth/(ntheta-1);
    th = t1 + (0:ntheta-1)'*h;
    C = fd*sind(th);
    assert(all(C>0),'JC:INT:CSIGN','a zenith node gives a non-positive projection');

    xlo = lo(:).' ./ C;                     % ntheta x nk
    xhi = hi(:).' ./ C;
    xlo = max(min(xlo,1),-1);
    xhi = max(min(xhi,1),-1);
    Axlo = acos(xlo)*180/pi;             % the two arc lengths per (node, bin)
    Axhi = acos(xhi)*180/pi;

    sw = ones(ntheta,1);
    sw(2:2:end-1) = 4;
    sw(3:2:end-1) = 2;

    for u = 1:nc
        arc = zeros(ntheta,nk);
        P = pieces{u};
        for q = 1:numel(P.Acmin)
            arc = arc + max(0, min(P.Acmin(q), Axlo) - max(P.Acmax(q), Axhi));
        end
        dens = wsec(u)/(e(u+1)-e(u));        % the probability per degree
        prof = (1/dth)*(h/3)*(sw.'*(arc*dens));   % 1 x nk
        rb = n + (ray_of_sector(u)-1)*ncl;   % the flat (cluster,ray) row
        Prof_band2(rb,:) = Prof_band2(rb,:) + prof;
    end

    % ---- the periodic Nyquist cell: the two half bands share one row --------
    for m = 1:nr
        rb = n + (m-1)*ncl;
        p = Prof_band2(rb,:);
        for j = 1:nk
            row = mod(k_all(j),N)+1;              % the NATIVE row
            srow = mod(row-1+N/2, N)+1;           % the SIGNED row of it
            Prof2(rb,srow) = Prof2(rb,srow) + p(j);
        end
        closure(n,m) = sum(p);
        nz = find(p>0);
        if isempty(nz)
            support_lo(n,m) = NaN;  support_hi(n,m) = NaN;
        else
            support_lo(n,m) = k_all(nz(1));
            support_hi(n,m) = k_all(nz(end));
        end
    end
end

Prof_band = reshape(Prof_band2,ncl,nr,nk);
Prof = reshape(Prof2,ncl,nr,N);

meta = struct();
meta.k_all = k_all;
meta.k_axis = (-N/2:N/2-1).';
meta.Prof_band = Prof_band;
meta.fd_hz = fd;
meta.dnu_hz = dnu;
meta.N = N;
meta.n_theta_nodes = ntheta;
meta.closure = closure;
meta.support_lo = support_lo;
meta.support_hi = support_hi;
meta.nyquist_row_native = mod(N/2,N)+1;
meta.nyquist_row_signed = 1;
end
