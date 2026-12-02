function md_smoke_repair()
%MD_SMOKE_REPAIR  A FAST shake-down of the repaired round.
%
% It runs the whole pipeline with a TINY scope (a few couplings, a few
% repetitions, the smallest sample size) so that a syntax error, a shape
% error or a broken table write is found in seconds instead of after a
% ten-minute run.  THE OUTPUT GOES TO A SCRATCH COPY OF THE ROUND, NEVER TO
% THE ROUND ITSELF.
%
% WHAT IT COVERS: md_grid, md_grid_check, md_e1, md_e2, md_e2_bijection,
% md_e3 (including the per-perturbation solve record), md_e4 (including the
% per-fit record, the non-optimum score check and the wrong-score control),
% and md_checks (including the three verdict files).

here = fileparts(mfilename('fullpath'));
addpath(fullfile(fileparts(here), 'src'));

C = md_config();
% ---- the tiny scope -----------------------------------------------------
C.kappa_scan = [0, 0.30];
C.beta01_scan = 4 * C.kappa_scan;
C.e4_N_list = 1000;
C.e4_R = 2;
C.e2_bij_n_pi = 2;
C.e2_bij_n_dirs = 2;
C.e2_uniform_kappas = [0, 0.30];
C.e2_degree_kappas = [0, 0.30];
C.e3_emp_N = 500;

G = md_grid(C.K, C.L);
S = md_states(G);
fprintf('smoke: Q=%d edges=%d  threads=%d\n', G.Q, G.nE, maxNumCompThreads(1));

t = tic; O1 = md_e1(C, G, S); fprintf('E1  %.2f s n_fail=%d\n', toc(t), O1.n_fail);
t = tic; O2 = md_e2(C, G, S); fprintf('E2  %.2f s n_fail=%d\n', toc(t), O2.n_fail);
t = tic; O2b = md_e2_bijection(C, G, S); fprintf('E2b %.2f s n_fail=%d rows=%d\n', toc(t), O2b.n_fail, O2b.n_rows);
t = tic; O3 = md_e3(C, G, S); fprintf('E3  %.2f s n_fail=%d\n', toc(t), O3.n_fail);
t = tic; O4 = md_e4(C, G, S); fprintf('E4  %.2f s n_fail=%d rows=%d\n', toc(t), O4.n_fail, O4.n_fit_rows);

% ---- the tables must exist ------------------------------------------------
P = md_paths();
need = {'e1_summary.csv', 'e1_node_marginals.csv', 'e1_dfield.csv', 'e1_crosscheck.csv', ...
    'e1_bp.csv', 'e1_aniso.csv', 'e2_fields.csv', 'e2_roundtrip.csv', 'e2_negctl.csv', ...
    'e2_freepi.csv', 'e2_bijection.csv', 'e3_grad.csv', 'e3_fd.csv', 'e3_negctl.csv', ...
    'e3_solves.csv', 'e4_fits.csv', 'e4_fit_records.csv', 'e4_summary.csv', ...
    'e4_gradient_check.csv', 'e4_gradient_check_nonoptimum.csv', ...
    'e4_gradient_check_wrongN.csv', 'e4_init_independence.csv', 'e4_negctl.csv'};
missing = {};
for i = 1:numel(need)
    if ~exist(fullfile(P.results, need{i}), 'file')
        missing{end + 1} = need{i}; %#ok<AGROW>
    end
end
if isempty(missing)
    fprintf('smoke: all %d expected tables exist\n', numel(need));
else
    fprintf('smoke: MISSING TABLES: %s\n', strjoin(missing, ', '));
    for i = 1:numel(missing)
        fprintf('   %s\n', missing{i});
    end
end

% ---- the identity manifest must exist before the checks read it ----------
ID = md_identity(true);
fprintf('smoke: identity %s (%d files)\n', ID.identity, ID.n_files);

% ---- the checks must run and must produce the three files ---------------
try
    OUT = md_checks(C);
    fprintf('smoke: checks %d, PASS %d, FAIL %d, all_pass=%d\n', ...
        OUT.n_checks, OUT.n_pass, OUT.n_fail, OUT.all_pass);
    fprintf(['smoke: classes: original n=%d pass=%d ; resource n=%d pass=%d ; ' ...
        'direction n=%d pass=%d ; diagnostic n=%d pass=%d ; ' ...
        'auxiliary n=%d pass=%d\n'], ...
        OUT.counts.original.n, OUT.counts.original.pass, ...
        OUT.counts.resource.n, OUT.counts.resource.pass, ...
        OUT.counts.direction.n, OUT.counts.direction.pass, ...
        OUT.counts.diagnostic.n, OUT.counts.diagnostic.pass, ...
        OUT.counts.auxiliary.n, OUT.counts.auxiliary.pass);
    for f = {P.checks_original_file, P.checks_diagnostic_file, P.checks_file}
        if exist(f{1}, 'file')
            fprintf('smoke: wrote %s (%d bytes)\n', f{1}, dir(f{1}).bytes);
        else
            fprintf('smoke: MISSING VERDICT FILE %s\n', f{1});
        end
    end
catch err
    fprintf('smoke: md_checks FAILED: %s\n', err.message);
    for k = 1:numel(err.stack)
        fprintf('   at %s line %d\n', err.stack(k).name, err.stack(k).line);
    end
end
fprintf('smoke: DONE\n');
end
