function S = column_doppler_stats(Pcentred, dnu_hz, frac)
% COLUMN_DOPPLER_STATS  PER-OCCUPIED-DELAY-COLUMN DOPPLER SUMMARY.
%
% Pcentred  N x M expected power matrix in the CENTRED row order, i.e. row r
%           carries the signed Doppler bin k = r - N/2 - 1.
% dnu_hz    the Doppler resolution, for the Hz versions of the statistics.
% frac      the energy fraction of the 90% interval (0.90).
%
% FOR EVERY OCCUPIED DELAY COLUMN IT REPORTS
%   total power, the smallest and the largest integer Doppler bin,
%   the Doppler power centroid, the RMS Doppler spread about that centroid,
%   and the SHORTEST CONTIGUOUS integer-bin interval that carries at least
%   `frac` of the column's energy (the 90% energy coverage interval).
%
% THE BOUNDARY OF EACH COLUMN IS THEREFORE REPORTED AS DATA, NOT AS A
% RANK OF A POWER MATRIX.

if nargin < 3 || isempty(frac), frac = 0.90; end
N = size(Pcentred,1);
r = (1:N).';
kcol = r - N/2 - 1;                      % row r <-> signed bin k

col_power = sum(Pcentred,1);
occ = find(col_power > 0);
nc = numel(occ);

S.col = occ(:).'-1;                      % the delay cell l (0 based)
S.n_cols = nc;
S.total_power = col_power(occ).';
S.k_min = zeros(1,nc);
S.k_max = zeros(1,nc);
S.k_centroid = zeros(1,nc);
S.rms_bins = zeros(1,nc);
S.rms_hz = zeros(1,nc);
S.k90_lo = zeros(1,nc);
S.k90_hi = zeros(1,nc);
S.k90_width = zeros(1,nc);
S.k90_lo_hz = zeros(1,nc);
S.k90_hi_hz = zeros(1,nc);
S.n_bins = zeros(1,nc);

for j = 1:nc
    c = occ(j);
    p = Pcentred(:,c);
    nz = p > 0;
    kk = kcol(nz);
    pp = p(nz);
    [kk,ord] = sort(kk);
    pp = pp(ord);
    % THE SUM IS TAKEN OVER THE NON-ZERO CELLS ONLY.  Summing the whole
    % column (with its zeros) rounds one ulp differently, and one occupied
    % column of the main model sits EXACTLY on the 90% boundary, so the two
    % spellings would disagree on whether the boundary bin belongs in the
    % window.  The verifier uses the same spelling on purpose.
    tot = sum(pp);
    S.k_min(j) = kk(1);
    S.k_max(j) = kk(end);
    S.n_bins(j) = numel(kk);
    S.k_centroid(j) = sum(kk.*pp)/tot;
    S.rms_bins(j) = sqrt(sum(((kk-S.k_centroid(j)).^2).*pp)/tot);
    S.rms_hz(j) = S.rms_bins(j)*dnu_hz;
    % the shortest contiguous integer-bin window carrying `frac` of the energy
    % cum0(j+1) is the energy of pp(1..j), so the window [a..b] carries
    % cum0(b+1)-cum0(a).
    cum0 = [0; cumsum(pp)];
    need = frac*tot;
    best = Inf;  blo = kk(1);  bhi = kk(end);
    for a = 1:numel(pp)
        % the shortest window starting at a ends at the first b with
        % cum0(b+1) >= cum0(a)+need
        idx = find(cum0 >= cum0(a)+need, 1, 'first');
        if isempty(idx), break; end
        b = idx-1;
        if b < a, break; end
        w = kk(b) - kk(a);
        if w < best
            best = w; blo = kk(a); bhi = kk(b);
        end
    end
    S.k90_lo(j) = blo;
    S.k90_hi(j) = bhi;
    S.k90_width(j) = bhi-blo+1;
    S.k90_lo_hz(j) = blo*dnu_hz;
    S.k90_hi_hz(j) = bhi*dnu_hz;
end
S.k_axis = kcol;
S.dnu_hz = dnu_hz;
S.frac = frac;
end
