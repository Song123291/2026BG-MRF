function ep5_sweep_kfine()
% EP5_SWEEP_KFINE -- resolve the non-monotone closure residual around K=100..320.
%
% Same exact omission definition as scripts/ep5_sweep_fast.m, but with a
% finer K grid and more channel realisations, so that the K choice is
% backed by a plateau rather than a single lucky K.
%
% Output: results/sweep_kfine.csv
%
% 2026-10-28
here = fileparts(mfilename('fullpath'));
addpath(fullfile(here, '..', 'src'));
C = ep5_config();
outdir = fullfile(here, '..', 'results');
if ~exist(outdir, 'dir'), mkdir(outdir); end
diary(fullfile(outdir, 'sweep_kfine.log')); diary on;
cleanup = onCleanup(@() diary('off'));

pilot_a0 = 50; pilot_a1 = 77; pilot_m0 = 28; pilot_m1 = 50;
rsP = RandStream('mt19937ar','Seed',C.pilot_seed);
Xdd = complex(zeros(C.N, C.M));
ph = randi(rsP, [0 3], (pilot_a1-pilot_a0+1), (pilot_m1-pilot_m0+1));
Xdd(pilot_a0:pilot_a1, pilot_m0:pilot_m1) = exp(1i*(pi/4 + pi/2*ph));

seeds = C.dev_chan_seeds(1:16); nseeds = numel(seeds);
blocks = { [50 77 30 52], [54 73 38 56] };
Krange = [100 112 128 144 160 176 192 208 224 240 256 288 320 384 448];

obsIdx = cell(1, numel(blocks));
for bb = 1:numel(blocks)
    B = blocks{bb};
    [oa, om] = ndgrid(B(1):B(2), B(3):B(4));
    obsIdx{bb} = sub2ind([C.N C.M], oa(:), om(:));
end

rows = [];
for ii = 1:nseeds
    L = ep5_link(C, Xdd, seeds(ii));
    allh = L.allh; ns = L.ns; nl = L.nl; tx = L.tx;
    ks = mod((0:ns-1)' + ns/2, ns) - ns/2;
    aTot = abs(allh).^2; totE = sum(aTot(:));
    for kk = 1:numel(Krange)
        K = Krange(kk);
        keepk = abs(ks) <= K;
        allh_comp = allh; allh_comp(keepk, :) = 0;
        g_omit = ifft(allh_comp*ns, [], 1);
        y_omit = complex(zeros(ns,1));
        for il = 1:nl
            lag = il-1;
            y_omit(lag+1:end) = y_omit(lag+1:end) + g_omit(lag+1:end,il).*tx(1:end-lag);
        end
        Yomit = ep5_otfs_rx(y_omit, C);
        keptE = 1 - sum(abs(allh_comp(:)).^2)/totE;
        for bb = 1:numel(blocks)
            oi = obsIdx{bb};
            e = Yomit(oi); yc = L.Ydd(oi);
            ep = mean(abs(e).^2);
            rows = [rows; blocks{bb}(1), blocks{bb}(2), blocks{bb}(3), blocks{bb}(4), ...
                    numel(oi), K, norm(e)/norm(yc), ep, ep/C.sigma2_30dB, ...
                    mean(abs(yc).^2), keptE, seeds(ii)];
        end
    end
    fprintf('--- seed %d done ---\n', seeds(ii));
end
T = array2table(rows, 'VariableNames', ...
    {'a0','a1','m0','m1','P','K','rel_resid','e_power','e_over_noise30', ...
     'y_power','kept_energy_fraction','seed'});
writetable(T, fullfile(outdir, 'sweep_kfine.csv'));

fprintf('\n=== worst-case over %d channels x %d blocks ===\n', nseeds, numel(blocks));
fprintf('%8s %12s %12s %12s %12s %10s\n','K','min','median','max','max/noise30','n<=1e-4');
for kk = 1:numel(Krange)
    K = Krange(kk);
    v = rows(rows(:,6)==K, 8);
    fprintf('%8d %12.4e %12.4e %12.4e %12.4e %6d/%d\n', K, min(v), median(v), max(v), ...
        max(v)/C.sigma2_30dB, sum(v<=1e-4), numel(v));
end
diary off;
end
