function run_tdlc_joint_cluster_heatmap_20261111()
% RUN_TDLC_JOINT_CLUSTER_HEATMAP_20261111  THE UNIFIED ENTRY.
%
% IDENTITY: channel_tdlc_joint_cluster_20261111
%
% THE ORDER (THE FEASIBILITY CHECK COMES BEFORE ANY COMPLEX CHANNEL)
%   1 THE PHYSICAL FEASIBILITY CHECK: the intra-cluster delay spread, the
%     scattering region size, the continuous angle and Doppler ranges, the
%     covered cells and the resolvability verdict, PER CLUSTER AND PER
%     CANDIDATE CONFIGURATION.  IT IS WRITTEN TO feasibility.csv FIRST.
%   2 THE MAIN CONFIGURATION (THE TASK FIXED GRID) AND THE COSTED
%     ALTERNATIVE CONFIGURATION.
%   3 THE BASELINE (THE ORIGINAL TDL-C CONSTRUCTION, POWER CLOSING) AND THE
%     PREVIOUS ROUND'S MODEL, FOR THE COMPARISON.
%   4 THE FIGURES, THE DELIVERED DATA, THE TABLES AND THE INDEPENDENT CHECK.

here = fileparts(mfilename('fullpath'));
addpath(fullfile(here,'src'));
C = jc_config();
for d = {C.data_dir, C.fig_dir, C.res_dir, C.log_dir, C.doc_dir}
    if exist(d{1},'dir')~=7, mkdir(d{1}); end
end
t0 = tic;
lf = fopen(fullfile(C.log_dir,'run_log.txt'),'w');
fprintf(lf,'channel_tdlc_joint_cluster_20261111\nstarted: %s\n\n', datestr(now));
fprintf(lf,'the model: %s\n\n', C.model_name);

% ---- 1 THE FEASIBILITY CHECK, BEFORE ANY COMPLEX CHANNEL -------------------------
fprintf('\n=== THE PHYSICAL FEASIBILITY CHECK (before any complex channel) ===\n');
fprintf(lf,'THE PHYSICAL FEASIBILITY CHECK\n');
aopts = struct('tables_dir',C.tables_dir,'seed_geometry',C.seed_geometry, ...
    'n_rays',C.n_rays,'theta_v_deg',C.theta_v_deg,'phi_v_deg',C.phi_v_deg, ...
    'c_ds_ns',C.c_ds_ns);
A = jc_angle_distributions(aopts);
T = jc_spec_tables(C.tables_dir);
P_tap = 10.^(T.tap_power_db/10);  P_tap = P_tap/sum(P_tap);
mu0 = sum(P_tap.*T.norm_delay);
rms0 = sqrt(sum(P_tap.*(T.norm_delay-mu0).^2));
tau_ns = T.norm_delay*(C.ds_ns/rms0);
[FE, FEs] = jc_feasibility(C, A, tau_ns, struct('c_ds_ns',C.c_ds_ns, ...
    'phi_v_deg',C.phi_v_deg));
jc_write_feasibility(C, FE, FEs);
for k = 1:numel(FEs)
    r = FEs{k};
    fprintf('  %-16s: the delay spread %.4f ns = %.5f of the delay cell (%.4f ns) -> resolvable: %d ; the occupied columns %d\n', ...
        r{1}, r{3}, r{2}, r{4}, r{13}, r{14});
    fprintf(lf,'  %-16s: the delay spread %.6f of the delay cell, resolvable %d, the occupied columns %d\n', ...
        r{1}, r{2}, r{13}, r{14});
end

% ---- 2 THE MAIN AND THE ALTERNATIVE CONFIGURATION ---------------------------------
fprintf('\n=== THE MAIN AND THE ALTERNATIVE CONFIGURATION ===\n');
fprintf(lf,'THE MAIN AND THE ALTERNATIVE CONFIGURATION\n');
G = struct('M',C.M,'N',C.N,'df_hz',C.df_hz,'name','MAIN');
GA = struct('M',C.alt_M,'N',C.alt_N,'df_hz',C.alt_df_hz,'name','ALT');
MAIN = jc_build_channel(C, G, struct());
ALT = jc_build_channel(C, GA, struct());
fprintf('  MAIN: %d rows, %d columns, %d cells ; the interior empty columns %d ; the RMS DS %.4f ns\n', ...
    MAIN.n_rows_strict, MAIN.n_cols_strict, MAIN.n_cells_strict, ...
    MAIN.interior_empty_cols, MAIN.rms_ds_ns);
fprintf('  ALT : %d rows, %d columns, %d cells ; the bandwidth %.3f MHz ; the frame %.4f ms\n', ...
    ALT.n_rows_strict, ALT.n_cols_strict, ALT.n_cells_strict, ...
    ALT.bandwidth_hz/1e6, ALT.frame_s*1e3);
fprintf(lf,'  MAIN: %d rows, %d columns, %d cells, the interior empty columns %d\n', ...
    MAIN.n_rows_strict, MAIN.n_cols_strict, MAIN.n_cells_strict, MAIN.interior_empty_cols);
fprintf(lf,'  ALT : %d rows, %d columns, %d cells, the bandwidth %.6f MHz, the frame %.9f s\n', ...
    ALT.n_rows_strict, ALT.n_cols_strict, ALT.n_cells_strict, ALT.bandwidth_hz, ALT.frame_s);

% ---- 3 THE BASELINE AND THE PREVIOUS ROUND ------------------------------------------
fprintf('\n=== THE BASELINE AND THE PREVIOUS ROUND ===\n');
% the baseline: the original TDL-C construction on the same periodic bands
pl_tap = zeros(1,C.M);
for n = 1:numel(tau_ns)
    pl_tap(round(tau_ns(n)/(1/(C.M*C.df_hz)*1e9))+1) = ...
        pl_tap(round(tau_ns(n)/(1/(C.M*C.df_hz)*1e9))+1) + P_tap(n);
end
BASE = jc_baseline(pl_tap, C.fd_hz, C.df_hz/C.N, C.N, C.M, C.seed_realisation);
fprintf('  the baseline: the expected power closes to %.15f\n', BASE.sum_expected);
% the previous round, READ ONLY
pf = '<WORKTREE>/channel_tdlc_angle_aware_dd_20261111/data/channel.mat';
if exist(pf,'file')==2
    ch = load(pf,'out');
    PREV = ch.out;
    fprintf('  the previous round: %d cells, %d columns\n', ...
        nnz(PREV.P_exp_signed>0), sum(sum(PREV.P_exp_signed,1)>0));
else
    PREV = [];
    fprintf('  the previous round data is NOT available\n');
end
fprintf(lf,'  the baseline closes to %.15f ; the previous round %d cells\n', ...
    BASE.sum_expected, nnz(PREV.P_exp_signed>0));

% ---- 4 THE FIGURES, THE DATA, THE TABLES AND THE CHECK ------------------------------
fprintf('\n=== THE FIGURES AND THE DELIVERY ===\n');
F = jc_figures(C, MAIN, ALT, BASE, PREV);
save(fullfile(C.data_dir,'channel_joint.mat'),'MAIN','ALT','BASE','PREV','A','F','C','-v7.3');
jc_write_tables(C, MAIN, ALT, BASE, PREV, A, FEs);
CK = jc_verify(C, fullfile(C.root,'checks.txt'));
fprintf(lf,'the check: PASS %d, FAIL %d, NOTE %d\n', CK.npass, CK.nfail, CK.nnote);
fclose(lf);
fprintf('\n=== DONE in %.1f s: the check is PASS %d / FAIL %d ===\n', toc(t0), CK.npass, CK.nfail);
end
