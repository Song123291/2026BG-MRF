function C = pv_config()
%PV_CONFIG -- THE CONFIGURATION OF EXP-20261122-NTN-PCVARIANTS.
%
% IDENTITY: EXP-20261122-NTN-PCVARIANTS
%
% WHAT THIS ROUND IS: THE **PC-VARIANT ABLATION** ON THE NTN INTEGER-GRID
% PATH-GRID TARGET. SEVEN ARMS, ONE OBSERVATION PER (CASE, SNR), ONE
% OUTER BUDGET, ONE SCORER:
%
%   E-SBL                (reused from EXP-20261120-NTN-SIX-ARM-CURVE)
%   PC-SBL(b=0.01)       (reused from EXP-20261120-NTN-SIX-ARM-CURVE)
%   PC-SBL(paper)        (FITTED HERE: b = 1e-4, ABSOLUTE rate)
%   PC-SBL(paper_rel)    (reused from EXP-20261122-NTN-PCREL)
%   PC-SBL(no-coupling)  (FITTED HERE: beta = 0)
%   BG                   (reused from EXP-20261120-NTN-SIX-ARM-CURVE)
%   BG+MRF               (reused from EXP-20261120-NTN-SIX-ARM-CURVE)
%
% THE FOUR PC BUILDS ARE **NOT** ONE CURVE. THEY ARE FOUR SEPARATE
% ENTRIES OF THE SAME 2 x 2 x 2 FACTORIAL (RATE b / RATE SCALE / COUPLING
% beta), AND THE DELIVERED TABLE KEEPS THEM SEPARATE.
%
% EVERY PATH IS DERIVED FROM THIS FILE's OWN LOCATION, SO NO NON-ASCII
% LITERAL APPEARS IN THE SOURCE.
%
% THE NTN GRID CONSTANTS BELOW ARE **VERBATIM** FROM
% EXP-20261122-NTN-PCREL/src/prc_config.m, WHICH IS ITSELF VERBATIM FROM
% EXP-20261120-NTN-SIX-ARM/src/nt6_config.m. THE INPUT-HASH GATE G2
% PROVES, SLOT BY SLOT, THAT THE REBUILT OBSERVATION IS THE SAME ONE THE
% PARENT ROUND SAW.
C.identity = 'EXP-20261122-NTN-PCVARIANTS';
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
C.tsr_root    = fullfile(C.experiments,'TDLC_SIX_ARM_REPAIRED_RERUN_20261111');
C.ntn_root    = fullfile(C.experiments,'NTN_SCENARIO_CHANNEL_IMPLEMENTATION_20261112');
C.ntn_cases   = fullfile(C.ntn_root,'data','cases');
C.frozen_root = fullfile(fileparts(C.experiments),'current_program_r2');
C.frozen_common = fullfile(C.frozen_root,'common');
% THE TWO UPSTREAM ROUNDS WHOSE ROWS ARE REUSED (BOTH **READ-ONLY**):
C.curve_root  = fullfile(C.research,'runs','EXP-20261120-NTN-SIX-ARM-CURVE');
C.curve_case  = fullfile(C.curve_root,'results','case');
C.pcrel_root  = fullfile(C.research,'runs','EXP-20261122-NTN-PCREL');
C.pcrel_case  = fullfile(C.pcrel_root,'results','case');
% THE FAIRNESS-AUDIT ROUND (READ-ONLY): ITS PER-ROUND TABLE IS THE
% REGISTERED REFERENCE FOR THE ALPHA DIAGNOSTICS (CLM-NTN-008).
C.audit_root  = fullfile(C.research,'runs','EXP-20261121-NTN-FAIRNESS-AUDIT');

% ---- the EXPLICIT PATH ORDER (NO genpath() ANYWHERE) ------------------
% THIS ROUND's OWN src COMES FIRST (it holds the paper_rel implementation
% AND the harness copies, all BIT-IDENTICAL to the parent round's), THEN
% THE READ-ONLY ROOTS IN A FIXED ORDER.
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
% THE NTN SCENE (VERBATIM -- SEE THE HEADER)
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
C.ntn.seed_noise_base = 612614001;
C.ntn.seed_matrix = 612614101;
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
% THE SEVEN ARMS OF THE DELIVERED TABLE
% ======================================================================
% THE ORDER IS THE TASK CARD's ORDER (Sec.2), AND IT IS THE ORDER OF THE
% ROWS IN EVERY DELIVERED TABLE AND OF THE LEGEND IN EVERY FIGURE.
%
% **THE `the_arm` LABEL OF A REUSED ROW IS COPIED VERBATIM** (SO 'PC-SBL'
% IS EXACTLY THE UPSTROUND'S LABEL FOR THE b = 0.01 BUILD). THE DISPLAY
% LABELS USED IN THE FIGURES ARE C.arm_display, WHICH SPELL OUT THE
% FACTORS. THIS FOLLOWS THE ESTABLISHED CONVENTION OF THE PCREL ROUND
% (THE REUSED b = 0.01 ARM KEPT ITS LABEL 'PC-SBL' AND THE NEW ARM WAS
% LABELLED 'PC-SBL(paper_rel)').
C.arm_names = {'E-SBL','PC-SBL','PC-SBL(paper)','PC-SBL(paper_rel)', ...
               'PC-SBL(no-coupling)','BG','BG+MRF'};
C.arm_ids   = {'UAMP_NIGPRIOR','PC_CANDIDATE_UAMPE','PC_CANDIDATE_PAPER_ABS', ...
               'PC_CANDIDATE_PAPER_REL','PC_CANDIDATE_NOCPL','UAMP_BG_EMV', ...
               'MCL_CLOSED_LOOP_V1'};
% THE DISPLAY LABELS (THE FIGURES ONLY).
C.arm_display = {'E-SBL','PC-SBL (b=0.01)','PC-SBL (paper, b=1e-4)', ...
                 'PC-SBL (paper_rel, b=1e-4)','PC-SBL (no coupling, beta=0)', ...
                 'BG','BG+MRF'};

% ---- THE PROVENANCE OF EVERY ARM -------------------------------------
% REUSED FROM THE CURVE ROUND (THE ROWS ARE COPIED VERBATIM):
C.arm_reused_curve = {'UAMP_NIGPRIOR','PC_CANDIDATE_UAMPE','UAMP_BG_EMV', ...
                      'MCL_CLOSED_LOOP_V1'};
% REUSED FROM THE PCREL ROUND (THE ROWS ARE COPIED VERBATIM):
C.arm_reused_pcrel = {'PC_CANDIDATE_PAPER_REL'};
% **FITTED IN THIS ROUND** (THE TWO NEW VARIANTS):
C.arm_fitted = {'PC_CANDIDATE_PAPER_ABS','PC_CANDIDATE_NOCPL'};
% **ALSO FITTED IN THIS ROUND, INSTRUMENTED** (THE PER-ROUND TRAJECTORY
% AND THE ALPHA DIAGNOSTICS NEED h_hat AT EVERY ROUND, WHICH THE
% UPSTREAM DELIVERABLES DO NOT CARRY). THE TWO BUILDS ARE *RE-FITTED*
% HERE **ONLY** AS THE INSTRUMENT; THE DELIVERED TABLE's ROWS FOR THEM
% ARE THE UPSTREAM ONES. GATES G1/G2 PROVE THE RE-FIT REPRODUCES THEM
% BIT FOR BIT, SO THE INSTRUMENT IS AN ANNOTATION, NOT A REPLACEMENT:
C.arm_instrumented = {'PC_CANDIDATE_UAMPE','PC_CANDIDATE_PAPER_ABS', ...
                      'PC_CANDIDATE_PAPER_REL','PC_CANDIDATE_NOCPL'};

C.row_source_curve = 'reused_EXP-20261120-NTN-SIX-ARM-CURVE';
C.row_source_pcrel = 'reused_EXP-20261122-NTN-PCREL';
C.row_source_fitted = 'fitted_here';

% ======================================================================
% THE FOUR PC BUILDS (THE **ONLY** ALGORITHM CONFIGS OF THIS ROUND)
% ======================================================================
% ALL FOUR SHARE: estep = 'uamp', mstep = 'exact', a = 1, Tmax = 30,
% nD = G.Lg (THE DELAY-GRID LENGTH, A GRID-DERIVED QUANTITY), AND THE
% SAME INITIALISATION alpha = ones(Q,1).
%
% (1) PC-SBL(b=0.01)  THE INHERITED BUILD (THE PARENT ROUND's ARM).
%     b = 0.01, ABSOLUTE rate, beta = 0.5 (the coupling is ON).
% (2) PC-SBL(paper)   THE PAPER's Eq (26) RATE, TRANSFERRED VERBATIM.
%     b = 1e-4, ABSOLUTE rate, beta = 0.5. **THE ONLY CHANGE WITH
%     RESPECT TO (1) IS b** => A SINGLE-FACTOR COMPARISON.
% (3) PC-SBL(paper_rel) THE 2026-11-15 REPAIR: b = 1e-4 WITH A
%     SCALE-RELATIVE RATE (b_eff = b * b_rel * MEAN(post. 2nd moments)),
%     b_rel = 1 (A UNITS CONVENTION, NOT A TUNED VALUE), beta = 0.5.
% (4) PC-SBL(no-coupling) beta = 0 => THE PRIOR COUPLING IS **OFF**:
%     eta = alpha (NO NEIGHBOUR MIXING) AND THE M STEP TAKES ITS
%     **CLOSED-FORM SEPARABLE BRANCH** anew = (a+1)./(w+b).
%     **THE ONLY CHANGE WITH RESPECT TO (1) IS beta** => A SINGLE-FACTOR
%     COMPARISON.
%
% WHY ALL FOUR RUN ON `tsr_pc_arm_repair` AND NOT ON `v3_pc_arm`:
% `v3_pc_mstep.m`'s SEPARABLE BRANCH (beta == 0) RETURNS **WITHOUT
% ASSIGNING `nsw`** AND THE CALLER DIES ("Output argument nsw (and
% possibly others) not assigned a value"). THAT BRANCH WAS NEVER
% EXERCISED BY THE V3 ROUND (EVERY CONFIGURATION USED beta = 0.5),
% WHICH IS WHY IT SURVIVED THE AUDIT. THE REPAIRED M STEP FIXES ONLY
% THAT MISSING ASSIGNMENT; **THE beta > 0 PATH IS BYTE-FOR-BYTE
% UNCHANGED**. GATE G1 PROVES THE ENGINE SWAP IS BEHAVIOUR-NEUTRAL BY
% REPRODUCING THE UPSTREAM b = 0.01 ROW BIT FOR BIT.
C.pc_b001 = struct('Tmax',30,'beta',0.5,'b',0.01,'nD',40,'a',1, ...
    'estep','uamp','mstep','exact','evidence',true);
C.pc_paper_abs = struct('Tmax',30,'beta',0.5,'b',1e-4,'nD',40,'a',1, ...
    'estep','uamp','mstep','exact','evidence',true);
C.pc_paper_rel = struct('Tmax',30,'beta',0.5,'b',1e-4,'nD',40,'a',1, ...
    'estep','uamp','mstep','exact','evidence',true,'b_rel',1);
C.pc_nocpl = struct('Tmax',30,'beta',0,'b',0.01,'nD',40,'a',1, ...
    'estep','uamp','mstep','exact','evidence',true);

% THE FOUR INSTRUMENTED BUILDS, IN THE ORDER THEY ARE FILED.
C.arm_instrumented_names = {'PC-SBL','PC-SBL(paper)', ...
    'PC-SBL(paper_rel)','PC-SBL(no-coupling)'};
% THE SHORT DISPLAY LABELS OF THE FOUR PC BUILDS (THE NARROW PANELS OF
% FIGURES 2-5 CANNOT CARRY THE LONG LABELS WITHOUT COVERING THE DATA).
C.arm_display_pc = {'PC-SBL (b=0.01)','PC-SBL (paper)','PC-SBL (paper_rel)', ...
    'PC-SBL (no coupling)'};

% ---- the OUTER BUDGET AND THE BOOTSTRAP (THE PARENT ROUND's) ---------
C.T_budget = 30;
C.seed_bootstrap = 391028001;
C.bootstrap_B = 9999;

% ---- the style (the parent round's) -----------------------------------
C.arm_color = [0.45 0.45 0.45; 0.60 0.20 0.75; 0.90 0.00 0.35; ...
               0.00 0.60 0.20; 0.00 0.55 0.75; 0.00 0.35 0.75; ...
               0.85 0.33 0.10];
% ⚠️ ONLY '-', '--', ':', '-.' AND 'none' ARE VALID LineStyle VALUES
% (A SINGLE '.' IS **NOT** ONE OF THEM AND MATLAB REFUSES IT). THERE ARE
% FIVE STYLES FOR SEVEN ARMS, SO THE COLOUR AND THE MARKER CARRY THE
% REST OF THE DISCRIMINATION.
C.arm_ls    = {':','-','--','-.',':','-.','-'};
C.arm_marker= {'d','p','*','^','v','s','o'};
C.font = 'Times New Roman';
C.font_cjk = 'Microsoft YaHei';
C.dpi = 300;
end
