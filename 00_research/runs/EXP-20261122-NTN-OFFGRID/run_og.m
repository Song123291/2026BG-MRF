function R = run_og(stage, world, case_ids)
%RUN_OG -- THE ENTRY POINT OF EXP-20261122-NTN-OFFGRID.
%
% IDENTITY: EXP-20261122-NTN-OFFGRID
%
% THE ROUND IS THE **OFF-GRID / FRACTIONAL-DELAY MISMATCH CONTROL**: THE
% PARENT's TRUTH IS THE INTEGER-GRID PATH MAP, AND THE OBSERVATION AND
% THE SCORE SHARE THAT ROUNDING, SO THE QUANTISATION ERROR IS CANCELLED
% INSIDE THE SCORE. THIS ROUND KEEPS THE CONTINUOUS TRUTH AND MEASURES
% WHAT THE ROUNDING COSTS -- IN PARTICULAR, WHETHER IT CHANGES THE ORDER
% OF THE ARMS.
%
% THE STAGES:
%   SMOKE   ONE CASE, ONE SNR, BOTH WORLDS: THE HARNESS IS EXERCISED END
%           TO END (THE SCENE, THE OBSERVATION, THE SEVEN ARMS, THE TWO
%           SCORERS, THE WRITER). THE GRID WORLD's INPUT HASH IS COMPARED
%           WITH THE UPSTREAM's AND THE ON-GRID BITWISE GATE IS RUN.
%   MAIN    THE FORMAL GRID. THE SECOND ARGUMENT MAY BE A CELL ARRAY OF
%           CASE IDS (THE CASES ARE INDEPENDENT, SO SEVERAL MATLAB
%           PROCESSES MAY RUN SUBSETS IN PARALLEL; EACH WRITES ITS OWN
%           FILES).
%   STATS   THE AGGREGATION (RE-DERIVED FROM THE DELIVERED TABLES).
%   CHECKS  THE GATES AND THE VERDICT FILE.
%   REPORT  THE REPORT.
%   ALL     SMOKE, MAIN, STATS, CHECKS, REPORT.
%
% THE COMMAND:
%   matlab -batch "addpath('<WORKTREE>/00_research/runs/EXP-20261122-NTN-OFFGRID'); run_og('ALL');"
if nargin < 1 || isempty(stage)
    stage = 'ALL';
end
stage = upper(stage);
if nargin < 2 || isempty(world), world = ''; end
if nargin < 3, case_ids = {}; end

this_dir = fileparts(mfilename('fullpath'));
addpath(fullfile(this_dir,'src'),'-begin');
C = og_config();
% THE BLAS THREAD COUNT IS PINNED TO THE UPSTREAM's EXECUTION
% ENVIRONMENT. THE INPUT HASH OF THE OBSERVATION DEPENDS ON IT IN THE
% LAST BITS, SO IT IS PART OF THE ROUND's IDENTITY, NOT A PERFORMANCE
% KNOB.
maxNumCompThreads(C.og.max_num_comp_threads);
if exist(C.res_dir,'dir')~=7, mkdir(C.res_dir); end
if exist(C.log_dir,'dir')~=7, mkdir(C.log_dir); end
if exist(fullfile(C.root,'report'),'dir')~=7, mkdir(fullfile(C.root,'report')); end
nt6_paths(C);
cases = nt6_case_list(C);
if ~isempty(case_ids), cases = case_ids; end
if ~isempty(world)
    assert(any(strcmp(world,C.og.worlds)),'OG:RUN','unknown world %s',world);
    worlds = {world};
else
    worlds = C.og.worlds;
end
switch stage
    case 'SMOKE'
        for iw = 1:numel(worlds)
            R = og_run(C,{cases{1}},C.ntn.snr_grid(1),worlds{iw},false);
            assert(R.n_failed==0,'SMOKE failed: %d arms',R.n_failed);
        end
        og_smoke_upstream(C,cases{1},C.ntn.snr_grid(1));
        G = og_gate_ongrid(C,cases{1},C.ntn.snr_grid(1));
        assert(G.pass,'SMOKE: the ON-GRID BITWISE GATE FAILED');
        fprintf('SMOKE PASS: %s at %g dB (both worlds, the upstream hash matches, the bitwise gate passes)\n', ...
            cases{1},C.ntn.snr_grid(1));
    case 'MAIN'
        for iw = 1:numel(worlds)
            R = og_run(C,cases,C.ntn.snr_grid,worlds{iw},true);
            assert(R.n_failed==0,'MAIN hard failures: %d',R.n_failed);
        end
        fprintf('MAIN PASS\n');
    case 'STATS'
        % THE MATCHED-FILTER DIAGNOSTIC (PER CASE, THE SNR-INDEPENDENT ONE)
        if exist(fullfile(C.res_dir,'floor_dirichlet.csv'),'file')~=2
            og_diag_dirichlet(C,cases);
        end
        og_stats(C);
        fprintf('STATS PASS\n');
    case 'FIGURES'
        og_figures(C);
        og_fig_qa(C);
        fprintf('FIGURES PASS\n');
    case 'CHECKS'
        og_stats(C);
        Rc = og_checks(C,cases);
        if Rc.n_fail>0
            fprintf('CHECKS: %d RESULT gate(s) failed -- the hypotheses are falsified there (see checks.txt)\n',Rc.n_fail);
        end
        fprintf('CHECKS PASS (the verdict file is %s)\n',fullfile(C.root,'checks.txt'));
    case 'REPORT'
        og_report(C);
        fprintf('REPORT PASS\n');
    case 'ALL'
        for iw = 1:numel(worlds)
            R = og_run(C,{cases{1}},C.ntn.snr_grid(1),worlds{iw},false);
            assert(R.n_failed==0,'SMOKE failed: %d arms',R.n_failed);
        end
        og_smoke_upstream(C,cases{1},C.ntn.snr_grid(1));
        G = og_gate_ongrid(C,cases{1},C.ntn.snr_grid(1));
        assert(G.pass,'SMOKE: the ON-GRID BITWISE GATE FAILED');
        fprintf('SMOKE PASS\n');
        for iw = 1:numel(worlds)
            R = og_run(C,cases,C.ntn.snr_grid,worlds{iw},true);
            assert(R.n_failed==0,'MAIN hard failures: %d',R.n_failed);
        end
        og_stats(C);
        Rc = og_checks(C,cases);
        og_figures(C);
        og_fig_qa(C);
        og_report(C);
        fprintf('FINAL PASS: stats, checks, figures and report complete\n');    otherwise
        error('OG:RUN','unknown stage: %s',stage);
end
end
