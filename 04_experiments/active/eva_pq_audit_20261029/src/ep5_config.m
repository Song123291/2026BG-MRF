function C = ep5_config()
% EP5_CONFIG -- single source of truth for the EVA P<Q five-arm round.
%
% Physical channel parameters are FIXED by the task statement and MUST NOT be
% changed by any geometry/algorithm decision:
%   N=128 subcarriers (delay axis), M=256 Doppler symbols, CP=24 samples,
%   subcarrier spacing 15 kHz, carrier 4 GHz, speed 80 km/h,
%   Fs = M*df = 3.84 MHz, max Doppler from carrier/speed/light speed,
%   comm.RayleighChannel + Jakes Doppler, 9 EVA paths (delay ns / power dB).
%
% Everything that is NOT physics (geometry, seeds, budgets) lives here too so
% that it can be frozen and hashed as one document.
%
% 2026-10-28

C = struct();

% ---------------------------------------------------------------- physics ---
C.N     = 128;
C.M     = 256;
C.cp    = 24;
C.df    = 15e3;                 % subcarrier spacing [Hz]
C.fc    = 4.0e9;                % carrier [Hz]
C.speed_kmh = 80;               % [km/h]
C.c0    = 299792458;            % speed of light [m/s]

C.v_ms  = C.speed_kmh/3.6;      % 22.2222... m/s
C.Fs    = C.M * C.df;           % 3.84 MHz  (task: Fs = M x 15 kHz)
C.fd    = C.v_ms * C.fc / C.c0; % max Doppler [Hz]  (= 296.5014...)

% EVA path set (delay [ns], average path gain [dB])
C.path_delay_ns = [0 30 150 310 370 710 1090 1730 2510];
C.path_power_db = [0 -1.5 -1.4 -3.6 -0.6 -9.1 -7 -12 -16.9];

% Frame geometry (samples).  Standard CP-OTFS frame: M symbols of N samples,
% each symbol preceded by its OWN cp-sample cyclic prefix (not one frame-level
% CP block -- that framing makes the DD response dense, see logs/diag_ddconv).
%   dim 1 of the DD grid (N points) = DELAY axis
%   dim 2 of the DD grid (M points) = DOPPLER axis
C.nsym      = C.M;
C.sym_len   = C.N;
C.ns        = C.M * (C.N + C.cp);  % 38912 samples = 10.13333 ms
C.frame_s   = C.ns / C.Fs;
% Doppler-bin spacing of the frame-FFT time basis
C.dnu_bin   = 1 / C.frame_s;          % 98.694300 Hz
% Delay-bin spacing of the OFDM subcarrier axis
C.dtau_bin  = 1 / C.Fs;               % 260.416667 ns
% Fractional Doppler support of the Jakes process
C.fd_bins   = C.fd / C.dnu_bin;       % 3.004... bins
% Longest path delay expressed in samples (for the CP coverage check)
C.max_delay_samples = max(C.path_delay_ns)*1e-9*C.Fs;   % 9.6384 samples

% Noise / SNR convention (task): pilot symbol energy reference, unit power.
C.pilot_symbol_power = 1;
C.snr_grid_dB = 0:5:30;
C.sigma2_of = @(snr_db) C.pilot_symbol_power * 10.^(-snr_db/10);

% ------------------------------------------------------------------ seeds ---
% Dev and Test blocks are DISJOINT and use different channel/noise prefixes.
% Channel prefix 261029xxx, noise prefix 921029xxx.  Verified clean against
% the project-wide seed registry on 2026-10-28 (see protocol/SEED_REGISTRY).
C.dev_chan_seeds = 261029001:261029060;   % 60 dev channels
C.test_chan_seeds = 261029501:261029600;  % 100 formal-test channels
C.dev_noise_base = 921029000;
C.test_noise_base = 921029500;
C.pilot_seed = 261029700;                % pilot pattern phase seed
C.obs_seed   = 261029701;                % observation-cell selection seed

% ------------------------------------------------------- algorithm budget ---
% Outer budget for ALL five arms (frozen production value).
C.Tmax_outer = 30;
% Anisotropic arm: fixed directional couplings (see PROTOCOL/GEOMETRY_ZH.md).
C.aniso_beta_nu  = 0.30;   % Doppler-direction edges
C.aniso_beta_tau = 0.05;   % delay-direction edges

% ---------------------------------------------------------- geometry sizes ---
% Number of observed DD cells.  Q = 425 (17 Doppler x 25 lag candidate grid)
% is forced by the model-closure threshold; P is chosen on DEV evidence and
% must satisfy P < Q (task requirement).
C.P = 256;

% ---------------------------------------------------------- model closure ---
% Pre-registered acceptance threshold for the omission term e (task section B):
%   mean|e|^2 <= 0.10 * sigma2(30 dB) = 1e-4.
C.closure_frac_of_noise30 = 0.10;
C.sigma2_30dB = C.sigma2_of(30);
C.closure_abs_thresh = C.closure_frac_of_noise30 * C.sigma2_30dB;
end
