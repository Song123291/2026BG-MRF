function OUT = md_run_all()
%MD_RUN_ALL  The main entry point of EXP-20261128-MD-EXP001-REPAIR.
%
% Runs E1, E2, E2-bijection, E3 and E4 in order and writes the timing log.
% The acceptance verdict is NOT produced here: it is produced by
% md_checks_original.m / md_checks_diagnostic.m / md_checks.m, which
% RE-READ the DELIVERED FILES FROM THE DISK and recompute every statistic.
% A run that produced no results/ tables has no verdict.
%
% REPAIR ROUND (2026-11-28) -- the single-core discipline:
%   The legacy round ran with maxNumCompThreads = 6 and LABELLED the runtime
%   "single core" (report/PROTOCOL_DEVIATIONS.md, D-05).  Here the thread
%   count is SET at run time, the value MATLAB ACTUALLY RETURNS is recorded
%   (not the requested one), and the version and the configuration are
%   written into the log and into results/run_environment.csv.
%
% REPAIR ROUND -- the memory discipline:
%   The working set of the whole MATLAB PROCESS is measured by an EXTERNAL
%   monitor (tools/md_mem_monitor.ps1), because a MATLAB process carries a
%   large baseline (JVM, the interpreter) that is not this round's data.  The
%   two figures are reported SEPARATELY and neither substitutes for the
%   other (D-06).

here = fileparts(mfilename('fullpath'));
addpath(here);
P = md_paths();

C = md_config();

% ---- the single-core setting, AND THE VALUE MATLAB ACTUALLY RETURNS ------
% THE TRAP: maxNumCompThreads(N) RETURNS THE **PREVIOUS** SETTING, not the
% new one (measured on this machine: before 6, the setter returned 6, and the
% query afterwards returned 1).  Recording the setter's return value would
% therefore have reported 6 for a run that really was single-core -- and the
% single-core gate would have been judged on the wrong number.  So the
% setting is applied and then QUERIED.
req_threads = C.max_num_comp_threads;
prev_threads = maxNumCompThreads();
maxNumCompThreads(req_threads);
actual_threads = maxNumCompThreads();     % the query, AFTER the setting
ver = version();
% THE ENVIRONMENT TABLE.  md_write_csv EXPECTS A 1 x nrow CELL ARRAY WHOSE
% ELEMENTS ARE 1 x ncol CELL ARRAYS (AN n x 2 CELL MATRIX WOULD BE ITERATED
% OVER ITS CELLS, AND EVERY "ROW" WOULD HAVE ONE FIELD INSTEAD OF TWO).
env_rows = {};
env_rows{end + 1} = {'matlab_version', ver};
env_rows{end + 1} = {'requested_maxNumCompThreads', req_threads};
env_rows{end + 1} = {'previous_maxNumCompThreads', prev_threads};
env_rows{end + 1} = {'actual_maxNumCompThreads', actual_threads};
env_rows{end + 1} = {'computer', computer('arch')};
env_rows{end + 1} = {'num_cores_detected', local_ncores()};
env_rows{end + 1} = {'single_core_verified', double(actual_threads == 1)};
env_rows{end + 1} = {'repair_round', P.round_id};

G = md_grid(C.K, C.L);
S = md_states(G);

fprintf('== %s ==\n', P.round_id);
fprintf('matlab %s   maxNumCompThreads requested %d, ACTUAL %d\n', ...
    ver, req_threads, actual_threads);
fprintf('grid: Q=%d  nu=%d  tau=%d  edges=%d  degree hist %s\n', ...
    G.Q, G.n_nu, G.n_tau, G.nE, mat2str(G.degree_hist'));
Ck = md_grid_check(G);
fprintf('directed-edge consistency gate: all_ok=%d\n', Ck.all_ok);
for i = 1:Ck.n_checks
    fprintf('   (%d) ok=%d  %s\n', i, Ck.ok(i), Ck.detail{i});
end

t = tic; O1 = md_e1(C, G, S); t1 = toc(t);
fprintf('E1 done in %.1f s  (n_fail=%d)\n', t1, O1.n_fail);
t = tic; O2 = md_e2(C, G, S); t2 = toc(t);
fprintf('E2 done in %.1f s  (n_fail=%d)\n', t2, O2.n_fail);
t = tic; O2b = md_e2_bijection(C, G, S); t2b = toc(t);
fprintf('E2-bijection done in %.1f s  (n_fail=%d)\n', t2b, O2b.n_fail);
t = tic; O3 = md_e3(C, G, S); t3 = toc(t);
fprintf('E3 done in %.1f s  (n_fail=%d)\n', t3, O3.n_fail);
t = tic; O4 = md_e4(C, G, S); t4 = toc(t);
fprintf('E4 done in %.1f s  (n_fail=%d)\n', t4, O4.n_fail);

total = t1 + t2 + t2b + t3 + t4;
fprintf('TOTAL COMPUTE %.1f s (budget < 600 s, SINGLE CORE)\n', total);

% ---- the figures (SEPARATELY TIMED: the budget has a separate allowance) --
t = tic; OF = md_figures(C, G); tfig = toc(t);
fprintf('FIGURES done in %.1f s\n', tfig);
fprintf('TOTAL (compute + figures) %.1f s\n', total + tfig);

% ---- the environment table ------------------------------------------------
md_write_csv(fullfile(P.results, 'run_environment.csv'), ...
    {'item', 'value'}, env_rows);

logf = fullfile(P.logs, 'run_all.log');
fid = fopen(logf, 'w');
fprintf(fid, '%s main run\n', P.round_id);
fprintf(fid, 'matlab_version %s\n', ver);
fprintf(fid, 'requested_maxNumCompThreads %d\n', req_threads);
fprintf(fid, 'actual_maxNumCompThreads %d\n', actual_threads);
fprintf(fid, 'single_core_verified %d\n', double(actual_threads == 1));
fprintf(fid, 'E1 %.3f s\nE2 %.3f s\nE2bijection %.3f s\nE3 %.3f s\nE4 %.3f s\nTOTAL %.3f s\n', ...
    t1, t2, t2b, t3, t4, total);
fprintf(fid, 'FIGURES %.3f s\nTOTAL_WITH_FIGURES %.3f s\n', tfig, total + tfig);
fprintf(fid, 'E1 n_fail=%d rows=%d\n', O1.n_fail, O1.n_summary_rows);
fprintf(fid, 'E2 n_fail=%d cases=%d\n', O2.n_fail, O2.n_cases);
fprintf(fid, 'E2b n_fail=%d rows=%d\n', O2b.n_fail, O2b.n_rows);
fprintf(fid, 'E3 n_fail=%d grad_rows=%d fd_rows=%d\n', O3.n_fail, O3.n_grad_rows, O3.n_fd_rows);
fprintf(fid, 'E4 n_fail=%d fit_rows=%d sum_rows=%d\n', O4.n_fail, O4.n_fit_rows, O4.n_sum_rows);
fclose(fid);

OUT = struct('t_e1', t1, 't_e2', t2, 't_e2bij', t2b, 't_e3', t3, 't_e4', t4, ...
    't_figures', tfig, ...
    'total_s', total, 'total_with_figures_s', total + tfig, ...
    'n_fail', O1.n_fail + O2.n_fail + O2b.n_fail + O3.n_fail + O4.n_fail, ...
    'grid_check_all_ok', Ck.all_ok, ...
    'requested_maxNumCompThreads', req_threads, ...
    'actual_maxNumCompThreads', actual_threads, ...
    'matlab_version', ver);
end

% -------------------------------------------------------------------------
function n = local_ncores()
try
    n = feature('numcores');
catch
    n = NaN;
end
end
