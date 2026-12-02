function C = prc_config()
%PRC_CONFIG -- THE CONFIGURATION OF EXP-20261122-NTN-PCREL.
%
% IDENTITY: EXP-20261122-NTN-PCREL
%
% WHAT THIS ROUND IS: THE SINGLE-ARM **paper_rel** CONTROL OF THE PC-SBL
% ARM ON THE NTN INTEGER-GRID PATH-GRID TARGET, AGAINST THE **b = 0.01
% MAIN-CONTROL** ARM OF EXP-20261120-NTN-SIX-ARM-CURVE.
%
% THE QUESTION (CARD Sec.1): IS THE 30 dB PLATEAU OF PC-SBL THE PRIOR
% ITSELF, OR AN INHERITED IMPLEMENTATION DEFECT?
%
% EVERY PATH IS DERIVED FROM THIS FILE's OWN LOCATION, SO NO NON-ASCII
% LITERAL APPEARS IN THE SOURCE (THE MIGRATION DIRECTORY IS FOUND AT RUN
% TIME BY ITS CONTENT, NOT BY ITS NAME).
%
% THE NTN GRID CONSTANTS BELOW ARE **VERBATIM** FROM
% EXP-20261120-NTN-SIX-ARM/src/nt6_config.m, SO THAT THE OBSERVATION,
% THE OPERATOR, THE NOISE AND THE CANDIDATE SET ARE **BIT-IDENTICAL** TO
% THE PARENT ROUND's (THE INPUT-HASH GATE D2 PROVES IT).
C.identity = 'EXP-20261122-NTN-PCREL';
C.stage    = 'DEV';

C.root     = fileparts(fileparts(mfilename('fullpath')));   % the run directory
C.src_dir  = fullfile(C.root,'src');
C.res_dir  = fullfile(C.root,'results');
C.log_dir  = fullfile(C.root,'logs');
C.report_dir  = fullfile(C.root,'report');
C.evidence_dir = fullfile(C.root,'evidence');
C.research = fileparts(fileparts(C.root));                  % .../00_research
C.project  = fileparts(C.research);                         % the project root

C.experiments = nt6_find_experiments(C.project);

% ---- the READ-ONLY SOURCE ROOTS (nothing here is ever written) ----
C.v3_root     = fullfile(C.experiments,'CONTINUOUS_REPAIR_V3_20261110');
C.tsr_root    = fullfile(C.experiments,'TDLC_SIX_ARM_REPAIRED_RERUN_20261111');
C.ntn_root    = fullfile(C.experiments,'NTN_SCENARIO_CHANNEL_IMPLEMENTATION_20261112');
C.ntn_cases   = fullfile(C.ntn_root,'data','cases');
C.frozen_root = fullfile(fileparts(C.experiments),'current_program_r2');
C.frozen_common = fullfile(C.frozen_root,'common');
% THE PARENT ROUND: THE SOURCE OF THE 1680 REUSED ROWS AND OF THE b = 0.01
% MAIN-CONTROL ARM. IT IS **READ-ONLY** FOR THIS ROUND.
C.curve_root  = fullfile(C.research,'runs','EXP-20261120-NTN-SIX-ARM-CURVE');
C.curve_case  = fullfile(C.curve_root,'results','case');
C.curve_all   = fullfile(C.curve_root,'results','per_case_all.csv');

% ---- the EXPLICIT PATH ORDER (NO genpath() ANYWHERE) ------------------
% THIS ROUND's OWN src COMES FIRST (it holds the paper_rel implementation
% AND the harness copies, all BIT-IDENTICAL to the parent's), THEN THE
% READ-ONLY ROOTS IN A FIXED ORDER.
%
% THE TSR ROUND's src IS **DELIBERATELY NOT** ON THE PATH: this round
% carries its own BIT-IDENTICAL copies of tsr_pc_arm_repair.m and
% tsr_pc_mstep_repair.m, and putting the TSR src on the path would put
% that round's whole driver set (tsr_run.m, tsr_config.m, ...) into scope.
C.path_add = { ...
    C.src_dir, ...
    fullfile(C.v3_root,'src'), ...
    C.frozen_common };

% ======================================================================
% THE NTN SCENE (VERBATIM FROM THE PARENT ROUND -- SEE THE HEADER)
% ======================================================================
C.ntn.N = 128; C.ntn.M = 1024; C.ntn.df_Hz = 15000;
C.ntn.fs_Hz = C.ntn.M * C.ntn.df_Hz;              % 15.36 MHz
C.ntn.dnu_Hz = C.ntn.df_Hz / C.ntn.N;             % 117.1875 Hz
C.ntn.dtau_s = 1 / C.ntn.fs_Hz;                   % 65.1041667 ns
C.ntn.T_budget = 30;
C.ntn.fc_Hz = 2e9;
C.ntn.c_light = 299792458;
C.ntn.v_ue_kmh = 500;                             % TR 38.811 Sec.5.2 envelope
C.ntn.snr_grid = 0:5:30;                         % CARD Sec.6 (7 points)
C.ntn.seed_noise_base = 612614001;                % a FRESH prefix (parent round)
C.ntn.seed_matrix = 612614101;                    % a FRESH prefix (the operator)
C.tdlc.rng_algorithm = 'mt19937ar';

% ---- the CANDIDATE SET RULE (THE PARENT ROUND's, VERBATIM) -----------
C.ntn.ds_design_points_s = [4.57088189615e-08 1.01486599658e-08 2.05869162815e-07];
C.ntn.profile_max_norm_delay = 5.7392;           % TR 38.811 Table 6.9.1-2
C.ntn.k_min = -ceil((C.ntn.fc_Hz*(C.ntn.v_ue_kmh/3.6)/C.ntn.c_light)/C.ntn.dnu_Hz);
C.ntn.k_max =  ceil((C.ntn.fc_Hz*(C.ntn.v_ue_kmh/3.6)/C.ntn.c_light)/C.ntn.dnu_Hz);
C.ntn.l_min = 0;
C.ntn.l_max = ceil((max(C.ntn.ds_design_points_s)*C.ntn.profile_max_norm_delay)/C.ntn.dtau_s);
C.ntn.p_ratio = 0.7;                                % the source round's ratio
C.ntn.Q = (C.ntn.k_max - C.ntn.k_min + 1) * (C.ntn.l_max - C.ntn.l_min + 1);
C.ntn.P = round(C.ntn.p_ratio * C.ntn.Q);           % Q = 340, P = 238

% ======================================================================
% THE ARMS OF THE DELIVERED TABLE (SEVEN)
% ======================================================================
% SIX OF THEM ARE **REUSED** FROM THE PARENT ROUND (THEIR ROWS ARE COPIED
% VERBATIM; NOTHING IS RE-FITTED). ONLY THE SEVENTH IS FITTED HERE.
C.arm_names = {'BG+MRF','BG','HB-VBI','E-SBL','PC-SBL','PC-SBL(paper_rel)', ...
               'GMD-GAMP-SBL'};
C.arm_ids   = {'MCL_CLOSED_LOOP_V1','UAMP_BG_EMV','HB_CANDIDATE_BC', ...
               'UAMP_NIGPRIOR','PC_CANDIDATE_UAMPE','PC_CANDIDATE_PAPER_REL', ...
               'GMD_GAMP_SBL'};
% THE ARM THAT IS **FITTED IN THIS ROUND** (THE ONLY ONE):
C.arm_fitted    = 'PC_CANDIDATE_PAPER_REL';
C.arm_fitted_ix = find(strcmp(C.arm_ids,C.arm_fitted),1);
% THE SIX REUSED ARMS, IN THE PARENT ROUND's ORDER:
C.arm_reused    = {'MCL_CLOSED_LOOP_V1','UAMP_BG_EMV','HB_CANDIDATE_BC', ...
                   'UAMP_NIGPRIOR','PC_CANDIDATE_UAMPE','GMD_GAMP_SBL'};

% ======================================================================
% THE paper_rel ARM's CONFIGURATION (THE SPEC OF tsr_ext_config.m)
% ======================================================================
% VERBATIM FROM TDLC_SIX_ARM_REPAIRED_RERUN_20261111/src/tsr_ext_config.m
% (E.pc_variants.paper_rel.cfg), EXCEPT FOR nD:
% **nD IS A GRID-DERIVED PARAMETER, NOT A TUNED ONE.** In the source
% round it is 40 because THAT round's delay grid has 40 columns (Lg = 40);
% the parent's dispatch sets it to the SCENE's delay-grid length for
% EVERY arm (nt6_arms.m: 'PC-SBL  cfg.nD = G.Lg'; HB: 'cfg.nL = G.Lg'),
% and on the NTN grid G.Lg = 20. The b = 0.01 MAIN-CONTROL ARM OF THE
% PARENT ROUND RAN WITH nD = 20 (its own engine_version string says so).
% => nD = G.Lg HERE TOO, SO THAT THE COMPARISON IS **SINGLE-FACTOR**:
% THE ONLY DIFFERENCE BETWEEN THE TWO PC ARMS IS THE RATE MECHANISM.
C.pcrel_cfg = struct('Tmax',30,'beta',0.5,'b',1e-4,'nD',40,'a',1, ...
    'estep','uamp','mstep','exact','b_rel',1);
% THE b = 0.01 MAIN-CONTROL ARM's CONFIGURATION (THE PARENT ROUND's
% C.pc_cfg, VERBATIM). IT IS USED **ONLY** BY THE DEV GATE D1, WHICH
% RE-RUNS IT ON A HANDFUL OF SLOTS AND CHECKS THAT IT REPRODUCES THE
% PARENT ROUND's DELIVERED VALUES. THE MAIN RUN **REUSES** THOSE ROWS.
C.pc_cfg_b001 = struct('Tmax',30,'beta',0.5,'b',0.01,'nD',40,'a',1, ...
    'estep','uamp','mstep','exact','evidence',true);

% ---- the OUTER BUDGET AND THE BOOTSTRAP (THE PARENT ROUND's) ---------
C.T_budget = 30;
C.seed_bootstrap = 391028001;
C.bootstrap_B = 9999;
end
