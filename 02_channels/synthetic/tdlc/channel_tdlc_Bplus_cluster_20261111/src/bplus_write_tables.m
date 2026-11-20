function bplus_write_tables(C, MAIN, REF_A, REF_P2, REF_P2_OLD, REF_UMI, FE, conv_rows)
% BPLUS_WRITE_TABLES  EVERY DELIVERED TABLE OF THE B+ ROUND.
%
% IDENTITY: channel_tdlc_Bplus_cluster_20261111

% ---- the parameter source table (the root of the round) ------------------------
f = fullfile(C.root,'parameters.csv');
fid = fopen(f,'w');
fprintf(fid,'parameter,value,unit,source_page_or_table,applicable_condition,category,note\n');
w = @(p,v,u,s,a,cat,n) fprintf(fid,'%s,"%s",%s,"%s","%s",%s,"%s"\n',p,v,u,s,a,cat,n);
SR = 'standard reference';  SD = 'system design';  RA = 'research assumption';
w('TDL_C_nominal_cluster_delays','the 24 Table 7.7.2-3 values x DS','ns','TR 38.901 V18.0.0 Table 7.7.2-3 and clause 7.7.3 equation (7.7-1)','all the models','standard reference','KEPT: the nominal cluster anchors are unchanged');
w('TDL_C_cluster_powers','the 24 Table 7.7.2-3 powers, normalised','-','TR 38.901 V18.0.0 Table 7.7.2-3','all the models','standard reference','KEPT: the total power of every cluster is unchanged');
w('CDL_C_cluster_angles','the 24 Table 7.7.1-3 angles','deg','TR 38.901 V18.0.0 Table 7.7.1-3','all the models','standard reference','KEPT: the angle reference is unchanged');
w('cASA_cZSA','15 / 7','deg','TR 38.901 V18.0.0 Table 7.7.1-3','all the models','standard reference','KEPT');
w('sub_cluster_mechanism','the offsets 0, 1.28 c_DS, 2.56 c_DS on the two strongest clusters','ns','TR 38.901 V18.0.0 p.40 equation (7.5-26) and Table 7.5-5','model A','standard reference','the sub-cluster powers 10/20, 6/20, 4/20 are IDENTICAL to the uniform P_n/M with 10, 6 and 4 rays');
w('cDS_UMa_NLOS_20GHz','0.25','ns','TR 38.901 V18.0.0 Table 7.5-6 Part-1, UMa NLOS = max(0.25, 6.5622 - 3.4084*log10(fc)) ns; at fc = 20000 MHz this is the 0.25 ns FLOOR','the main case (model B)','standard reference','a SENSITIVITY REFERENCE: the closest standard outdoor-mobile row, NOT an NTN-calibrated value');
w('cDS_STD_DEFAULT','3.91','ns','TR 38.901 V18.0.0 p.40: "When intra-cluster delay spread is unspecified (i.e., N/A) the value 3.91 ns is used"','the feasibility scan','standard reference','also a SENSITIVITY REFERENCE');
w('cDS_UMi_NLOS','11','ns','TR 38.901 V18.0.0 Table 7.5-6 Part-1, UMi-Street-Canyon NLOS','the sensitivity panel','standard reference','a DIFFERENT ENVIRONMENT (street canyon): SENSITIVITY REFERENCE ONLY');
w('joint_delay_angle_model','dtau ~ unif(0, 2 c_DS) with the cluster minimum at zero; the offsets unif(-2,2); the ray powers of equation (7.6-6)','-','TR 38.901 V18.0.0 clause 7.6.2.2 (printed p.50)','model B','research assumption','ITS CONDITION (bandwidth B > c/D) IS NOT MET by a single-antenna terminal at a few MHz, so it is a RESEARCH EXTENSION and not a standard-configured parameter set');
w('public_doppler_and_compensation','f_d,shift = (v_sat/c)(R/(R+h))cos(alpha)f_c, applied once, compensated once','-','TR 38.811 V15.4.0 clause 6.9.2 (printed p.91)','all the models','standard reference','the registered condition of the previous round');
w('sat_parameters','600 km, 7562.2 m/s, R = 6371 km, elevation 50 deg','-','TR 38.811 Table 5.1-1 (p.24), clause 5.3.4.3 (p.35), clause 6.5','all the models','standard reference','the 50 deg elevation is the REGISTERED value of the read-only LEO round');
w('fc_vUE','20 GHz, 500 km/h','-','TR 38.811 Table 5.1-1 Deployment-D4 (Ka DL, page 24) and clause 5.2 (page 24)','all the models','standard reference','the JOINT configuration is a REGISTERED high-speed extension of this round, not a single configuration mandated by the standard');
w('M_N_df','128, 64, 30 kHz','-','the previous round (case P2)','all the models','system design','UNCHANGED: the resolvability check shows that enlarging M cannot resolve the intra-cluster delay, so the bandwidth and the frame time are NOT paid for');
w('bandwidth','3.84','MHz','M*df','all the models','system design','unchanged');
w('frame_time_N_over_df','2.133333333','ms','N/df (the effective frame, no CP)','all the models','system design','unchanged');
w('dtau','260.416666667','ns','1/(M*df)','all the models','system design','unchanged');
w('dnu','468.75','Hz','df/N','all the models','system design','unchanged');
w('max_representable_delay','33.333333','us','1/df','all the models','system design','unchanged');
w('alias_free_doppler','+/- 15000','Hz','(N/2)*dnu','all the models','system design','unchanged');
w('theta_v_phi_v','90 / 0','deg','the ground UE convention and the azimuth fixed by the earlier rounds','all the models','research assumption','unchanged');
w('seeds','2026111101 / 2026111102 / 2026111201 / 2026111202','-','fixed in advance, never searched','all the models','system design','the first two are the registered B seeds');
w('rays_per_cluster','20 / 40 / 80','-','the user-selected maximum of equation (7.6-8); the count is chosen by the CONVERGENCE CHECK','model B','system design','the 20-ray version is kept as a reference, not as a hard limit');
w('realisation_normalisation','none','-','the task','all the models','system design','unchanged from the previous round');
fclose(fid);

% ---- the per-cluster statistics --------------------------------------------------
f = fullfile(C.res_dir,'cluster_stats.csv');
fid = fopen(f,'w');
fprintf(fid,'case,cluster_n,tap_index,nominal_delay_ns,actual_power_centroid_ns,centroid_bias_ns,intra_delay_std_ns,intra_delay_p05_ns,intra_delay_p95_ns,intra_doppler_std_hz,intra_doppler_mean_hz,cluster_power,delay_cols_occupied,doppler_rows_occupied\n');
allc = {MAIN,'MAIN'; REF_A,'REF_A'; REF_UMI,'REF_UMI'; REF_P2,'P2REF_STD'; REF_P2_OLD,'P2REF_OLD'};
for a = 1:size(allc,1)
    o = allc{a,1};  nm = allc{a,2};
    for n = 1:24
        cols = numel(unique(o.l_ray(n,:)));
        rws = numel(unique(o.k_ray(n,:)));
        fprintf(fid,'%s,%d,%d,%.6f,%.6f,%.6f,%.6f,%.6f,%.6f,%.4f,%.4f,%.17g,%d,%d\n', ...
            nm, n, n, o.mu_nominal_ns(n), o.mu_actual_ns(n), o.centre_bias_ns(n), ...
            sqrt(o.var_actual(n)), o.intra_delay_p05_ns(n), o.intra_delay_p95_ns(n), ...
            sqrt(o.var_nu(n)), o.mu_nu(n), o.P_cluster(n), cols, rws);
    end
end
fclose(fid);

% ---- the actual PDP and the RMS DS of every case ---------------------------------
f = fullfile(C.res_dir,'actual_pdp_and_ds.csv');
fid = fopen(f,'w');
fprintf(fid,'case,delay_column_l,actual_pdp,quantised_nominal_pdp,rms_ds_actual_ns,rms_ds_nominal_ns,centroid_bias_max_ns,var_total_direct,var_total_decomposition\n');
allc = {MAIN,'MAIN'; REF_A,'REF_A'; REF_UMI,'REF_UMI'; REF_P2,'P2REF_STD'; REF_P2_OLD,'P2REF_OLD'};
for a = 1:size(allc,1)
    o = allc{a,1};  nm = allc{a,2};
    pdp_q = zeros(1,o.M);
    for n = 1:24
        pdp_q(o.l_ray(n,1)+1) = pdp_q(o.l_ray(n,1)+1) + o.P_cluster(n);
    end
    for l = 0:o.M-1
        fprintf(fid,'%s,%d,%.17g,%.17g,%.9f,%.9f,%.6f,%.12f,%.12f\n', nm, l, ...
            o.P_exp_native(:,l+1)'*ones(o.N,1), pdp_q(l+1), o.rms_ds_ns, o.rms_ds_original_ns, ...
            max(abs(o.centre_bias_ns)), o.var_total_direct, o.var_total_decomposition);
    end
end
fclose(fid);

% ---- the source hashes ---------------------------------------------------------------
f = fullfile(C.res_dir,'source_sha256.csv');
fid = fopen(f,'w');
fprintf(fid,'kind,path,sha256\n');
d = dir(fullfile(C.src_dir,'*.m'));
names = sort({d.name});
for i = 1:numel(names)
    fprintf(fid,'round_source,"%s",%s\n', fullfile(C.src_dir,names{i}), bplus_sha256(fullfile(C.src_dir,names{i})));
end
fprintf(fid,'round_entry,"%s",%s\n', fullfile(C.root,'run_tdlc_Bplus_cluster_heatmap_20261111.m'), ...
    bplus_sha256(fullfile(C.root,'run_tdlc_Bplus_cluster_heatmap_20261111.m')));
for t = {'ray_tdlc_table.csv','ray_cdlc_table.csv','ray_offset_table.csv'}
    p = fullfile(C.tables_dir,t{1});
    fprintf(fid,'spec_table,"%s",%s\n', p, bplus_sha256(p));
end
fprintf(fid,'tr_38_901_pdf,"%s",%s\n', ...
    '<WORKTREE>/项目迁移/experiments/BGMRF_COMPRESSED_CLUSTER_STUDY_20261027/protocol/refs/tr_138901v180000p.pdf', ...
    bplus_sha256('<WORKTREE>/项目迁移/experiments/BGMRF_COMPRESSED_CLUSTER_STUDY_20261027/protocol/refs/tr_138901v180000p.pdf'));
fprintf(fid,'tr_38_811_pdf,"%s",%s\n', ...
    '<WORKTREE>/项目迁移/experiments/BGMRF_LEO_NTN_OTFS_20261109/standard/38811-f40.pdf', ...
    bplus_sha256('<WORKTREE>/项目迁移/experiments/BGMRF_LEO_NTN_OTFS_20261109/standard/38811-f40.pdf'));
fclose(fid);
end

% =====================================================================
function h = bplus_sha256(f)
if exist(f,'file')~=2, h = ['MISSING:' f]; return; end
fid = fopen(f,'rb');
if fid<0, h = ['UNREADABLE:' f]; return; end
d0 = dir(f);  data = fread(fid,d0.bytes,'*uint8');  fclose(fid);
md = java.security.MessageDigest.getInstance('SHA-256');
md.update(data);
d = typecast(md.digest(),'uint8');
h = lower(reshape(dec2hex(d,2).',1,[]));
end
