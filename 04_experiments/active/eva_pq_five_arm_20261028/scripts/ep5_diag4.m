function ep5_diag4()
% EP5_DIAG4 -- MODEL CLOSURE sweep (pilot x observation band x Doppler x lag).
%
% Decisive question: can the physical (lag, Doppler) model reach the
% pre-registered threshold  mean|e|^2 <= 1e-4  (= 10% of sigma^2 at 30 dB)?
%
% The residual e = y_obs - A*h_true is the model omission power.  Its ratio
% to the observed signal power caps the usable SNR range of the physical
% comparison (reported as "SNRcap").
%
% 2026-10-29
here = fileparts(mfilename('fullpath'));
addpath(fullfile(here, '..', 'src'));
C = ep5_config(); N = C.N; M = C.M; ns = C.ns;
fprintf('=== EP5_DIAG4  frame ns=%d  dnu_bin=%.4f Hz  fd=%.4f Hz (%.3f bins)\n', ...
    ns, C.dnu_bin, C.fd, C.fd_bins);
fprintf('=== pre-registered closure threshold: mean|e|^2 <= %.3e\n', C.closure_abs_thresh);

chanSeeds = C.dev_chan_seeds(1:3);
c0 = floor(M/2);

% {tag, pilot, band, obsband, k_list, l_list}
%   pilot   : 'full' (dense whole grid) | 'band' (central dim2 band)
%   band    : width of the pilot's dim2 band (pilot='band')
%   obsband : width of the observed dim2 band (0 = whole grid)
designs = { ...
    'full/K+-3',        'full', 0,  0,  -3:3,  0:24; ...
    'full/K+-4',        'full', 0,  0,  -4:4,  0:24; ...
    'full/K+-6',        'full', 0,  0,  -6:6,  0:24; ...
    'full/K+-9',        'full', 0,  0,  -9:9,  0:24; ...
    'full/K+-13',       'full', 0,  0, -13:13, 0:24; ...
    'full/obs9/K+-4',   'full', 0,  9,  -4:4,  0:24; ...
    'full/obs9/K+-6',   'full', 0,  9,  -6:6,  0:24; ...
    'full/obs13/K+-6',  'full', 0, 13,  -6:6,  0:24; ...
    'full/obs13/K+-9',  'full', 0, 13,  -9:9,  0:24; ...
    'full/obs25/K+-9',  'full', 0, 25,  -9:9,  0:24; ...
    'B9/K+-4',          'band', 9,  9,  -4:4,  0:24; ...
    'B9/K+-6',          'band', 9,  9,  -6:6,  0:24; ...
    'B13/K+-6',         'band',13, 13,  -6:6,  0:24; ...
    'B17/K+-9',         'band',17, 17,  -9:9,  0:24; ...
    'B25/K+-9',         'band',25, 25,  -9:9,  0:24 };

fprintf('\n%-17s %5s %5s %5s %10s %10s %9s %7s %7s  %s\n', ...
    'design','pband','obsb','Q','mean|e|^2','mean|y|^2','resid/obs','SNRcap','PASS?','cond');
for d = 1:size(designs,1)
    tag = designs{d,1}; kind = designs{d,2}; band = designs{d,3}; obsb = designs{d,4};
    k_list = designs{d,5}; l_list = designs{d,6};
    if strcmp(kind, 'full')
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
    if obsb == 0
        oi = ep5_pick_obs(C, 128, 'random', C.obs_seed, cols);
    else
        oi = ep5_pick_obs(C, 128, 'rows_full_cols', C.obs_seed, cols);
    end
    A = ep5_dict(C, tx, k_list, l_list, oi);
    powE = 0; sigP = 0;
    for s = 1:numel(chanSeeds)
        ch = mkchan(C, chanSeeds(s));
        [yPhys, pg] = ch(tx);
        coeff = info(ch).ChannelFilterCoefficients;
        h = ep5_truth(pg, coeff, k_list, ns);
        hh = h(l_list+1, :); hh = hh(:);
        Ydd = ep5_otfs_rx(yPhys, C);
        yobs = Ydd(oi);
        e = yobs - A*hh;
        powE = powE + mean(abs(e).^2);
        sigP = sigP + mean(abs(yobs).^2);
    end
    mE = powE/numel(chanSeeds); mS = sigP/numel(chanSeeds);
    sv = svd(A, 'econ');
    fprintf('%-17s %5d %5d %5d %.4e %.4e %.3e %7.2f  %-4s  %.2e\n', ...
        tag, band, obsb, size(A,2), mE, mS, mE/max(mS,eps), ...
        10*log10(max(mS,eps)/max(mE,realmin)), ...
        ternary(mE <= C.closure_abs_thresh, 'PASS', 'FAIL'), sv(1)/max(sv(end),eps));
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
