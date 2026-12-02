function OUT = md_run_all()
%MD_RUN_ALL  The main entry point of EXP-20261127-MD-EXP001.
%
% Runs E1, E2, E3 and E4 in order and writes the timing log.  The
% acceptance verdict is NOT produced here: it is produced by md_checks.m,
% which RE-READS THE DELIVERED FILES FROM THE DISK and recomputes every
% statistic with an INDEPENDENT implementation.  A run that produced no
% results/ tables has no verdict.

here = fileparts(mfilename('fullpath'));
addpath(here);
P = md_paths();

C = md_config();
G = md_grid(C.K, C.L);
S = md_states(G);

fprintf('== EXP-20261127-MD-EXP001 ==\n');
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
t = tic; O3 = md_e3(C, G, S); t3 = toc(t);
fprintf('E3 done in %.1f s  (n_fail=%d)\n', t3, O3.n_fail);
t = tic; O4 = md_e4(C, G, S); t4 = toc(t);
fprintf('E4 done in %.1f s  (n_fail=%d)\n', t4, O4.n_fail);

total = t1 + t2 + t3 + t4;
fprintf('TOTAL COMPUTE %.1f s (budget < 600 s)\n', total);

logf = fullfile(P.logs, 'run_all.log');
fid = fopen(logf, 'w');
fprintf(fid, 'EXP-20261127-MD-EXP001 main run\n');
fprintf(fid, 'E1 %.3f s\nE2 %.3f s\nE3 %.3f s\nE4 %.3f s\nTOTAL %.3f s\n', ...
    t1, t2, t3, t4, total);
fprintf(fid, 'E1 n_fail=%d rows=%d\n', O1.n_fail, O1.n_summary_rows);
fprintf(fid, 'E2 n_fail=%d cases=%d\n', O2.n_fail, O2.n_cases);
fprintf(fid, 'E3 n_fail=%d grad_rows=%d fd_rows=%d\n', O3.n_fail, O3.n_grad_rows, O3.n_fd_rows);
fprintf(fid, 'E4 n_fail=%d fit_rows=%d summary_rows=%d\n', O4.n_fail, O4.n_fit_rows, O4.n_sum_rows);
fclose(fid);

OUT = struct('t_e1', t1, 't_e2', t2, 't_e3', t3, 't_e4', t4, 'total_s', total, ...
    'n_fail', O1.n_fail + O2.n_fail + O3.n_fail + O4.n_fail, ...
    'grid_check_all_ok', Ck.all_ok);
end
