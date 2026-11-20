function C = bp_config()
% BP_CONFIG  THE FROZEN CONFIGURATION OF THE TDL-C B PHYSICAL ROUND.
%
% IDENTITY: channel_tdlc_B_physical_20261111
%
% THREE CASES ARE FIXED HERE AND ARE NEVER CHANGED AFTERWARDS:
%
%   R0  the ORIGINAL B STATISTICAL BASELINE of
%       channel_tdlc_B_final_20261111: the TDL-C PDP, DS = 1000 ns and the
%       Doppler scale fd = 1875 Hz, WITHOUT a carrier frequency and
%       WITHOUT a speed.  It keeps the identity of the original figure: a
%       STATISTICAL EXTENSION BENCHMARK, not a physical link.
%
%   P1  the S-BAND HIGH-SPEED REFERENCE: TR 38.811 V15.4.0 Table 5.1-1
%       Deployment-D3 is "Non-GEO down to 600 km" with "Around 2 GHz for
%       both DL and UL (S band)" (page 24), and clause 5.2 "NTN terminal
%       Speed" lists "500 km/h (e.g. high speed trains)" (page 24).  The
%       local Doppler scale is DERIVED: fd = fc*(vUE/3.6)/c.
%
%   P2  the Ka-BAND HIGH-SPEED EXTENSION: the same 500 km/h terminal with
%       the 20 GHz DOWNLINK of TR 38.811 Table 5.1-1 Deployment-D1
%       ("Around 20 GHz for DL / Around 30 GHz for UL (Ka band)", page 24)
%       and the Ka-band Doppler case of clause 5.3.4.3.2 (page 34-35).
%       The 20 GHz AND the 500 km/h EACH have a standard reference, but
%       THEIR COMBINATION IS A REGISTERED HIGH-SPEED EXTENSION CASE OF
%       THIS ROUND AND NOT A SINGLE JOINT CONFIGURATION MANDATED BY THE
%       STANDARD (clause 5.3.4.3 uses 1000 km/h for its own cases).
%       The subcarrier spacing is 30 kHz because the 15 kHz grid only spans
%       +/-7500 Hz, which cannot hold the local Doppler of this case,
%       while the 30 kHz grid spans +/-15000 Hz.  THE BANDWIDTH THEREFORE
%       CHANGES FROM 1.92 MHz TO 3.84 MHz AND THE CHANGE MUST NOT BE
%       ATTRIBUTED TO THE DOPPLER ALONE.

C = struct();
C.identity = 'channel_tdlc_B_physical_20261111';

% ---- the physical constants ---------------------------------------------------
C.c0_mps = 299792458;

% ---- the read-only tables (the SAME extracted tables as the previous rounds) --
C.tables_dir = '<WORKTREE>/channel_tdlc_physical_expansion_20261110/tables';
C.tables_note = 'read-only; the provenance and the PDF SHA-256 are in that folder''s PROVENANCE.md';

% ---- the satellite geometry (TR 38.811 V15.4.0) -------------------------------
%  h   : the altitude, from Table 5.1-1 "Non-GEO down to 600 km" (page 24)
%  v_sat : the satellite speed, from clause 5.3.4.3 (page 35):
%          "At 600 km : V = 7.5622 km.s-1" (the circular-orbit speed;
%          the 7.5 km/s of the same clause is the coarser worst case)
%  R   : the earth radius, 6371 km (clause 6.5, page 24 area)
%  alpha_model : the satellite elevation angle; 50 deg is the REGISTERED
%          value of the read-only LEO round (its own REPORT), NOT a value
%          mandated by the standard (clause 5.3.1.1 gives a minimum
%          terminal elevation of 10 deg and a minimum gateway elevation of
%          5 deg as typical figures)
%  sign : +1 = the satellite approaches the terminal
C.R_earth_m = 6371000;
C.sat_alt_m = 600000;
C.v_sat_mps = 7562.2;
C.sat_elevation_deg = 50;
C.sat_moving_sign = +1;

% ---- the three cases ------------------------------------------------------------
% each case: the grid, the motion and the Doppler scale
C.cases = { ...
    struct('name','R0', ...
           'N',64, 'M',128, 'df_hz',15000, ...
           'fc_hz',NaN, 'v_UE_kmh',NaN, 'fd_hz',1875, ...
           'fd_origin','the inherited baseline value of channel_tdlc_B_final_20261111 (checks.txt fd_hz=1875); NO carrier and NO speed are introduced', ...
           'use_satellite',false, ...
           'role','the original B statistical baseline; a statistical extension benchmark'), ...
    struct('name','P1', ...
           'N',64, 'M',128, 'df_hz',15000, ...
           'fc_hz',2e9, 'v_UE_kmh',500, 'fd_hz',NaN, ...
           'fd_origin','DERIVED: fd = fc*(vUE/3.6)/c, with the S-band carrier of TR 38.811 Table 5.1-1 D3 and the 500 km/h terminal of clause 5.2', ...
           'use_satellite',true, ...
           'role','the S-band high-speed reference (TR 38.811 D3)'), ...
    struct('name','P2', ...
           'N',64, 'M',128, 'df_hz',30000, ...
           'fc_hz',20e9, 'v_UE_kmh',500, 'fd_hz',NaN, ...
           'fd_origin','DERIVED: fd = fc*(vUE/3.6)/c, with the 20 GHz DOWNLINK of TR 38.811 Table 5.1-1 D1 and the 500 km/h terminal of clause 5.2', ...
           'use_satellite',true, ...
           'role','the Ka-band high-speed EXTENSION (registered by this round)')};

% ---- the shared channel generation ---------------------------------------------
C.ds_ns = 1000;              % the inherited baseline DS
C.n_rays = 20;               % the standard 20-ray programme
C.theta_v_deg = 90;          % horizontal motion (the ground UE convention)
C.phi_v_deg = 0;             % the azimuth fixed by the earlier round
C.seed_angle_pair = 2026111101;   % the inherited B seeds, REUSED as they are
C.seed_phase = 2026111102;
C.normalise_realisation = false;

% ---- the directories -------------------------------------------------------------
C.root = fileparts(fileparts(mfilename('fullpath')));
C.src_dir = fullfile(C.root,'src');
C.data_dir = fullfile(C.root,'data');
C.fig_dir = fullfile(C.root,'figures');
C.res_dir = fullfile(C.root,'results');
C.log_dir = fullfile(C.root,'logs');
C.doc_dir = fullfile(C.root,'docs');

% ---- the derived quantities ------------------------------------------------------
for i = 1:numel(C.cases)
    c = C.cases{i};
    c.dtau_s = 1/(c.M*c.df_hz);
    c.dnu_hz = c.df_hz/c.N;
    c.bw_hz = c.M*c.df_hz;
    c.frame_s = c.N/c.df_hz;             % the EFFECTIVE frame, no CP
    if isnan(c.fd_hz) && ~isnan(c.fc_hz)
        c.fd_hz = c.fc_hz*(c.v_UE_kmh/3.6)/C.c0_mps;
    end
    if isnan(c.v_UE_kmh)
        c.v_UE_mps = NaN;
    else
        c.v_UE_mps = c.v_UE_kmh/3.6;
    end
    if c.use_satellite
        c.f_sat_hz = C.sat_moving_sign*(C.v_sat_mps*c.fc_hz/C.c0_mps) ...
                     *(C.R_earth_m/(C.R_earth_m+C.sat_alt_m)) ...
                     *cosd(C.sat_elevation_deg);
    else
        c.f_sat_hz = 0;
    end
    % the Doppler drift inside one effective frame, from the SELECTED motion
    % model: d(nu)/dt = (fc/c) * vUE.  (It is NOT a frequency x delay drift.)
    if isnan(c.v_UE_mps) || isnan(c.fc_hz)
        c.nu_drift_in_frame_hz = NaN;
        c.nu_drift_in_frame_ratio = NaN;
    else
        c.nu_drift_in_frame_hz = (c.fc_hz/C.c0_mps)*c.v_UE_mps*c.frame_s;
        c.nu_drift_in_frame_ratio = c.nu_drift_in_frame_hz/c.dnu_hz;
    end
    C.cases{i} = c;
end
end
