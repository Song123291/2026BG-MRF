function run_pv(stage)
%RUN_PV -- THE DRIVER OF EXP-20261122-NTN-PCVARIANTS.
%
% IDENTITY: EXP-20261122-NTN-PCVARIANTS
%
% WHAT THIS ROUND DOES: IT DELIVERS A **SEVEN-ARM PC-VARIANT ABLATION**
% ON THE NTN INTEGER-GRID PATH-GRID TARGET:
%   E-SBL, PC-SBL (b = 0.01), PC-SBL (paper, b = 1e-4), PC-SBL (paper_rel,
%   b = 1e-4 scale-relative), PC-SBL (no coupling, beta = 0), BG, BG+MRF.
% THE TWO NEW BUILDS ARE FITTED HERE (280 SLOTS EACH); THE FIVE OTHER
% ROWS ARE COPIED VERBATIM FROM THE TWO PARENT ROUNDS. THE FOUR PC
% BUILDS ARE RE-FITTED INSTRUMENTED (PER-ROUND TRAJECTORY + ALPHA
% DIAGNOSTICS) AND GATES G1/G2 PROVE THE RE-FIT REPRODUCES THE UPSTREAM
% ROWS BIT FOR BIT.
%
% THE COMMAND:
%   matlab -batch "addpath('<WORKTREE>/00_research/runs/EXP-20261122-NTN-PCVARIANTS/src'); run_pv('ALL');"
if nargin < 1
    stage = 'ALL';
end
stage = upper(stage);

addpath(fullfile(fileparts(mfilename('fullpath')),'src'),'-begin');

C = pv_config();
pv_paths(C);

if ~exist(C.res_dir,'dir'), mkdir(C.res_dir); end
if ~exist(C.log_dir,'dir'), mkdir(C.log_dir); end
if ~exist(C.fig_dir,'dir'), mkdir(C.fig_dir); end
if ~exist(C.data_dir,'dir'), mkdir(C.data_dir); end
if ~exist(C.report_dir,'dir'), mkdir(C.report_dir); end
if ~exist(C.evidence_dir,'dir'), mkdir(C.evidence_dir); end

cases = nt6_case_list(C);
snrs = C.ntn.snr_grid;

switch stage
    case 'SMOKE'
        R = pv_smoke(C);
        assert(R.n_fail == 0, 'SMOKE failed: %d problems', R.n_fail);
        fprintf('SMOKE PASS\n');

    case 'DEV'
        R = pv_dev(C,cases,snrs);
        assert(R.n_fail == 0, 'DEV failed: %d gates', R.n_fail);
        fprintf('DEV PASS: %d gates\n', R.n_pass);

    case 'MAIN'
        R = pv_run(C,cases,snrs,true);
        assert(R.n_failed == 0, 'MAIN hard failures: %d', R.n_failed);
        fprintf('MAIN PASS: %d slots, %d reused, %.1f s\n', ...
            R.n_slots,R.n_reused,R.seconds);

    case 'ALL'
        R0 = pv_smoke(C);
        assert(R0.n_fail == 0, 'SMOKE failed: %d problems', R0.n_fail);
        fprintf('SMOKE PASS\n');

        Rd = pv_dev(C,cases,snrs);
        assert(Rd.n_fail == 0, 'DEV failed: %d gates', Rd.n_fail);
        fprintf('DEV PASS: %d gates\n', Rd.n_pass);

        R = pv_run(C,cases,snrs,true);
        assert(R.n_failed == 0, 'MAIN hard failures: %d', R.n_failed);
        fprintf('MAIN PASS: %d slots, %d reused, %.1f s\n', ...
            R.n_slots,R.n_reused,R.seconds);

        pv_stats(C);
        pv_figures(C);

        Rc = pv_checks(C,cases,snrs);
        assert(Rc.n_fail == 0, 'CHECKS failed: %d gates', Rc.n_fail);

        fprintf('FINAL PASS: stats, figures and checks complete\n');

    case 'CHECKS'
        % RE-ISSUE THE VERDICT WITHOUT RE-FITTING ANYTHING: THE STATISTICS
        % ARE RE-DERIVED FROM THE DELIVERED PER-CASE TABLE (THE BOOTSTRAP
        % SEED IS FIXED, SO THE TABLES ARE BYTE-IDENTICAL), THE MAIN GATES
        % ARE RE-JUDGED AGAINST THE CURRENT source_sha256.csv, AND THE
        % REPORT IS REWRITTEN. NO SLOT IS FITTED AGAIN.
        pv_stats(C);
        pv_figures(C);
        Rc = pv_checks(C,cases,snrs);
        assert(Rc.n_fail == 0, 'CHECKS failed: %d gates', Rc.n_fail);
        fprintf('FINAL PASS: stats, figures and checks complete\n');

    case 'FIGURES'
        F = pv_figures(C);
        for i = 1:numel(F)
            if iscell(F{i})
                fprintf('  FIGURE %d: %s\n',i,F{i}{1});
            else
                fprintf('  FIGURE %d: %s\n',i,F{i});
            end
        end

    otherwise
        error('Unknown stage: %s',stage);
end
end
