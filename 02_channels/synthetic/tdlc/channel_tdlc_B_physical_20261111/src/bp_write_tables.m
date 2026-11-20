function bp_write_tables(C, G, results, CMP)
% BP_WRITE_TABLES  EVERY DELIVERED TABLE OF THE PHYSICAL ROUND.
%
% IDENTITY: channel_tdlc_B_physical_20261111

% ================= the parameter source table =============================
f = fullfile(C.root,'parameters.csv');
fid = fopen(f,'w');
fprintf(fid,'parameter,value,unit,source_page_or_table,applicable_condition,category,difference_from_the_B_baseline\n');
w = @(p,v,u,s,a,cat,d) fprintf(fid,'%s,"%s",%s,"%s","%s",%s,"%s"\n',p,v,u,s,a,cat,d);
% the categories: STANDARD REFERENCE / SYSTEM DESIGN / RESEARCH ASSUMPTION
SR = 'standard reference';  SD = 'system design';  RA = 'research assumption';
w('N','64','-','the task','the three cases','system design','unchanged');
w('M','128','-','the task','the three cases','system design','unchanged');
w('df_R0','15000','Hz','the task and the B baseline','R0','system design','unchanged');
w('df_P1','15000','Hz','the task','P1','system design','new case');
w('df_P2','30000','Hz','the task (the 15 kHz grid spans only +/-7500 Hz, which cannot hold the local Doppler of P2)','P2','system design','new case');
w('dtau_R0','520.833333333','ns','1/(M*df)','R0, P1','system design','unchanged');
w('dtau_P2','260.416666667','ns','1/(M*df)','P2','system design','new case');
w('dnu_R0','234.375','Hz','df/N','R0, P1','system design','unchanged');
w('dnu_P2','468.75','Hz','df/N','P2','system design','new case');
w('bandwidth_R0_P1','1.92','MHz','M*df','R0, P1','system design','unchanged');
w('bandwidth_P2','3.84','MHz','M*df','P2','system design','THE BANDWIDTH CHANGES; the change must NOT be attributed to the Doppler alone');
w('frame_time_R0_P1','4.26666666667','ms','N/df (the EFFECTIVE frame, no CP)','R0, P1','system design','unchanged');
w('frame_time_P2','2.13333333333','ms','N/df (the EFFECTIVE frame, no CP)','P2','system design','new case');
w('DS','1000','ns','the B baseline (channel_tdlc_B_final_20261111); TR 38.901 clause 7.7.3 equation (7.7-1) scales the TDL-C delays with it','the three cases','standard reference','unchanged');
w('TDL_C_taps','24','-','TR 38.901 V18.0.0 Table 7.7.2-3','the three cases','standard reference','unchanged');
w('CDL_C_clusters','24','-','TR 38.901 V18.0.0 Table 7.7.1-3 (the same normalised delays and powers as the TDL-C taps)','the three cases','standard reference','NEW in this round (the baseline had no angles)');
w('cASA','15','deg','TR 38.901 V18.0.0 Table 7.7.1-3','the three cases','standard reference','NEW');
w('cZSA','7','deg','TR 38.901 V18.0.0 Table 7.7.1-3','the three cases','standard reference','NEW');
w('rays_per_cluster','20','-','TR 38.901 V18.0.0 clause 7.7.1 and Table 7.5-3','the three cases','standard reference','NEW');
w('ray_offset_table','Table 7.5-3','-','TR 38.901 V18.0.0 Table 7.5-3 (10 magnitudes, each with both signs)','the three cases','standard reference','NEW');
w('intra_cluster_coupling','random permutation','-','TR 38.901 V18.0.0 clause 7.7.1 Step 2','the three cases','standard reference','NEW');
w('doppler_projection','nu = (r^rx . v)/lambda, r^rx = [sinZOA cosAOA; sinZOA sinAOA; cosZOA]','-','TR 38.901 V18.0.0 clause 7.5 equations (7.5-23) and (7.5-25)','the three cases','standard reference','NEW');
w('ray_power','P_n/20','-','TR 38.901 V18.0.0 clause 7.5 equation (7.5-22)','the three cases','standard reference','NEW');
w('initial_phase','U(-pi,pi)','rad','TR 38.901 V18.0.0 clause 7.5 Step 10','the three cases','standard reference','NEW');
w('fd_R0','1875','Hz','the B baseline (its checks.txt fd_hz=1875); NO carrier and NO speed are introduced','R0','standard reference','unchanged');
w('fd_P1','926.566931','Hz','DERIVED: fc*(vUE/3.6)/c with fc = 2 GHz','P1','standard reference','new case');
w('fd_P2','9265.669311','Hz','DERIVED: fc*(vUE/3.6)/c with fc = 20 GHz','P2','standard reference','new case');
w('fc_P1','2','GHz','TR 38.811 V15.4.0 Table 5.1-1 (page 24), Deployment-D3: "Around 2 GHz for both DL and UL (S band)"','P1','standard reference','new case');
w('fc_P2','20','GHz','TR 38.811 V15.4.0 Table 5.1-1 (page 24), Deployment-D4: "Non-GEO down to 600 km" with "Around 20 GHz for DL ... (Ka band)"','P2','standard reference','new case');
w('vUE','500','km/h','TR 38.811 V15.4.0 clause 5.2 "NTN terminal Speed" (page 24): "500 km/h (e.g. high speed trains)"','P1, P2','standard reference','new case');
w('fc_and_vUE_together','20 GHz AND 500 km/h','-','each has a standard reference, but the JOINT configuration is REGISTERED BY THIS ROUND; clause 5.3.4.3 (pages 34-35) uses 1000 km/h for its own Doppler cases','P2',RA,'the joint case is NOT a single configuration mandated by the standard');
w('sat_altitude','600000','m','TR 38.811 V15.4.0 Table 5.1-1 (page 24): "Non-GEO down to 600 km"','P1, P2','standard reference','new');
w('sat_speed','7562.2','m/s','TR 38.811 V15.4.0 clause 5.3.4.3 (page 35): "At 600 km : V = 7.5622 km.s-1" (the circular-orbit speed; the 7.5 km/s of the same clause is the coarser worst case)','P1, P2','standard reference','new');
w('earth_radius','6371000','m','TR 38.811 V15.4.0 clause 6.5: the Earth is approximated as a true sphere with radius 6371 km','P1, P2','standard reference','new');
w('sat_elevation','50','deg','the REGISTERED value of the read-only LEO round; the standard gives only typical figures (a minimum terminal elevation of 10 deg, a minimum gateway elevation of 5 deg)','P1, P2',SD,'new');
w('sat_moving_sign','+1','-','approaching','P1, P2',SD,'new');
w('public_doppler_formula','f_d,shift = (v_sat/c)*(R/(R+h))*cos(alpha_model)*f_c','-','TR 38.811 V15.4.0 subclause 6.9.2 (page 91): "This additional Doppler shift should be applied to all taps of the TDL model"','P1, P2','standard reference','new');
w('common_shift_applied','once, to every ray','-','the formula of subclause 6.9.2 and the read-only LEO round','P1, P2',SD,'new');
w('compensation','ideal: nu_res = nu_total - f_sat','-','the receiver-side compensation of the read-only LEO round (wv_ntn_compensate.m)','P1, P2',RA,'new; it does NOT claim that every real synchronisation leaves the same residual');
w('theta_v','90','deg','the ground UE convention (horizontal motion)','the three cases',RA,'unchanged from the B baseline');
w('phi_v','0','deg','the azimuth fixed by the earlier round','the three cases',RA,'unchanged from the B baseline');
w('seed_angle_pair','2026111101','-','the registered B seeds','the three cases','system design','unchanged');
w('seed_phase','2026111102','-','the registered B seeds','the three cases','system design','unchanged');
w('realisation_normalisation','none','-','the task','the three cases','system design','CHANGED from the B baseline, which normalised every realisation to unit energy');
w('fractional_leakage','none','-','-','the three cases','system design','unchanged');
w('background_or_diffuse','none','-','-','the three cases','system design','unchanged');
w('intra_cluster_delay_jitter','none','-','TR 38.901 clause 7.7.1 Step 4 (a weaker cluster)','the three cases','standard reference','unchanged');
fclose(fid);

% ================= the structure summary =================================
f = fullfile(C.res_dir,'structure_summary.csv');
fid = fopen(f,'w');
fprintf(fid,'case,N,M,df_hz,dtau_ns,dnu_hz,fc_hz,vUE_kmh,fd_hz,f_sat_hz,frame_s,nu_drift_in_frame_hz,nu_drift_in_frame_ratio,nonzero_rows,nonzero_cols,occupied_cells,empty_rows_inside,empty_cols_inside,rms_ds_ns_original,rms_ds_ns_quantised,realised_energy,n_occupied_columns_expected\n');
for i = 1:numel(results)
    o = results{i};  c = C.cases{i};  S = o.S;
    fprintf(fid,'%s,%d,%d,%g,%.9f,%.6f,%g,%g,%.6f,%.6f,%.9f,%.6f,%.6f,%d,%d,%d,%d,%d,%.6f,%.6f,%.6f,%d\n', ...
        c.name, c.N, c.M, c.df_hz, c.dtau_s*1e9, c.dnu_hz, c.fc_hz, c.v_UE_kmh, c.fd_hz, ...
        c.f_sat_hz, c.frame_s, c.nu_drift_in_frame_hz, c.nu_drift_in_frame_ratio, ...
        S.n_rows_nz, S.n_cols_nz, o.n_cells_exp, S.empty_rows_inside_exp, ...
        S.empty_cols_inside_exp, o.rms_original_ns, o.rms_quantised_ns, o.post_energy, ...
        sum(o.pdp_quantised>0));
end
fclose(fid);

% ================= the per-column statistics =================================
for i = 1:numel(results)
    o = results{i};  c = C.cases{i};  S = o.S;
    f = fullfile(C.res_dir,sprintf('column_stats_%s.csv',c.name));
    fid = fopen(f,'w');
    fprintf(fid,'case,delay_column_l,expected_power,expected_nonzero_bins,k_min,k_max,k99_lo,k99_hi,centroid_k,rms_bins,realised_energy,realised_nonzero_bins\n');
    Hs = fftshift(o.H_native,1);
    for j = 1:numel(S.col)
        l = S.col(j);
        rz = find(abs(Hs(:,l+1))>0);
        fprintf(fid,'%s,%d,%.17g,%d,%d,%d,%d,%d,%.6f,%.6f,%.17g,%d\n', ...
            c.name, l, S.col_power_exp(j), S.col_n_bins_exp(j), S.col_k_min(j), S.col_k_max(j), ...
            S.col_k99_lo(j), S.col_k99_hi(j), S.col_centroid_k(j), S.col_rms_bins(j), ...
            sum(abs(Hs(:,l+1)).^2), numel(rz));
    end
    fclose(fid);
end

% ================= the per-cluster statistics ==================================
f = fullfile(C.res_dir,'cluster_stats.csv');
fid = fopen(f,'w');
fprintf(fid,'cluster_n,tap_index,normalised_delay,delay_ns,power_db,cluster_power,aoa_deg,zoa_deg,cASA_deg,cZSA_deg,rho_mean,rho_min,rho_max,nu_local_R0_hz,nu_local_P1_hz,nu_local_P2_hz,n_occupied_bins_R0,n_occupied_bins_P1,n_occupied_bins_P2\n');
for n = 1:G.n_clusters
    fprintf(fid,'%d,%d,%.4f,%.6f,%.1f,%.17g,%.1f,%.1f,%g,%g,%.6f,%.6f,%.6f,%.4f,%.4f,%.4f,%d,%d,%d\n', ...
        n, G.tap_index(n), G.tau_norm(n), G.tau_norm(n)*C.ds_ns, G.tap_power_db(n), G.P_cluster(n), ...
        G.aoa_cluster_deg(n), G.zoa_cluster_deg(n), G.c_asa_deg(n), G.c_zsa_deg(n), ...
        mean(G.rho(n,:)), min(G.rho(n,:)), max(G.rho(n,:)), ...
        C.cases{1}.fd_hz*mean(G.rho(n,:)), C.cases{2}.fd_hz*mean(G.rho(n,:)), ...
        C.cases{3}.fd_hz*mean(G.rho(n,:)), ...
        numel(unique(results{1}.k_nm(n,:))), numel(unique(results{2}.k_nm(n,:))), ...
        numel(unique(results{3}.k_nm(n,:))));
end
fclose(fid);

% ================= the per-ray table =============================================
f = fullfile(C.res_dir,'ray_table.csv');
fid = fopen(f,'w');
fprintf(fid,'cluster_n,ray_m,alpha_aoa_deg,alpha_zoa_deg,aoa_deg,zoa_deg,rho,nu_local_R0_hz,nu_local_P1_hz,nu_local_P2_hz,k_R0,k_P1,k_P2,initial_phase_rad,ray_power,coefficient_re,coefficient_im,delay_l_P2\n');
for n = 1:G.n_clusters
    for m = 1:G.n_rays
        rho = G.rho(n,m);
        fprintf(fid,'%d,%d,%.6f,%.6f,%.6f,%.6f,%.9f,%.6f,%.6f,%.6f,%d,%d,%d,%.9f,%.17g,%.9f,%.9f,%d\n', ...
            n, m, G.alpha_aoa(n,m), G.alpha_zoa(n,m), G.aoa_deg(n,m), G.zoa_deg(n,m), rho, ...
            C.cases{1}.fd_hz*rho, C.cases{2}.fd_hz*rho, C.cases{3}.fd_hz*rho, ...
            results{1}.k_nm(n,m), results{2}.k_nm(n,m), results{3}.k_nm(n,m), ...
            G.phase_rad(n,m), G.ray_power(n,m), real(results{1}.g_ray(n,m)), ...
            imag(results{1}.g_ray(n,m)), results{3}.l_n(n));
    end
end
fclose(fid);

% ================= the compensation record =========================================
f = fullfile(C.res_dir,'compensation_check.csv');
fid = fopen(f,'w');
fprintf(fid,'id,check,value,reference,tolerance,verdict\n');
for j = 1:numel(CMP.rows)
    r = CMP.rows{j};
    fprintf(fid,'%s,"%s","%s","%s","%s",%s\n', r{1}, r{2}, r{3}, r{4}, r{5}, r{6});
end
fclose(fid);

% ================= the source hashes ==================================================
f = fullfile(C.res_dir,'source_sha256.csv');
fid = fopen(f,'w');
fprintf(fid,'kind,path,sha256\n');
d = dir(fullfile(C.src_dir,'*.m'));
names = sort({d.name});
for i = 1:numel(names)
    fprintf(fid,'round_source,"%s",%s\n', fullfile(C.src_dir,names{i}), bp_sha256(fullfile(C.src_dir,names{i})));
end
fprintf(fid,'round_entry,"%s",%s\n', fullfile(C.root,'run_tdlc_B_physical_heatmap_20261111.m'), ...
    bp_sha256(fullfile(C.root,'run_tdlc_B_physical_heatmap_20261111.m')));
tbls = {'ray_tdlc_table.csv','ray_cdlc_table.csv','ray_offset_table.csv'};
for i = 1:numel(tbls)
    p = fullfile(C.tables_dir,tbls{i});
    fprintf(fid,'spec_table,"%s",%s\n', p, bp_sha256(p));
end
fprintf(fid,'read_only_leo,"%s",%s\n', ...
    '<WORKTREE>/项目迁移/experiments/BGMRF_LEO_NTN_OTFS_20261109/src/wv_ntn_config.m', ...
    bp_sha256('<WORKTREE>/项目迁移/experiments/BGMRF_LEO_NTN_OTFS_20261109/src/wv_ntn_config.m'));
fprintf(fid,'read_only_leo,"%s",%s\n', ...
    '<WORKTREE>/项目迁移/experiments/BGMRF_LEO_NTN_OTFS_20261109/src/wv_ntn_compensate.m', ...
    bp_sha256('<WORKTREE>/项目迁移/experiments/BGMRF_LEO_NTN_OTFS_20261109/src/wv_ntn_compensate.m'));
fprintf(fid,'read_only_leo,"%s",%s\n', ...
    '<WORKTREE>/项目迁移/experiments/BGMRF_LEO_NTN_OTFS_20261109/src/wv_ntn_propagate.m', ...
    bp_sha256('<WORKTREE>/项目迁移/experiments/BGMRF_LEO_NTN_OTFS_20261109/src/wv_ntn_propagate.m'));
fprintf(fid,'tr_38_811_pdf,"%s",%s\n', ...
    '<WORKTREE>/项目迁移/experiments/BGMRF_LEO_NTN_OTFS_20261109/standard/38811-f40.pdf', ...
    bp_sha256('<WORKTREE>/项目迁移/experiments/BGMRF_LEO_NTN_OTFS_20261109/standard/38811-f40.pdf'));
fclose(fid);
end
