function run_nt6_curve(stage)
% RUN_NT6_CURVE -- THE EXTENDED-SNR-CURVE ROUND OF EXP-20261120-NTN-SIX-ARM.
%
% IDENTITY: EXP-20261120-NTN-SIX-ARM-CURVE
%
% NTN-CDL-B, public Doppler compensated, SNR = 0:5:30 dB (SEVEN POINTS).
% IT IS AN **INDEPENDENT** ROUND: ITS OWN DIRECTORY, ITS OWN CARD, ITS OWN
% FROZEN INPUTS, ITS OWN RESULTS. IT **DOES NOT TOUCH** THE PARENT ROUND's
% RESULTS: THE RESULTS DIRECTORY AND THE REPORT PATH ARE OVERRIDDEN
% BELOW, AND EVERY SLOT IS RE-FITTED IN THIS ROUND's OWN CASE FILES.
%
% ONE DEVIATION FROM THE ORIGINAL DRIVER TEXT: THE POST-HOC IDENTITY
% REWRITE OF THE REPORT IS **REMOVED**, BECAUSE nt6_report NOW WRITES THE
% IDENTITY OF THE ROUND IT IS GIVEN (C.identity = '...-CURVE'); THE OLD
% strrep WOULD HAVE TURNED '...-CURVE' INTO '...-CURVE-CURVE'.
%
% THE COMMAND:
%   matlab -batch "addpath('<WORKTREE>/research/runs/EXP-20261120-NTN-SIX-ARM-CURVE'); run_nt6_curve('ALL');"
if nargin < 1
    stage = 'ALL';
end
stage = upper(stage);

oldRoot   = '<WORKTREE>/research/runs/EXP-20261120-NTN-SIX-ARM';
curveRoot = '<WORKTREE>/research/runs/EXP-20261120-NTN-SIX-ARM-CURVE';

addpath(fullfile(oldRoot,'src'),'-begin');

C = nt6_config();

% Separate experiment identity and output directory.
C.identity = 'EXP-20261120-NTN-SIX-ARM-CURVE';
C.root     = curveRoot;
C.res_dir  = fullfile(curveRoot,'results');
C.log_dir  = fullfile(curveRoot,'logs');

% Main curve grid.
C.ntn.snr_grid = 0:5:30;

if ~exist(C.res_dir,'dir'), mkdir(C.res_dir); end
if ~exist(C.log_dir,'dir'), mkdir(C.log_dir); end
if ~exist(fullfile(C.root,'report'),'dir')
    mkdir(fullfile(C.root,'report'));
end

nt6_paths(C);

cases = nt6_case_list(C);

switch stage
    case 'SMOKE'
        R = nt6_smoke(C,'MAIN01',0);
        assert(R.n_fail == 0, 'SMOKE failed: %d arms', R.n_fail);
        fprintf('SMOKE PASS: MAIN01 at 0 dB\n');

    case 'MAIN'
        R = nt6_run(C,cases,C.ntn.snr_grid,true);
        assert(R.n_failed == 0, 'MAIN hard failures: %d', R.n_failed);
        fprintf('MAIN PASS: %d slots, %d reused, %.1f s\n', ...
            R.n_slots,R.n_reused,R.seconds);

    case 'ALL'
        R0 = nt6_smoke(C,'MAIN01',0);
        assert(R0.n_fail == 0, 'SMOKE failed: %d arms', R0.n_fail);
        fprintf('SMOKE PASS: MAIN01 at 0 dB\n');

        R = nt6_run(C,cases,C.ntn.snr_grid,true);
        assert(R.n_failed == 0, 'MAIN hard failures: %d', R.n_failed);
        fprintf('MAIN PASS: %d slots, %d reused, %.1f s\n', ...
            R.n_slots,R.n_reused,R.seconds);

        nt6_stats(C);

        Rc = nt6_checks(C,cases,C.ntn.snr_grid);
        assert(Rc.n_fail == 0, ...
            'CHECKS failed: %d gates', Rc.n_fail);

        nt6_report(C);

        fprintf('FINAL PASS: stats, checks and report complete\n');

    case 'FIGURES'
        F1 = nt6_figures(C,'main');
        fprintf('  FIGURE 1: %s (legend: %s)\n',F1.the_figure_files{1},F1.the_legend_location);
        F2 = nt6_figures(C,'gains');
        fprintf('  FIGURE 2: %s (legend: %s)\n',F2.the_figure_files{1},F2.the_legend_location);

    case 'CHECKS'
        % RE-ISSUE THE VERDICT WITHOUT RE-FITTING ANYTHING: THE STATISTICS
        % ARE RE-DERIVED FROM THE DELIVERED PER-CASE TABLE (THE BOOTSTRAP
        % SEED IS FIXED, SO THE TABLES ARE BYTE-IDENTICAL), THE MAIN GATES
        % ARE RE-JUDGED AGAINST THE CURRENT source_sha256.csv, AND THE
        % REPORT IS REWRITTEN. NO SLOT IS FITTED AGAIN.
        nt6_stats(C);

        Rc = nt6_checks(C,cases,C.ntn.snr_grid);
        assert(Rc.n_fail == 0, ...
            'CHECKS failed: %d gates', Rc.n_fail);

        nt6_report(C);

        fprintf('FINAL PASS: stats, checks and report complete\n');

    otherwise
        error('Unknown stage: %s',stage);
end
end
