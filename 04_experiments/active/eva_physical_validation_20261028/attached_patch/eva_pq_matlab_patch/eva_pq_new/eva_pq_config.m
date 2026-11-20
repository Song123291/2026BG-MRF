function C = eva_pq_config()
% EVA_PQ_CONFIG  Separate NEW physical EVA P<Q experiment (not frozen R2).
% Reference: 3GPP TS 36.104 Annex B.2, EVA PDP + classical Doppler.
C = struct();
C.N = 128; C.M = 256; C.cp = 24;
C.df = 15e3; C.fc = 4e9; C.speed_kmh = 80;
C.Fs = C.M*C.df;
C.fd = C.fc*(C.speed_kmh/3.6)/299792458;
C.path_delay_ns = [0 30 150 310 370 710 1090 1730 2510];
C.path_power_db = [0 -1.5 -1.4 -3.6 -0.6 -9.1 -7.0 -12.0 -16.9];
C.k_bins = -6:6; C.l_bins = 0:13; % Q = 13*14 = 182
C.obs_k_bins = -8:7;
C.obs_l_bins = 40:49;      % 16*10 = 160 receiver candidate positions
C.P = 128;                % choose 128 of 160 observed DD symbols
C.pilot_k_bins = -14:13;  % 28 Doppler pilot positions
C.pilot_l_bins = 27:49;   % 23 delay pilot positions
C.pilot_seed = 320101;
C.obs_seed = 320102;
% One physical OTFS frame, one noise realization, no L=64 averaging.
C.snrs_dB = 0:5:30;      % selected-DD-observation SNR, not transmit Eb/N0
C.channel_seeds = 610001:610003; % smoke / demonstration; expand after validation
C.noise_seed_base = 910001;
C.pilot_symbol_power = 1;  % QPSK active DD symbol energy; fixed SNR reference
% Same UAMP/BG likelihood for three arms; hyperparameters are provisional.
C.T = 60; C.bp_maxit = 30; C.bp_damping = 0.1; C.bp_tol = 1e-6;
C.v_act = 0.06; C.prior_active = 0.15;
C.beta_iso = 0.15;
C.beta_delay = 0.05;
C.beta_doppler = 0.25;
C.posterior_damping = 0.25;
% Source-truth and model tests; do not silently repair mismatch.
C.min_window_energy = 0.95; % exploratory warning threshold (not a proof)
C.max_model_resid = 0.15;   % exploratory warning threshold (not a proof)
end
