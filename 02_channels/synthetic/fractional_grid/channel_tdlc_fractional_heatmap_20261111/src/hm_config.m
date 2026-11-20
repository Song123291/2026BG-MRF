function C=hm_config()
% HM_CONFIG -- frozen configuration for the TDL-C fractional Doppler
% heatmap round (TDLC_FRACTIONAL_HEATMAP_20261111).
%
% The waveform, grid and physical parameters are TRANSCRIBED from the
% read-only waveform round
%   <WORKTREE>/项目迁移/experiments/BGMRF_TDLC_OTFS_WAVEFORM_FRACTIONAL_V2_20261106
% (src/wv_config.m).  Nothing is written to that directory.  The only
% differences from the source round are the output root and the
% display/verification parameters of this round.
%
% Coordinate conventions (identical to the source round, re-derived and
% verified in CHECKS C01/C04/C06/C07):
%   DD grid X is 64 x 128.  ROW = Doppler cell (k = row - 33), COLUMN =
%   delay cell (l = col - 1).  The pilot is placed at DD (row 33, col
%   65) = Doppler cell 0, delay cell 64.
%   Doppler axis : nu = (row - 33) * (df/N)   = (row-33) * 234.375 Hz
%   Delay axis   : tau_abs = (col - 1) * (1/(M*df))
%                  tau_rel = (col - 65) * (1/(M*df))   [relative to the
%                  pilot's own DD cell, which is the x axis of the figures]
C.root='<WORKTREE>/channel_tdlc_fractional_heatmap_20261111';
C.src=fullfile(C.root,'src');
C.data=fullfile(C.root,'data');
C.figures=fullfile(C.root,'figures');
C.results=fullfile(C.root,'results');
C.report=fullfile(C.root,'report');
C.protocol=fullfile(C.root,'protocol');
C.identity='TDLC_FRACTIONAL_HEATMAP_20261111_V1';

% ---- grid / geometry (transcribed from wv_config.m) ----
C.N=64; C.M=128; C.df=15000; C.Q=840;
C.frame_samples=C.N*C.M;      % 8192 useful samples per frame
C.fs_Hz=C.M*C.df;            % 1.92 MHz
C.delta_tau_s=1/(C.M*C.df);   % 0.520833333 us delay cell
C.delta_nu_hz=C.df/C.N;       % 234.375 Hz Doppler cell
C.frame_duration_s=C.frame_samples/C.fs_Hz;   % 4.266667 ms

% ---- frame layout (zero-based DD indices) ----
C.pilot_row0=32; C.pilot_col0=64;   % Doppler cell 0, delay cell 64
C.pilot_symbol=1; C.pilot_energy=1;
C.cp_samples=40;                    % one CP per serialised frame

% ---- physical parameters (transcribed from wv_config.m) ----
C.fc_Hz=5.9e9;
C.fd_Hz=1875;
C.speed_kmh=342.98289686440677;    % fd*299792458/fc*3.6
C.c0=299792458;
C.ch_class='nrTDLChannel';
C.ch_delay_profile='TDL-C';
C.ch_delay_spread_s=1000e-9;       % TR 38.901 Table 7.7.2 TDL-C at DS = 1000 ns
C.ch_max_doppler_hz=1875;
C.ch_num_sinusoids=48;
C.ch_num_rx=1;
C.ch_normalize_path_gains=true;
C.ch_normalize_outputs=false;
C.ch_expected_bulk_delay=7;        % asserted in CHECKS C05

% ---- sample selection ----
% The FIRST development channel of the source round (ci_dev(1) = 1).  Its
% fading seed is the source round's registered rule 4110300000 + ci.
% The seed is NOT searched: it is whatever that rule gives.
C.ci=1;
C.ci_role='source round development channel #1 (ci_dev(1))';
C.seed_channel=4110300000+C.ci;

% ---- the 840-cell receive window of the source round (for coverage only) ----
C.win_k_min=-10; C.win_k_max=10; C.win_l_min=0; C.win_l_max=39;

% ---- display rules ----
C.floor_dB=-60;            % display floor, shared by the full and the local figure
C.local_energy_fraction=0.99;   % the local window covers this share of the energy
C.local_pad_cells=2;       % extra cells added around the minimal energy window
C.colormap='parula';

% ---- single-path diagnostic ----
% The integer / fractional Doppler comparison uses a CONTROLLED single-path
% channel: the delay kernel is taken from the toolbox path filters of the
% SAME nrTDLChannel object, the gain is a constant and the Doppler is an
% explicitly imposed rotation e^{j 2 pi f_D n / fs} on the source sample
% index (the toolbox convention: the path gain is evaluated at n - r).
C.sp_integer_k=4;                 % integer Doppler cell
C.sp_fractional_offset=0.5;       % fractional part of the Doppler cell
C.sp_fractional_delay_path=2;     % toolbox path used for the fractional-delay case
C.sp_integer_delay_path=1;        % toolbox path used for the integer-delay case
end
