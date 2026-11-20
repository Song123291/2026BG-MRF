function idx = ep5_pick_obs(C, P, design, seed, cols)
% EP5_PICK_OBS -- fixed, channel-independent observation cells in the N x M DD grid.
%
%   design : 'random'          P distinct cells drawn uniformly from rows x cols
%            'rows_full_cols'  floor(P/numel(cols)) random rows x ALL allowed cols,
%                               topped up with extra random cells to reach P
%   cols   : allowed dim2 (Doppler) columns; default 1:M
%
% 2026-10-29
if nargin < 5 || isempty(cols)
    cols = 1:C.M;
end
rows = 1:C.N;
rs = RandStream('mt19937ar', 'Seed', seed);
switch design
    case 'random'
        pool = reshape(rows, C.N, 1) + C.N*(reshape(cols, 1, numel(cols)) - 1);
        pool = pool(:);
        lin = pool(randperm(rs, numel(pool), P));
    case 'rows_full_cols'
        nc  = numel(cols);
        R   = floor(P/nc);
        rr  = rows(randperm(rs, C.N, R));
        cc  = cols;
        lin = reshape(rr, R, 1) + C.N*(reshape(cc, 1, nc) - 1);
        lin = lin(:);
        need = P - numel(lin);
        if need > 0
            pool = reshape(rows, C.N, 1) + C.N*(reshape(cols, 1, nc) - 1);
            pool = pool(:);
            pool = setdiff(pool, lin);          % never duplicate an existing cell
            lin = [lin; pool(randperm(rs, numel(pool), need))];
        end
    otherwise
        error('EP5:OBS_DESIGN', 'unknown design');
end
lin = lin(:);
assert(numel(unique(lin)) == P, 'EP5:OBS_DUP');
[idx1, idx2] = ind2sub([C.N C.M], lin);
idx = sub2ind([C.N C.M], idx1, idx2);
end
