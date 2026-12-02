% identity_group: ORCH

function attr_main(stage)
%ATTR_MAIN -- THE DRIVER OF EXP-20261126-NTN-MRF-ATTRIB.
%
% IDENTITY: EXP-20261126-NTN-MRF-ATTRIB
%
% THE STAGES:
%   SMOKE  ONE CASE AT ONE SNR: ALL SEVEN ARMS RUN, THE ESTIMATES ARE
%          FINITE, THE TWO COUPLING-OFF ARMS REALLY HAVE beta == 0, THE
%          FIXED-MARGINAL ARM REALLY HAS eta == 0.4, AND THIS ROUND's
%          PRODUCTION MCL ARM IS **BIT FOR BIT** THE UPSTREAM `nt6_mcl_arm`.
%   MAIN   THE FULL GRID: 40 CASES x 7 SNR x 7 ARMS.
%   STATS  THE SUMMARY, THE GAINS, THE ALL-PAIRS TABLE AND THE DECOMPOSITION.
%   CHECKS THE ACCEPTANCE SUITE (checks.txt + results/checks_table.csv).
%   FIGURES THE FIGURES.
%   ALL    EVERYTHING ABOVE, IN ORDER.
%
% THE COMMAND:
%   matlab -batch "addpath('<run>/src'); attr_main('ALL');"
if nargin < 1 || isempty(stage), stage = 'ALL'; end
stage = upper(stage);
maxNumCompThreads(6);          % THE OBSERVATION HASHES REQUIRE IT
C = attr_config();
attr_paths(C);

if ~exist(C.res_dir,'dir'), mkdir(C.res_dir); end
if ~exist(C.log_dir,'dir'), mkdir(C.log_dir); end
if ~exist(C.data_dir,'dir'), mkdir(C.data_dir); end
if ~exist(C.fig_dir,'dir'), mkdir(C.fig_dir); end
if ~exist(C.report_dir,'dir'), mkdir(C.report_dir); end
if ~exist(C.evidence_dir,'dir'), mkdir(C.evidence_dir); end

cases = attr_case_list(C);
fprintf('  CASES: %d (%s ... %s)\n',numel(cases),cases{1},cases{end});

switch stage
    case 'SMOKE'
        R = attr_smoke(C,'MAIN01',0);
        assert(R.n_fail == 0,'SMOKE failed: %d failures',R.n_fail);
        fprintf('SMOKE PASS: MAIN01 at 0 dB, %d arms\n',numel(C.arm_ids));

    case 'MAIN'
        R = attr_run(C,cases,C.ntn.snr_grid,true);
        assert(R.n_failed == 0,'MAIN hard failures: %d',R.n_failed);
        fprintf('MAIN PASS: %d slots, %d reused, %.1f s\n', ...
            R.n_slots,R.n_reused,R.seconds);

    case 'MAINOFF'
        R = attr_run_offgrid(C,cases,C.ntn.snr_grid,true);
        assert(R.n_failed == 0,'MAIN-OFFGRID hard failures: %d',R.n_failed);
        fprintf('MAIN-OFFGRID PASS: %d slots, %d reused, %.1f s\n', ...
            R.n_slots,R.n_reused,R.seconds);

    case 'STATS'
        attr_stats(C);

    case 'CHECKS'
        attr_checks(C,cases);

    case 'FIGURES'
        attr_figures(C);

    case 'FIGQA'
        attr_fig_qa(C);

    case 'ALL'
        R = attr_smoke(C,'MAIN01',0);
        assert(R.n_fail == 0,'SMOKE failed: %d failures',R.n_fail);
        fprintf('SMOKE PASS: MAIN01 at 0 dB, %d arms\n',numel(C.arm_ids));
        R = attr_run(C,cases,C.ntn.snr_grid,true);
        assert(R.n_failed == 0,'MAIN hard failures: %d',R.n_failed);
        fprintf('MAIN PASS: %d slots, %d reused, %.1f s\n', ...
            R.n_slots,R.n_reused,R.seconds);
        R = attr_run_offgrid(C,cases,C.ntn.snr_grid,true);
        assert(R.n_failed == 0,'MAIN-OFFGRID hard failures: %d',R.n_failed);
        fprintf('MAIN-OFFGRID PASS: %d slots, %d reused, %.1f s\n', ...
            R.n_slots,R.n_reused,R.seconds);
        attr_stats(C);
        attr_checks(C,cases);
        attr_figures(C);
end
fprintf('ATTR_MAIN DONE: %s\n',stage);
end
