function C = mcl_config()
% MCL_CONFIG -- THE CONFIGURATION OF THE MRF_CLOSED_LOOP_REPAIR_20261111 ROUND.
%
% IDENTITY: MRF_CLOSED_LOOP_REPAIR_20261111
%
% THE ROUND'S SCOPE: THE MRF ARM, FROM THE **FIXED-PARAMETER INFERENCE**
% (PHASE 1) THROUGH THE **PARAMETER LEARNING** (PHASE 2) TO THE
% **ADAPTIVE CLOSED LOOP** (PHASE 3), AND THEN THE PERFORMANCE AND COST
% MEASUREMENT ON THE 490-CASE GRID.
%
% THE PATH IS EXPLICIT. THERE IS NO genpath() ANYWHERE. THE ROUND'S OWN
% src/ COMES FIRST, SO A CANDIDATE CAN NEVER BE SHADOWED.
%
% THE FROZEN TREE, THE SHARED UAMP, THE ORIGINAL A/y/tau, THE TRUTH AND
% THE HISTORICAL RESULTS ARE READ-ONLY. THE PREVIOUS ROUND
% (CONTINUOUS_REPAIR_V3_20261110) IS READ AS EVIDENCE AND FOR ITS
% UNMODIFIED INNER LAYER (v3_mrf_bp / v3_mrf_objective / v3_mrf_mstep),
% NEVER AS A SOURCE OF TRUTH ABOUT ITS CONCLUSIONS.
C.root = fileparts(fileparts(mfilename('fullpath')));
C.identity = 'MRF_CLOSED_LOOP_REPAIR_20261111';
C.src_dir   = fullfile(C.root,'src');
C.probe_dir = fullfile(C.root,'probes');
C.config_dir= fullfile(C.root,'configs');
C.log_dir   = fullfile(C.root,'logs');
C.res_dir   = fullfile(C.root,'results');
C.doc_dir   = fullfile(C.root,'docs');

C.migration   = fileparts(fileparts(C.root));
C.experiments = fileparts(C.root);
C.frozen_root = fullfile(C.migration,'current_program_r2');
C.frozen_common = fullfile(C.frozen_root,'common');
C.frozen_config = fullfile(C.frozen_root,'config');
C.frozen_algo = fullfile(C.frozen_root,'algorithms');
% THE READ-ONLY ROUNDS
C.v3_root    = fullfile(C.experiments,'CONTINUOUS_REPAIR_V3_20261110');
C.valid_root = fullfile(C.experiments,'ALGORITHM_VALIDATION_20261109');
C.perf_root  = fullfile(C.experiments,'ALGO_PERF_20261109');
C.uamp_diag_root = fullfile(C.experiments,'BGMRF_TDLC_UAMP_BP_EM_DIAG_20261029');
C.fulladapt_root = fullfile(C.experiments,'BGMRF_TDLC_OTFS_EQSNR_FULLADAPT_SNR_P_20261104');
C.eqsnr_root = fullfile(C.experiments,'BGMRF_TDLC_OTFS_EQSNR_PQ_KNOWNNOISE_L1_20261102');
C.eqsnr_obs  = fullfile(C.eqsnr_root,'observations');
C.confirm_root = fullfile(C.experiments,'BGMRF_TDLC_OTFS_INTEGER_CP_PAPER_CONFIRM_20261101');
C.perf_run = fullfile(C.experiments,'BGMRF_TDLC_UAMP_BP_EM_PERF_20261029','runs','TDLC_30CH_30ITER_V1');

C.path_add = { C.src_dir, C.probe_dir, ...
    fullfile(C.v3_root,'src'), fullfile(C.v3_root,'probes'), ...
    fullfile(C.valid_root,'src'), fullfile(C.valid_root,'probes'), ...
    fullfile(C.uamp_diag_root,'src'), fullfile(C.fulladapt_root,'src'), ...
    fullfile(C.perf_root,'src'), ...
    C.frozen_common, C.frozen_config };

% ---- the cases (the INSTRUCTION'S PRIORITY: THE WORST FIRST) -------------
C.mrf_worst = [15 20];        % the INSTRUCTION: SNR 15 and 20 dB FIRST
C.mrf_rest  = [10 30];        % then 10 and 30 dB
C.ci_diag   = [111 145 180];
C.snr_diag  = [15 20 30];
C.ci_full   = 111:180;
C.snr_full  = 0:5:30;
C.n_full    = numel(C.ci_full)*numel(C.snr_full);   % 490
C.P         = 588;
C.seed      = 20261111;

% ======================================================================
% THE PRE-REGISTERED QUANTITIES (BEFORE ANY CANDIDATE RESULT)
% ======================================================================
% THE PER-COMPONENT ACCEPTANCE TOLERANCES. THE RESIDUAL OF EACH
% COMPONENT IS NORMALISED BY ITS OWN SCALE, AND EVERY COMPONENT MUST
% BE WITHIN ITS OWN TOLERANCE FOR `window` CONSECUTIVE ROUNDS. THE
% ABSOLUTE AND THE RELATIVE FORM ARE BOTH GIVEN, AND THE ACTUAL STEP
% SIZE IS RECORDED SO THAT A SMALL DAMPING CANNOT MANUFACTURE A
% CONVERGENCE.
C.comp = struct( ...
    'h',        struct('rel',1e-8, 'abs',1e-12), ...   % the estimate
    'g',        struct('rel',1e-8, 'abs',1e-12), ...   % the UAMP Onsager message
    'vv',       struct('rel',1e-8, 'abs',1e-14), ...   % the belief variance
    'rho',      struct('rel',1e-8, 'abs',1e-10), ...   % the posterior belief
    'v',        struct('rel',1e-8, 'abs',1e-12), ...   % the activity variance
    'theta',    struct('rel',1e-8, 'abs',1e-12));  % the parameters
C.window      = 5;      % the consecutive stable rounds
% THE RELAXATION (THE STABILISATION CANDIDATE): THE PER-COMPONENT
% FULL-STATE RELAXATION x <- (1-d)x + d F(x). IT IS A **PATH** CHANGE
% AND NOT A MODEL, AN OBJECTIVE OR A FIXED-POINT CHANGE: FOR EVERY
% COMPONENT, G(x) = x <=> F(x) = x (d <> 0). THE VALUES BELOW ARE THE
% ONES MEASURED IN PHASE 1 (THE FULL RELAXATION AT d = 0.20 CONVERGED
% ON EVERY DIAGNOSTIC CASE).
% THE MEASURED WINNER (PHASE 1, 9/9 DIAGNOSTIC CASES): THE RELAXATION
% OF h, g AND v AT d = 0.30 (THE GATE AT ROUND 120-164, THE CLOSING
% UNDAMPED RESIDUAL <= 2.6e-09). **rho IS NOT RELAXED**: THE VARIANTS
% WITH THE rho RELAXATION PASS **0/9** (A NEGATIVE RESULT), AND WITH
% rho_damp = 0 THE REGISTERED ACTIVITY-STATISTIC INCONSISTENCY NEVER
% ENTERS AT ALL.
C.relax = struct('h',0.30,'g',0.30,'rho',0,'v',0.30,'T',300);
% THE TWO REGISTERED VERSIONS OF THE LEARNING OBJECTIVE
% ---------------------------------------------------------------------
% V1  'registered'  THE **REGISTERED** OBJECTIVE: THE PRIOR BP IS
%     RE-INITIALISED FROM ZERO MESSAGES AT EVERY EVALUATION. IT IS
%     **EXACT** ON A TREE (THE MEASURED ERROR 1.3e-11) BUT IT IS
%     **DISCONTINUOUS** IN theta WHERE THE BP SWITCHES BRANCH (THE
%     MEASURED CUSP: THE PRIOR's ACTIVITY FLIPS SIGN ACROSS THE SEARCH
%     DIRECTION, results/phase2b_profile.csv).
% V2  'continue'    THE **BRANCH-CONTINUED** OBJECTIVE: THE PRIOR BP IS
%     WARM-STARTED FROM THE BASE POINT's MESSAGES, SO THE LINE SEARCH
%     FOLLOWS ONE BRANCH AND THE OBJECTIVE IS CONTINUOUS ALONG THE
%     DIRECTION (THE LEARNING THEN CONVERGES). **IT IS A DIFFERENT
%     TARGET**: ON A TREE ITS VALUE DIFFERS FROM THE EXACT ONE BY
%     3.3e-04 ... 3.9e-01 (THE BP's MESSAGE MAP HAS MORE THAN ONE
%     FIXED POINT AND THE WARM START SELECTS ANOTHER), SO IT IS **NOT**
%     AN EQUIVALENT REFORMULATION AND IT IS **LISTED AS A SEPARATE
%     VERSION** (THE INSTRUCTION's "MODEL OR PRIOR CHANGES ARE LISTED AS
%     SEPARATE VERSIONS").
C.mstep_version = struct('registered','V1_the_registered_objective', ...
    'continue','V2_the_branch_continued_objective');
% THE M STEP's OPTIONS OF THE CANDIDATE (BOTH VERSIONS SHARE THEM):
%   grad_mode  'auto'    THE FINITE DIFFERENCE WHEN THE BRANCH IS
%                       CONSISTENT (THE REGISTERED GRADIENT), THE
%                       **ANALYTIC (ENVELOPE) GRADIENT** WHEN IT IS NOT
%                       (THE ENVELOPE GRADIENT IS THE EXACT DERIVATIVE
%                       OF THE REGISTERED OBJECTIVE ON THE BASE BRANCH:
%                       THE MEASURED ERROR ON A TREE IS 1e-09 ... 1e-12).
%   linemode   'scan1d'  THE ONE-DIMENSIONAL MAXIMISATION ALONG THE SAME
%                       DIRECTION (THE REGISTERED LADDER's FLOOR, 0.05/16
%                       = 3.1e-03, IS FAR TOO COARSE: THE MEASURED
%                       OPTIMUM IS ~7e-04).
%   step_cap   0.05      THE REGISTERED STEP CAP (THE OPTIMUM MUST NOT
%                       CARRY THE PARAMETERS ACROSS THE WHOLE BOX).
%   scan_refine 6        THE GOLDEN-SECTION REFINEMENT (IT COSTS 7 MORE
%                       OBJECTIVE EVALUATIONS AND IT IMPROVES THE
%                       MEASURED GAIN FROM +0.0687 TO +0.0952).
C.mstep_opts = struct('linemode','scan1d','policy_tag','skip_all', ...
    'bp',struct(),'grad_probe',[1e-3 1e-4],'growth',1,'step0',[], ...
    'scan_grid',[],'scan_refine',6,'scan_rho',3,'step_cap',0.05, ...
    'grad_mode','auto','branch_tol',1e-3);
C.max_step_frac = 0.5;  % THE ACTUAL STEP MUST NOT BE A SMALL FRACTION
                          % OF THE UNDAMPED ONE (A DAMPED STEP CANNOT
                          % MANUFACTURE A CONVERGENCE): THE ACCEPTANCE
                          % ALSO REQUIRES max|actual change| >= THIS
                          % FRACTION OF THE UNDAMPED CHANGE, OR THE
                          % COMPONENT IS EXCLUDED FROM THE WINDOW.
C.min_actual_frac = 0.1;

% THE INNER-SOLVER TOLERANCES (THE REGISTERED ONES, FROM fa_config)
C.tol = struct( ...
    'bp_prior_abs',   1e-9, ...  % the registered prior BP residual
    'bp_post_abs',    1e-6, ...  % the registered posterior BP residual
    'bp_prior_rel',   1e-3, ...  % the RELATIVE criterion (the scale-relative)
    'mstep_rel',      1e-8, ...  % the relative KKT residual of the M step
    'outer_rel',      1e-6, ...  % the outer convergence criterion
    'algebraic_rel',  1e-10,...  % the algebraic identities
    'fd_rel',         1e-5, ...  % the finite-difference gradients
    'fd_branch_rel',  1e-3);     % the FD must agree across the step sizes

% THE FAILURE MODES (COUNTED SEPARATELY FROM THE SUCCESSES)
C.fail = struct( ...
    'nonfinite',      'a non-finite state, statistic or parameter', ...
    'bp_not_conv',    'an inner BP did not reach its residual target', ...
    'm_not_attempted','the M step was never attempted in the window', ...
    'm_rejected',     'the M step was attempted and rejected', ...
    'residual_up',    'a per-component residual rose inside the window', ...
    'budget',         'the outer budget was exhausted without stability');

% THE COST METRICS (REPORTED SEPARATELY FROM THE ACCURACY)
C.cost = struct( ...
    'wall_total_s',   1, ...
    'wall_per_round_s',1, ...
    'inner_bp_iters', 1, ...
    'inner_m_steps',  1, ...
    'extra_map_eval', 1);

% THE FUNCTIONS WHOSE RESOLVED LOCATION MUST BE RECORDED (A SAME-NAME
% SHADOWING MUST BE VISIBLE)
C.shadow_check_names = { ...
    'mcl_config','mcl_step','mcl_run','mcl_bp','mcl_objective','mcl_mstep', ...
    'v3_config','v3_check','v3_load_case','v3_mrf_arm','v3_mrf_bp', ...
    'v3_mrf_objective','v3_mrf_mstep','av_mrf_learn_bp_v2','av_mrf_objective_v2', ...
    'av_mrf_mstep_v2','av_mrf_project_v2','av_mrf_fd_grad_v2', ...
    'av_mrf_envelope_grad_v2','av_mrf_pair_beliefs_v2','av_mrf_arm_v2', ...
    'fa_config','fa_truth','fa_nmse','tud_grid','tud_config','tud_emv', ...
    'tud_uamp_linear','uamp_likelihood_paper_local','uamp5_config_v1'};

% ======================================================================
% THE PATH ORDER: THE ROUND'S OWN DIRECTORIES COME **FIRST**
% ======================================================================
% `addpath` APPENDS BY DEFAULT, SO A CALLER THAT ADDS THE READ-ONLY
% DIRECTORIES WOULD PUT A SAME-NAME FUNCTION **BEFORE** THE ROUND'S OWN
% CANDIDATE. THE PROVENANCE PROBE MEASURED EXACTLY THAT (THE FIRST THREE
% ENTRIES WERE THE FROZEN config/common AND A READ-ONLY ROUND), WHICH
% WOULD HAVE MADE THE ALGORITHM DEPEND ON THE CALLER'S ORDER. THE ROUND
% PREPENDS ITS OWN DIRECTORIES HERE, SO THE ORDER IS **ALWAYS** THE
% SAME, NO MATTER WHAT THE CALLER DID.
for k=1:numel(C.path_add), addpath(C.path_add{k},'-end'); end
addpath(C.src_dir,'-begin');
addpath(C.probe_dir,'-begin');
end
