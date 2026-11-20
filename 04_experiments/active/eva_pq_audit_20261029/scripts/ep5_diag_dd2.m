function ep5_diag_dd2()
% EP5_DIAG_DD2 -- compact facts about the DD response.
%   (1) full dim-1 (a) energy profile and its tail weight beyond +-K
%   (2) full dim-2 (m) support
%   (3) the FIR tap centroids (explains the delay offset)
%   (4) the energy-weighted Doppler centroid per delay tap
here = fileparts(mfilename('fullpath'));
addpath(fullfile(here, '..', 'src'));
C = ep5_config();
N = C.N; M = C.M;
a0 = 20; m0 = 128;
X = complex(zeros(N,M)); X(a0,m0) = 1;
L = ep5_link(C, X, 261029001);
Y = L.Ydd;
pA = sum(abs(Y).^2,2); pM = sum(abs(Y).^2,1);
tot = sum(pA);
fprintf('\n--- dim-1 (a) profile: total %.6e, peak a=%d ---\n', tot, find(pA==max(pA),1));
for K = [1 2 3 4 6 8 12 16 24 32 48 64]
    ia = mod((0:N-1)'-a0+1, N)+1;      % a index -> k = a-a0
    k = mod(ia-1,N) - mod(a0-1,N);
    sel = abs(k) <= K;
    fprintf('  |k|<=%2d : %.4f%% of energy ;  outside: %.4f%%\n', K, ...
        100*sum(pA(sel))/tot, 100*sum(pA(~sel))/tot);
end
fprintf('\n--- dim-2 (m) profile: nonzero columns and their energy ---\n');
nz = find(pM > 1e-9*max(pM));
fprintf('  support m = %d..%d (rel. to m0=%d: d = %d..%d), %d columns\n', ...
    nz(1), nz(end), m0, nz(1)-m0, nz(end)-m0, numel(nz));
for m = nz(1):min(nz(end), nz(1)+20)
    fprintf('   m=%3d (d=%+3d): %.6e\n', m, m-m0, pM(m));
end
fprintf('\n--- FIR tap centroids (effective delay per path, samples) ---\n');
co = L.coeff;
for ip = 1:size(co,1)
    p = abs(co(ip,:)).^2;
    cen = sum((0:numel(p)-1).*p)/sum(p);
    fprintf('   path %d: nominal delay %8.3f ns, centroid %7.3f samples, taps>0: %d\n', ...
        ip, C.path_delay_ns(ip), cen, sum(p>1e-12));
end
fprintf('\n--- energy-weighted Doppler centroid per delay row of the response ---\n');
for d = 0:12
    row = Y(:, mod(m0+d-1,M)+1);
    p = abs(row).^2;
    kk = mod((0:N-1)' - a0 + 1, N);
    fprintf('   d=%2d: |Y|^2=%.4e  energy centroid k=%+6.3f\n', d, sum(p), sum(kk.*p)/max(sum(p),eps));
end
end
