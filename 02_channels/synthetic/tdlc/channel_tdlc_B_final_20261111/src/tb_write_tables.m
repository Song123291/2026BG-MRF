function tb_write_tables(C, G, out)
% TB_WRITE_TABLES  THE COLUMN, THE CLUSTER AND THE RAY TABLES.
%
% IDENTITY: channel_tdlc_B_final_20261111

S = out.S;

% ---- the per-column Doppler ranges and the power statistics ------------------
f = fullfile(C.res_dir,'column_stats.csv');
fid = fopen(f,'w');
fprintf(fid,'delay_column_l,expected_power,expected_nonzero_bins,k_min,k_max,k99_lo,k99_hi,centroid_k,rms_bins,realised_energy,realised_nonzero_bins\n');
for j = 1:numel(S.col)
    l = S.col(j);
    rz = find(abs(out.H_native(:,l+1))>0);
    fprintf(fid,'%d,%.17g,%d,%d,%d,%d,%d,%.6f,%.6f,%.17g,%d\n', ...
        l, S.col_power_exp(j), S.col_n_bins_exp(j), S.col_k_min(j), S.col_k_max(j), ...
        S.col_k99_lo(j), S.col_k99_hi(j), S.col_centroid_k(j), S.col_rms_bins(j), ...
        sum(abs(out.H_native(:,l+1)).^2), numel(rz));
end
fclose(fid);

% ---- the per-cluster statistics --------------------------------------------------
f = fullfile(C.res_dir,'cluster_stats.csv');
fid = fopen(f,'w');
fprintf(fid,'cluster_n,tap_index,normalised_delay,delay_ns,quantised_l,power_db,cluster_power,aoa_deg,zoa_deg,cASA_deg,cZSA_deg,nu_mean_hz,nu_min_hz,nu_max_hz,nu_std_hz,n_occupied_doppler_bins\n');
for n = 1:G.n_clusters
    kb = out.k_nm(n,:);
    fprintf(fid,'%d,%d,%.4f,%.6f,%d,%.1f,%.17g,%.1f,%.1f,%g,%g,%.4f,%.4f,%.4f,%.4f,%d\n', ...
        n, G.tap_index(n), G.tau_norm(n), out.tau_ns(n), out.l_n(n), G.tap_power_db(n), ...
        G.P_cluster(n), G.aoa_cluster_deg(n), G.zoa_cluster_deg(n), G.c_asa_deg(n), G.c_zsa_deg(n), ...
        G.cluster_nu_mean(n), G.cluster_nu_min(n), G.cluster_nu_max(n), G.cluster_nu_std(n), ...
        numel(unique(kb)));
end
fclose(fid);

% ---- the per-ray table -------------------------------------------------------------
f = fullfile(C.res_dir,'ray_table.csv');
fid = fopen(f,'w');
fprintf(fid,'cluster_n,ray_m,alpha_aoa_deg,alpha_zoa_deg,aoa_deg,zoa_deg,nu_hz,k_bin,doppler_quant_err_hz,initial_phase_rad,ray_power,coefficient_re,coefficient_im,delay_l\n');
for n = 1:G.n_clusters
    for m = 1:G.n_rays
        fprintf(fid,'%d,%d,%.6f,%.6f,%.6f,%.6f,%.6f,%d,%.6f,%.9f,%.17g,%.9f,%.9f,%d\n', ...
            n, m, G.alpha_aoa(n,m), G.alpha_zoa(n,m), G.aoa_deg(n,m), G.zoa_deg(n,m), ...
            G.nu_hz(n,m), out.k_nm(n,m), out.doppler_err_hz(n,m), G.phase_rad(n,m), ...
            G.ray_power(n,m), real(out.g_ray(n,m)), imag(out.g_ray(n,m)), out.l_n(n));
    end
end
fclose(fid);

% ---- the per-row table -----------------------------------------------------------------
f = fullfile(C.res_dir,'row_stats.csv');
fid = fopen(f,'w');
fprintf(fid,'doppler_row_r_signed,signed_k,expected_power,realised_energy,n_occupied_delay_columns\n');
Ps = fftshift(out.P_exp_native,1);
Hs = fftshift(out.H_native,1);
rp = sum(Ps,2);
re = sum(abs(Hs).^2,2);
for r = 1:C.N
    nz = find(abs(Hs(r,:))>0);
    fprintf(fid,'%d,%d,%.17g,%.17g,%d\n', r, r-C.N/2-1, rp(r), re(r), numel(nz));
end
fclose(fid);
end
