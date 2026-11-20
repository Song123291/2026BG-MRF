function ep5_diag_omission()
% EP5_DIAG_OMISSION -- why is the observed-cell residual flat over K in
% [160,224] and [288,320]?
%
% For each K we form the exact omitted channel (allh with |k|>K zeroed),
% its time-domain image y_omit, and the observed-cell residual e.
% We also measure the energy of the band that changes between consecutive K
% values, so the "does e have to move?" question is answered numerically.
%
% Also: the lag-energy profile (how much of the channel energy sits in the
% fractional-delay FIR taps) -- needed to choose the lag-axis length.
%
% 2026-10-28
here = fileparts(mfilename('fullpath'));
addpath(fullfile(here, '..', 'src'));
C = ep5_config();
outdir = fullfile(here, '..', 'results');
if ~exist(outdir, 'dir'), mkdir(outdir); end

pilot_a0 = 50; pilot_a1 = 77; pilot_m0 = 28; pilot_m1 = 50;
rsP = RandStream('mt19937ar','Seed',C.pilot_seed);
Xdd = complex(zeros(C.N, C.M));
ph = randi(rsP, [0 3], (pilot_a1-pilot_a0+1), (pilot_m1-pilot_m0+1));
Xdd(pilot_a0:pilot_a1, pilot_m0:pilot_m1) = exp(1i*(pi/4 + pi/2*ph));

seed = C.dev_chan_seeds(1);
L = ep5_link(C, Xdd, seed);
allh = L.allh; ns = L.ns; nl = L.nl; tx = L.tx;
ks = mod((0:ns-1)' + ns/2, ns) - ns/2;
totE = sum(abs(allh(:)).^2);

B = [50 77 30 52];
[oa, om] = ndgrid(B(1):B(2), B(3):B(4));
oi = sub2ind([C.N C.M], oa(:), om(:));

fprintf('\n=== seed %d ===\n', seed);
fprintf('lag-energy profile (fraction of total channel energy per FIR tap):\n');
lagE = sum(abs(allh).^2, 1);
for il = 1:nl
    fprintf('   lag %2d : %.6e\n', il-1, lagE(il)/totE);
end
fprintf('   cumulative lag 0..%d : %.10f\n', 12, sum(lagE(1:13))/totE);

Krange = [128 144 160 176 192 208 224 240 256 288 320 384 448];
prevY = [];
fprintf('\n%6s %14s %14s %14s %14s %14s\n', ...
    'K','omitE/E','||y_omit||^2','e_power','||y_omit-y_prev||^2','rel band E');
prevB = [];
for kk = 1:numel(Krange)
    K = Krange(kk);
    keepk = abs(ks) <= K;
    allh_comp = allh; allh_comp(keepk,:) = 0;
    g_omit = ifft(allh_comp*ns, [], 1);
    y_omit = complex(zeros(ns,1));
    for il = 1:nl
        lag = il-1;
        y_omit(lag+1:end) = y_omit(lag+1:end) + g_omit(lag+1:end,il).*tx(1:end-lag);
    end
    Yomit = ep5_otfs_rx(y_omit, C);
    e = Yomit(oi);
    if isempty(prevY)
        d = NaN; bandE = NaN;
    else
        d = sum(abs(y_omit - prevY).^2);
        bandE = (sum(abs(allh(~keepk,:)).^2) - prevB)/totE;
    end
    fprintf('%6d %14.6e %14.6e %14.6e %14.6e %14.6e\n', K, ...
        sum(abs(allh_comp(:)).^2)/totE, sum(abs(y_omit).^2), mean(abs(e).^2), d, bandE);
    prevY = y_omit; prevB = sum(abs(allh(~keepk,:)).^2);
end
end
