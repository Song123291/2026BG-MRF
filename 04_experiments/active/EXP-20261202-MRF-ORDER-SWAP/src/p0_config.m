function C = p0_config()
%P0_CONFIG -- THE CONFIGURATION OF EXP-20261202-MRF-ORDER-SWAP.
%
% IDENTITY: EXP-20261202-MRF-ORDER-SWAP
%
% EVERY PATH IS DERIVED FROM THIS FILE's OWN LOCATION, SO NO NON-ASCII
% LITERAL APPEARS IN THE SOURCE.  THE READ-ONLY ROOTS ARE **NAMED BY THE
% FROZEN ARM ITSELF**: tud_config.m CARRIES THE ABSOLUTE PATH OF THE
% FROZEN PERF ROUND, AND THE EXPERIMENTS ROOT IS ITS PARENT.  THE CHINESE
% PARENT DIRECTORY IS THEREFORE NEVER WRITTEN IN THE SOURCE, AND IT IS
% NEVER GUESSED: IT IS READ BACK FROM THE FROZEN FILE.
%
% THE THREE FROZEN INPUTS OF A CASE (READ-ONLY, NEVER WRITTEN):
%   THE MATRIX      <perf_run>/matrices/A_P{P}.mat
%   THE OBSERVATION <eqsnr_obs>/m1_c{ci}_P{P}_E{sn}.mat   (y, tau)
%   THE TRUTH       <confirm_truth>/TEST_c{ci}.mat          (H, h)
% THEY ARE THE **SAME BYTES** THE DELIVERED MRF ROUND CONSUMED, SO THE
% BASELINE VARIANT MUST REPRODUCE THAT ROUND's REGISTERED NUMBERS (GATE G1).
C.identity = 'EXP-20261202-MRF-ORDER-SWAP';
C.root  = fileparts(fileparts(mfilename('fullpath')));
C.src   = fullfile(C.root,'src');
C.res   = fullfile(C.root,'results');
C.logs  = fullfile(C.root,'logs');
C.tools = fullfile(C.root,'tools');
C.data  = fullfile(C.root,'data');

% ---- the read-only roots, NAMED BY THE FROZEN ARM ---------------------
addpath(C.src);
Ct = tud_config();
% base_root IS <...>/experiments/BGMRF_TDLC_UAMP_BP_EM_PERF_20261029, SO
% ITS PARENT IS THE EXPERIMENTS ROOT THAT HOLDS EVERY FROZEN ROUND.
C.experiments = fileparts(Ct.base_root);
assert(exist(C.experiments,'dir')>0,'P0:ROOT','the experiments root is missing: %s',C.experiments);

C.perf_run      = fullfile(C.experiments,'BGMRF_TDLC_UAMP_BP_EM_PERF_20261029','runs','TDLC_30CH_30ITER_V1');
C.eqsnr_obs     = fullfile(C.experiments,'BGMRF_TDLC_OTFS_EQSNR_PQ_KNOWNNOISE_L1_20261102','observations');
C.confirm_truth = fullfile(C.experiments,'BGMRF_TDLC_OTFS_INTEGER_CP_PAPER_CONFIRM_20261101','truth');
C.delivered_res = fullfile(C.experiments,'MRF_CLOSED_LOOP_REPAIR_20261111','results');

% ---- the geometry and the budget (THE REGISTERED ONES) ------------------
C.P = 588;                       % THE DELIVERED MRF ROUND's P
% THE THREE DELIVERED DIAGNOSTIC CHANNELS AND THREE SNRs (C.ci_diag /
% C.snr_diag IN mcl_config.m).  THE LIST IS PRE-REGISTERED IN card.md.
C.ci_list  = [111 145 180];
C.snr_list = [0 15 30];
C.T_budget = 30;                % THE REGISTERED OUTER BUDGET

% ---- the variants (SEE card.md Sec.2) -----------------------------------
% V0_baseline     THE FROZEN ARM, THE REGISTERED STAGE ORDER (7 THEN 8).
%                 ITS IDENTITY MUST EQUAL THE DELIVERED ROUND's BASE ROW.
% V1_swap78       THE SAME, WITH STAGES 8 AND 7 SWAPPED.
% V2_grid_coarse  V0 WITH A COARSER M-STEP STEP GRID.
% V3_grid_fine    V0 WITH A FINER M-STEP STEP GRID.
% THE STEP GRID IS THE M-STEP's OWN OPTION (opts.scan_grid), SO THE GRID
% VARIANTS ARE A **CONFIGURATION** CHANGE AND TOUCH NO SOURCE.
% ---- the variants (SEE card.md Sec.2 AND Sec.7a) -----------------------
% EVERY CONTRAST IS **SINGLE-FACTOR**, AND EVERY VARIANT HAS A DELIVERED
% COUNTERPART TO BE CHECKED AGAINST (GATE G1).
%
% V0_scan1d_default THE REFERENCE: THE DELIVERED **MSTEP_FIX** ARM's
%   OPTIONS VERBATIM (THE 1-D MAXIMISATION MODE, THE DEFAULT STEP GRID).
%   ITS REGISTERED NUMBERS ARE IN THE DELIVERED TABLE (THE G1 REFERENCE).
% V1_swap78         V0 WITH STAGES 8 AND 7 SWAPPED.  THE **ONLY** VARIABLE
%   IS THE STAGE ORDER.
% V2_grid_coarse    V0 WITH A COARSER STEP GRID.  THE **ONLY** VARIABLE IS
%   THE GRID.  (THE GRID EXISTS ONLY IN THE 1-D MAXIMISATION MODE, SO THE
%   GRID CONTRAST MUST BE TAKEN AGAINST V0, NOT AGAINST THE FIXED-STEP MODE.
%   THE CARD's ORIGINAL V2/V3 MATRIX HAD THIS CONFOUND: ITS "COARSE" AND
%   "FINE" GRIDS WERE COMPARED AGAINST A FIXED-STEP BASELINE WHOSE MODE
%   IGNORES THE GRID ENTIRELY.  THE MATRIX IS CORRECTED HERE AND THE
%   CORRECTION IS REGISTERED IN Sec.7a.)
% V3_grid_fine      V0 WITH A FINER STEP GRID.
% V4_registered     THE DELIVERED **BASE** ARM's OPTIONS VERBATIM (THE
%   REGISTERED FIXED-STEP MODE).  ITS REGISTERED NUMBERS ARE THE OTHER G1
%   REFERENCE.  IT IS ALSO THE VARIANT THAT PROVES THE REFACTORING DID
%   NOT CHANGE THE FROZEN ARM's BEHAVIOUR AT ALL.
C.variants = struct( ...
  'name',{'V0_scan1d_default','V1_swap78','V2_grid_coarse','V3_grid_fine','V4_registered'}, ...
  'stage_order',{'v_first','mstep_first','v_first','v_first','v_first'}, ...
  'grid',{'','','coarse','fine',''}, ...
  'fixed_step_mode',{false,false,false,false,true});
% EVERY CONTRAST MUST BE **SINGLE-FACTOR**.  THE DECLARED GRID OF EACH
% VARIANT IS **CHECKED AGAINST THE EFFECTIVE ONE** (n_grid) BY THE
% INDEPENDENT CHECKER (tools/verify_results.py): A FIRST RUN OF THIS ROUND
% GAVE V1_swap78 THE COARSE GRID **BY MISTAKE**, SO ITS "STAGE ORDER"
% CONTRAST ALSO CHANGED THE GRID.  THE ACCIDENT WAS CAUGHT ONLY BECAUSE THE
% EFFECTIVE n_grid WAS **WRITTEN INTO EVERY ROW** AND COMPARED.

% THE TWO STEP GRIDS: THE COARSE ONE IS THE REGISTERED HALVING LADDER,
% THE FINE ONE SPANS THE REGISTERED RANGE WITH TWICE THE DENSITY.  BOTH
% CONTAIN THE REGISTERED STEP 0.05, SO NEITHER IS ARBITRARY.
C.grid_coarse = [0.05 0.025 0.0125 0.00625 0.003125];
C.grid_fine   = logspace(-4,log10(0.05),47);
% THE GRID IS USED ONLY IN THE 1-D MAXIMISATION MODE; THE REGISTERED
% FIXED-STEP MODE IS 'registered' AND IGNORES opts.scan_grid.
C.linemode_grid = 'scan1d';
C.linemode_base = 'registered';

% ---- the budget (GATE G5: CALLS AND WALL CLOCK ARE SEPARATE) ----------
C.max_calls = numel(C.variants) * numel(C.ci_list) * numel(C.snr_list);   % 5 x 3 x 3 = 45
C.max_wall_s = 4 * 3600;
end
