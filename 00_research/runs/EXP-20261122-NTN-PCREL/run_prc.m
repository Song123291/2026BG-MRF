function run_prc(stage)
%RUN_PRC -- THE DRIVER OF EXP-20261122-NTN-PCREL.
%
% IDENTITY: EXP-20261122-NTN-PCREL
%
% WHAT THIS ROUND DOES: IT FITS **ONE** ARM -- THE PC-SBL ARM IN ITS
% **paper_rel** BUILD (b = 1e-4 WITH THE SCALE-RELATIVE RATE, b_rel = 1)
% -- ON THE NTN INTEGER-GRID PATH-GRID TARGET, AND COMPARES IT WITH THE
% **b = 0.01 MAIN-CONTROL** ARM OF EXP-20261120-NTN-SIX-ARM-CURVE.
%
% THE SIX OTHER ARMS ARE **REUSED** FROM THAT ROUND (THEIR ROWS ARE COPIED
% VERBATIM). NOTHING IN THAT ROUND IS TOUCHED.
%
% THE COMMAND:
%   matlab -batch "addpath('<WORKTREE>/00_research/runs/EXP-20261122-NTN-PCREL/src'); run_prc('ALL');"
if nargin < 1
    stage = 'ALL';
end
stage = upper(stage);

% THIS ROUND's OWN src IS PUT ON THE PATH FIRST (prc_config AND
% nt6_find_experiments LIVE THERE); prc_paths THEN ADDS THE READ-ONLY
% ROOTS IN THE DECLARED ORDER.
addpath(fullfile(fileparts(mfilename('fullpath')),'src'),'-begin');

C = prc_config();
prc_paths(C);

if ~exist(C.res_dir,'dir'), mkdir(C.res_dir); end
if ~exist(C.log_dir,'dir'), mkdir(C.log_dir); end
if ~exist(fullfile(C.root,'report'),'dir'), mkdir(fullfile(C.root,'report')); end

cases = nt6_case_list(C);
snrs = C.ntn.snr_grid;

switch stage
    case 'SMOKE'
        R = prc_smoke(C);
        fprintf('SMOKE PASS: %d rows\n', R.n_rows);

    case 'DEV'
        R = prc_dev(C,cases,snrs);
        assert(R.n_fail == 0, 'DEV failed: %d gates', R.n_fail);
        fprintf('DEV PASS: %d gates\n', R.n_pass);

    case 'MAIN'
        R = prc_run(C,cases,snrs,true);
        assert(R.n_failed == 0, 'MAIN hard failures: %d', R.n_failed);
        fprintf('MAIN PASS: %d slots, %d reused, %.1f s\n', ...
            R.n_slots,R.n_reused,R.seconds);

    case 'ALL'
        R0 = prc_smoke(C);
        assert(R0.n_rows == 7, 'SMOKE failed: %d rows', R0.n_rows);
        fprintf('SMOKE PASS: MAIN01 @ 0 dB, %d rows\n', R0.n_rows);

        Rd = prc_dev(C,cases,snrs);
        assert(Rd.n_fail == 0, 'DEV failed: %d gates', Rd.n_fail);
        fprintf('DEV PASS: %d gates\n', Rd.n_pass);

        R = prc_run(C,cases,snrs,true);
        assert(R.n_failed == 0, 'MAIN hard failures: %d', R.n_failed);
        fprintf('MAIN PASS: %d slots, %d reused, %.1f s\n', ...
            R.n_slots,R.n_reused,R.seconds);

        prc_stats(C);

        Rc = prc_checks(C,cases,snrs);
        assert(Rc.n_fail == 0, 'CHECKS failed: %d gates', Rc.n_fail);

        prc_report(C);

        fprintf('FINAL PASS: stats, checks and report complete\n');

    case 'CHECKS'
        % RE-ISSUE THE VERDICT WITHOUT RE-FITTING ANYTHING: THE STATISTICS
        % ARE RE-DERIVED FROM THE DELIVERED PER-CASE TABLE (THE BOOTSTRAP
        % SEED IS FIXED, SO THE TABLES ARE BYTE-IDENTICAL), THE MAIN GATES
        % ARE RE-JUDGED AGAINST THE CURRENT source_sha256.csv, AND THE
        % REPORT IS REWRITTEN. NO SLOT IS FITTED AGAIN.
        prc_stats(C);
        Rc = prc_checks(C,cases,snrs);
        assert(Rc.n_fail == 0, 'CHECKS failed: %d gates', Rc.n_fail);
        prc_report(C);
        fprintf('FINAL PASS: stats, checks and report complete\n');

    otherwise
        error('Unknown stage: %s',stage);
end
end
