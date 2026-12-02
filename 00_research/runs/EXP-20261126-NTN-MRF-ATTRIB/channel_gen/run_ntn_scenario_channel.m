%RUN_NTN_SCENARIO_CHANNEL  Entry point of the round NTN_SCENARIO_CHANNEL_IMPLEMENTATION_20261112.
%
%   Usage (from the round directory):
%       matlab -batch "run('run_ntn_scenario_channel.m')"
%   or, to run one stage only:
%       matlab -batch "run('run_ntn_scenario_channel.m')"   (all stages)
%
%   The stages are, in order:
%       A  the parameter table and the frozen manifest
%       B  the analytic and fault probes
%       C  the 40 physical conditions and the 512 short records
%       D  the link budget
%       E  the figures
%       X  the independent recomputation that writes checks.txt
%
%   Every stage is resumable: it is skipped when its delivered output
%   already exists AND the identity recorded in that output matches the
%   identity recomputed from the files on disk. A change in src/ or tests/
%   therefore forces the affected stages to run again.
%
%   The run also records the wall clock of every stage, the peak memory
%   sampled at the stage boundaries and the disk footprint of the round
%   directory in logs/run_resources.csv.

this_dir = fileparts(mfilename('fullpath'));
if isempty(this_dir)
    this_dir = pwd;
end
cd(this_dir);
addpath(fullfile(this_dir,'src'));
addpath(fullfile(this_dir,'tools'));
addpath(fullfile(this_dir,'tests'));

% THE STAGES MAY BE SELECTED BY THE CONFIGURATION (round.stages): THE CASE
% GENERATION IS **CHUNKED** IN THIS COPY BECAUSE ONE MATLAB SESSION'S
% MEMORY GROWS WITH THE NUMBER OF CASES AND A LONG RUN CAN DIE. THE
% CHUNKS CARRY THE SAME IDENTITY, SO THE MERGE IS SAFE.
Cfg_ = ns_config(this_dir);
if isfield(Cfg_.raw.round,'stages') && ~isempty(Cfg_.raw.round.stages)
    stages = Cfg_.raw.round.stages;
else
    stages = {'A','B','C','D','E','X'};
end

t_run0 = tic;
res_rows = cell(0,4);
peak_heap_mb = 0;

T = ns_identity(this_dir);
fprintf('round identity: %s\n', T.identity);
fprintf('stage A: parameters and the frozen manifest\n');
ns_make_parameters(this_dir);
ns_freeze(this_dir);
[res_rows, peak_heap_mb] = note_stage(res_rows, peak_heap_mb, 'A', toc(t_run0));

if any(strcmp(stages,'B'))
    fprintf('stage B: the analytic probes\n');
    tB = tic;
    ns_run_probes(this_dir);
    fprintf('stage B2: the fault fixtures\n');
    ns_run_faults(this_dir);
    fprintf('stage B3: the identity tests\n');
    ns_test_identity(this_dir);
    [res_rows, peak_heap_mb] = note_stage(res_rows, peak_heap_mb, 'B', toc(tB));
end

if any(strcmp(stages,'C'))
    fprintf('stage C: the 40 physical conditions and the 512 short records\n');
    tC = tic;
    cfile = fullfile(this_dir,'results','per_case_checks.csv');
    pre = '';
    if exist(cfile,'file') == 2
        try
            pre = ns_read_csv(cfile).identity{1};
        catch
        end
    end
    ns_run_cases(this_dir);
    [res_rows, peak_heap_mb] = note_stage(res_rows, peak_heap_mb, 'C', toc(tC));
    % ==== THE CHUNKING (NS:CHUNK) ==== THE CANONICAL TABLE EXISTS ONLY
    % AFTER THE LAST CHUNK's MERGE, SO ITS ABSENCE IS NOT AN ERROR.
    post = '';
    if exist(cfile,'file') == 2
        try, post = ns_read_csv(cfile).identity{1}; catch, end
    end
    if isempty(post)
        decision = 'the chunked tables are written; the canonical merge happens when the LAST chunk completes';
    elseif ~isempty(pre) && strcmp(pre, post)
        decision = 'reused: the delivered results carried the current identity';
    else
        decision = 'rebuilt: the delivered results were missing or carried a different identity';
    end
    res_rows{end,4} = sprintf('%s; decision: %s', res_rows{end,4}, decision);
end

if any(strcmp(stages,'D'))
    fprintf('stage D: the link budget\n');
    tD = tic;
    ns_link_budget(this_dir);
    [res_rows, peak_heap_mb] = note_stage(res_rows, peak_heap_mb, 'D', toc(tD));
end

if any(strcmp(stages,'E'))
    fprintf('stage E: the figures\n');
    tE = tic;
    ns_make_figures(this_dir);
    [res_rows, peak_heap_mb] = note_stage(res_rows, peak_heap_mb, 'E', toc(tE));
end

if any(strcmp(stages,'X'))
    fprintf('stage X: the independent recomputation\n');
    tX = tic;
    ns_recompute_checks(this_dir);
    [res_rows, peak_heap_mb] = note_stage(res_rows, peak_heap_mb, 'X', toc(tX));
end

% ---- the resource record -------------------------------------------------
bytes = dir_bytes(this_dir);
summary = { 'total wall clock', sprintf('%.1f', toc(t_run0)), 's', 'the whole run script'; ...
            'peak sampled heap', sprintf('%.1f', peak_heap_mb), 'MB', 'the JVM heap sampled at the stage boundaries'; ...
            'disk footprint', sprintf('%.2f', bytes/1048576), 'MB', 'every file under the round directory, recursively'; ...
            'identity', T.identity, '-', 'the identity of the frozen manifest' };
ns_write_csv(fullfile(this_dir,'logs','run_resources.csv'), ...
    {'item','value','unit','note'}, [summary; res_rows]);
fprintf('round finished: %s\n', this_dir);

% =======================================================================
function [rows, peak] = note_stage(rows, peak, name, secs)
rt = java.lang.Runtime.getRuntime;
used = (rt.totalMemory() - rt.freeMemory)/1048576;
peak = max(peak, used);
rows(end+1,:) = {name, sprintf('%.2f', secs), 's', sprintf('heap %.1f MB at the end of the stage', used)};
end

% =======================================================================
function b = dir_bytes(d)
b = 0;
lst = dir(d);
for i = 1:numel(lst)
    if lst(i).isdir
        if ~any(strcmp(lst(i).name, {'.','..'}))
            b = b + dir_bytes(fullfile(d, lst(i).name));
        end
    else
        b = b + lst(i).bytes;
    end
end
end
