function C = jc_config()
% JC_CONFIG  THE FROZEN CONFIGURATION OF THE JOINT DELAY-DOPPLER ROUND.
%
% IDENTITY: channel_tdlc_joint_cluster_20261111
%
% THE MODEL IS CALLED
%   "the joint delay-Doppler extension model of the TDL-C PDP"
% and IT IS AN EXTENSION OF THE PREVIOUS ROUND (the angle-aware integer DD
% extension model).  THE NEW PART IS THE INTRA-CLUSTER JOINT STRUCTURE:
% EVERY RAY CARRIES ITS OWN DELAY, ITS OWN ARRIVAL DIRECTION AND ITS OWN
% POWER, AND THE DOPPLER OF A RAY FOLLOWS FROM THE SAME ARRIVAL DIRECTION.

C = struct();
C.identity = 'channel_tdlc_joint_cluster_20261111';
C.model_name = ['the joint delay-Doppler extension model of the TDL-C PDP ' ...
    '(every ray carries its own intra-cluster delay, arrival direction and ' ...
    'power; the continuous angular spectrum and the intra-cluster delay ' ...
    'spread are RESEARCH ASSUMPTIONS; this is NOT a complete NTN model)'];

% ---- the MAIN grid (fixed by the task) -----------------------------------------
C.M = 128;  C.N = 64;  C.df_hz = 15e3;
C.dtau_ns = 1/(C.M*C.df_hz)*1e9;            % 520.833333333 ns
C.dnu_hz = C.df_hz/C.N;                     % 234.375 Hz
C.bandwidth_hz = C.M*C.df_hz;              % 1.92 MHz
C.frame_s = C.N/C.df_hz;                   % 4.266666667 ms

% ---- the ALTERNATIVE grid (the costed option, NEVER a silent substitute) ------
% IT IS THE GRID IN WHICH THE INTRA-CLUSTER DELAY SPREAD BECOMES RESOLVABLE:
% THE DELAY RESOLUTION IS THE TDL-C SPAN DIVIDED BY M'.
C.alt_M = 8192;  C.alt_N = 512;
C.alt_dtau_ns = 1.06;                     % the target delay cell
C.alt_df_hz = 1/(C.alt_M*C.alt_dtau_ns*1e-9);
C.alt_dnu_hz = C.alt_df_hz/C.alt_N;
C.alt_bandwidth_hz = C.alt_M*C.alt_df_hz;
C.alt_frame_s = C.alt_N/C.alt_df_hz;

% ---- the power delay profile (read from the specification table) -------------
C.ds_ns = 1000;                       % the wanted RMS delay spread of the cluster CENTRES
C.tables_dir = '<WORKTREE>/channel_tdlc_physical_expansion_20261110/tables';

% ---- the motion (the physical quantities, NEVER rounded to a cell count) -----
C.fc_hz = 20e9;                       % 20 GHz
C.v_kmh = 400;                        % 400 km/h
C.c0_mps = 299792458;
C.fd_hz = C.fc_hz*(C.v_kmh/3.6)/C.c0_mps;    % DERIVED, never rounded
C.theta_v_deg = 90;                   % the horizontal UT motion
C.phi_v_deg = 0;                      % the velocity azimuth
C.n_rays = 20;                        % the standard 20-ray programme

% ---- the intra-cluster parameters ---------------------------------------------
% THE NTN-MATCHED SOURCE: TR 38.811 V15.4.0 Table 6.7.2-1b (Dense Urban LOS,
% Ka band): the cluster delay spread c_DS = 1.6 ns, the cluster azimuth
% spread c_ASA = 11 deg, the cluster zenith spread c_ZSA = 7 deg, the cluster
% azimuth spread of DEPARTURE c_ASD = 0 deg (the arrival direction only).
C.c_ds_ns = 1.6;
C.c_asa_deg = 11;
C.c_zsa_deg = 7;
C.c_asd_deg = 0;
C.c_ds_source = 'TR 38.811 V15.4.0 Table 6.7.2-1b (Ka band)';
% THE TERRESTRIAL ALTERNATIVE: TR 38.901 V18.0.0 Table 7.5-6 Part-2,
% UMa NLOS: c_DS = max(0.25, 6.5622 - 3.4084*log10(fc)) ns WITH fc IN GHz.
% IT IS THE UMa NLOS SCENARIO VALUE AND MUST NOT BE CALLED AN NTN VALUE.
C.c_ds_uma_nlos_ns = max(0.25, 6.5622 - 3.4084*log10(C.fc_hz/1e9));
C.c_ds_uma_source = ['TR 38.901 V18.0.0 Table 7.5-6 Part-2 (UMa NLOS), ' ...
    'fc in GHz: max(0.25, 6.5622 - 3.4084*log10(fc)) ns'];
% THE PROFILE'S OWN ANGULAR SPREADS (the CDL-C/TDL-C profile, Table 7.7.1-3):
% c_ASA = 15 deg, c_ZSA = 7 deg.  THEY ARE THE ANGULAR SCALE OF THE RAY
% OFFSET ANGLES OF TABLE 7.5-3 AND THEY ARE NOT CHANGED IN THIS ROUND.
C.profile_c_asa_deg = 15;
C.profile_c_zsa_deg = 7;

% ---- the numerical integration -----------------------------------------------
C.n_theta_nodes = 3201;                % the composite Simpson node count
C.n_theta_nodes_ref = 1601;            % the reference count for the check

% ---- the seeds (fixed in advance, never searched) -----------------------------
C.seed_geometry = 20261120;
C.seed_realisation = 20261121;

% ---- the directories -------------------------------------------------------------
C.root = fileparts(fileparts(mfilename('fullpath')));
C.src_dir = fullfile(C.root,'src');
C.data_dir = fullfile(C.root,'data');
C.fig_dir = fullfile(C.root,'figures');
C.res_dir = fullfile(C.root,'results');
C.log_dir = fullfile(C.root,'logs');
C.doc_dir = fullfile(C.root,'docs');
end
