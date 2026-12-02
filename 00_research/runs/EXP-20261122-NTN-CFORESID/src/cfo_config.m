function C = cfo_config()
%CFO_CONFIG -- THE CONFIGURATION OF EXP-20261122-NTN-CFORESID.
%
% IDENTITY: EXP-20261122-NTN-CFORESID
%
% THE ROUND's CONFIG IS **THE PARENT ROUND's CONFIG, REUSED**. THIS FUNCTION
% CALLS nt6_config() (THE PARENT ROUND's OWN CONFIG, READ-ONLY) AND
% OVERRIDES ONLY WHAT THIS ROUND CHANGES:
%
%   * THE IDENTITY, THE ROOT, THE RESULTS/LOGS DIRECTORIES;
%   * THE PATH LIST (THIS ROUND's OWN src IS ADDED IN FRONT OF THE PARENT's);
%   * THE LIST OF RESIDUAL-CFO CONDITIONS;
%   * THE BLAS THREAD COUNT (THE EXECUTION ENVIRONMENT OF THE UPSTREAM).
%
% EVERYTHING ELSE (THE SCENE, THE GRID, THE CANDIDATE SET, THE SEEDS, THE
% SIX ARMS, THE BOOTSTRAP) IS **INHERITED VERBATIM**, SO THE PARENT's
% DELIVERED NUMBERS ARE THE REFERENCE OF THIS ROUND.
%
% NO NON-ASCII LITERAL APPEARS IN THIS SOURCE (THE PARENT's RULE): EVERY
% PATH IS DERIVED FROM THIS FILE's OWN LOCATION.

% ---- THE PARENT's src IS PUT ON THE PATH FIRST ------------------------
% cfo_config CALLS THE PARENT's nt6_config(), WHICH LIVES IN THE PARENT's
% src. THE PARENT ROUND IS NAMED EXPLICITLY: IT IS A FROZEN DELIVERABLE
% AND ITS IDENTITY IS ASSERTED BELOW.
this_dir    = fileparts(mfilename('fullpath'));
round_dir   = fileparts(this_dir);
research    = fileparts(fileparts(round_dir));
project     = fileparts(research);
parent_root = fullfile(research,'runs','EXP-20261120-NTN-SIX-ARM');
parent_src  = fullfile(parent_root,'src');
assert(exist(parent_src,'dir')==7,'CFO:CFG', ...
    'the parent src is missing: %s',parent_src);
addpath(parent_src,'-begin');

C = nt6_config();
assert(strcmp(C.identity,'EXP-20261120-NTN-SIX-ARM'),'CFO:CFG', ...
    'the parent config has the wrong identity: %s',C.identity);
assert(strcmp(C.src_dir,parent_src),'CFO:CFG', ...
    'the parent config does not live in the expected src: %s',C.src_dir);

C.identity = 'EXP-20261122-NTN-CFORESID';
C.root     = round_dir;
C.src_dir  = this_dir;
C.res_dir  = fullfile(C.root,'results');
C.log_dir  = fullfile(C.root,'logs');
C.research = research;
C.project  = project;
C.parent_src = parent_src;

% THE UPSTREAM ROUND WHOSE DELIVERY IS THE REFERENCE OF CONDITION A: THE
% EXTENDED-SNR-CURVE ROUND (0:5:30 dB, 40 CASES, THE SAME SEEDS).
C.upstream_curve = fullfile(research,'runs','EXP-20261120-NTN-SIX-ARM-CURVE');

% THE PATH LIST: THIS ROUND's OWN src FIRST, THEN THE PARENT's src, THEN
% THE PARENT's READ-ONLY ROOTS IN THE PARENT's ORDER. (nt6_paths USES
% addpath(...,'-begin'), SO THE LIST IS EFFECTIVELY REVERSED; THE SENTINEL
% RESOLUTION IS ASSERTED IN cfo_checks, GATE G13.)
C.path_add = [{C.src_dir, parent_src}, C.path_add(2:end)];

% ---- THE SCENE IS THE PARENT's SCENE, UNTOUCHED -----------------------
% THE SNR GRID IS THE PARENT'S CURVE ROUND's GRID (0:5:30 dB) AND THE
% CASE LIST IS THE PARENT's DELIVERED CASE DIRECTORY.
C.ntn.snr_grid = 0:5:30;

% ---- THE RESIDUAL-CFO CONDITIONS --------------------------------------
% THE MODEL (CARD Sec.3):
%   THE RECEIVER's PUBLIC-DOPPLER COMPENSATION LEAVES A RESIDUAL df.
%   EVERY RAY's DOPPLER IS DISPLACED BY df:
%       nu_resid(p) = nu_local(p) + df
%   AND THE INTEGER-GRID PATH MAP IS RE-QUANTISED ON THE RECEIVER's GRID.
%   THE CHANNEL OF RECORD (THE TRUTH) IS **NOT** CHANGED: IT STAYS THE
%   IDEAL (df = 0) MAP. THE ESTIMATOR IS TOLD NOTHING ABOUT df.
%
% THE TWO TARGET-QUANTISATION MODELS:
%   'snap'  THE NEAREST-BIN RULE (THE PARENT's OWN RULE, round()).
%   'split' THE ENERGY-PRESERVING FRACTIONAL-BIN SPLIT: A RAY AT
%           FRACTIONAL POSITION f = floor(f) + frac IS SPLIT INTO
%           g*sqrt(1-frac) AND g*sqrt(frac) ON THE TWO ADJACENT BINS.
%           (THE ENERGY IS EXACTLY PRESERVED, SO THE SNR IS UNCHANGED.)
%
% THE DOPPLER RESOLUTION OF THE NTN GRID: dnu = df_Hz/N = 117.1875 Hz.
C.cfo.dnu_Hz       = C.ntn.dnu_Hz;
C.cfo.dnu_rational = '15000/128';
% THE RNG STREAM OF THE PER-CASE RANDOM RESIDUAL: A DEDICATED STREAM,
% SEEDED FROM THE SLOT's NOISE SEED PLUS THIS OFFSET, SO IT IS
% INDEPENDENT OF THE NOISE STREAM AND FULLY DETERMINISTIC.
C.cfo.random_seed_offset = 7070701;

% THE EXECUTION ENVIRONMENT OF THE UPSTREAM. THE INPUT HASH IS THE
% SHA-256 OF {A, y, tau, snr} AND IT IS SENSITIVE TO THE BLAS THREAD
% COUNT: THE SUMMATION ORDER INSIDE A*y AND INSIDE A*z_Q DEPENDS ON IT,
% SO THE LAST BITS OF THE OBSERVATION MOVE WITH IT. THE UPSTREAM's HASH
% (f614b6e2... ON MAIN01_S00) IS REPRODUCED **ONLY** AT THIS COUNT. THE
% VALUE IS MATLAB's DEFAULT ON THIS MACHINE; IT IS PINNED HERE SO THAT
% THE ROUND IS REPRODUCIBLE AND SO THAT THE UPSTREAM's HASH IS
% REPRODUCIBLE (GATE G1). (tools/probe_threads.m IS THE SCAN.)
C.cfo.max_num_comp_threads = 6;

% THE CONDITION LIST. THE FIRST ONE IS THE CONTROL (df = 0): IT MUST
% REPRODUCE THE PARENT's DELIVERY BIT FOR BIT.
C.cfo.conditions = local_conditions();
end
% ------------------------------------------------------------------------
function K = local_conditions()
% THE CONDITION TABLE. EACH ROW: id, kind, df_hz, E_hz, model.
%   kind 'fixed'  -- THE RESIDUAL IS THE SAME FOR EVERY CASE (CONDITION B).
%   kind 'random' -- THE RESIDUAL IS DRAWN PER CASE FROM U(-E_hz, +E_hz)
%                    (CONDITION C: THE CFO ESTIMATOR's ERROR IS A BOUNDED
%                    ZERO-MEAN QUANTITY THE RECEIVER DOES NOT KNOW).
K = struct('id',{},'kind',{},'df_hz',{},'E_hz',{},'model',{});
K(1) = local_row('A_IDEAL',      'fixed',  0,        0, 'snap');
K(2) = local_row('B_DF001',      'fixed',  1,        0, 'snap');
K(3) = local_row('B_DF005',      'fixed',  5,        0, 'snap');
K(4) = local_row('B_DF010',      'fixed',  10,       0, 'snap');
K(5) = local_row('B_DF020',      'fixed',  20,       0, 'snap');
K(6) = local_row('B_DF117',      'fixed',  117.1875, 0, 'snap');
K(7) = local_row('C_E005',       'random', 0,        5, 'snap');
K(8) = local_row('C_E020',       'random', 0,       20, 'snap');
K(9) = local_row('B_DF020_SPLIT','fixed',  20,       0, 'split');
end
% ------------------------------------------------------------------------
function r = local_row(id, kind, df_hz, E_hz, model)
r = struct('id',id,'kind',kind,'df_hz',df_hz,'E_hz',E_hz,'model',model);
end
