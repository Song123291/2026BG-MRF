function R = run_cfo(stage, cond_ids)
%RUN_CFO -- THE ENTRY POINT OF EXP-20261122-NTN-CFORESID.
%
% IDENTITY: EXP-20261122-NTN-CFORESID
%
% THE ROUND IS THE **RESIDUAL PUBLIC-DOPPLER COMPENSATION ERROR** CONTROL:
% THE PARENT's DELIVERY WAS PRODUCED UNDER IDEAL_CFO (PERFECT f_sat
% KNOWLEDGE). THIS ROUND ADDS THE CONDITIONS WITH A RESIDUAL AND ASKS
% WHETHER THE CONCLUSIONS SURVIVE.
%
% THE STAGES:
%   SMOKE     ONE CASE, ONE SNR, ONE CONDITION: THE HARNESS IS EXERCISED
%             END TO END (THE SCENE, THE OBSERVATION, THE SIX ARMS, THE
%             SCORING, THE TWO WRITERS). THE INPUT HASH OF THE CONTROL IS
%             COMPARED WITH THE UPSTREAM's, SO A BROKEN ASSEMBLY IS
%             CAUGHT AT ONCE.
%   SMOKEALL  EVERY CONDITION ON ONE CASE AND ONE SNR: THE WHOLE MODEL IS
%             EXERCISED (EVERY RESIDUAL, EVERY QUANTISATION MODEL) FOR
%             THE COST OF NINE SLOTS.
%   MAIN      THE FORMAL GRID. THE SECOND ARGUMENT MAY BE A CELL ARRAY OF
%             CONDITION IDS TO RUN **A SUBSET** (THE CONDITIONS ARE
%             INDEPENDENT, SO SEVERAL MATLAB PROCESSES MAY RUN SUBSETS IN
%             PARALLEL; EACH WRITES ITS OWN DIRECTORY).
%   STATS     THE AGGREGATION (RE-DERIVED FROM THE DELIVERED TABLES).
%   CHECKS    THE GATES AND THE VERDICT FILE.
%   REPORT    THE REPORT.
%   ALL       SMOKE, MAIN, STATS, CHECKS, REPORT.
%
% THE COMMAND:
%   matlab -batch "addpath('<WORKTREE>/00_research/runs/EXP-20261122-NTN-CFORESID'); run_cfo('ALL');"
if nargin < 1 || isempty(stage)
    stage = 'ALL';
end
stage = upper(stage);

% THIS ROUND's OWN src IS ON THE PATH **BEFORE** cfo_config() IS CALLED
% (cfo_config LIVES THERE, AND cfo_config CALLS THE PARENT's nt6_config,
% WHICH nt6_paths PUTS ON THE PATH AFTERWARDS).
this_dir = fileparts(mfilename('fullpath'));
addpath(fullfile(this_dir,'src'),'-begin');

C = cfo_config();

% THE BLAS THREAD COUNT IS PINNED TO THE UPSTREAM's EXECUTION
% ENVIRONMENT (C.cfo.max_num_comp_threads). THE INPUT HASH OF THE
% OBSERVATION DEPENDS ON IT IN THE LAST BITS, SO IT IS PART OF THE
% ROUND's IDENTITY, NOT A PERFORMANCE KNOB.
maxNumCompThreads(C.cfo.max_num_comp_threads);

if exist(C.res_dir,'dir')~=7, mkdir(C.res_dir); end
if exist(C.log_dir,'dir')~=7, mkdir(C.log_dir); end
if exist(fullfile(C.root,'report'),'dir')~=7, mkdir(fullfile(C.root,'report')); end

nt6_paths(C);
cases = nt6_case_list(C);
conds = C.cfo.conditions;
if nargin >= 2 && ~isempty(cond_ids)
    keep = false(1,numel(conds));
    for i = 1:numel(conds)
        if any(strcmp(cond_ids,conds(i).id)), keep(i) = true; end
    end
    conds = conds(keep);
    assert(~isempty(conds),'CFO:RUN','no known condition was selected');
end

switch stage
    case 'SMOKE'
        R = cfo_run(C,cases(1),C.ntn.snr_grid(1),conds(1),true);
        assert(R.n_failed==0,'SMOKE failed: %d arms',R.n_failed);
        cfo_smoke_hash(C,cases{1},C.ntn.snr_grid(1));
        fprintf('SMOKE PASS: %s at %g dB\n',cases{1},C.ntn.snr_grid(1));

    case 'SMOKEALL'
        for icn = 1:numel(conds)
            R = cfo_run(C,cases(1),C.ntn.snr_grid(1),conds(icn),true);
            assert(R.n_failed==0,'SMOKEALL failed: %d arms',R.n_failed);
        end
        cfo_smoke_hash(C,cases{1},C.ntn.snr_grid(1));
        fprintf('SMOKEALL PASS: %d conditions on %s at %g dB\n', ...
            numel(conds),cases{1},C.ntn.snr_grid(1));

    case 'MAIN'
        R = cfo_run(C,cases,C.ntn.snr_grid,conds,true);
        assert(R.n_failed==0,'MAIN hard failures: %d',R.n_failed);
        fprintf('MAIN PASS: %d slots, %d reused, %.1f s\n', ...
            R.n_slots,R.n_reused,R.seconds);

    case 'STATS'
        cfo_stats(C);
        fprintf('STATS PASS\n');

    case 'CHECKS'
        cfo_stats(C);
        Rc = cfo_checks(C,cases,C.ntn.snr_grid);
        % THE **RESULT** GATES (G10, G11, G12) MAY FAIL: A FAILING RESULT
        % GATE IS A **FINDING** (A HYPOTHESIS IS FALSIFIED), NOT A BROKEN
        % ROUND. ONLY AN **ASSEMBLY** GATE FAILURE VOIDS THE ROUND.
        bad = cfo_assembly_failures(C);
        if ~isempty(bad)
            error('CFO:RUN','the ASSEMBLY gates failed: %s',bad);
        end
        if Rc.n_fail>0
            fprintf('CHECKS: %d RESULT gate(s) failed -- the hypotheses are falsified there (see checks.txt)\n',Rc.n_fail);
        end
        fprintf('CHECKS PASS (the verdict file is %s)\n',fullfile(C.root,'checks.txt'));

    case 'REPORT'
        cfo_report(C);
        fprintf('REPORT PASS\n');

    case 'ALL'
        R0 = cfo_run(C,cases(1),C.ntn.snr_grid(1),conds(1),true);
        assert(R0.n_failed==0,'SMOKE failed: %d arms',R0.n_failed);
        cfo_smoke_hash(C,cases{1},C.ntn.snr_grid(1));
        fprintf('SMOKE PASS: %s at %g dB\n',cases{1},C.ntn.snr_grid(1));
        R = cfo_run(C,cases,C.ntn.snr_grid,conds,true);
        assert(R.n_failed==0,'MAIN hard failures: %d',R.n_failed);
        fprintf('MAIN PASS: %d slots, %d reused, %.1f s\n', ...
            R.n_slots,R.n_reused,R.seconds);
        cfo_stats(C);
        Rc = cfo_checks(C,cases,C.ntn.snr_grid);
        assert(Rc.n_fail==0,'CHECKS failed: %d gates',Rc.n_fail);
        cfo_report(C);
        fprintf('FINAL PASS: stats, checks and report complete\n');

    otherwise
        error('CFO:RUN','Unknown stage: %s',stage);
end
end
