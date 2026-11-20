function C = aad_config()
% AAD_CONFIG  THE FROZEN CONFIGURATION OF THE ANGLE-AWARE INTEGER DD ROUND.
%
% IDENTITY: channel_tdlc_angle_aware_dd_20261111
%
% THE MODEL IS CALLED
%   "the angle-aware integer DD extension model based on the TDL-C PDP"
% and IT IS AN EXTENSION: THE CONTINUOUS ANGULAR SPECTRUM OF EVERY TAP IS
% A RESEARCH ASSUMPTION, AND THE MODEL IS NOT A COMPLETE NTN MODEL.

C = struct();
C.identity = 'channel_tdlc_angle_aware_dd_20261111';
C.model_name = ['the angle-aware integer DD extension model based on the TDL-C PDP ' ...
    '(the continuous angular spectrum of every tap is a RESEARCH ASSUMPTION; ' ...
    'this is NOT a complete NTN channel model)'];

% ---- the grid (fixed by the task) --------------------------------------------
C.M = 128;  C.N = 64;  C.df_hz = 15e3;
C.dtau_s = 1/(C.M*C.df_hz);          % 520.833333333 ns
C.dnu_hz = C.df_hz/C.N;              % 234.375 Hz

% ---- the power delay profile (read from the specification table) -------------
C.ds_ns = 1000;                       % the wanted RMS delay spread
C.tables_dir = '<WORKTREE>/channel_tdlc_physical_expansion_20261110/tables';

% ---- the motion (the physical quantities, NEVER rounded to a cell count) -----
C.fc_hz = 20e9;                       % 20 GHz
C.v_kmh = 400;                        % 400 km/h
C.c0_mps = 299792458;
C.fd_hz = C.fc_hz*(C.v_kmh/3.6)/C.c0_mps;    % DERIVED, never rounded

% ---- the angle reference (the registered values) ----------------------------
C.n_rays = 20;                        % the standard 20-ray programme
C.theta_v_deg = 90;                   % the horizontal UT motion
C.phi_v_deg = 0;                      % the velocity azimuth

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
