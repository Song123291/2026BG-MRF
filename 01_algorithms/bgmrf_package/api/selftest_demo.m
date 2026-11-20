function res = selftest_demo(mode)
% SELFTEST_DEMO -- THE SELF-CONTAINED PROOF THAT THE PACKAGE RUNS.
%
% IDENTITY: BGMRF_ALGO_PACKAGE_20261113
%
%   res = selftest_demo()        % the full self-test
%   res = selftest_demo('quick') % the frozen-grid arms only (the fast one)
%
% IT USES **NO EXTERNAL DATA**: a synthetic channel is generated here, so the
% self-test runs in a fresh MATLAB with nothing but this package on the path.
%
% TWO GEOMETRIES ARE USED, BECAUSE THE TWO FAMILIES WERE REGISTERED ON TWO
% DIFFERENT GRIDS:
%   THE FROZEN GRID   Q = 102 (6 DELAY ROWS x 17 CARRIER CELLS) -- THE E4 EDGE
%                     TABLE OF assets/fig2_v5492_strict_config.mat LIVES ON
%                     THE 102-NODE GRID, SO THE FROZEN BG+MRF ARM NEEDS IT.
%   THE MODIFIED GRID Q = 840 (40 DELAY ROWS x 21 CARRIER CELLS) -- THE
%                     REGISTERED nD = 40 / nL = 40 OF THE REPAIRED PC-SBL AND
%                     HB-VBI.
%
% THE RESULT IS WRITTEN TO results/selftest_summary.csv.

if nargin < 1 || isempty(mode), mode = 'full'; end

pkg = fileparts(fileparts(mfilename('fullpath')));
outdir = fullfile(pkg, 'results');
if exist(outdir, 'dir') ~= 7, mkdir(outdir); end

arms = algo_arms();

% ---- THE TWO SYNTHETIC CASES ----------------------------------------------
cases = struct('name', {}, 'Q', {}, 'P', {}, 'L', {}, 'grid', {});
cases(1) = mkcase('frozen_grid', 102, 102, 8, [6 17]);
if strcmpi(mode, 'full')
    cases(2) = mkcase('modified_grid', 840, 840, 8, [40 21]);
end

rows = struct('arm', {}, 'family', {}, 'grid', {}, 'status', {}, ...
    'nmse_db', {}, 'iters', {}, 'cost_s', {}, 'error_id', {});

for ic = 1:numel(cases)
    c = cases(ic);
    [A, h, Y, sigma2] = synth_case(c);
    fprintf('\n=== the case "%s": P=%d Q=%d L=%d  sigma2=%.4g ===\n', ...
        c.name, c.P, c.Q, c.L, sigma2);
    for ia = 1:numel(arms)
        a = arms(ia);
        if ~belongs(a, c.grid)
            continue;
        end
        t0 = tic;
        o = algo_run(a.key, Y, A, sigma2);
        w = toc(t0);
        nm = NaN;
        if strcmp(o.status, 'ok')
            nm = algo_nmse(h, o.h_hat);
        end
        rows(end+1) = struct('arm', a.key, 'family', a.family, 'grid', c.name, ...
            'status', o.status, 'nmse_db', nm, 'iters', o.iters, ...
            'cost_s', w, 'error_id', o.error_id); %#ok<AGROW>
        fprintf('  %-16s %-8s %-8s NMSE=%8.3f dB  iters=%3d  %7.3f s  %s\n', ...
            a.key, a.family, o.status, nm, o.iters, w, o.error_id);
    end
end

% ---- THE SUMMARY TABLE ----------------------------------------------------
fprintf('\n=== the self-test summary (%d runs) ===\n', numel(rows));
fprintf('%-16s %-9s %-15s %-9s %10s %6s %9s\n', ...
    'ARM', 'FAMILY', 'GRID', 'STATUS', 'NMSE_dB', 'ITERS', 'COST_s');
for k = 1:numel(rows)
    r = rows(k);
    fprintf('%-16s %-9s %-15s %-9s %10.3f %6d %9.3f\n', ...
        r.arm, r.family, r.grid, r.status, r.nmse_db, r.iters, r.cost_s);
end

nerr = sum(~strcmp({rows.status}, 'ok'));
fprintf('\nself-test: %d runs, %d failed\n', numel(rows), nerr);

% ---- THE CSV --------------------------------------------------------------
fp = fopen(fullfile(outdir, 'selftest_summary.csv'), 'w');
fprintf(fp, 'arm,family,grid,status,nmse_db,iters,cost_s,error_id\n');
for k = 1:numel(rows)
    r = rows(k);
    fprintf(fp, '%s,%s,%s,%s,%.6f,%d,%.6f,%s\n', r.arm, r.family, r.grid, ...
        r.status, r.nmse_db, r.iters, r.cost_s, r.error_id);
end
fclose(fp);
fprintf('written: %s\n', fullfile(outdir, 'selftest_summary.csv'));

res = rows;
end

% ---------------------------------------------------------------- helpers ---
function c = mkcase(name, Q, P, L, grid)
c = struct('name', name, 'Q', Q, 'P', P, 'L', L, 'grid', grid);
end

function tf = belongs(a, grid)
% EVERY FROZEN ARM RUNS ON THE 102 GRID; THE MODIFIED ARMS ON THE 840 GRID.
if strcmp(a.family, 'frozen')
    tf = isequal(grid, [6 17]);
else
    tf = isequal(grid, [40 21]);
end
end

function [A, h, Y, sigma2] = synth_case(c)
% A DETERMINISTIC SYNTHETIC CASE. THE CHANNEL IS SPARSE WITH A 3x3 CLUSTER
% ON THE (DELAY ROW, CARRIER CELL) GRID; A IS A COMPLEX GAUSSIAN SENSING
% MATRIX NORMALISED TO A UNIT MEAN SQUARED ENTRY; THE NOISE IS COMPLEX
% GAUSSIAN WITH THE REQUESTED PER-COLUMN VARIANCE.
nd = c.grid(1); nk = c.grid(2);
rng(20261113, 'twister');
A = (randn(c.P, c.Q) + 1j * randn(c.P, c.Q)) / sqrt(2);
A = A / sqrt(mean(abs(A(:)).^2));

h = zeros(c.Q, 1);
r0 = ceil(nd / 2); k0 = ceil(nk / 2);
for dr = -1:1
    for dk = -1:1
        rr = r0 + dr; kk = k0 + dk;
        if rr >= 1 && rr <= nd && kk >= 1 && kk <= nk
            h((rr - 1) * nk + kk) = 1 + 0.3 * (dr + dk);
        end
    end
end

Y0 = A * h;
sigma2 = (norm(Y0).^2 / c.P) / 100;   % SNR = 20 dB
n = (randn(c.P, c.L) + 1j * randn(c.P, c.L)) * sqrt(sigma2 / 2);
Y = Y0 + n;
end
