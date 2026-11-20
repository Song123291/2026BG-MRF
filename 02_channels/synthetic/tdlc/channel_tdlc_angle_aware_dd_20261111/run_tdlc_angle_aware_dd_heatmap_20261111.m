function run_tdlc_angle_aware_dd_heatmap_20261111()
% RUN_TDLC_ANGLE_AWARE_DD_HEATMAP_20261111  THE UNIFIED ENTRY.
%
% IDENTITY: channel_tdlc_angle_aware_dd_20261111
%
% THE MODEL IS CALLED
%   "the angle-aware integer DD extension model based on the TDL-C PDP".
% IT IS AN EXTENSION: THE CONTINUOUS ANGULAR SPECTRUM OF EVERY TAP IS A
% RESEARCH ASSUMPTION AND THE MODEL IS NOT A COMPLETE NTN MODEL.
%
% THE ORDER
%   1 THE BUILD: the 24 TDL-C taps (Table 7.7.2-3, scaled by equation
%     (7.7-1) to DS = 1000 ns) -> the delay cells -> the per-tap angular
%     power distribution (the CDL-C cluster angles of Table 7.7.1-3 and the
%     20 rays of clause 7.7.1) -> the INTEGER DOPPLER INTERVAL INTEGRATION
%     of clause 7.5 equation (7.5-25), WITH THE PERIODIC NYQUIST CELL ->
%     the 2-D expected power map -> ONE INDEPENDENT COMPLEX CIRCULAR
%     GAUSSIAN GAIN PER OCCUPIED CELL.
%   2 THE BASELINE: the common Jakes construction wk*pl.' of the read-only
%     folder, for the comparison only.
%   3 THE FIGURES: the main heat map and the raw-channel comparison.
%   4 THE DELIVERED DATA, THE TABLES AND THE INDEPENDENT CHECK.

here = fileparts(mfilename('fullpath'));
addpath(fullfile(here,'src'));
C = aad_config();
for d = {C.data_dir, C.fig_dir, C.res_dir, C.log_dir, C.doc_dir}
    if exist(d{1},'dir')~=7, mkdir(d{1}); end
end
t0 = tic;
lf = fopen(fullfile(C.log_dir,'run_log.txt'),'w');
fprintf(lf,'channel_tdlc_angle_aware_dd_20261111\nstarted: %s\n\n', datestr(now));
fprintf(lf,'the model: %s\n\n', C.model_name);

% ---- 1 the build -----------------------------------------------------------------
fprintf('\n=== THE BUILD ===\n');
fprintf(lf,'THE BUILD\n');
out = aad_build_channel(C, struct());
fprintf('  fd = %.9f Hz = %.6f dnu (fc = %.3f GHz, v = %g km/h)\n', ...
    out.fd_hz, out.fd_hz/out.dnu_hz, out.fc_hz/1e9, out.v_kmh);
fprintf('  the occupied delay columns : %d  (%s)\n', numel(out.occupied_l), mat2str(out.occupied_l));
fprintf('  the occupied Doppler rows  : %d\n', sum(sum(out.P_exp_signed,2)>0));
fprintf('  the occupied cells         : %d\n', nnz(out.P_exp_signed>0));
fprintf('  the total expected power   : %.15f\n', sum(out.P_exp_signed(:)));
fprintf('  the closure error (per tap): %.3e\n', max(abs(out.closure(:)-out.A.P_cluster(:))));
fprintf('  the 3201 vs the 1601 nodes : the L1 %.9e, the identical support: %d\n', ...
    out.L1, out.support_cells_identical);
fprintf(lf,'  fd = %.9f Hz = %.6f dnu\n', out.fd_hz, out.fd_hz/out.dnu_hz);
fprintf(lf,'  the occupied delay columns : %d (%s)\n', numel(out.occupied_l), mat2str(out.occupied_l));
fprintf(lf,'  the occupied Doppler rows  : %d\n', sum(sum(out.P_exp_signed,2)>0));
fprintf(lf,'  the occupied cells         : %d\n', nnz(out.P_exp_signed>0));
fprintf(lf,'  the total expected power   : %.15f\n', sum(out.P_exp_signed(:)));
fprintf(lf,'  the closure error          : %.3e\n', max(abs(out.closure(:)-out.A.P_cluster(:))));
fprintf(lf,'  the L1 of the node counts  : %.9e (the supports identical: %d)\n', out.L1, out.support_cells_identical);
fprintf(lf,'  the raw energy             : %.9f\n\n', out.raw_energy);

% ---- 2 the baseline ----------------------------------------------------------------
B = aad_baseline_jakes(out.pl, out.fd_hz, out.dnu_hz, C.N, C.M, C.seed_realisation);
fprintf('  the baseline: it drops %.4f %% of the Jakes power (its own precondition fd < %.3f Hz is violated)\n', ...
    100*B.lost_power_fraction, B.nyquist_edge_hz);
fprintf(lf,'  the baseline drops %.9f of the Jakes power (fd < %.6f Hz is violated)\n', ...
    B.lost_power_fraction, B.nyquist_edge_hz);

% ---- 3 the figures ---------------------------------------------------------------------
F = aad_figures(C, out, B);
fprintf('  the main figure     : %s\n', F.main.png);
fprintf('  the comparison      : %s\n', F.comparison.png);
fprintf(lf,'the figures\n  %s\n  %s\n\n', F.main.png, F.comparison.png);

% ---- 4 the delivered data, the tables and the check ---------------------------------------
save(fullfile(C.data_dir,'channel.mat'),'out','B','F','C','-v7.3');
aad_write_tables(C, out, B);
CK = aad_verify(C, fullfile(C.root,'checks.txt'));
fprintf(lf,'the check: PASS %d, FAIL %d, NOTE %d\n', CK.npass, CK.nfail, CK.nnote);
fclose(lf);
fprintf('\n=== DONE in %.1f s: the check is PASS %d / FAIL %d ===\n', toc(t0), CK.npass, CK.nfail);
end
