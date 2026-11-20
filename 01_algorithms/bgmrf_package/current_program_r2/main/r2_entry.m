% R2_ENTRY — unique launch entry of current_program_r2 (CODE_RUNTIME_R2).
%
% Launch (from <ROOT>, README_R2.md): matlab -batch "restoredefaultpath; run('current_program_r2/main/r2_entry.m')"
% Optional workspace struct r2_opts (negative tests / stage-4 hooks):
%   r2_opts.preflight_only = true  -> stop after ALL gates PASS (main not launched)
%   r2_opts.run_id / seeds / noise_base / nS_override / cfg_delta / boot_seed /
%   boot_B / contract_csv / r2sha_csv / gmdgamp_csv / log_file -> forwarded to r2_preflight
%
% Program version: GAMP revision 2026-10-09 (arm 1 = GMD-GAMP-SBL).
% Execution order: EVERYTHING below runs first; main (data generation) launches
% only after r2_preflight passes P1..P7 (incl. P1b/P3b) in full. Any failure =
% explicit U5R2:* error + log line + stack + abort (no silent degradation, no
% check relaxation). This file contains NO rng/randn/rand/randperm/RandStream call.

if ~exist('r2_opts', 'var') || isempty(r2_opts), r2_opts = struct(); end
e_work = fileparts(mfilename('fullpath'));          % <pkg>/main
e_pkg  = fileparts(e_work);                         % <pkg>
e_root = fileparts(e_pkg);                          % <ROOT>
if ~isfield(r2_opts, 'pkg_root') || isempty(r2_opts.pkg_root)
    r2_opts.pkg_root = e_pkg;
end
if ~isfield(r2_opts, 'contract_csv') || isempty(r2_opts.contract_csv)
    r2_opts.contract_csv = fullfile(e_root, 'results', 'CODE_RUNTIME_R2', 'runtime_contract.csv');
end
if ~isfield(r2_opts, 'r2sha_csv') || isempty(r2_opts.r2sha_csv)
    r2_opts.r2sha_csv = fullfile(e_root, 'results', 'CODE_RUNTIME_R2', 'runtime_contract_r2sha.csv');
end
if ~isfield(r2_opts, 'gmdgamp_csv') || isempty(r2_opts.gmdgamp_csv)
    r2_opts.gmdgamp_csv = fullfile(e_root, 'results', 'CODE_RUNTIME_R2', ...
        'runtime_contract_gmdgamp_v1.csv');
end

% --- package-only path (10 code dirs + guards); project root NOT added ---------
addpath(fullfile(e_pkg, 'config'));
addpath(fullfile(e_pkg, 'common'));
addpath(fullfile(e_pkg, 'assets'));
addpath(fullfile(e_pkg, 'algorithms', 'gmd_gamp_sbl'));    % arm 1 (GAMP engine)
addpath(fullfile(e_pkg, 'algorithms', 'gmd_prior_uamp'));   % retained, NOT called
addpath(fullfile(e_pkg, 'algorithms', 'bgmrf'));
addpath(fullfile(e_pkg, 'algorithms', 'pc_prior_uamp'));
addpath(fullfile(e_pkg, 'algorithms', 'hb_prior_uamp'));
addpath(fullfile(e_pkg, 'algorithms', 'nig_prior_uamp'));
addpath(e_work);
addpath(fullfile(e_pkg, 'guards'));

% --- run_id resolution (same precedence as main): opts/workspace > env > default
if ~isfield(r2_opts, 'run_id') || isempty(r2_opts.run_id)
    if ~exist('run_id', 'var') || isempty(run_id)
        run_id = getenv('CURRENT_PROGRAM_RUNID');
    end
    if isempty(run_id)
        run_id = ['UAMP5-CURRENT-' datestr(now, 'yyyymmdd_HHMMSS')];
    end
    r2_opts.run_id = run_id;
else
    run_id = r2_opts.run_id;
end

% --- append log (this round's results dir; console fallback if absent) --------
if isfield(r2_opts, 'log_file') && ~isempty(r2_opts.log_file)
    e_logpath = r2_opts.log_file;
else
    e_logpath = fullfile(e_root, 'results', 'CODE_RUNTIME_R2', 'r2_entry_log.txt');
end
e_fid = -1;
if exist(fileparts(e_logpath), 'dir') == 7
    e_fid = fopen(e_logpath, 'a');
end
e_t0 = tic;
fprintf('R2_ENTRY START run_id=%s pkg=%s\n', r2_opts.run_id, e_pkg);
if e_fid > 0
    fprintf(e_fid, 'R2_ENTRY START run_id=%s pkg=%s\n', r2_opts.run_id, e_pkg);
end

% --- ALL GATES FIRST: P1..P7 (no random draw anywhere in this path) -----------
try
    r2_preflight(r2_opts);
    fprintf('R2_ENTRY PREFLIGHT_PASS elapsed=%.3fs\n', toc(e_t0));
    if e_fid > 0
        fprintf(e_fid, 'R2_ENTRY PREFLIGHT_PASS elapsed=%.3fs\n', toc(e_t0));
        fclose(e_fid);
        e_fid = -1;
    end
    if isfield(r2_opts, 'preflight_only') && r2_opts.preflight_only
        fprintf('R2_ENTRY PREFLIGHT_ONLY_STOP (main not launched)\n');
    else
        fprintf('R2_ENTRY MAIN_LAUNCH\n');
        run(fullfile(e_pkg, 'main', 'main_v599_uamp5_v2.m'));
    end
catch e_err
    if e_fid > 0
        fprintf(e_fid, 'R2_ENTRY FAIL id=%s msg=%s\n', e_err.identifier, e_err.message);
        for e_k = 1:numel(e_err.stack)
            fprintf(e_fid, 'R2_ENTRY FAIL stack %s L%d\n', ...
                e_err.stack(e_k).name, e_err.stack(e_k).line);
        end
        fclose(e_fid);
        e_fid = -1;
    end
    fprintf(2, 'R2_ENTRY FAIL id=%s\n', e_err.identifier);
    for e_k = 1:numel(e_err.stack)
        fprintf(2, 'R2_ENTRY FAIL stack %s L%d\n', ...
            e_err.stack(e_k).name, e_err.stack(e_k).line);
    end
    rethrow(e_err);
end
