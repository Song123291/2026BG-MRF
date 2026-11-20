function ep5_diag8()
% EP5_DIAG8 -- locate the MECHANISM of the closure residual (B9 / K+-8 design).
%
% What diag7 established:
%   (i)  the TI control is machine-precision exact at the same candidate size
%        -> the A/h construction is internally consistent;
%   (ii) the residual VECTORS for K=+-8 and K=+-12 are identical -> adding
%        candidate Doppler bins 9..12 changes the observation by nothing;
%   (iii) diag7's T3 ("100% explained by the tail columns") was VACUOUS:
%        1600 columns vs 128 rows => every vector lies in the span.
%
% Here the model is rewritten in the TIME domain, where it is transparent:
%   ghat_l[n]      = sum_k h[k,l] exp(j2*pi*k*n/ns)        (= pg*coeff exactly)
%   y_model_K[n]    = sum_l ghat_l^{(K)}[n] x[n-l]
%   err_K[n]        = y_phys[n] - y_model_K[n]
% Since RX is linear and ep5_dict builds A from the SAME basis functions,
%   RX(err_K)(obs)  ==  Y(obs) - A_K*h_K        (cross-check, exact).
% The omitted Doppler content is then split into frequency pieces
%   (8,12], (12,40], (40,inf) and each piece is measured in the time domain
% AND after the receiver projection, which shows directly which part of the
% omission is observable at all.
%
% 2026-10-29
here = fileparts(mfilename('fullpath'));
addpath(fullfile(here, '..', 'src'));
C = ep5_config(); N = C.N; M = C.M; ns = C.ns; cp = C.cp; sym = N + cp;
c0 = floor(M/2);
Xdd = ep5_pilot_band(C, C.pilot_seed, 9);
tx  = ep5_otfs_tx(Xdd, C);
cols = (c0-4) + (0:8);
oi = ep5_pick_obs(C, 128, 'random', C.obs_seed, cols);
seed = C.dev_chan_seeds(1);

% ---------------------------------------------------------------- TI control
chTI = mkchan(C, 0, seed);
[yTI, pgTI] = chTI(tx);
coeffTI = info(chTI).ChannelFilterCoefficients;
errTI = timeerr(C, yTI, pgTI, coeffTI, tx, 0);
fprintf('=== TI control (fd=0), time-domain model, full k grid\n');
fprintf('    mean|err|^2 = %.4e   (validates the time-domain path)\n', mean(abs(errTI).^2));

% --------------------------------------------------------------------- LTV
ch = mkchan(C, C.fd, seed);
[y, pg] = ch(tx);
coeff = info(ch).ChannelFilterCoefficients;
nf = size(coeff, 2);
fprintf('\n=== LTV channel: numel(y)=%d  filter taps nf=%d  mean|y|^2=%.6f\n', ...
    numel(y), nf, mean(abs(y).^2));

G  = fft(pg*coeff, [], 1);          % ns x nf, exact frame DFT (unnormalised)
xd = cell(nf,1);
for l = 0:nf-1
    if l == 0, xd{1} = tx; else, xd{l+1} = [zeros(l,1); tx(1:end-l)]; end
end
ymodel = @(mask) local_model(G, mask, xd, nf, ns);

maskFull = true(ns,1);
yFull = ymodel(maskFull);
errFull = y - yFull;
fprintf('    full-k time-domain model: mean|err|^2 = %.4e   rel = %.4e\n', ...
    mean(abs(errFull).^2), mean(abs(errFull).^2)/mean(abs(y).^2));

% ------------------------------------------------- per-K error accounting
Y = ep5_otfs_rx(y, C); yo = Y(oi);
Ks = [3 4 6 8 10 12 16 20 40 60];
fprintf('\n  K    Q   mean|e|^2(time)    rel      mean|e|^2(DD obs)  ||DD-RX||/||DD||  CPfrac  sym1frac\n');
for K = Ks
    kl   = -K:K;
    mask = false(ns,1);
    mask(mod(kl, ns)+1) = true;
    e  = y - ymodel(mask);
    A  = ep5_dict(C, tx, kl, 0:24, oi);
    hK = ep5_truth(pg, coeff, kl, ns);
    eDD = yo - A*hK(:);
    eRX = ep5_otfs_rx(e, C); eRX = eRX(oi);
    er = reshape(e, sym, M);
    fprintf('%3d %5d   %.4e   %.4e   %.4e      %.3e      %.4f   %.4f\n', ...
        K, size(A,2), mean(abs(e).^2), mean(abs(e).^2)/mean(abs(y).^2), ...
        mean(abs(eDD).^2), norm(eDD-eRX)/max(norm(eDD),realmin), ...
        sum(abs(er(1:cp,:)).^2,'all')/sum(abs(er).^2,'all'), ...
        sum(abs(er(:,1)).^2)/sum(abs(er).^2,'all'));
end

% --------------------------------------- which part of the omission shows up
fprintf('\n=== omitted-Doppler pieces (time domain vs receiver projection)\n');
edges = {8, 12, 40, 60};
pname = {'(8,12]', '(12,40]', '(40,60]', '(60,inf)'};
for p = 1:numel(edges)-1
    ka = edges{p}; kb = edges{p+1};
    mA = false(ns,1); mA(mod(-ka:ka, ns)+1) = true;
    mB = false(ns,1); mB(mod(-kb:kb, ns)+1) = true;
    piece = ymodel(mB) - ymodel(mA);
    obs   = ep5_otfs_rx(piece, C); obs = obs(oi);
    fprintf('    k in %-9s : time power %.4e   observed power %.4e   observable frac %.4f\n', ...
        pname{p}, mean(abs(piece).^2), mean(abs(obs).^2), ...
        mean(abs(obs).^2)/max(mean(abs(piece).^2), realmin));
end
% the residual actually observed at K=8, decomposed
m8 = false(ns,1); m8(mod(-8:8, ns)+1) = true;
e8 = y - ymodel(m8);
fprintf('    observed residual at K=8: mean|e|^2 = %.4e\n', mean(abs(e8).^2));
fprintf('    (sum of piece observed powers above should match)\n');

fprintf('\n=== done ===\n');
end

% =======================================================================
function y = local_model(G, mask, xd, nf, ns)
g = ifft(G .* mask, [], 1);            % truncated per-lag gain sequences
y = complex(zeros(ns,1));
for l = 0:nf-1
    y = y + g(:,l+1).*xd{l+1};
end
end

function e = timeerr(C, y, pg, coeff, tx, K)
nf = size(coeff,2);
g = pg*coeff;
y_mod = complex(zeros(numel(y),1));
x = tx;
for l = 0:nf-1
    if l == 0, d = x; else, d = [zeros(l,1); x(1:end-l)]; end
    y_mod = y_mod + g(:,l+1).*d;
end
e = y - y_mod;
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
