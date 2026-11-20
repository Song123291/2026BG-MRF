function ep5_dbg2()
% Locate the channel's frame-FFT energy (allh) and verify the masked-FFT
% reconstruction identity.
here = fileparts(mfilename('fullpath'));
addpath(fullfile(here, '..', 'src'));
C = ep5_config();
pilot_a0 = 50; pilot_a1 = 77; pilot_m0 = 28; pilot_m1 = 50;
rsP = RandStream('mt19937ar','Seed',C.pilot_seed);
Xdd = complex(zeros(C.N, C.M));
ph = randi(rsP, [0 3], (pilot_a1-pilot_a0+1), (pilot_m1-pilot_m0+1));
Xdd(pilot_a0:pilot_a1, pilot_m0:pilot_m1) = exp(1i*(pi/4 + pi/2*ph));

L = ep5_link(C, Xdd, C.dev_chan_seeds(1));
ns = L.ns;
fprintf('ns=%d nl=%d\n', ns, L.nl);

rowE = sum(abs(L.allh).^2, 2);        % ns x 1
[mx, imx] = max(rowE);
fprintf('allh row energy: max %.4e at fft index %d (0-based)\n', mx, imx-1);
fprintf('signed freq of that index = %d\n', imx-1 - ns*(imx-1 > ns/2));
fprintf('row energy around it (idx-6..idx+6): %s\n', sprintf('%.3e ', rowE(imx-6:imx+6)));
fprintf('row energy at idx 0..9: %s\n', sprintf('%.3e ', rowE(1:10)));
fprintf('row energy at idx ns/2-4..ns/2+4: %s\n', sprintf('%.3e ', rowE(ns/2-4:ns/2+4)));
fprintf('total row energy %.6e ; in idx 0..20 %.6e (%.6f%%)\n', ...
    sum(rowE), sum(rowE(1:21)), 100*sum(rowE(1:21))/sum(rowE));

% identity check: ifft(fft(x)) == x
g = L.g; allh = L.allh;
g_back = ifft(allh*ns, [], 1);
fprintf('masked-FFT identity: max|g - ifft(allh*ns)| = %.3e\n', max(abs(g(:)-g_back(:))));
% lag profile
ap = mean(abs(allh).^2, 1);
fprintf('per-lag mean |allh|^2: %s\n', sprintf('%.3e ', ap));
% how much energy sits in the +/-6 bin neighbourhood of the true peak
k_signed = mod((0:ns-1)' + ns/2, ns) - ns/2;
fprintf('signed k of fft index 0 = %d ; index ns/2 = %d\n', k_signed(1), k_signed(ns/2+1));
for K = [3 6 13]
    keep = abs(k_signed) <= K;
    fprintf('K=%3d -> %d kept bins; kept energy fraction %.8f\n', ...
        K, sum(keep), sum(rowE(keep))/sum(rowE));
end
end
