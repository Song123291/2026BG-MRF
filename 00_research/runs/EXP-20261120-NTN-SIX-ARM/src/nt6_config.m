function C = nt6_config()
%NT6_CONFIG -- THE CONFIGURATION OF EXP-20261120-NTN-SIX-ARM (DEV STAGE).
%
% IDENTITY: EXP-20261120-NTN-SIX-ARM
%
% THIS FILE REGISTERS THE ROUND'S PATHS AND ITS TWO SCENES:
%   'TDLC'  THE SOURCE SCENE (THE INTEGER GRID TDL-C RESEARCH APPROXIMATION).
%           IT EXISTS ONLY TO PROVE THE HARNESS: THE SAME CODE PATH MUST
%           REPRODUCE THE DELIVERED SIX-ARM NUMBERS BIT FOR BIT (GATE D1).
%   'NTN'   THE TARGET SCENE (THE REAL SCENARIO NTN-CDL-B CHANNEL, THE
%           DELIVERED OBSERVATION ALREADY COMPENSATED FOR THE PUBLIC
%           SATELLITE DOPPLER).
%
% EVERY PATH IS DERIVED FROM THIS FILE's OWN LOCATION, SO NO NON-ASCII
% LITERAL APPEARS IN THE SOURCE. THE CHINESE PARENT DIRECTORY IS FOUND AT
% RUN TIME BY ITS CONTENT, NOT BY ITS NAME.
%
% THIS CONFIGURATION IS A DEV CONFIGURATION. THE VALUES THAT THE TASK CARD
% FREEZES (CARD SECTIONS 3, 4, 6, 10) ARE MARKED "CARD" BELOW.

C.identity = 'EXP-20261120-NTN-SIX-ARM';
C.stage    = 'DEV';

C.root     = fileparts(fileparts(mfilename('fullpath')));   % the run directory
C.src_dir  = fullfile(C.root,'src');
C.res_dir  = fullfile(C.root,'results');
C.log_dir  = fullfile(C.root,'logs');
C.research = fileparts(fileparts(C.root));                  % .../research
C.project  = fileparts(C.research);                         % the project root

C.experiments = nt6_find_experiments(C.project);

% ---- the READ-ONLY SOURCE ROOTS (nothing here is ever written) ----
C.tsr_root    = fullfile(C.experiments,'TDLC_SIX_ARM_REPAIRED_RERUN_20261111');
C.tsr_src     = fullfile(C.tsr_root,'src');
C.es_root     = fullfile(C.experiments,'BGMRF_TDLC_OTFS_EQSNR_PQ_KNOWNNOISE_L1_20261102');
C.es_obs      = fullfile(C.es_root,'observations');
C.perf_root   = fullfile(C.experiments,'BGMRF_TDLC_UAMP_BP_EM_PERF_20261029');
C.perf_run    = fullfile(C.perf_root,'runs','TDLC_30CH_30ITER_V1');
C.mat_dir     = fullfile(C.perf_run,'matrices');
C.confirm_root= fullfile(C.experiments,'BGMRF_TDLC_OTFS_INTEGER_CP_PAPER_CONFIRM_20261101');
C.confirm_truth = fullfile(C.confirm_root,'truth');
C.v3_root     = fullfile(C.experiments,'CONTINUOUS_REPAIR_V3_20261110');
C.mcl_root    = fullfile(C.experiments,'MRF_CLOSED_LOOP_REPAIR_20261111');
C.valid_root  = fullfile(C.experiments,'ALGORITHM_VALIDATION_20261109');
C.fa_root     = fullfile(C.experiments,'BGMRF_TDLC_OTFS_EQSNR_FULLADAPT_SNR_P_20261104');
C.tud_root    = fullfile(C.experiments,'BGMRF_TDLC_UAMP_BP_EM_DIAG_20261029');
C.ntn_root    = fullfile(C.experiments,'NTN_SCENARIO_CHANNEL_IMPLEMENTATION_20261112');
C.ntn_cases   = fullfile(C.ntn_root,'data','cases');
C.frozen_root = fullfile(fileparts(C.experiments),'current_program_r2');
C.frozen_common = fullfile(C.frozen_root,'common');
C.frozen_config = fullfile(C.frozen_root,'config');
C.algo_gmd    = fullfile(C.frozen_root,'algorithms','gmd_gamp_sbl');
C.algo_nig    = fullfile(C.frozen_root,'algorithms','nig_prior_uamp');

% ---- the EXPLICIT PATH ORDER (NO genpath() ANYWHERE) ------------------
% THIS ROUND's OWN src COMES FIRST (IT SHADOWS NOTHING: EVERY FILE HERE
% HAS AN nt6_ PREFIX EXCEPT THE PATCHED mcl_arm COPY), THEN THE READ-ONLY
% ROOTS IN A FIXED ORDER.
C.path_add = { ...
    C.src_dir, ...
    C.v3_root,    fullfile(C.v3_root,'src'),    fullfile(C.v3_root,'probes'), ...
    C.mcl_root,   fullfile(C.mcl_root,'src'),   fullfile(C.mcl_root,'probes'), ...
    C.valid_root, fullfile(C.valid_root,'src'), fullfile(C.valid_root,'probes'), ...
    C.fa_root,    fullfile(C.fa_root,'src'), ...
    C.tud_root,   fullfile(C.tud_root,'src'), ...
    C.es_root,    fullfile(C.es_root,'src'), ...
    C.frozen_common, C.frozen_config, C.algo_gmd, C.algo_nig, ...
    C.tsr_src };

% ======================================================================
% THE SCENES
% ======================================================================
% ---- the SOURCE SCENE (TDL-C): the REGISTERED VALUES OF THE ROUND THAT
%      PRODUCED THE DELIVERED SIX-ARM NUMBERS. THEY ARE READ-ONLY AND
%      MUST NOT CHANGE. THE D1 GATE REPRODUCES THE DELIVERED NUMBERS.
C.tdlc.N = 64; C.tdlc.M = 128; C.tdlc.df_Hz = 15000;
C.tdlc.Q = 840; C.tdlc.P = 588; C.tdlc.matrix_id = 1;
C.tdlc.k_min = -10; C.tdlc.k_max = 10;   % the signed Doppler bins
C.tdlc.l_min = 0;   C.tdlc.l_max = 39;   % the delay bins
C.tdlc.K = 21; C.tdlc.Lg = 40;
C.tdlc.T_budget = 30;
C.tdlc.ci = 111:180;
C.tdlc.snr_grid = 0:5:50;
C.tdlc.seed_matrix = 3402800001;        % tpe_config's C.seed.matrix
C.tdlc.seed_noise_base = 4120200000;    % es_config's C.seed_noise_base
C.tdlc.rng_algorithm = 'mt19937ar';

% ---- the TARGET SCENE (NTN): the REGISTERED VALUES OF THE DELIVERED
%      NTN ROUND. THE GRID IS DIFFERENT (128 x 1024) => THE CANDIDATE
%      SET MUST BE REBUILT (CARD GATE D3 / TIV-007).
C.ntn.N = 128; C.ntn.M = 1024; C.ntn.df_Hz = 15000;
C.ntn.fs_Hz = C.ntn.M * C.ntn.df_Hz;              % 15.36 MHz
C.ntn.dnu_Hz = C.ntn.df_Hz / C.ntn.N;             % 117.1875 Hz
C.ntn.dtau_s = 1 / C.ntn.fs_Hz;                   % 65.1041667 ns
C.ntn.T_budget = 30;
C.ntn.fc_Hz = 2e9;
C.ntn.c_light = 299792458;
C.ntn.v_ue_kmh = 500;                             % TR 38.811 Sec.5.2 envelope
C.ntn.snr_grid = [0 10 20];                       % CARD Sec.6
C.ntn.seed_noise_base = 612614001;                % a FRESH prefix (see the card)
C.ntn.seed_matrix = 612614101;                    % a FRESH prefix (the operator)

% ---- the CANDIDATE SET RULE (CARD Sec.6). IT IS A PURE FUNCTION OF THE
%      REGISTERED STANDARD VALUES: NO TRUTH, NO REALISATION, NO SEED.
%      (a) THE DOPPLER HALF WIDTH: THE LARGEST NTN TERMINAL SPEED OF
%          TR 38.811 V15.4.0 Sec.5.2 (500 km/h) GIVES THE LARGEST POSSIBLE
%          LOCAL DOPPLER; THE CANDIDATE AXIS COVERS IT.
%      (b) THE DELAY EXTENT: THE LARGEST REGISTERED DS DESIGN POINT OF THE
%          NTN ROUND (205.87 ns) SCALED BY THE NTN-CDL-B PROFILE's
%          LARGEST NORMALISED DELAY (5.7392) GIVES THE LARGEST PATH DELAY.
C.ntn.ds_design_points_s = [4.57088189615e-08 1.01486599658e-08 2.05869162815e-07];
C.ntn.profile_max_norm_delay = 5.7392;           % TR 38.811 Table 6.9.1-2
C.ntn.k_min = -ceil((C.ntn.fc_Hz*(C.ntn.v_ue_kmh/3.6)/C.ntn.c_light)/C.ntn.dnu_Hz);
C.ntn.k_max =  ceil((C.ntn.fc_Hz*(C.ntn.v_ue_kmh/3.6)/C.ntn.c_light)/C.ntn.dnu_Hz);
C.ntn.l_min = 0;
C.ntn.l_max = ceil((max(C.ntn.ds_design_points_s)*C.ntn.profile_max_norm_delay)/C.ntn.dtau_s);
% THE CANDIDATE-CELL COUNT AND THE MEASUREMENT COUNT ARE **DERIVED** HERE.
% THEY WERE HARDCODED (Q = 340, P = 588) AND THE P WAS THE **SOURCE
% ROUND's VALUE**, WHICH BELONGS TO THE TDL-C SCENE (Q = 840): THE NTN
% SCENE'S MEASUREMENT COUNT IS round(0.7*Q) = 238 (THE SAME COMPRESSION
% RATIO). THE MISMATCH ALSO **NARROWED THE D2a NOISE BAND BY 36 %**
% (4/sqrt(n*P) WITH P = 588 INSTEAD OF 238) => THE AGGREGATE NOISE CHECK
% WAS JUDGED AGAINST THE WRONG BAND. DERIVING IT HERE MEANS IT CANNOT
% DRIFT AGAIN.
C.ntn.p_ratio = 0.7;                                % THE SOURCE ROUND's RATIO
C.ntn.Q = (C.ntn.k_max - C.ntn.k_min + 1) * (C.ntn.l_max - C.ntn.l_min + 1);
C.ntn.P = round(C.ntn.p_ratio * C.ntn.Q);

% ---- the SIX ARMS (IDENTITY: ALG-SIXARM-REPAIRED-v1.0) ----------------
C.arm_names = {'BG+MRF','BG','HB-VBI','E-SBL','PC-SBL','GMD-GAMP-SBL'};
C.arm_ids   = {'MCL_CLOSED_LOOP_V1','UAMP_BG_EMV','HB_CANDIDATE_BC', ...
               'UAMP_NIGPRIOR','PC_CANDIDATE_UAMPE','GMD_GAMP_SBL'};
% the colours / line styles / markers ARE THE SOURCE ROUND's (tsr_config),
% SO THE FIGURES OF THE TWO ROUNDS ARE DIRECTLY COMPARABLE
C.arm_color = [0.85 0.33 0.10; 0.00 0.35 0.75; 0.45 0.45 0.45; ...
               0.90 0.60 0.00; 0.60 0.20 0.75; 0.00 0.60 0.20];
C.arm_ls    = {'-','--','-.',':','-','--'};
C.arm_marker= {'o','s','^','d','p','h'};
C.font = 'Times New Roman';
C.font_cjk = 'Microsoft YaHei';
C.dpi = 300;
C.T_budget = 30;                            % the outer budget (six arms)

% ---- the FROZEN PER-ARM PARAMETERS (VERBATIM FROM THE SOURCE ROUND) --
C.pc_cfg = struct('Tmax',30,'beta',0.5,'b',0.01,'nD',40,'a',1, ...
    'estep','uamp','mstep','exact','evidence',true);
C.hb_cfg = struct('Tmax',30,'nL',40,'beta_hb',0.5,'chi',0.5,'init',0.25, ...
    'variant','closed_joint_bc','save_at',30,'mstep_sweeps',60, ...
    'mstep_tol',1e-12,'diverge_limit',1e30);
C.mrf_cfg = struct('learn',true,'h_damp',0.30,'g_damp',0.30,'rho_damp',0, ...
    'v_damp',0.30,'vh_mode','damped','T',30,'stop_on_stable',false, ...
    'keep_h_traj',true,'final_residual_check',true);
C.bg_cfg_T = 30;
C.nig_cfg_Tmax = 30;
C.gmd_cfg_Tmax = 30;

% ---- the BOOTSTRAP (THE CHANNEL IS THE RESAMPLING UNIT) --------------
C.seed_bootstrap = 391028001;
C.bootstrap_B = 9999;
end
