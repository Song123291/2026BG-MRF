function ep5_diag13()
% EP5_DIAG13 -- choose the observation design (P and the cell set) on DEV
% evidence, and pin down WHY the 17-column band fails the closure check.
%
% Constraints from the brief:
%   * P < Q must hold (Q = 425 = the candidate-grid size);
%   * the model closure  mean|e|^2 = mean|Yc(obs) - A*h|^2  must be at or
%     below the PRE-REGISTERED threshold  C.closure_abs_thresh = 1e-4
%     (= 10 % of sigma2 at 30 dB);
%   * the design must be fixed and registered before the formal test.
%
% Every candidate design uses the 9-column pilot band (the measurement
% columns) -- the 17-column band is tested separately, per column, to
% locate the failure.
%
% 2026-10-29
here = fileparts(mfilename('fullpath'));
addpath(fullfile(here, '..', 'src'));
C = ep5_config(); ns = C.ns; N = C.N; M = C.M;
Xdd = ep5_pilot_band(C, C.pilot_seed, 9);
tx  = ep5_otfs_tx(Xdd, C);
seeds = C.dev_chan_seeds(1:3);

k_list = -8:8; l_list = 0:24;
c0 = floor(M/2);
cols9  = (c0 - 4) + (0:8);        % 124..132  = fine k = -4..+4 (pilot band)
cols17 = (c0 - 8) + (0:16);       % 120..136  = fine k = -8..+8

% -------------------------------------------------------------------------
fprintf('\n=== A. per-COLUMN closure residual, 17-column band ===\n');
fprintf('   (rows 1..128 x cols 120..136; the residual per observed column\n');
fprintf('    localises the content the integer fine-Doppler grid cannot\n');
fprintf('    represent -- the alias and leakage terms of the model)\n');
obsAll = local_cells(N, 1:N, cols17);
A17 = ep5_dict(C, tx, k_list, l_list, obsAll);
rcol = zeros(3, numel(cols17));
for ii = 1:numel(seeds)
    [ch, pg, coeff, y_clean] = ep5_channel(C, tx, seeds(ii));
    Yc = ep5_otfs_rx(y_clean, C);
    h = ep5_truth(pg, coeff, k_list, ns);
    e = Yc(obsAll) - A17*h(:);
    for j = 1:numel(cols17)
        blk = (j-1)*N + (1:N);          % obsAll is ordered column-block-wise
        rcol(ii,j) = mean(abs(e(blk)).^2);
    end
end
fprintf('   col  fine-k : %s\n', sprintf('%7d ', cols17));
fprintf('   col  fine-k : %s\n', sprintf('%+7d ', cols17-c0));
for ii = 1:numel(seeds)
    fprintf('   seed %d      : %s   (mean %.4e)\n', seeds(ii), ...
        sprintf('%.2e ', rcol(ii,:)), mean(rcol(ii,:)));
end
verd = arrayfun(@(x) local_verdict(x, C.closure_abs_thresh), mean(rcol,1), 'UniformOutput', false);
fprintf('   threshold %.2e -> verdict per column: %s\n', C.closure_abs_thresh, [verd{:}]);

% -------------------------------------------------------------------------
fprintf('\n=== B. candidate observation designs ===\n');
designs = { ...
    'S1 random P=256',        'random',           256,  cols9; ...
    'S2 random P=320',        'random',           320,  cols9; ...
    'S3 random P=384',        'random',           384,  cols9; ...
    'S4 random P=424',        'random',           424,  cols9; ...
    'S5 rowsFull P=288',      'rows_full_cols',   288,  cols9; ...
    'S6 rowsFull P=396',      'rows_full_cols',   396,  cols9; ...
    'S7 rowsFull P=225',      'rows_full_cols',   225,  cols9; ...
    'S8 rowsFull P=360',      'rows_full_cols',   360,  cols9};
fprintf('   %-20s %5s %11s %11s %10s %8s %8s\n', ...
    'design', 'P', 'closure', 'closureMax', 'cond(A)', 'minSV', 'rank');
for dd = 1:size(designs,1)
    name = designs{dd,1}; ds = designs{dd,2}; P = designs{dd,3}; cl = designs{dd,4};
    obs = ep5_pick_obs(C, P, ds, C.obs_seed, cl);
    A = ep5_dict(C, tx, k_list, l_list, obs);
    res = zeros(numel(seeds),1);
    for ii = 1:numel(seeds)
        [ch, pg, coeff, y_clean] = ep5_channel(C, tx, seeds(ii));
        Yc = ep5_otfs_rx(y_clean, C);
        h = ep5_truth(pg, coeff, k_list, ns);
        e = Yc(obs) - A*h(:);
        res(ii) = mean(abs(e).^2);
    end
    s = svd(A, 'econ');
    fprintf('   %-20s %5d %11.4e %11.4e %10.3e %8.3e %8d   %s\n', ...
        name, P, mean(res), max(res), s(1)/s(end), s(end), sum(s > s(1)*1e-8), ...
        local_verdict(mean(res), C.closure_abs_thresh));
end

% -------------------------------------------------------------------------
fprintf('\n=== C. reference: full band, all rows (P = 1152, violates P<Q) ===\n');
obsAll9 = local_cells(N, 1:N, cols9);
A = ep5_dict(C, tx, k_list, l_list, obsAll9);
res = zeros(numel(seeds),1);
for ii = 1:numel(seeds)
    [ch, pg, coeff, y_clean] = ep5_channel(C, tx, seeds(ii));
    Yc = ep5_otfs_rx(y_clean, C);
    h = ep5_truth(pg, coeff, k_list, ns);
    e = Yc(obsAll9) - A*h(:);
    res(ii) = mean(abs(e).^2);
end
s = svd(A, 'econ');
fprintf('   rows1..128 x cols9     %5d %11.4e %11.4e %10.3e %8.3e %8d   %s\n', ...
    numel(obsAll9), mean(res), max(res), s(1)/s(end), s(end), sum(s > s(1)*1e-8), ...
    local_verdict(mean(res), C.closure_abs_thresh));
fprintf('\n=== done ===\n');
end

% =======================================================================
function lin = local_cells(N, rows, cols)
r = rows(:); c = cols(:);
lin = reshape(r + N*(c-1).', [], 1);
end

function v = local_verdict(x, th)
if x <= th, v = 'PASS'; else, v = 'FAIL'; end
end
