function ep5_diag6()
% EP5_DIAG6 -- closure sweep on a COMMON power scale (pilot symbol power = 1).
%
% Every design is measured with the pilot's per-symbol power = 1 (the task's
% SNR reference), so mean|e|^2 is directly comparable with the registered
% threshold closure_abs_thresh = 1e-4 (= 10% of sigma^2 at 30 dB).
%
% Also reported per design:
%   rel      = mean|e|^2 / mean|y_obs|^2            (power-relative omission)
%   SNRcap   = 10*log10(mean|y|^2/mean|e|^2)        (received-SNR ceiling)
%   efrac    = truth energy inside the candidate Doppler grid / total truth
%              energy (the scored truth must be excited by the pilot)
%   cond     = cond(A)
%
% 2026-10-29
here = fileparts(mfilename('fullpath'));
addpath(fullfile(here, '..', 'src'));
C = ep5_config(); N = C.N; M = C.M; ns = C.ns;
fprintf('=== EP5_DIAG6  pilot symbol power = 1 (task convention)\n');
fprintf('=== registered closure threshold: mean|e|^2 <= %.3e\n', C.closure_abs_thresh);

chanSeeds = C.dev_chan_seeds(1:3);
c0 = floor(M/2);
KREF = -64:64;                       % reference Doppler grid for the energy audit

% {tag, pilotBand(0=full), obsBand, k_list, obsDesign}
designs = { ...
    'full/K+-6/obsAll/rnd', 0,  0, -6:6,  'random'; ...
    'B9/K+-4/obs9/rnd',     9,  9, -4:4,  'random'; ...
    'B9/K+-6/obs9/rnd',     9,  9, -6:6,  'random'; ...
    'B9/K+-8/obs9/rnd',     9,  9, -8:8,  'random'; ...
    'B9/K+-10/obs9/rnd',    9,  9, -10:10,'random'; ...
    'B9/K+-12/obs9/rnd',    9,  9, -12:12,'random'; ...
    'B9/K+-6/obs9/rows',    9,  9, -6:6,  'rows_full_cols'; ...
    'B9/K+-10/obs9/rows',   9,  9, -10:10,'rows_full_cols'; ...
    'B13/K+-6/obs13/rnd',  13, 13, -6:6,  'random'; ...
    'B13/K+-8/obs13/rnd',  13, 13, -8:8,  'random'; ...
    'B13/K+-10/obs13/rnd', 13, 13, -10:10,'random'; ...
    'B17/K+-8/obs17/rnd',  17, 17, -8:8,  'random'; ...
    'B17/K+-10/obs17/rnd', 17, 17, -10:10,'random'; ...
    'B25/K+-10/obs25/rnd', 25, 25, -10:10,'random' };

fprintf('\n%-22s %5s %5s %5s %10s %10s %9s %7s %7s %7s  %s\n', ...
    'design','pband','obsb','Q','mean|e|^2','mean|y|^2','rel','SNRcap','efrac','cond','gate');
for d = 1:size(designs,1)
    tag = designs{d,1}; band = designs{d,2}; obsb = designs{d,3};
    k_list = designs{d,4}; obsDesign = designs{d,5};
    if band == 0
        Xdd = ep5_pilot(C, C.pilot_seed);
    else
        Xdd = ep5_pilot_band(C, C.pilot_seed, band);
    end
    if obsb == 0
        cols = 1:M;
    else
        cols = (c0 - floor(obsb/2)) + (0:obsb-1);
    end
    tx = ep5_otfs_tx(Xdd, C);
    oi = ep5_pick_obs(C, 128, obsDesign, C.obs_seed, cols);
    A = ep5_dict(C, tx, k_list, 0:24, oi);
    powE = 0; sigP = 0; eFrac = 0; nS = 0;
    for s = 1:numel(chanSeeds)
        ch = mkchan(C, chanSeeds(s));
        [yPhys, pg] = ch(tx);
        coeff = info(ch).ChannelFilterCoefficients;
        h  = ep5_truth(pg, coeff, k_list, ns);
        hh = h(:);
        hR = ep5_truth(pg, coeff, KREF, ns);          % full reference truth
        eFrac = eFrac + sum(abs(hh(:)).^2)/max(sum(abs(hR(:)).^2), realmin);
        Ydd = ep5_otfs_rx(yPhys, C);
        yobs = Ydd(oi);
        e = yobs - A*hh;
        powE = powE + mean(abs(e).^2);
        sigP = sigP + mean(abs(yobs).^2);
        nS = nS + 1;
    end
    mE = powE/nS; mS = sigP/nS; ef = eFrac/nS;
    sv = svd(A, 'econ');
    fprintf('%-22s %5d %5d %5d %.4e %.4e %.3e %7.2f %7.4f %7.1f  %s\n', ...
        tag, band, obsb, size(A,2), mE, mS, mE/max(mS,eps), ...
        10*log10(max(mS,eps)/max(mE,realmin)), ef, sv(1)/max(sv(end),eps), ...
        ternary(mE <= C.closure_abs_thresh, 'PASS', 'FAIL'));
end

fprintf('\n=== done ===\n');
end

% =======================================================================
function ch = mkchan(C, seed)
ch = comm.RayleighChannel('SampleRate', C.Fs, ...
    'PathDelays', C.path_delay_ns*1e-9, ...
    'AveragePathGains', C.path_power_db, ...
    'NormalizePathGains', true, ...
    'MaximumDopplerShift', C.fd, ...
    'DopplerSpectrum', doppler('Jakes'), ...
    'PathGainsOutputPort', true, ...
    'RandomStream','mt19937ar with seed','Seed',seed);
end

function s = ternary(c, a, b)
if c, s = a; else, s = b; end
end
