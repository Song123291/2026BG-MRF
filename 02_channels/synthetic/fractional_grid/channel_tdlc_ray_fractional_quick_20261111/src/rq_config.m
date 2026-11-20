function C=rq_config()
% RQ_CONFIG -- the frozen configuration of the TDL-C ray fractional Doppler
% quick round (channel_tdlc_ray_fractional_quick_20261111).
%
% ROUTE (registered before anything was run):
%   the TDL-C PDP + the CDL-C angle reference + the standard 20 rays per
%   cluster, with a CONTINUOUS per-ray Doppler taken from the geometric
%   projection, propagated through a NOISE-FREE OTFS waveform link.
%
%   THE TIME VARIATION COMES ONLY FROM THE GEOMETRIC DOPPLER ROTATION:
%   every ray has a FIXED initial phase and a FIXED in-frame complex
%   amplitude; nrTDLChannel and its Jakes fading are NOT used at all.
%
%   THE ONLY CHANGE WITH RESPECT TO THE SOURCE P2 ROUND IS THE DOPPLER
%   QUANTISATION: the delays stay on the integer grid
%       l_n = round(tau_n / delta_tau)
%   and the Doppler is NOT rounded:
%       nu_nm  (continuous)
%   so that the OFF-GRID DOPPLER SPREAD is isolated (no fractional-delay
%   filter blur is introduced).
%
% ALL THE PHYSICAL NUMBERS ARE INHERITED FROM CASE P2 OF THE READ-ONLY
% ROUND  <WORKTREE>/channel_tdlc_B_physical_20261111
% and are re-asserted here so that the configuration of this round is
% self-contained.
C.root='<WORKTREE>/channel_tdlc_ray_fractional_quick_20261111';
C.src=fullfile(C.root,'src');
C.data=fullfile(C.root,'data');
C.figures=fullfile(C.root,'figures');
C.results=fullfile(C.root,'results');
C.report=fullfile(C.root,'report');
C.protocol=fullfile(C.root,'protocol');
C.identity='TDLC_RAY_FRACTIONAL_QUICK_20261111_V1';

% ---- the read-only source of the ray parameters -------------------------
C.source_round='<WORKTREE>/channel_tdlc_B_physical_20261111';
C.source_mat=fullfile(C.source_round,'data','channel_P2.mat');
C.source_case='P2';
% the waveform modules are reused from the previous verified round
C.modulation_src='<WORKTREE>/channel_tdlc_fractional_heatmap_20261111/src';

% ---- the frozen P2 parameters (asserted against the loaded data) --------
C.case_name='P2';
C.N=64; C.M=128; C.df_hz=30000;
C.fc_hz=20e9; C.v_UE_kmh=500;
C.ds_ns=1000; C.n_clusters=24; C.n_rays=20;
C.c0_mps=299792458;
C.fd_hz=C.fc_hz*(C.v_UE_kmh/3.6)/C.c0_mps;      % 9265.6693 Hz
C.f_sat_hz=296372.2048;                        % the public satellite shift (removed)
C.dtau_s=1/(C.M*C.df_hz);                      % 260.4166667 ns
C.dnu_hz=C.df_hz/C.N;                          % 468.75 Hz
C.fs_hz=C.M*C.df_hz;                           % 3.84 MHz
C.frame_samples=C.N*C.M;                       % 8192
C.frame_s=C.N/C.df_hz;                         % 2.1333333 ms (effective, no CP)

% ---- the waveform frame --------------------------------------------------
C.pilot_row0=32; C.pilot_col0=64;             % DD (row 33, col 65) = (k 0, l 64)
C.pilot_symbol=1;
C.cp_samples=40;                               % covers the largest integer delay

% ---- the time reference, the sign and the order (REGISTERED) ------------
%   The transmitted stream is tx[0 .. J+cp-1], tx = [s(J-cp+1..J); s(1..J)].
%   The received stream r has the SAME absolute index as tx:
%       r[n] = sum over the rays of
%               alpha_nm * exp(j 2 pi nu_nm (n - l_n) / fs) * tx[n - l_n]
%   * TIME REFERENCE : n = 0 is the first sample of the transmitted stream
%     (the start of the cyclic prefix); the ray gain is evaluated at the
%     SOURCE index (n - l_n), i.e. the sample that was actually delayed.
%     THIS IS THE CONVENTION OF THE 5G TOOLBOX TIME-VARYING FILTER, WHICH
%     THE SOURCE ROUND USED: the path gain is convolved with the delayed
%     input, so the gain is evaluated at the source index.
%   * SIGN          : nu > 0 means the ray frequency is ABOVE the carrier,
%     and the rotation is +exp(j 2 pi nu n / fs).  This is the sign of
%     nu_res in the source round (nu = fd * rho with rho = r_hat . v_hat).
%   * ORDER         : delay FIRST (an integer number of samples), then the
%     Doppler rotation of the delayed sample.
%   * THE MEASURED CONSEQUENCE (verified in CHECKS C10 on the integer-Doppler
%     response against the frozen P2 integer-DD channel): the DD response
%     of the pilot carries the phase
%         Y/H = exp(j 2 pi nu m_p / fs) = exp(j kappa k),
%         kappa = 2 pi dnu m_p / fs,  m_p = cp + 64 = 104,
%     i.e. the phase is fixed by the serial index of the pilot IN THE
%     TRANSMITTED STREAM (the cyclic prefix included).  The magnitude is
%     exactly one and there is no further global phase.
%
%   THE 3GPP TR 38.901 FORM r(t) = sum H_nm(t) x(t - tau_nm) EVALUATES THE
%   GAIN AT THE RECEIVE TIME; it differs from the rule above by the
%   constant per-ray phase exp(+j 2 pi nu_nm l_n / fs) (and it drops the
%   cyclic-prefix offset).  It moves no energy, so every figure of this
%   round is identical under either rule; it is registered here so that
%   the phase of a ray is never ambiguous.
C.time_reference='the ray gain is evaluated at the source index of the transmitted stream (the cyclic prefix included)';
C.doppler_sign='nu > 0 is above the carrier, rotation +exp(j 2 pi nu n / fs)';
C.delay_rotation_order='delay first (integer samples), then the Doppler rotation';
C.pilot_tx_index0=C.cp_samples+C.pilot_col0;    % 104: the pilot serial index in tx
C.phase_kappa=2*pi*C.dnu_hz*C.pilot_tx_index0/C.fs_hz;

% ---- display rules -------------------------------------------------------
C.floor_dB=-50;                  % the display range of every figure
C.local_energy_fraction=0.99;
C.local_pad_cells=2;
C.local_min_rows=11;
C.local_min_cols=15;
C.colormap='parula';

% ---- the single-path verification cases ---------------------------------
C.sp_integer_k=4;                % an integer Doppler cell
C.sp_half_offset=0.5;            % a half-integer Doppler cell
C.sp_zero_delay_samples=0;
C.sp_test_delay_samples=7;       % a non-zero integer delay, for the axis check
end
