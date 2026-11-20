function ep5_diag12()
% EP5_DIAG12 -- where is the physical signal, what is observable, and does the
% model closure still hold after the layout change?
%
% Questions this script answers on the DEV channels:
%   1. DD power map of the noiseless reception: which (delay row, Doppler
%      column) cells actually carry the channel's energy?  This decides where
%      the P observations may be placed.
%   2. Doppler alignment: where does the basis "Doppler k" land in the
%      receiver's Doppler axis?  This decides whether the candidate grid
%      k = -8..8 is observable.
%   3. Observability of every candidate column: what fraction of the basis
%      response A(:,q) lies inside the observed cells?
%   4. Model closure y_clean = A*h + e for k = +-4, +-6, +-8 against the
%      pre-registered threshold 0.10*sigma2(30 dB) = 1e-4.
%   5. Singular spectrum of A for the candidate observation designs.
%
% 2026-10-29
here = fileparts(mfilename('fullpath'));
addpath(fullfile(here, '..', 'src'));
C = ep5_config(); ns = C.ns; M = C.M; N = C.N;
BAND = 9;
Xdd = ep5_pilot_band(C, C.pilot_seed, BAND);
tx  = ep5_otfs_tx(Xdd, C);
fprintf('frame power (time domain) = %.6e   (band/M = %d/%d = %.6f)\n', ...
    mean(abs(tx).^2), BAND, M, BAND/M);

seeds = C.dev_chan_seeds(1:3);
c0    = floor(M/2);
cols9 = (c0 - floor(BAND/2)) + (0:BAND-1);       % 124:132  -> k = -4..+4
cols17 = (c0 - 8) + (0:16);                      % 120:136  -> k = -8..+8
rows25 = 1:25;

% =========================================================================
fprintf('\n=== 1. DD power map of the noiseless reception (band %d) ===\n', BAND);
tot = 0; pm = zeros(N, M);
for ii = 1:numel(seeds)
    L = ep5_link(C, Xdd, seeds(ii));
    pm = pm + abs(L.Ydd).^2;
    tot = tot + sum(abs(L.Ydd(:)).^2);
    fprintf('  channel %d: phys_recon_err = %.3e\n', seeds(ii), L.phys_recon_err);
end
pm = pm/numel(seeds);
fprintf('  mean DD power per cell, total = %.6e\n', tot/numel(seeds));
r25 = 1:25; rRest = 26:N;
fprintf('  rows   1..25 x cols %d:%d  : %.6e (%.3f%%)\n', cols9(1), cols9(end), ...
    sum(sum(pm(r25, cols9))), 100*sum(sum(pm(r25, cols9)))/(tot/numel(seeds)));
fprintf('  rows  26..%d x cols %d:%d  : %.6e (%.3f%%)\n', N, cols9(1), cols9(end), ...
    sum(sum(pm(rRest, cols9))), 100*sum(sum(pm(rRest, cols9)))/(tot/numel(seeds)));
fprintf('  rows   1..25 x cols outside : %.6e (%.3f%%)\n', ...
    sum(sum(pm(r25, setdiff(1:M, cols9)))), 100*sum(sum(pm(r25, setdiff(1:M, cols9))))/(tot/numel(seeds)));
fprintf('  rows  26..%d x cols outside : %.6e (%.3f%%)\n', N, ...
    sum(sum(pm(rRest, setdiff(1:M, cols9)))), 100*sum(sum(pm(rRest, setdiff(1:M, cols9))))/(tot/numel(seeds)));
fprintf('  per-column power (cols %d..%d):\n', cols9(1)-2, cols9(end)+2);
cp = sum(pm, 1);
for m = (cols9(1)-2):(cols9(end)+2)
    fprintf('     col %3d (k=%+3d) : %.6e\n', m, m-c0, cp(m));
end
fprintf('  per-row power, rows 1..30:\n');
rp = sum(pm, 2);
for r = 1:30
    fprintf('     row %3d (lag %2d) : %.6e\n', r, r-1, rp(r));
end

% =========================================================================
fprintf('\n=== 2. Doppler alignment: where does the basis "Doppler k" land? ===\n');
fprintf('   (basis = delay-0 pilot modulated by exp(j2*pi*k*n/ns); the columns\n');
fprintf('    of the reported profile are the receiver''s Doppler bins)\n');
for k = 0:10
    b = tx .* exp(1i*2*pi*k*(0:ns-1).'/ns);
    Y = ep5_otfs_rx(b, C);
    p = sum(abs(Y).^2, 1);
    [~, top] = sort(p, 'descend');
    top = top(1:3);
    fprintf('   k=%+2d : top cols %s   (p = %.3e %.3e %.3e)   total %.6e\n', ...
        k, mat2str(top), p(top(1)), p(top(2)), p(top(3)), sum(p));
end

% =========================================================================
fprintf('\n=== 3. observability of the candidate columns (k=-8..8, l=0..24) ===\n');
k_list = -8:8; l_list = 0:24;
K = numel(k_list); Lg = numel(l_list);
obsLin = local_cells(N, rows25, cols9);            % design D2: 225 cells
fprintf('   design D2: rows 1..25 x cols %d:%d -> %d cells\n', cols9(1), cols9(end), numel(obsLin));
frac = zeros(K, Lg); totE = zeros(K, Lg);
q = 0;
for a = 1:K
    for b = 1:Lg
        q = q + 1;
        ll = l_list(b); kk = k_list(a);
        if ll == 0, d = tx; else, d = [zeros(ll,1); tx(1:end-ll)]; end
        bb = d .* exp(1i*2*pi*kk*(0:ns-1).'/ns);
        Y = ep5_otfs_rx(bb, C);
        p = abs(Y).^2;
        totE(a,b) = sum(p(:));
        frac(a,b) = sum(p(obsLin))/max(sum(p(:)), realmin);
    end
end
fprintf('   observed-fraction per candidate column (rows x cols, Doppler x lag):\n');
for a = 1:K
    fprintf('     k=%+3d : %s\n', k_list(a), sprintf('%.4f ', frac(a,:)));
end
fprintf('   total energy per candidate column (normalised to the grid max):\n');
en = totE/max(totE(:));
for a = 1:K
    fprintf('     k=%+3d : %s\n', k_list(a), sprintf('%.3e ', en(a,:)));
end

% =========================================================================
fprintf('\n=== 4. model closure y_clean = A*h + e (after the layout change) ===\n');
fprintf('   threshold: mean|e|^2 <= %.3e  (= %.2f * sigma2(30 dB))\n', ...
    C.closure_abs_thresh, C.closure_frac_of_noise30);
designs = { ...
    'D1 rows1..128 x cols9',  local_cells(N, 1:N, cols9),  256; ...
    'D2 rows1..25  x cols9',  obsLin,                     numel(obsLin); ...
    'D3 rows1..25  x cols17', local_cells(N, rows25, cols17), numel(rows25)*numel(cols17); ...
    'D4 rows1..128 x cols17', local_cells(N, 1:N, cols17),  256};
for dd = 1:size(designs,1)
    obs = designs{dd,2};
    fprintf('  -- design %s (P = %d)\n', designs{dd,1}, numel(obs));
    for KK = [4 6 8]
        kl = -KK:KK;
        A = ep5_dict(C, tx, kl, l_list, obs);
        res = zeros(numel(seeds), 1);
        for ii = 1:numel(seeds)
            [ch, pg, coeff, y_clean] = ep5_channel(C, tx, seeds(ii));
            Yc = ep5_otfs_rx(y_clean, C);
            h = ep5_truth(pg, coeff, kl, ns);
            e = Yc(obs) - A*h(:);
            res(ii) = mean(abs(e).^2);
        end
        fprintf('     k = +-%d (Q = %d) : mean|e|^2 = %.4e   (%.4e single seed)   %s\n', ...
            KK, numel(kl)*numel(l_list), mean(res), res(1), ...
            local_verdict(mean(res), C.closure_abs_thresh));
    end
end

% =========================================================================
fprintf('\n=== 5. singular spectrum of A ===\n');
for dd = [1 2 3 4]
    obs = designs{dd,2};
    A = ep5_dict(C, tx, k_list, l_list, obs);
    s = svd(A, 'econ');
    fprintf('  %s : P = %d, Q = %d\n', designs{dd,1}, size(A,1), size(A,2));
    fprintf('     sv: max %.4e  min %.4e  cond %.4e\n', s(1), s(end), s(1)/s(end));
    fprintf('     sv/ max: %s\n', sprintf('%.3f ', s(1:10)/s(1)));
    fprintf('     tail  : %s\n', sprintf('%.3e ', s(max(1,end-9):end)/s(1)));
end
fprintf('\n=== done ===\n');
end

% =======================================================================
function lin = local_cells(N, rows, cols)
% all (row, col) combinations of the DD grid, as linear indices into N x M
r = rows(:); c = cols(:);
lin = reshape(r + N*(c-1).', [], 1);
end

function v = local_verdict(x, th)
if x <= th, v = 'PASS'; else, v = 'FAIL'; end
end
