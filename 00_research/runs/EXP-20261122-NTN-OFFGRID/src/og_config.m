function C = og_config()
%OG_CONFIG -- THE CONFIGURATION OF EXP-20261122-NTN-OFFGRID.
%
% IDENTITY: EXP-20261122-NTN-OFFGRID
%
% WHAT THIS ROUND IS: THE **OFF-GRID / FRACTIONAL-DELAY MISMATCH CONTROL**.
% THE PARENT PROGRAM'S TRUTH IS THE **INTEGER-GRID PATH MAP**: THE GAIN OF
% EVERY RAY ROUNDED ONTO (round(delay/Ts), round(doppler/dnu)). THE
% OBSERVATION AND THE SCORE SHARE THAT ROUNDING, SO THE **QUANTISATION
% ERROR IS CANCELLED INSIDE THE SCORE**.
%
% THIS ROUND KEEPS THE **CONTINUOUS** TRUTH AND ASKS THE REVIEWER's
% QUESTION: DOES THE LOSS OF THE QUANTISATION CHANGE THE ORDER OF THE ARMS?
%
% TWO WORLDS, ONE SET OF SEEDS, ONE BUDGET, TWO SCORERS:
%   'GRID'    THE OBSERVATION IS BUILT FROM THE ROUNDED TRUTH (THE
%             UPSTREAM PROTOCOL, BIT FOR BIT) -- THE CONTROL.
%   'OFFGRID' THE OBSERVATION IS BUILT FROM THE **CONTINUOUS** TRUTH
%             (THE ENERGY-PRESERVING FRACTIONAL-BIN SPLIT).
% AND IN BOTH WORLDS BOTH SCORERS ARE COMPUTED:
%   SC_I  THE FROZEN SCORE (nt6_score) AGAINST THE INTEGER-GRID TRUTH.
%   SC_C  THE NEW CONTINUOUS SCORE (og_score_cont) AGAINST THE CONTINUOUS
%         TRUTH. IT IS BITWISE IDENTICAL TO SC_I WHEN THE TRUTH IS ON-GRID.
%
% EVERY PATH IS DERIVED FROM THIS FILE's OWN LOCATION, SO NO NON-ASCII
% LITERAL APPEARS IN THE SOURCE.
%
% THE NTN GRID CONSTANTS BELOW ARE **VERBATIM** FROM
% EXP-20261122-NTN-PCVARIANTS/src/pv_config.m, WHICH IS ITSELF VERBATIM
% FROM EXP-20261120-NTN-SIX-ARM/src/nt6_config.m. THE GRID-WORLD HASH
% GATE (M5) PROVES, SLOT BY SLOT, THAT THE REBUILT GRID OBSERVATION IS
% THE ONE THE UPSTREAM SAW.

% ---- THE PARENT's src IS PUT ON THE PATH FIRST --------------------------
% og_config CALLS THE PARENT's nt6_config() (READ-ONLY) AND OVERRIDES ONLY
% WHAT THIS ROUND CHANGES.
this_dir    = fileparts(mfilename('fullpath'));
round_dir   = fileparts(this_dir);
research    = fileparts(fileparts(round_dir));
project     = fileparts(research);
parent_root = fullfile(research,'runs','EXP-20261120-NTN-SIX-ARM');
parent_src  = fullfile(parent_root,'src');
assert(exist(parent_src,'dir')==7,'OG:CFG','the parent src is missing: %s',parent_src);
addpath(parent_src,'-begin');

C = nt6_config();
assert(strcmp(C.identity,'EXP-20261120-NTN-SIX-ARM'),'OG:CFG', ...
    'the parent config has the wrong identity: %s',C.identity);

C.identity = 'EXP-20261122-NTN-OFFGRID';
C.root     = round_dir;
C.src_dir  = this_dir;
C.res_dir  = fullfile(C.root,'results');
C.fig_dir  = fullfile(C.root,'figures');
C.data_dir = fullfile(C.root,'data');
C.log_dir  = fullfile(C.root,'logs');
C.evidence_dir = fullfile(C.root,'evidence');
C.report_dir   = fullfile(C.root,'report');
C.research = research;
C.project  = project;
C.parent_src = parent_src;

% ---- THE READ-ONLY UPSTREAM ROUNDS (THE ROWS COMPARED BY GATES M5/M6) --
C.curve_root = fullfile(research,'runs','EXP-20261120-NTN-SIX-ARM-CURVE');
C.curve_case = fullfile(C.curve_root,'results','case');
C.pcrel_root = fullfile(research,'runs','EXP-20261122-NTN-PCREL');
C.pcrel_case = fullfile(C.pcrel_root,'results','case');
C.pcvar_root = fullfile(research,'runs','EXP-20261122-NTN-PCVARIANTS');
C.pcvar_case = fullfile(C.pcvar_root,'results','case');

% ---- THE PATH LIST ------------------------------------------------------
% THIS ROUND's OWN src FIRST, THEN THE PARENT's src, THEN THE PARENT's
% READ-ONLY ROOTS IN THE PARENT's ORDER. THE TSR ROOT IS **DROPPED**:
% THIS ROUND CARRIES ITS OWN BIT-IDENTICAL COPIES OF tsr_pc_arm_repair.m
% AND tsr_pc_mstep_repair.m (THE PCVARIANTS ROUND's OWN REASON: PUTTING
% THE TSR ROOT ON THE PATH WOULD BRING THAT ROUND's WHOLE DRIVER SET INTO
% SCOPE). nt6_paths ADDS EACH ENTRY WITH '-begin', SO THE EFFECTIVE ORDER
% IS THE REVERSE OF THE LIST; GATE M11 CHECKS THE SENTINEL RESOLUTION.
C.path_add = [{C.src_dir, parent_src}, C.path_add(2:end-1)];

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
C.ntn.v_ue_kmh = 500;
C.ntn.snr_grid = 0:5:30;                         % 7 points
C.ntn.seed_noise_base = 612614001;
C.ntn.seed_matrix = 612614101;
C.tdlc.rng_algorithm = 'mt19937ar';

% ---- THE CANDIDATE SET RULE (THE PARENT's, VERBATIM) -------------------
C.ntn.ds_design_points_s = [4.57088189615e-08 1.01486599658e-08 2.05869162815e-07];
C.ntn.profile_max_norm_delay = 5.7392;
C.ntn.k_min = -ceil((C.ntn.fc_Hz*(C.ntn.v_ue_kmh/3.6)/C.ntn.c_light)/C.ntn.dnu_Hz);
C.ntn.k_max =  ceil((C.ntn.fc_Hz*(C.ntn.v_ue_kmh/3.6)/C.ntn.c_light)/C.ntn.dnu_Hz);
C.ntn.l_min = 0;
C.ntn.l_max = ceil((max(C.ntn.ds_design_points_s)*C.ntn.profile_max_norm_delay)/C.ntn.dtau_s);
C.ntn.p_ratio = 0.7;
C.ntn.Q = (C.ntn.k_max - C.ntn.k_min + 1) * (C.ntn.l_max - C.ntn.l_min + 1);
C.ntn.P = round(C.ntn.p_ratio * C.ntn.Q);         % Q = 340, P = 238

% ======================================================================
% THE TWO WORLDS
% ======================================================================
% 'GRID'    THE OBSERVATION IS BUILT FROM THE ROUNDED PATH MAP. THE
%           GRID-WORLD OBSERVATION MUST BE BITWISE THE UPSTREAM's (GATE M5).
% 'OFFGRID' THE OBSERVATION IS BUILT FROM THE CONTINUOUS TRUTH's SPLIT
%           REPRESENTATION (og_split): THE ENERGY-PRESERVING FRACTIONAL-BIN
%           SPLIT (THE EXP-20261122-NTN-CFORESID ROUND's 'split' MODEL).
C.og.worlds = {'GRID','OFFGRID'};
C.og.world_ids = {'GRID','OFFGRID'};
% THE SCORERS: THE FROZEN ONE AND THE NEW ONE.
C.og.scorers = {'SC_I','SC_C'};
% THE CONTINUOUS REPRESENTATION THAT GENERATES THE OFFGRID OBSERVATION.
C.og.split_model = 'energy_preserving_fractional_bin_split';
% THE BLAS THREAD COUNT IS PART OF THE ROUND's IDENTITY: THE INPUT HASH OF
% THE OBSERVATION DEPENDS ON IT IN THE LAST BITS (EXP-20261122-NTN-CFORESID
% FOUND THAT THE UPSTREAM's HASH IS REPRODUCED **ONLY** AT 6 THREADS).
C.og.max_num_comp_threads = 6;
% THE SEED REUSE DECLARATION (THE SEED KEYS ARE THE UPSTREAM's).
C.og.seed_reuse = [ ...
    'the operator seed (612614101), the noise seeds (612614001+1000*case_index) ' ...
    'and the 40 NTN channels are REUSED from EXP-20261120-NTN-SIX-ARM-CURVE ' ...
    'and EXP-20261112-NTN-SCENARIO; THIS ROUND CHANGES THE **SCORING/TARGET ' ...
    'CONVENTION** (and, in the OFFGRID world, the observation that follows from ' ...
    'it), NOT THE CHANNELS => THIS ROUND IS **NOT** AN INDEPENDENT CONFIRMATION.'];

% ======================================================================
% THE SEVEN ARMS (THE PCVARIANTS ROUND's SET, VERBATIM)
% ======================================================================
C.arm_names = {'E-SBL','PC-SBL','PC-SBL(paper)','PC-SBL(paper_rel)', ...
               'PC-SBL(no-coupling)','BG','BG+MRF'};
C.arm_ids   = {'UAMP_NIGPRIOR','PC_CANDIDATE_UAMPE','PC_CANDIDATE_PAPER_ABS', ...
               'PC_CANDIDATE_PAPER_REL','PC_CANDIDATE_NOCPL','UAMP_BG_EMV', ...
               'MCL_CLOSED_LOOP_V1'};
C.arm_display = {'E-SBL','PC-SBL (b=0.01)','PC-SBL (paper, b=1e-4)', ...
                 'PC-SBL (paper_rel, b=1e-4)','PC-SBL (no coupling, beta=0)', ...
                 'BG','BG+MRF'};
% THE FOUR PC BUILDS: THE **ONLY** ALGORITHM CONFIGS OF THIS ROUND.
% THEY ARE VERBATIM FROM EXP-20261122-NTN-PCVARIANTS/src/pv_config.m.
C.pc_b001 = struct('Tmax',30,'beta',0.5,'b',0.01,'nD',40,'a',1, ...
    'estep','uamp','mstep','exact','evidence',true);
C.pc_paper_abs = struct('Tmax',30,'beta',0.5,'b',1e-4,'nD',40,'a',1, ...
    'estep','uamp','mstep','exact','evidence',true);
C.pc_paper_rel = struct('Tmax',30,'beta',0.5,'b',1e-4,'nD',40,'a',1, ...
    'estep','uamp','mstep','exact','evidence',true,'b_rel',1);
C.pc_nocpl = struct('Tmax',30,'beta',0,'b',0.01,'nD',40,'a',1, ...
    'estep','uamp','mstep','exact','evidence',true);

% ---- THE OUTER BUDGET AND THE BOOTSTRAP (THE UPSTREAM's) --------------
C.T_budget = 30;
C.seed_bootstrap = 391028001;
C.bootstrap_B = 9999;

% ---- THE STYLE (THE UPSTREAM's) ----------------------------------------
C.arm_color = [0.45 0.45 0.45; 0.60 0.20 0.75; 0.90 0.00 0.35; ...
               0.00 0.60 0.20; 0.00 0.55 0.75; 0.00 0.35 0.75; ...
               0.85 0.33 0.10];
C.arm_ls    = {':','-','--','-.',':','-.','-'};
C.arm_marker= {'d','p','*','^','v','s','o'};
C.font = 'Times New Roman';
C.font_cjk = 'Microsoft YaHei';
C.dpi = 300;
end
