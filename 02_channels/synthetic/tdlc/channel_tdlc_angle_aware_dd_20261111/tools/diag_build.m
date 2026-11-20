function diag_build()
% DIAG_BUILD  THE QUICK CHECK OF THE BUILD OF THIS ROUND.
%
% IDENTITY: channel_tdlc_angle_aware_dd_20261111

here = fileparts(fileparts(mfilename('fullpath')));
addpath(fullfile(here,'src'));
C = aad_config();
out = aad_build_channel(C, struct());

fprintf('the model : %s\n', out.model_name);
fprintf('fd = %.9f Hz (fd/dnu = %.6f), fc = %.3f GHz, v = %g km/h\n', ...
    out.fd_hz, out.fd_hz/out.dnu_hz, out.fc_hz/1e9, out.v_kmh);
fprintf('the delay grid : dtau = %.9f ns, dnu = %.6f Hz\n', out.dtau_ns, out.dnu_hz);
fprintf('the delay scaling : the model RMS %.9f -> the scale %.6f ns\n', ...
    out.rms_norm_model, out.scale_ns);
fprintf('the occupied delay columns : %d  -> %s\n', ...
    numel(out.occupied_l), mat2str(out.occupied_l));
fprintf('the column powers : the max error %.3e, the sum %.15f\n', ...
    out.col_err, sum(out.pl));
fprintf('the total expected power : %.15f\n', sum(out.P_exp_signed(:)));
P = out.P_exp_signed;
fprintf('the occupied cells : %d\n', sum(P(:) > 0));
fprintf('the occupied rows : %d\n', sum(sum(P,2) > 0));
fprintf('the row powers : the min %.3e\n', min(sum(P,2)));
fprintf('the 3201 vs 1601 nodes : the L1 %.6e (rel %.3e)\n', out.L1, out.L1_rel);
fprintf('the closure error : %.3e\n', max(abs(out.closure(:)-out.A.P_cluster(:))));
fprintf('the raw energy : %.6f ; the unit-energy version : %.15f\n', ...
    out.raw_energy, sum(abs(out.H_signed_unit(:)).^2));
fprintf('the Nyquist row : the native %d, the signed %d\n', ...
    out.nyquist_row_native, out.nyquist_row_signed);
fprintf('the Nyquist row power : %.6e\n', sum(P(out.nyquist_row_signed,:)));
fprintf('\nthe per-column Doppler statistics\n');
fprintf('  col   l      bins   kmin    kmax   centroid   rms   k99lo  k99hi\n');
for j = 1:numel(out.occupied_l)
    fprintf('  %3d %4d %8d %7d %7d %9.3f %7.3f %6d %6d\n', j, out.occupied_l(j), ...
        out.col_n_bins(j), out.col_k_min(j), out.col_k_max(j), out.col_centroid(j), ...
        out.col_rms(j), out.col_k99_lo(j), out.col_k99_hi(j));
end
fprintf('\nthe quantised PDP (the original delay columns)\n');
for j = 1:numel(out.occupied_l)
    fprintf('  l = %3d : the power %.8f\n', out.occupied_l(j), out.pl(out.occupied_l(j)+1));
end
end
