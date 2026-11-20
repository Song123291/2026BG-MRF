function ep5_sweep_fast()
% EP5_SWEEP_FAST -- fast model-closure sweep.
%
% The physical link is built ONCE per channel realisation; every (K, lag,
% observation-block) combination is then evaluated from the cached
% g / allh / tx.  This is the same residual definition as
% scripts/ep5_diag_basis.m (exact omission, no approximation):
%
%   allh_comp = allh with the retained bins zeroed
%   g_omit    = ifft(allh_comp*ns)
%   y_omit    = sum_lag g_omit[n,lag] * x[n-lag]
%   e         = RX(y_omit)[obs]
%   y_clean   = RX(y_phys)[obs]
%
% Output: results/sweep_fast.csv
%
% 2026-10-28
here = fileparts(mfilename('fullpath'));
addpath(fullfile(here, '..', 'src'));
C = ep5_config();
outdir = fullfile(here, '..', 'results');
if ~exist(outdir, 'dir'), mkdir(outdir); end
diary(fullfile(outdir, 'sweep_fast.log')); diary on;
cleanup = onCleanup(@() diary('off'));

fprintf('=== ep5_sweep_fast ===\n');
pilot_a0 = 50; pilot_a1 = 77; pilot_m0 = 28; pilot_m1 = 50;
rsP = RandStream('mt19937ar','Seed',C.pilot_seed);
Xdd = complex(zeros(C.N, C.M));
ph = randi(rsP, [0 3], (pilot_a1-pilot_a0+1), (pilot_m1-pilot_m0+1));
Xdd(pilot_a0:pilot_a1, pilot_m0:pilot_m1) = exp(1i*(pi/4 + pi/2*ph));
seeds = C.dev_chan_seeds(1:8); nseeds = numel(seeds);

blocks = { [50 77 30 52], [50 77 34 58], [51 76 36 57], ...
           [54 73 38 56], [58 69 42 55] };
Krange = [3 6 10 16 24 40 64 100 160 256 400 640 1024];
LM = 24;   % full FIR support -> lag axis is NOT truncated

% pre-compute observation indices
obsIdx = cell(1, numel(blocks));
for bb = 1:numel(blocks)
    B = blocks{bb};
    [oa, om] = ndgrid(B(1):B(2), B(3):B(4));
    obsIdx{bb} = sub2ind([C.N C.M], oa(:), om(:));
end

fprintf('\n%-16s %-6s %-6s %-11s %-11s %-11s %-11s %-10s\n', ...
    'block(a0,a1,m0,m1)','K','P','relresid','e_power','e/noise30','y_power','keptE');
rows = [];
for ii = 1:nseeds
    L = ep5_link(C, Xdd, seeds(ii));
    allh = L.allh; ns = L.ns; nl = L.nl; tx = L.tx;
    ks = ep5_signed_k(ns);
    aTot = abs(allh).^2;
    totE = sum(aTot(:));
    for kk = 1:numel(Krange)
        K = Krange(kk);
        keepk = abs(ks) <= K;
        allh_comp = allh; allh_comp(keepk, :) = 0;
        g_omit = ifft(allh_comp*ns, [], 1);
        y_omit = complex(zeros(ns,1));
        for il = 1:nl
            lag = il-1;
            if lag < ns
                y_omit(lag+1:end) = y_omit(lag+1:end) + g_omit(lag+1:end,il).*tx(1:end-lag);
            end
        end
        Yomit = ep5_otfs_rx(y_omit, C);
        a_o = abs(allh_comp); eOmit = sum(a_o(:).^2);
        keptE = 1 - eOmit/totE;
        for bb = 1:numel(blocks)
            oi = obsIdx{bb};
            e = Yomit(oi);
            yc = L.Ydd(oi);
            rr = norm(e)/max(norm(yc),eps);
            ep = mean(abs(e).^2);
            yp = mean(abs(yc).^2);
            fprintf('%-16s %-6d %-6d %-11.4e %-11.4e %-11.4e %-11.4e %-10.6f\n', ...
                sprintf('%d,%d,%d,%d',blocks{bb}(1),blocks{bb}(2),blocks{bb}(3),blocks{bb}(4)), ...
                K, numel(oi), rr, ep, ep/C.sigma2_30dB, yp, keptE);
            rows = [rows; blocks{bb}(1), blocks{bb}(2), blocks{bb}(3), blocks{bb}(4), ...
                    numel(oi), K, rr, ep, ep/C.sigma2_30dB, yp, keptE, seeds(ii)];
        end
    end
    % k-profile of the frame-FFT row energy (leakage law diagnostic)
    if ii == 1
        rowE = sum(aTot, 2);
        fprintf('\nframe-FFT row energy, signed k = -12..12:\n');
        idx = mod((0:ns-1)' + ns/2, ns) - ns/2;
        fprintf('  ');
        for kk2 = -12:12
            j = find(idx == kk2, 1);
            fprintf('%8.2e', rowE(j)/max(rowE));
        end
        fprintf('\n  tail (|k|>12) fraction of total: %.4e\n', ...
            sum(rowE(abs(idx)>12))/sum(rowE));
        fprintf('\n');
    end
    fprintf('--- seed %d done ---\n', seeds(ii));
end
T = array2table(rows, 'VariableNames', ...
    {'a0','a1','m0','m1','P','K','rel_resid','e_power','e_over_noise30', ...
     'y_power','kept_energy_fraction','seed'});
writetable(T, fullfile(outdir, 'sweep_fast.csv'));
diary off;
end

% ================================================================ helper ===
function ks = ep5_signed_k(ns)
ks = mod((0:ns-1)' + ns/2, ns) - ns/2;
end
