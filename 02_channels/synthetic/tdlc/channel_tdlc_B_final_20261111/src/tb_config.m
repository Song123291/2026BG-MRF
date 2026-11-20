function C = tb_config()
% TB_CONFIG  THE FROZEN CONFIGURATION OF THE TDL-C ANGLE-AWARE B ROUND.
%
% IDENTITY: channel_tdlc_B_final_20261111
%
% EVERY PARAMETER THAT THE TASK CALLS "MUST BE KEPT" IS WRITTEN HERE ONCE
% AND IS NEVER CHANGED AFTERWARDS.
%
% THE BASELINE OF THIS ROUND IS THE FIGURE THAT THE PROJECT WAS LOOKING
% AT, WHICH WAS PRODUCED BY
%   <WORKTREE>/channel_research_integer_20261026/run_comparison.m
%   (the candidate 5 of that comparison, "TDL-C PDP, DS = 1000 ns")
% with the generator integer_tdl_channel.m and the seed 621000001.
% THE BASELINE'S OWN checks.txt RECORDS:
%   fd_hz = 1875 ; the Doppler bins -8..8 ; the delay bins
%   [0 1 2 3 4 5 8 9 11 12 13 14 17] ; DS_original_ns = 999.995822139 ;
%   DS_after_delay_rounding_ns = 1059.8173941 ; exact_nonzeros = 221.
% THIS ROUND KEEPS THE TDL-C POWER DELAY PROFILE, THE DS AND THE DOPPLER
% SCALE OF THAT BASELINE AND REPLACES ONLY THE DOPPLER STRUCTURE.
%
% WHAT CHANGES WITH RESPECT TO THE BASELINE (AND ONLY THIS):
%   the baseline put THE SAME ON-GRID JAKES SPECTRUM IN EVERY DELAY COLUMN
%   (that is the "one common Doppler spectrum copied to every column" that
%   this round removes).  Here every cluster carries the CDL-C arrival
%   angles and the standard 20 rays, and every ray lands on its own
%   integer Doppler bin.  The realisations are NOT normalised to unit
%   energy (the baseline were), so the raw complex channel is delivered.

C = struct();
C.identity = 'channel_tdlc_B_final_20261111';

% ---- the grid (the task's values) -------------------------------------------
C.N = 64;  C.M = 128;  C.df_hz = 15e3;
C.dtau_s = 1/(C.M*C.df_hz);
C.dnu_hz = C.df_hz/C.N;

% ---- the inherited baseline --------------------------------------------------
C.profile = 'TDL-C';
C.ds_ns = 1000;              % the baseline DS; NOT changed to fill empty columns
C.fd_hz = 1875;              % the baseline Doppler scale = 8 * dnu
C.baseline_source = '<WORKTREE>/channel_research_integer_20261026/run_comparison.m (candidate 5) and its checks.txt';
C.baseline_seed = 621000001;
C.baseline_expected_nonzeros = 221;
C.baseline_active_l = [0 1 2 3 4 5 8 9 11 12 13 14 17];

% ---- the movement convention (an implementation convention, declared) --------
% The angle-to-Doppler projection of clause 7.5 equation (7.5-25) is
%   nu = (r^rx)^T . v / lambda ,
% and the round takes |v|/lambda EQUAL TO THE INHERITED fd.  NO CARRIER
% FREQUENCY AND NO VELOCITY ARE INVENTED, AND NONE ARE BACK-SOLVED FROM
% fd.  The BASELINE ITSELF states that the 4 GHz / 506 km/h reading of
% fd = 1875 Hz was only an illustration ("举例载频 4 GHz ... 不是标准限定").
%
% theta_v = 90 deg  : horizontal motion, the ground UE convention.
% phi_v   = 0 deg   : fixed by the task of the previous round.
% THIS IS AN IMPLEMENTATION CONVENTION, NOT A MEASURED PARAMETER, AND IT
% IS A GROUND TERMINAL PROJECTION: IT IS NOT A VERIFIED SATELLITE
% RESIDUAL-DOPPLER MODEL.
C.theta_v_deg = 90;
C.phi_v_deg = 0;

% ---- the rays ---------------------------------------------------------------
C.n_rays = 20;               % the standard 20-ray programme, clause 7.7.1
C.ray_model = 'CDL-C';       % the angle reference of Table 7.7.1-3

% ---- the seeds (fixed in advance, never searched) --------------------------
C.seed_angle_pair = 2026111101;
C.seed_phase = 2026111102;

% ---- the realisations -------------------------------------------------------
C.normalise_realisation = false;   % the RAW complex channel is delivered

% ---- the directories ---------------------------------------------------------
C.root = fileparts(fileparts(mfilename('fullpath')));
C.src_dir = fullfile(C.root,'src');
C.tables_dir = fullfile(C.root,'tables');
C.data_dir = fullfile(C.root,'data');
C.fig_dir = fullfile(C.root,'figures');
C.res_dir = fullfile(C.root,'results');
C.log_dir = fullfile(C.root,'logs');
end
