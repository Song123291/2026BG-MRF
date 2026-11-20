function S = column_stats(P, dnu_hz, fracs)
% COLUMN_STATS  THE PER-COLUMN AND PER-ROW STRUCTURE OF A DELAY-DOPPLER MAP.
%
% P       the expected power map in the SIGNED (centred) row order, i.e. row r
%         carries the signed Doppler bin k = r - N/2 - 1, and column l+1
%         carries the delay cell l.
% dnu_hz  the Doppler resolution.
% fracs   the energy fractions of the coverage intervals (default [0.90 0.99]).
%
% FOR EVERY OCCUPIED DELAY COLUMN:
%   the total power, the number of STRICTLY NON-ZERO Doppler bins, the
%   smallest and the largest integer Doppler bin, the Doppler power
%   centroid, the rms Doppler spread about it, and the SHORTEST CONTIGUOUS
%   BIN INTERVAL that carries each requested fraction of the column energy.
%
% THE ROW STRUCTURE IS REPORTED SEPARATELY: the number of strictly non-zero
% Doppler rows, the number of rows that are EXACTLY ZERO between the
% lowest and the highest used row, and the delay columns that are empty.
%
% THE LAST ITEM IS THE PAIRWISE DIFFERENCE OF THE NORMALISED COLUMN
% SPECTRA, WHICH IS HOW "THE COLUMNS HAVE DIFFERENT DOPPLER ENERGY
% DISTRIBUTIONS" IS QUANTIFIED.

if nargin < 3 || isempty(fracs), fracs = [0.90 0.99]; end
[N,M] = size(P);
k = (-N/2:N/2-1).';

S = struct();
S.k = k;
S.n_cols = M;

row_power = sum(P,2);
used = find(row_power > 0);
S.n_rows_nonzero = numel(used);
S.row_fraction = numel(used)/N;
S.k_min_global = k(used(1));
S.k_max_global = k(used(end));
S.row_power = row_power;
if numel(used) > 1
    inner = used(1):used(end);
    S.empty_rows_inside = sum(row_power(inner) <= 0);
    S.empty_row_bins_inside = k(inner(row_power(inner) <= 0)).';
else
    S.empty_rows_inside = 0;
    S.empty_row_bins_inside = [];
end

col_power = sum(P,1);
occ = find(col_power > 0);
S.n_cols_nonzero = numel(occ);
S.col_power = col_power;
if numel(occ) > 1
    inner = occ(1):occ(end);
    S.empty_cols_inside = sum(col_power(inner) <= 0);
    S.empty_col_cells_inside = (inner(col_power(inner) <= 0))-1;
else
    S.empty_cols_inside = 0;
    S.empty_col_cells_inside = [];
end

nc = numel(occ);
S.col = occ-1;
S.total_power = col_power(occ).';
S.n_bins = zeros(1,nc);
S.k_min = zeros(1,nc);
S.k_max = zeros(1,nc);
S.centroid_k = zeros(1,nc);
S.rms_bins = zeros(1,nc);
S.rms_hz = zeros(1,nc);
S.k_lo = zeros(1,nc,numel(fracs));
S.k_hi = zeros(1,nc,numel(fracs));
S.k_width = zeros(1,nc,numel(fracs));
for j = 1:nc
    p = P(:,occ(j));
    nz = find(p > 0);
    kk = k(nz);
    pp = p(nz);
    [kk,o] = sort(kk);
    pp = pp(o);
    tot = sum(pp);
    S.n_bins(j) = numel(kk);
    S.k_min(j) = kk(1);
    S.k_max(j) = kk(end);
    S.centroid_k(j) = sum(kk.*pp)/tot;
    S.rms_bins(j) = sqrt(sum(((kk-S.centroid_k(j)).^2).*pp)/tot);
    S.rms_hz(j) = S.rms_bins(j)*dnu_hz;
    % cum0(j+1) IS THE ENERGY OF pp(1..j), SO THE WINDOW [a..b] CARRIES
    % cum0(b+1)-cum0(a).  THE LEADING ZERO AVOIDS THE cum(a-1) INDEXING
    % ERROR AT a = 1.
    cum0 = [0; cumsum(pp)];   % a COLUMN, like pp itself
    for f = 1:numel(fracs)
        need = fracs(f)*tot;
        best = Inf; blo = kk(1); bhi = kk(end);
        for a = 1:numel(pp)
            j2 = find(cum0 >= cum0(a)+need, 1, 'first');
            if isempty(j2), break; end
            b = j2-1;
            if b < a, break; end
            w = kk(b)-kk(a);
            if w < best
                best = w; blo = kk(a); bhi = kk(b);
            end
        end
        S.k_lo(j,f) = blo;
        S.k_hi(j,f) = bhi;
        S.k_width(j,f) = bhi-blo+1;
    end
end

% ---- the pairwise difference of the normalised column spectra -----------
if nc >= 2
    norm_spec = P(:,occ);
    norm_spec = norm_spec./repmat(col_power(occ),N,1);
    D = zeros(nc);
    for a = 1:nc
        for b = a+1:nc
            D(a,b) = sum(abs(norm_spec(:,a)-norm_spec(:,b)));
            D(b,a) = D(a,b);
        end
    end
    S.pairwise_l1 = D;
    off = D(~eye(nc)>0);
    S.pairwise_l1_max = max(off);
    S.pairwise_l1_mean = mean(off);
    S.pairwise_l1_min = min(off);
    S.n_identical_pairs = sum(abs(off) < 1e-12)/2;
else
    S.pairwise_l1 = [];
    S.pairwise_l1_max = 0;  S.pairwise_l1_mean = 0;  S.pairwise_l1_min = 0;
    S.n_identical_pairs = 0;
end
S.fracs = fracs;
S.n_coefficients = nnz(P);
end
