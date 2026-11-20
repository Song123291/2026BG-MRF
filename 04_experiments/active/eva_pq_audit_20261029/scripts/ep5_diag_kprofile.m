function ep5_diag_kprofile()
% EP5_DIAG_KPROFILE -- direct measurement of the frame-FFT energy profile
% of the LTV path gains, and of the omitted-energy fraction vs K.
%
% This decides whether the (k,lag) dictionary truncates a 1/K^2 leakage
% tail (model is sound) or whether allh has structure that makes the
% sweep statistics degenerate.
%
% 2026-10-28
here = fileparts(mfilename('fullpath'));
addpath(fullfile(here, '..', 'src'));
C = ep5_config();

pilot_a0 = 50; pilot_a1 = 77; pilot_m0 = 28; pilot_m1 = 50;
rsP = RandStream('mt19937ar','Seed',C.pilot_seed);
Xdd = complex(zeros(C.N, C.M));
ph = randi(rsP, [0 3], (pilot_a1-pilot_a0+1), (pilot_m1-pilot_m0+1));
Xdd(pilot_a0:pilot_a1, pilot_m0:pilot_m1) = exp(1i*(pi/4 + pi/2*ph));

seeds = C.dev_chan_seeds(1:3);
for ii = 1:numel(seeds)
    L = ep5_link(C, Xdd, seeds(ii));
    allh = L.allh; ns = L.ns; nl = L.nl;
    ks = mod((0:ns-1)' + ns/2, ns) - ns/2;
    rowE = sum(abs(allh).^2, 2);
    totE = sum(rowE);

    fprintf('\n=== seed %d ===\n', seeds(ii));
    fprintf('ns=%d  nl=%d  totalE=%.8e  mean rowE=%.8e\n', ns, nl, totE, totE/ns);
    fprintf('rows with EXACTLY zero energy: %d / %d\n', sum(rowE==0), ns);
    fprintf('pathGains energy check: sum_n|p|^2 = %.8e ; allh-derived = %.8e\n', ...
        sum(sum(abs(L.pathGains).^2))/ns, totE);
    fprintf('\n  omitted tail energy fraction vs K:\n');
    for K = [1 2 3 5 10 20 40 80 160 320 640 1280]
        fprintf('     K=%6d   tail/E = %.6e\n', K, sum(rowE(abs(ks)>K))/totE);
    end
    fprintf('\n  rowE at selected signed k (rel to total):\n');
    for kk = [0 1 2 3 4 6 10 20 50 100 160 200 400 800]
        j = find(ks == kk, 1);
        if isempty(j), continue; end
        fprintf('     k=%6d   rowE=%.6e   rel=%.6e\n', kk, rowE(j), rowE(j)/totE);
    end
    % direct check: are the "far" rows exactly zero?
    for K0 = [40 160]
        m = abs(ks) > K0;
        fprintf('     rows |k|%d: min|rowE|=%.6e  max|rowE|=%.6e  exactly zero: %d/%d\n', ...
            K0, min(rowE(m)), max(rowE(m)), sum(rowE(m)==0), sum(m));
    end
end
end
