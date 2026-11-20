function ep5_diag3()
% EP5_DIAG3 -- decisive measurements for the physical (lag, Doppler) model.
%
%  (1) Jakes line structure of the path gains (Doppler axis support)
%  (2) FIR tap profiles of the 9 EVA paths (lag axis support)
%  (3) structure of the truth h[k,l] on the candidate grid
%  (4) MODEL CLOSURE: residual  y_clean - A*h  against the pre-registered
%      threshold (omission power <= 10% of the 30 dB noise power = 1e-4)
%      for several candidate lag/Doppler truncations
%  (5) conditioning of the dictionary A for several observation designs
%
% 2026-10-29
here = fileparts(mfilename('fullpath'));
addpath(fullfile(here, '..', 'src'));
C = ep5_config(); N = C.N; M = C.M; ns = C.ns;
nPath = numel(C.path_delay_ns);

fprintf('=== frame ns=%d  frame_s=%.6f  dnu_bin=%.4f Hz  fd=%.4f Hz  fd_bins=%.4f\n', ...
    ns, C.frame_s, C.dnu_bin, C.fd, C.fd_bins);
fprintf('=== closure threshold: mean|e|^2 <= %.3e (10%% of sigma2 at 30 dB)\n', ...
    C.closure_abs_thresh);

Xdd = ep5_pilot(C, C.pilot_seed);
tx  = ep5_otfs_tx(Xdd, C);

chan = comm.RayleighChannel('SampleRate', C.Fs, ...
    'PathDelays', C.path_delay_ns*1e-9, 'AveragePathGains', C.path_power_db, ...
    'NormalizePathGains', true, 'MaximumDopplerShift', C.fd, ...
    'DopplerSpectrum', doppler('Jakes'), 'PathGainsOutputPort', true, ...
    'RandomStream','mt19937ar with seed','Seed', C.dev_chan_seeds(1));
[yPhys, pg] = chan(tx);
coeff = info(chan).ChannelFilterCoefficients;
nf = size(coeff, 2);

% ===================================================================== (1)
fprintf('\n=== (1) Jakes Doppler structure of the path gains (frame DFT) ===\n');
for il = 1:nPath
    P = fft(pg(:,il))/ns;
    e = abs(P).^2;
    tot = sum(e);
    for kk = [3 4 6]
        idx = [1:kk, ns-kk+1:ns];
        fprintf('    path %d: energy inside |k|<=%d : %.10f  (outside %.3e)\n', ...
            il, kk, sum(e(idx))/tot, 1-sum(e(idx))/tot);
    end
end
Pall = fft(pg, [], 1)/ns;
eall = sum(abs(Pall).^2, 2);
[~, ordk] = sort(eall, 'descend');
cumk = cumsum(eall(ordk))/sum(eall);
fprintf('  all paths: bins holding 90/99/99.9/99.99%% of the gain energy: %d / %d / %d / %d\n', ...
    find(cumk>=0.90,1), find(cumk>=0.99,1), find(cumk>=0.999,1), find(cumk>=0.9999,1));
fprintf('  top 12 gain-DFT bins (bin index -> centered k, energy):\n');
for t = 1:12
    b = ordk(t); kc = b-1; if kc > ns/2, kc = kc-ns; end
    fprintf('     bin %5d (k=%+5d)  E=%.6e\n', b, kc, eall(b));
end

% ===================================================================== (2)
fprintf('\n=== (2) FIR tap profiles (lag axis) ===\n');
fprintf('  path: %s\n', sprintf('%8s', 0:24));
for il = 1:nPath
    fprintf('   p%-2d : %s\n', il, sprintf('%8.4f', abs(coeff(il,:))));
end
lagE = sum(abs(coeff).^2, 1);
fprintf('  total FIR energy per lag: %s\n', sprintf('%8.4f', lagE));
fprintf('  energy in lags 0:6 = %.4f | 7:17 = %.4f | 18:24 = %.4f\n', ...
    sum(lagE(1:7)), sum(lagE(8:18)), sum(lagE(19:25)));

% ===================================================================== (3)
fprintf('\n=== (3) truth structure on the candidate grid ===\n');
k_wide = -8:8;
h_wide = ep5_truth(pg, coeff, k_wide, ns);
e_wide = abs(h_wide(:)).^2;
ee = sort(e_wide, 'descend'); cum = cumsum(ee)/sum(ee);
fprintf('  grid K=%d bins x L=%d lags, Q=%d\n', numel(k_wide), nf, numel(h_wide));
fprintf('  cells holding 50/90/99/99.9%% of the truth energy: %d / %d / %d / %d\n', ...
    find(cum>=0.5,1), find(cum>=0.9,1), find(cum>=0.99,1), find(cum>=0.999,1));
thr = 1e-3*max(e_wide);
fprintf('  cells above -30 dB of the peak: %d (activity %.3f)\n', ...
    sum(e_wide>thr), sum(e_wide>thr)/numel(e_wide));
fprintf('  per-k energy (K=-8:8): %s\n', sprintf('%9.3e', sum(abs(h_wide).^2,2)));
fprintf('  per-l energy (l=0:24): %s\n', sprintf('%9.3e', sum(abs(h_wide).^2,1)));

% ===================================================================== (4)
fprintf('\n=== (4) MODEL CLOSURE (residual of y_clean - A*h) ===\n');
rs = RandStream('mt19937ar','Seed',C.dev_noise_base+1);
obsIndex = pick_obs(C, 128, 'grid128', C.obs_seed);
Ydd = ep5_otfs_rx(yPhys, C);
yobs = Ydd(obsIndex);
cases = { 'L=0:24 K=-4:4 (full)',   0:24, -4:4; ...
          'L=0:24 K=-3:3',          0:24, -3:3; ...
          'L=0:24 K=-6:6',          0:24, -6:6; ...
          'L=0:17 K=-4:4',          0:17, -4:4; ...
          'L=0:13 K=-4:4 (prior pkg)', 0:13, -4:4; ...
          'L=7:17 K=-4:4',          7:17, -4:4 };
for c = 1:size(cases,1)
    tag = cases{c,1}; l_list = cases{c,2}; k_list = cases{c,3};
    A = ep5_dict(C, tx, k_list, l_list, obsIndex);
    h = ep5_truth(pg, coeff, k_list, ns);
    hh = h(:, l_list+1);
    hh = hh(:);
    e = yobs - A*hh;
    powE = mean(abs(e).^2);
    sigPow = mean(abs(yobs).^2);
    fprintf('  %-26s Q=%4d  mean|e|^2=%.4e  mean|y|^2=%.4e  resid/obs=%.3e  thresh %s\n', ...
        tag, numel(hh), powE, sigPow, powE/max(sigPow,eps), ...
        ternary(powE <= C.closure_abs_thresh, 'PASS', 'FAIL'));
end

% ===================================================================== (5)
fprintf('\n=== (5) dictionary conditioning for observation designs ===\n');
l_list = 0:24; k_list = -4:4;
designs = { 'grid128', 128; 'r32c4', 128; 'r64c2', 128; 'r16c8', 128 };
for d = 1:size(designs,1)
    nm = designs{d,1}; P = designs{d,2};
    oi = pick_obs(C, P, nm, C.obs_seed);
    A = ep5_dict(C, tx, k_list, l_list, oi);
    s = svd(A, 'econ');
    G = abs(A'*A); G(1:size(G,1)+1:end) = 0;
    coh = max(G(:))/max(s(1)^2,eps);
    fprintf('  %-8s P=%3d  sv[1]=%.4e sv[end]=%.4e  cond=%.3e  max coherence=%.3e\n', ...
        nm, P, s(1), s(end), s(1)/max(s(end),eps), coh);
    fprintf('            sv: %s\n', sprintf('%.3e ', s(1:min(8,numel(s)))));
end

fprintf('\n=== done ===\n');
end

% =======================================================================
function idx = pick_obs(C, P, design, seed)
% Observation cells in the N x M DD grid (fixed, channel independent).
rs = RandStream('mt19937ar','Seed',seed);
switch design
    case 'grid128'
        lin = randperm(rs, C.N*C.M, P);
    case 'r32c4'
        rows = randperm(rs, C.N,32); cols = randperm(rs, C.M,4);
        lin = reshape(rows,32,1) + C.N*(reshape(cols,1,4)-1);
        lin = lin(:); lin = lin(1:P);
    case 'r64c2'
        rows = randperm(rs, C.N,64); cols = randperm(rs, C.M,2);
        lin = reshape(rows,64,1) + C.N*(reshape(cols,1,2)-1);
        lin = lin(:); lin = lin(1:P);
    case 'r16c8'
        rows = randperm(rs, C.N,16); cols = randperm(rs, C.M,8);
        lin = reshape(rows,16,1) + C.N*(reshape(cols,1,8)-1);
        lin = lin(:); lin = lin(1:P);
    otherwise
        error('unknown design');
end
[idx1, idx2] = ind2sub([C.N C.M], lin(:));
idx = sub2ind([C.N C.M], idx1, idx2);
end

function s = ternary(c, a, b)
if c, s = a; else, s = b; end
end
