function sf_main(stage)
%SF_MAIN -- THE DRIVER OF EXP-20261122-NTN-SECOND-FAMILY.
%
% IDENTITY: EXP-20261122-NTN-SECOND-FAMILY
%
% THE STAGES:
%   SMOKE  ONE CASE AT ONE SNR: ALL NINE ARMS RUN AND THE ESTIMATES ARE
%          FINITE. THE GATE FAILS LOUDLY IF ANY ARM THROWS.
%   MAIN   THE FULL GRID: 40 CASES x 7 SNR x 9 ARMS.
%   STATS  THE SUMMARY, THE GAINS, THE COSTS AND THE `no-coupling`
%          PAIRINGS (THE OI-013 DELIVERABLE), PLUS THE FAMILY-1
%          COMPARISON ROWS (READ-ONLY).
%   CHECKS THE ACCEPTANCE SUITE (checks.txt + results/checks_table.csv).
%   ALL    EVERYTHING ABOVE, IN ORDER.
%
% THE COMMAND:
%   matlab -batch "addpath('<run>/src'); sf_main('ALL');"
if nargin < 1 || isempty(stage), stage = 'ALL'; end
stage = upper(stage);

C = sf_config();
sf_paths(C);

if ~exist(C.res_dir,'dir'), mkdir(C.res_dir); end
if ~exist(C.log_dir,'dir'), mkdir(C.log_dir); end
if ~exist(C.data_dir,'dir'), mkdir(C.data_dir); end
if ~exist(fullfile(C.root,'report'),'dir'), mkdir(fullfile(C.root,'report')); end

cases = nt6_case_list(C);
fprintf('  CASES: %d (%s ... %s)\n',numel(cases),cases{1},cases{end});

switch stage
    case 'SMOKE'
        R = sf_smoke(C,'MAIN01',0);
        assert(R.n_fail == 0,'SMOKE failed: %d arms failed',R.n_fail);
        fprintf('SMOKE PASS: MAIN01 at 0 dB, %d arms\n',numel(C.arm_ids));

    case 'MAIN'
        R = sf_run(C,cases,C.ntn.snr_grid,true);
        assert(R.n_failed == 0,'MAIN hard failures: %d',R.n_failed);
        fprintf('MAIN PASS: %d slots, %d reused, %.1f s\n', ...
            R.n_slots,R.n_reused,R.seconds);

    case 'STATS'
        sf_stats_all(C,cases);

    case 'CHECKS'
        sf_checks(C,cases);

    case 'ALL'
        R = sf_smoke(C,'MAIN01',0);
        assert(R.n_fail == 0,'SMOKE failed: %d arms failed',R.n_fail);
        fprintf('SMOKE PASS: MAIN01 at 0 dB, %d arms\n',numel(C.arm_ids));
        R = sf_run(C,cases,C.ntn.snr_grid,true);
        assert(R.n_failed == 0,'MAIN hard failures: %d',R.n_failed);
        fprintf('MAIN PASS: %d slots, %d reused, %.1f s\n', ...
            R.n_slots,R.n_reused,R.seconds);
        sf_stats_all(C,cases);
        sf_checks(C,cases);
end
fprintf('SF_MAIN DONE: %s\n',stage);
end
