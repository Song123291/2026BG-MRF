function jc_diag()
% JC_DIAG  A QUICK CHECK OF THE JOINT MODEL BUILD.
%
% IDENTITY: channel_tdlc_joint_cluster_20261111

here = fileparts(fileparts(mfilename('fullpath')));
addpath(fullfile(here,'src'));
C = jc_config();

fprintf('=== the MAIN grid (M=%d, N=%d, df=%g Hz) ===\n', C.M, C.N, C.df_hz);
G = struct('M',C.M,'N',C.N,'df_hz',C.df_hz,'name','MAIN');
out = jc_build_channel(C, G, struct());
fprintf('  fd = %.9f Hz = %.6f dnu ; the alias-free range = %.1f Hz ; the margin = %.6f Hz\n', ...
    out.fd_hz, out.fd_hz/out.dnu_hz, out.alias_free_hz, out.margin_hz);
fprintf('  the drift per metre of range = %.4f Hz/m ; the range beyond which it fits = %.2f m\n', ...
    out.drift_per_m, out.range_min_m);
fprintf('  the closure error (per ray) = %.3e\n', out.closure_error);
fprintf('  the expected power sum = %.15f\n', sum(out.P_exp_signed(:)));
fprintf('  the occupied rows %d, the columns %d, the cells %d\n', ...
    out.n_rows_strict, out.n_cols_strict, out.n_cells_strict);
fprintf('  the interior empty rows %d, the interior empty columns %d\n', ...
    out.interior_empty_rows, out.interior_empty_cols);
fprintf('  the 99 %% energy cells %d ; the cells above -40 dB %d ; above -60 dB %d\n', ...
    out.n_cells_99, out.n_cells_m40, out.n_cells_m60);
fprintf('  the actual full-channel RMS DS = %.6f ns (the quantised %.6f ns)\n', ...
    out.rms_ds_ns, out.rms_ds_quant_ns);
fprintf('  the 3201 vs the 1601 nodes : the L1 %.6e, the identical support %d\n', ...
    out.L1, out.support_identical);
fprintf('  the raw energy = %.9f\n', out.raw_energy);
fprintf('\n  the cluster statistics\n');
fprintf('   n   tau_c(ns)  centroid(ns)   bias(ns)  std(ns)   p99lo      p99hi      cells\n');
for n = 1:24
    fprintf('  %2d %11.4f %12.4f %10.4f %8.4f %9.4f %9.4f  %s\n', n, out.tau_ns(n), ...
        out.centroid_ns(n), out.bias_ns(n), out.delay_std_ns(n), ...
        out.delay_p99_lo(n), out.delay_p99_hi(n), ...
        mat2str(unique(out.ray_cell(n,:))));
end
fprintf('\n  the largest |bias| = %.4f ns ; the mean |bias| = %.4f ns\n', ...
    max(abs(out.bias_ns)), mean(abs(out.bias_ns)));
fprintf('  the delay cells occupied : %s\n', mat2str(out.occupied_cells));

fprintf('\n=== the ALTERNATIVE grid (M=%d, N=%d, df=%.3f Hz) ===\n', ...
    C.alt_M, C.alt_N, C.alt_df_hz);
GA = struct('M',C.alt_M,'N',C.alt_N,'df_hz',C.alt_df_hz,'name','ALT');
outA = jc_build_channel(C, GA, struct());
fprintf('  the bandwidth = %.4f MHz ; the frame = %.6f ms ; dtau = %.6f ns ; dnu = %.4f Hz\n', ...
    outA.bandwidth_hz/1e6, outA.frame_s*1e3, outA.dtau_ns, outA.dnu_hz);
fprintf('  the occupied rows %d, the columns %d, the cells %d\n', ...
    outA.n_rows_strict, outA.n_cols_strict, outA.n_cells_strict);
fprintf('  the interior empty rows %d, the interior empty columns %d\n', ...
    outA.interior_empty_rows, outA.interior_empty_cols);
fprintf('  the 99 %% energy cells %d ; the cells above -40 dB %d ; above -60 dB %d\n', ...
    outA.n_cells_99, outA.n_cells_m40, outA.n_cells_m60);
fprintf('  the alias-free range = %.1f Hz ; the margin = %.4f Hz\n', ...
    outA.alias_free_hz, outA.margin_hz);
fprintf('  the closure error = %.3e ; the raw energy = %.6f\n', outA.closure_error, outA.raw_energy);
fprintf('  the delay cells occupied : %s\n', mat2str(outA.occupied_cells));
end
