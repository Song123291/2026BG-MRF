function ep5_diag11()
% EP5_DIAG11 -- footprint of the PHYSICAL truth on the candidate grid.
%
% The candidate grid of the EVA round must cover the physical channel, not a
% synthetic sparsity pattern.  This script measures, on the DEV channels:
%   * the per-Doppler energy profile h(k,.) and the per-lag profile h(.,l),
%   * how much energy a lag-truncated grid would lose,
%   * the fraction of grid coordinates that are "active" at several levels,
%     which is the quantity the sparse arms' v_act prior has to match.
%
% 2026-10-29
here = fileparts(mfilename('fullpath'));
addpath(fullfile(here, '..', 'src'));
C = ep5_config(); ns = C.ns; M = C.M;
Xdd = ep5_pilot_band(C, C.pilot_seed, 9);
tx  = ep5_otfs_tx(Xdd, C);

seeds = C.dev_chan_seeds(1:6);
KMAX  = 12;                      % Doppler bins to inspect (signed)
lags  = 0:24;

% accumulate the energy profiles over the DEV channels (normalised per channel)
Ek = zeros(2*KMAX+1, 1);
El = zeros(numel(lags), 1);
tot = 0;
cellE = [];
for ii = 1:numel(seeds)
    ch = mkchan(C, C.fd, seeds(ii));
    [y, pg] = ch(tx);
    coeff = info(ch).ChannelFilterCoefficients;
    g  = pg*coeff;                       % ns x nf
    G  = fft(g, [], 1);                  % exact frame DFT (unnormalised)
    kk = -KMAX:KMAX;
    hk = zeros(numel(lags), numel(kk));
    for i = 1:numel(kk)
        hk(:,i) = G(mod(kk(i), ns)+1, :).';
    end
    e = abs(hk).^2;
    tot = tot + sum(e(:));
    for i = 1:numel(kk)
        Ek(i) = Ek(i) + sum(e(:,i));
    end
    El = El + sum(e, 2);
    cellE = [cellE; e(:)]; %#ok<AGROW>
end
Ek = Ek/tot; El = El/tot;

fprintf('=== physical truth footprint (mean over %d DEV channels)\n', numel(seeds));
fprintf('--- per-Doppler-bin energy (fine index, %.3f Hz/bin)\n', C.dnu_bin);
for i = 1:numel(kk)
    fprintf('    k = %+3d : %.6f   (cum |k|<=%d : %.6f)\n', kk(i), Ek(i), kk(i), ...
        sum(Ek(max(1,KMAX+1-kk(i)):min(numel(kk), KMAX+1+kk(i)))));
end
fprintf('--- per-lag energy\n');
cum = 0;
for i = 1:numel(lags)
    cum = cum + El(i);
    fprintf('    l = %2d : %.6f   (cumulative %.6f)\n', lags(i), El(i), cum);
end
fprintf('    energy beyond l=12 : %.6f\n', sum(El(lags > 12)));
fprintf('    energy beyond l=15 : %.6f\n', sum(El(lags > 15)));
fprintf('    energy beyond l=18 : %.6f\n', sum(El(lags > 18)));
fprintf('    energy beyond |k|>3 : %.6f\n', sum(Ek(abs(kk) > 3)));
fprintf('    energy beyond |k|>4 : %.6f\n', sum(Ek(abs(kk) > 4)));
fprintf('    energy beyond |k|>8 : %.6f\n', sum(Ek(abs(kk) > 8)));

% activity statistics on the FULL grid k=-8..8, l=0..24
kkf = -8:8;
Ekf = zeros(numel(kkf),1);
for i = 1:numel(kkf)
    Ekf(i) = sum(Ek(kk == kkf(i)));
end
acc = zeros(numel(lags), numel(kkf));
for ii = 1:numel(seeds)
    ch = mkchan(C, C.fd, seeds(ii));
    [y, pg] = ch(tx);
    coeff = info(ch).ChannelFilterCoefficients;
    G = fft(pg*coeff, [], 1);
    for i = 1:numel(kkf)
        acc(:,i) = acc(:,i) + abs(G(mod(kkf(i), ns)+1, :).').^2;
    end
end
acc = acc/sum(acc(:));
q = sort(acc(:), 'descend');
cumq = cumsum(q)/sum(q);
fprintf('--- activity on the 17x25 grid (Q = 425)\n');
for e = [0.90 0.95 0.99 0.999]
    n = find(cumq >= e, 1);
    fprintf('    cells needed for %.3f of the energy : %d  (%.1f%% of Q)\n', ...
        e, n, 100*n/numel(acc));
end
for thr = [1e-4 1e-3 1e-2 1e-1]
    n = sum(acc(:) > thr*max(acc(:)));
    fprintf('    cells above %8.1e of the peak       : %d  (%.1f%% of Q)\n', ...
        thr, n, 100*n/numel(acc));
end
fprintf('\n=== done ===\n');
end

function ch = mkchan(C, fd, seed)
ch = comm.RayleighChannel('SampleRate', C.Fs, ...
    'PathDelays', C.path_delay_ns*1e-9, ...
    'AveragePathGains', C.path_power_db, ...
    'NormalizePathGains', true, ...
    'MaximumDopplerShift', fd, ...
    'DopplerSpectrum', doppler('Jakes'), ...
    'PathGainsOutputPort', true, ...
    'RandomStream','mt19937ar with seed','Seed',seed);
end
