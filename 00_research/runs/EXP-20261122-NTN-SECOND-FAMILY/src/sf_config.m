function C = sf_config()
%SF_CONFIG -- THE CONFIGURATION OF EXP-20261122-NTN-SECOND-FAMILY.
%
% IDENTITY: EXP-20261122-NTN-SECOND-FAMILY
%
% WHAT THIS ROUND IS: THE **SECOND CHANNEL FAMILY** OF THE NTN INTEGER-GRID
% PATH-GRID TARGET. THE NINE ARMS ARE **ALL FITTED HERE** (THE CHANNELS ARE
% NEW, SO NO ROW OF THE UPSTREAM ROUNDS CAN BE REUSED):
%
%   BG+MRF                        (MCL_CLOSED_LOOP_V1)
%   BG                            (UAMP_BG_EMV)
%   E-SBL                         (UAMP_NIGPRIOR)
%   PC-SBL           b=0.01 abs   (PC_CANDIDATE_UAMPE)
%   PC-SBL(paper)    b=1e-4 abs   (PC_CANDIDATE_PAPER_ABS)
%   PC-SBL(paper_rel) b=1e-4 rel  (PC_CANDIDATE_PAPER_REL)
%   PC-SBL(no-coupling)        b=0.01 abs, beta=0   (PC_CANDIDATE_NOCPL)
%   PC-SBL(no-coupling,paper)   b=1e-4 abs, beta=0   (PC_CANDIDATE_NOCPL_PAPER_ABS)
%   PC-SBL(no-coupling,paper_rel) b=1e-4 rel, beta=0 (PC_CANDIDATE_NOCPL_PAPER_REL)
%
% THE LAST TWO ARE **NEW FOR THIS ROUND**: THEY ARE THE TWO MISSING
% `no-coupling` PAIRINGS OF OI-013 (beta = 0 AGAINST THE TWO CORRECTED
% RATE VERSIONS). THEY ARE **PURE CONFIGURATION CHANGES**: THE beta = 0
% BRANCH OF THE REPAIRED M STEP IS A CLOSED-FORM SEPARABLE BRANCH AND
% NEEDS **NO NEW ALGORITHM CODE**.
%
% EVERY PATH IS DERIVED FROM THIS FILE's OWN LOCATION, SO NO NON-ASCII
% LITERAL APPEARS IN THE SOURCE.
C.identity = 'EXP-20261122-NTN-SECOND-FAMILY';
C.stage    = 'DEV';

C.root     = fileparts(fileparts(mfilename('fullpath')));   % the run directory
C.src_dir  = fullfile(C.root,'src');
C.res_dir  = fullfile(C.root,'results');
C.fig_dir  = fullfile(C.root,'figures');
C.data_dir = fullfile(C.root,'data');
C.log_dir  = fullfile(C.root,'logs');
C.evidence_dir = fullfile(C.root,'evidence');
C.report_dir   = fullfile(C.root,'report');
C.research = fileparts(fileparts(C.root));                  % .../00_research
C.project  = fileparts(C.research);                         % the project root

C.experiments = nt6_find_experiments(C.project);

% ---- the READ-ONLY SOURCE ROOTS (nothing here is ever written) ----
C.v3_root     = fullfile(C.experiments,'CONTINUOUS_REPAIR_V3_20261110');
C.mcl_root    = fullfile(C.experiments,'MRF_CLOSED_LOOP_REPAIR_20261111');
C.fa_root     = fullfile(C.experiments,'BGMRF_TDLC_OTFS_EQSNR_FULLADAPT_SNR_P_20261104');
C.tud_root    = fullfile(C.experiments,'BGMRF_TDLC_UAMP_BP_EM_DIAG_20261029');
C.frozen_root = fullfile(fileparts(C.experiments),'current_program_r2');
C.frozen_common = fullfile(C.frozen_root,'common');
C.frozen_config = fullfile(C.frozen_root,'config');
C.algo_nig    = fullfile(C.frozen_root,'algorithms','nig_prior_uamp');

% ---- THIS ROUND's OWN CHANNEL-GENERATOR COPY (THE SECOND FAMILY) ----
% IT IS A **BIT-IDENTICAL COPY** OF
% 项目迁移/experiments/NTN_SCENARIO_CHANNEL_IMPLEMENTATION_20261112 WITH A
% **DIFFERENT REGISTERED SCENARIO** IN protocol/CONFIG.json AND NOTHING
% ELSE. GATE G1 PROVES THE COPY REPRODUCES THAT ROUND's OWN DELIVERED
% CASE FILES BIT FOR BIT WITH THE FAMILY-1 CONFIGURATION.
C.ntn_root    = fullfile(C.root,'channel_gen');
C.ntn_cases   = fullfile(C.ntn_root,'data','cases');

% ---- the FAMILY-1 ROUND (READ-ONLY): THE SAME-ROUND COMPARISON ROWS ----
C.family1_curve_root = fullfile(C.research,'runs','EXP-20261120-NTN-SIX-ARM-CURVE');
C.family1_curve_case = fullfile(C.family1_curve_root,'results','case');
C.family1_pcv_root  = fullfile(C.research,'runs','EXP-20261122-NTN-PCVARIANTS');
C.family1_pcv_case  = fullfile(C.family1_pcv_root,'results','case');
C.family1_channel_root = fullfile(C.experiments,'NTN_SCENARIO_CHANNEL_IMPLEMENTATION_20261112');

% ---- the EXPLICIT PATH ORDER (NO genpath() ANYWHERE) ------------------
% THIS ROUND's OWN src COMES FIRST, THEN THE READ-ONLY ROOTS. THE ORDER IS
% THE LIST's ORDER (sf_paths ADDS THEM FROM THE END, SO THE LIST's FIRST
% ELEMENT ENDS UP FIRST ON THE PATH).
C.path_add = { ...
    C.src_dir, ...
    C.mcl_root, fullfile(C.mcl_root,'src'), ...
    C.fa_root,  fullfile(C.fa_root,'src'), ...
    C.tud_root, fullfile(C.tud_root,'src'), ...
    C.v3_root,  fullfile(C.v3_root,'src'), ...
    C.algo_nig, C.frozen_common, C.frozen_config };

% ======================================================================
% THE SCENE (THE NTN GRID -- THE GRID CONSTANTS ARE THE FAMILY-2 ONES)
% ======================================================================
C.ntn.N = 128; C.ntn.M = 1024; C.ntn.df_Hz = 15000;
C.ntn.fs_Hz = C.ntn.M * C.ntn.df_Hz;              % 15.36 MHz
C.ntn.dnu_Hz = C.ntn.df_Hz / C.ntn.N;             % 117.1875 Hz
C.ntn.dtau_s = 1 / C.ntn.fs_Hz;                   % 65.1041667 ns
C.ntn.T_budget = 30;
C.ntn.fc_Hz = 2e9;
C.ntn.c_light = 299792458;
C.ntn.v_ue_kmh = 500;                             % TR 38.811 Sec.5.2 envelope
C.ntn.snr_grid = 0:5:30;                         % CARD Sec.8 (7 points)
% **FRESH** SEED PREFIXES: THE FAMILY-1 ROUND'S 612614xxx ARE NOT REUSED.
C.ntn.seed_noise_base = 612624001;
C.ntn.seed_matrix = 612624101;
C.tdlc.rng_algorithm = 'mt19937ar';

% ---- the CANDIDATE SET RULE (THE SAME RULE AS THE FAMILY-1 ROUND) ----
% THE SAME CONSTRUCTION, THE **SAME** REGISTERED CONSTANTS FOR THE
% DOPPLER AXIS (THE TR 38.811 Sec.5.2 VELOCITY ENVELOPE) AND THE FAMILY-2
% REGISTERED DS DESIGN POINTS FOR THE DELAY AXIS:
%   DS design points : TR 38.811 V15.4.0 Sec.6.7.2 Table 6.7.2-4a (p71),
%                      URBAN Scenario (NLOS) at S band, 30 deg column:
%                      mu_lgDS = -7.75, sigma_lgDS = 0.84, so
%                      10^(mu +/- sigma*norminv(p)) for p = 10 %, 50 %, 90 %.
%   profile_max_norm_delay : TR 38.811 Table 6.9.1-2 (p89), NTN-CDL-B.
% NOTHING HERE COMES FROM THE REALISATION: THE CANDIDATE SET IS **NEVER**
% DEFINED BY THE TRUTH.
C.ntn.ds_log_mean = -7.75;                        % Table 6.7.2-4a (p71)
C.ntn.ds_log_std  = 0.84;                         % Table 6.7.2-4a (p71)
C.ntn.ds_design_points_s = [1.49106537380623e-09 1.77827941003892e-08 2.12081758165710e-07];
C.ntn.profile_max_norm_delay = 5.7392;           % TR 38.811 Table 6.9.1-2
C.ntn.k_min = -ceil((C.ntn.fc_Hz*(C.ntn.v_ue_kmh/3.6)/C.ntn.c_light)/C.ntn.dnu_Hz);
C.ntn.k_max =  ceil((C.ntn.fc_Hz*(C.ntn.v_ue_kmh/3.6)/C.ntn.c_light)/C.ntn.dnu_Hz);
C.ntn.l_min = 0;
C.ntn.l_max = ceil((max(C.ntn.ds_design_points_s)*C.ntn.profile_max_norm_delay)/C.ntn.dtau_s);
C.ntn.p_ratio = 0.7;                                % the source round's ratio
C.ntn.Q = (C.ntn.k_max - C.ntn.k_min + 1) * (C.ntn.l_max - C.ntn.l_min + 1);
C.ntn.P = round(C.ntn.p_ratio * C.ntn.Q);           % Q = 340, P = 238
% THE FAMILY-1 ROUND'S VALUES, FOR THE GATE THAT PROVES THE RULE WAS
% RE-APPLIED AND NOT COPIED (AND THAT IT LANDS ON THE SAME GRID SIZE).
C.ntn.Q_family1 = 340;
C.ntn.P_family1 = 238;

% ======================================================================
% THE NINE ARMS OF THE DELIVERED TABLE
% ======================================================================
% THE ORDER IS THE TASK CARD's ORDER (Sec.3), AND IT IS THE ORDER OF THE
% ROWS IN EVERY DELIVERED TABLE AND OF THE LEGEND IN EVERY FIGURE.
% arms{1} IS **BG+MRF**: THE GAIN TABLE OF nt6_stats IS THEN "BG+MRF
% AGAINST EVERY OTHER ARM", EXACTLY AS IN THE FAMILY-1 ROUND.
C.arm_names = {'BG+MRF','BG','E-SBL','PC-SBL','PC-SBL(paper)', ...
               'PC-SBL(paper_rel)','PC-SBL(no-coupling)', ...
               'PC-SBL(no-coupling, paper)','PC-SBL(no-coupling, paper_rel)'};
C.arm_ids   = {'MCL_CLOSED_LOOP_V1','UAMP_BG_EMV','UAMP_NIGPRIOR', ...
               'PC_CANDIDATE_UAMPE','PC_CANDIDATE_PAPER_ABS', ...
               'PC_CANDIDATE_PAPER_REL','PC_CANDIDATE_NOCPL', ...
               'PC_CANDIDATE_NOCPL_PAPER_ABS','PC_CANDIDATE_NOCPL_PAPER_REL'};
% THE DISPLAY LABELS (THE FIGURES ONLY).
C.arm_display = {'BG+MRF','BG','E-SBL','PC-SBL (b=0.01)', ...
                 'PC-SBL (paper, b=1e-4)','PC-SBL (paper_rel, b=1e-4)', ...
                 'PC-SBL (no coupling)','PC-SBL (no coupling, paper)', ...
                 'PC-SBL (no coupling, paper_rel)'};
% THE SHORT DISPLAY LABELS (THE NARROW PANELS).
C.arm_display_short = {'BG+MRF','BG','E-SBL','PC b=.01','PC paper', ...
                       'PC paper_rel','PC nocpl','PC nocpl paper','PC nocpl paper_rel'};
% THE COLOUR AND THE MARKER CARRY THE DISCRIMINATION: A LEGEND WITH NINE
% ENTRIES NEEDS NINE DISTINCT PAIRS.
C.arm_color = [0.85 0.33 0.10; 0.00 0.35 0.75; 0.45 0.45 0.45; ...
               0.60 0.20 0.75; 0.90 0.00 0.35; 0.00 0.60 0.20; ...
               0.00 0.55 0.75; 0.55 0.00 0.55; 0.75 0.45 0.00];
C.arm_ls    = {'-','--','-.',':','-','--','-.',':','--'};
C.arm_marker= {'o','s','^','d','p','*','v','h','+'};
C.font = 'Times New Roman';
C.font_cjk = 'Microsoft YaHei';
C.dpi = 300;

% ---- the PER-ARM PARAMETERS (VERBATIM FROM THE SOURCE ROUNDS) --------
C.mrf_cfg = struct('learn',true,'h_damp',0.30,'g_damp',0.30,'rho_damp',0, ...
    'v_damp',0.30,'vh_mode','damped','T',30,'stop_on_stable',false, ...
    'keep_h_traj',true,'final_residual_check',true);
C.bg_cfg_T = 30;
C.nig_cfg_Tmax = 30;

% ======================================================================
% THE SIX PC BUILDS (THE **ONLY** ALGORITHM CONFIGS OF THIS ROUND)
% ======================================================================
% ALL SIX SHARE: estep = 'uamp', mstep = 'exact', a = 1, Tmax = 30,
% nD = G.Lg (THE DELAY-GRID LENGTH, A GRID-DERIVED QUANTITY), AND THE
% SAME INITIALISATION alpha = ones(Q,1). THEY DIFFER **ONLY** IN THE RATE
% b, THE RATE SCALE b_rel AND THE COUPLING beta.
%
% (1) PC-SBL(b=0.01)  THE INHERITED BUILD.
% (2) PC-SBL(paper)   b = 1e-4, ABSOLUTE rate, beta = 0.5.
% (3) PC-SBL(paper_rel) b = 1e-4, SCALE-RELATIVE rate (b_rel = 1), beta = 0.5.
% (4) PC-SBL(no-coupling) b = 0.01, ABSOLUTE rate, **beta = 0**.
% (5) PC-SBL(no-coupling, paper)    b = 1e-4, ABSOLUTE, **beta = 0**. NEW.
% (6) PC-SBL(no-coupling, paper_rel) b = 1e-4, RELATIVE, **beta = 0**. NEW.
C.pc_b001 = struct('Tmax',30,'beta',0.5,'b',0.01,'nD',40,'a',1, ...
    'estep','uamp','mstep','exact','evidence',true);
C.pc_paper_abs = struct('Tmax',30,'beta',0.5,'b',1e-4,'nD',40,'a',1, ...
    'estep','uamp','mstep','exact','evidence',true);
C.pc_paper_rel = struct('Tmax',30,'beta',0.5,'b',1e-4,'nD',40,'a',1, ...
    'estep','uamp','mstep','exact','evidence',true,'b_rel',1);
C.pc_nocpl = struct('Tmax',30,'beta',0,'b',0.01,'nD',40,'a',1, ...
    'estep','uamp','mstep','exact','evidence',true);
C.pc_nocpl_paper_abs = struct('Tmax',30,'beta',0,'b',1e-4,'nD',40,'a',1, ...
    'estep','uamp','mstep','exact','evidence',true);
C.pc_nocpl_paper_rel = struct('Tmax',30,'beta',0,'b',1e-4,'nD',40,'a',1, ...
    'estep','uamp','mstep','exact','evidence',true,'b_rel',1);
% THE THREE `beta = 0` BUILDS (THE OI-013 PAIRINGS) AND THEIR THREE
% `beta = 0.5` COUNTERPARTS: THE PAIRING TABLE IS BUILT FROM THESE LISTS.
C.nocpl_arms   = {'PC-SBL(no-coupling)','PC-SBL(no-coupling, paper)','PC-SBL(no-coupling, paper_rel)'};
C.coupled_arms  = {'PC-SBL','PC-SBL(paper)','PC-SBL(paper_rel)'};
C.nocpl_rate_labels = {'b=0.01 absolute','b=1e-4 absolute','b=1e-4 scale-relative'};

% ---- the OUTER BUDGET AND THE BOOTSTRAP (THE FAMILY-1 ROUND's) --------
C.T_budget = 30;
C.seed_bootstrap = 391028001;
C.bootstrap_B = 9999;
end
