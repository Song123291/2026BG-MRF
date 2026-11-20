function ep5_diag10()
% EP5_DIAG10 -- complete accounting of the observable residual at K=+-8.
%
% diag8 established:
%   * the physical model is EXACT with the full fine-Doppler grid
%     (mean|err|^2 = 1.0e-32): h, the basis and the receiver are correct;
%   * the receiver projection annihilates the omitted fine-Doppler content
%     k in (8,12], (12,40], (40,60] to machine zero (observed power ~1e-33);
%   * therefore the DD-domain residual is constant for every K >= 8.
%
% Where does the surviving residual come from?  The receiver's Doppler axis is
% a 256-point DFT over the frame, i.e. the fine-Doppler axis (98.69 Hz bins)
% FOLDED MODULO 256 bins (25.26 kHz).  Content whose fine index is congruent
% to +-4 (mod 256) lands back inside the observed Doppler band (+-4 bins =
% +-395 Hz).  This script splits the whole signed fine index range into
% ranges and reports the time power and the OBSERVED power of each, so the
% residual is fully attributed.  The accounting must close:
%   sum of observed powers of the omitted ranges == observed power of e8.
%
% 2026-10-29
here = fileparts(mfilename('fullpath'));
addpath(fullfile(here, '..', 'src'));
C = ep5_config(); N = C.N; M = C.M; ns = C.ns; cp = C.cp;
c0 = floor(M/2);
Xdd = ep5_pilot_band(C, C.pilot_seed, 9);
tx  = ep5_otfs_tx(Xdd, C);
oi = ep5_pick_obs(C, 128, 'random', C.obs_seed, (c0-4)+(0:8));
seed = C.dev_chan_seeds(1);
ch = mkchan(C, C.fd, seed);
[y, pg] = ch(tx);
coeff = info(ch).ChannelFilterCoefficients;
nf = size(coeff, 2);
G = fft(pg*coeff, [], 1);
xd = cell(nf,1);
for l = 0:nf-1
    if l == 0, xd{1} = tx; else, xd{l+1} = [zeros(l,1); tx(1:end-l)]; end
end
ymodel = @(mask) local_model(G, mask, xd, nf, ns);

KMAX = ns/2;                        % 19456
mAll = false(ns,1); mAll(mod(-KMAX:KMAX, ns)+1) = true;
fprintf('=== observable residual accounting at K = +-8 (B9 pilot, obs band 9)\n');
fprintf('    full-grid model error: mean|e|^2 = %.4e\n', ...
    mean(abs(y - ymodel(mAll)).^2));

% --- range bookkeeping: each entry is a list of [lo hi] fine-index ranges --
rng = { ...
    'A  -8..8        (candidate grid)',        [-8 8]; ...
    'B  9..60        (just outside the grid)', [9 60]; ...
    'C  61..243',                              [61 243]; ...
    'D  244..268     (first alias period)',     [244 268]; ...
    'E  252..260     (single alias copy)',      [252 260]; ...
    'F  269..19456   (remaining alias copies)', [269 19456]};

tot_obs_omit = 0; tot_time = 0;
for p = 1:size(rng,1)
    kk = local_expand(rng{p,2});
    m = false(ns,1); m(mod(kk, ns)+1) = true;
    piece = ymodel(m);
    obs = ep5_otfs_rx(piece, C); obs = obs(oi);
    tp = mean(abs(piece).^2); op = mean(abs(obs).^2);
    if p > 1, tot_obs_omit = tot_obs_omit + op; tot_time = tot_time + tp; end
    fprintf('    %-42s time %.4e   observed %.4e   obsfrac %.3e\n', ...
        rng{p,1}, tp, op, op/max(tp,realmin));
end

% the residual actually seen at K=+-8
m8 = false(ns,1); m8(mod(-8:8, ns)+1) = true;
e8 = y - ymodel(m8);
o8 = ep5_otfs_rx(e8, C); o8 = o8(oi);
r8 = mean(abs(o8).^2);
fprintf('    sum of omitted-range observed power            : %.4e\n', tot_obs_omit);
fprintf('    observed residual at K=+-8 (e8)              : %.4e\n', r8);
fprintf('    accounting closed: %s   (rel diff %.3e)\n', ...
    string(abs(tot_obs_omit - r8) <= 1e-9*max(r8,realmin)), ...
    abs(tot_obs_omit - r8)/max(r8,realmin));

% how small does the observed residual get if the candidate grid also covers
% the alias band (k up to +-268)?
mBig = false(ns,1); mBig(mod(-268:268, ns)+1) = true;
eBig = y - ymodel(mBig);
oBig = ep5_otfs_rx(eBig, C); oBig = oBig(oi);
fprintf('    observed residual with candidate grid k in [-268,268]: mean|e|^2 = %.4e\n', ...
    mean(abs(oBig).^2));
fprintf('\n=== done ===\n');
end

% =======================================================================
function kk = local_expand(ranges)
kk = [];
for i = 1:size(ranges,1)
    kk = [kk, ranges(i,1):ranges(i,2)]; %#ok<AGROW>
end
end

function y = local_model(G, mask, xd, nf, ns)
g = ifft(G .* mask, [], 1);
y = complex(zeros(ns,1));
for l = 0:nf-1
    y = y + g(:,l+1).*xd{l+1};
end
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
