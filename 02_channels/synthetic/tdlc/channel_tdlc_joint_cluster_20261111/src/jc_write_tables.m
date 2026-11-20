function jc_write_tables(C, MAIN, ALT, BASE, PREV, A, FEs)
% JC_WRITE_TABLES  THE DELIVERED TABLES OF THIS ROUND.
%
% IDENTITY: channel_tdlc_joint_cluster_20261111

% ---- the parameters ----------------------------------------------------------------
f = fullfile(C.root,'parameters.csv');
fid = fopen(f,'w');
fprintf(fid,'item,value,source\n');
fprintf(fid,'model_name,"%s",this round\n', C.model_name);
fprintf(fid,'identity,%s,this round\n', C.identity);
fprintf(fid,'the_main_grid,"M = %d, N = %d, df = %g Hz",the task\n', C.M, C.N, C.df_hz);
fprintf(fid,'the_main_delay_cell_ns,%.9f,1/(M*df)\n', MAIN.dtau_ns);
fprintf(fid,'the_main_Doppler_cell_hz,%.9f,df/N\n', MAIN.dnu_hz);
fprintf(fid,'the_main_bandwidth_hz,%.3f,M*df\n', MAIN.bandwidth_hz);
fprintf(fid,'the_main_frame_s,%.9f,N/df\n', MAIN.frame_s);
fprintf(fid,'the_alternative_grid,"M = %d, N = %d, df = %.6f Hz",the costed option (NOT a silent substitute)\n', ...
    ALT.M, ALT.N, ALT.df_hz);
fprintf(fid,'the_alternative_delay_cell_ns,%.9f,1/(M*df)\n', ALT.dtau_ns);
fprintf(fid,'the_alternative_Doppler_cell_hz,%.9f,df/N\n', ALT.dnu_hz);
fprintf(fid,'the_alternative_bandwidth_hz,%.3f,M*df\n', ALT.bandwidth_hz);
fprintf(fid,'the_alternative_frame_s,%.9f,N/df\n', ALT.frame_s);
fprintf(fid,'the_alternative_cost,"the delay cell x%.1f, the bandwidth x%.1f, the Doppler cell x%.2f, the frame x%.3f",this round\n', ...
    MAIN.dtau_ns/ALT.dtau_ns, ALT.bandwidth_hz/MAIN.bandwidth_hz, ...
    ALT.dnu_hz/MAIN.dnu_hz, ALT.frame_s/MAIN.frame_s);
fprintf(fid,'fc_hz,%g,the task\n', C.fc_hz);
fprintf(fid,'v_kmh,%g,the task\n', C.v_kmh);
fprintf(fid,'c_mps,%g,the defined speed of light\n', C.c0_mps);
fprintf(fid,'fd_hz,%.9f,fc*(v/3.6)/c (NEVER rounded to a cell)\n', MAIN.fd_hz);
fprintf(fid,'fd_in_cells,%.9f,fd/dnu\n', MAIN.fd_hz/MAIN.dnu_hz);
fprintf(fid,'the_alias_free_Doppler_range_hz,%.3f,N*dnu/2\n', MAIN.alias_free_hz);
fprintf(fid,'the_frequency_margin_hz,%.9f,the alias-free range minus fd\n', MAIN.margin_hz);
fprintf(fid,'the_Doppler_drift_per_m_of_range_hz,%.6f,fd*v*T/R\n', MAIN.drift_per_m);
fprintf(fid,'the_range_beyond_which_the_drift_fits_m,%.4f,the drift must stay inside the margin\n', MAIN.range_min_m);
fprintf(fid,'the_compensation_reference,"the common satellite Doppler is IDEALLY COMPENSED; the model carries the per-path Doppler from the terminal motion only",this round\n');
fprintf(fid,'c_DS_ntn_ns,%.6f,"%s"\n', C.c_ds_ns, C.c_ds_source);
fprintf(fid,'c_DS_uma_nlos_ns,%.6f,"%s" (the UMa NLOS scenario value, NOT an NTN value)\n', ...
    C.c_ds_uma_nlos_ns, C.c_ds_uma_source);
fprintf(fid,'the_scattering_region_size_m,%.4f,the path length extent c*2*c_DS of the intra-cluster spread\n', ...
    C.c0_mps*2*C.c_ds_ns);
fprintf(fid,'the_profile_c_ASA_deg,%g,the CDL-C/TDL-C profile (Table 7.7.1-3)\n', C.profile_c_asa_deg);
fprintf(fid,'the_profile_c_ZSA_deg,%g,the CDL-C/TDL-C profile (Table 7.7.1-3)\n', C.profile_c_zsa_deg);
fprintf(fid,'the_seed_geometry,%d,fixed in advance\n', C.seed_geometry);
fprintf(fid,'the_seed_realisation,%d,fixed in advance\n', C.seed_realisation);
fprintf(fid,'the_n_theta_nodes,%d,the composite Simpson node count of the result\n', MAIN.n_theta_nodes);
fprintf(fid,'the_n_theta_nodes_ref,%d,the reference node count of the convergence check\n', MAIN.n_theta_nodes_ref);
fprintf(fid,'the_raw_realisation_energy,%.9f,the MAIN realisation (NOT forced)\n', MAIN.raw_energy);
fprintf(fid,'the_unit_energy_realisation,"delivered alongside the raw one",the baseline convention\n');
fprintf(fid,'the_actual_full_channel_RMS_DS_ns,%.9f,the continuous ray delays, the power weighted\n', MAIN.rms_ds_ns);
fprintf(fid,'the_cluster_centroid_bias_max_ns,%.9f,the largest |power weighted centroid - nominal centre|\n', max(abs(MAIN.bias_ns)));
fclose(fid);

% ---- the 24 clusters ------------------------------------------------------------------
f = fullfile(C.res_dir,'cluster_table.csv');
fid = fopen(f,'w');
fprintf(fid,['cluster,norm_delay,power_db,power,centre_delay_ns,centroid_ns,bias_ns,' ...
    'delay_std_ns,delay_p99_lo_ns,delay_p99_hi_ns,the_delay_cells,' ...
    'Doppler_min_hz,Doppler_max_hz,AoA_min_deg,AoA_max_deg,ZoA_min_deg,ZoA_max_deg\n']);
for n = 1:numel(MAIN.tau_ns)
    fprintf(fid,'%d,%.6f,%.3f,%.9f,%.6f,%.6f,%.6f,%.6f,%.6f,%.6f,"%s",%.4f,%.4f,%.4f,%.4f,%.4f,%.4f\n', ...
        n, MAIN.tau_norm(n), 10*log10(MAIN.P_tap(n)), MAIN.P_tap(n), MAIN.tau_ns(n), ...
        MAIN.centroid_ns(n), MAIN.bias_ns(n), MAIN.delay_std_ns(n), ...
        MAIN.delay_p99_lo(n), MAIN.delay_p99_hi(n), ...
        mat2str(unique(MAIN.ray_cell(n,:))), ...
        MAIN.meta.support_lo(n,1), MAIN.meta.support_hi(n,1), ...
        min(A.aoa_deg(n,:)), max(A.aoa_deg(n,:)), min(A.zoa_deg(n,:)), max(A.zoa_deg(n,:)));
end
fclose(fid);

% ---- the 480 rays ----------------------------------------------------------------------
f = fullfile(C.res_dir,'ray_table.csv');
fid = fopen(f,'w');
fprintf(fid,['cluster,ray,the_delay_ns,the_delay_cell,the_ray_power,the_weight,' ...
    'the_relative_delay_ns,AoA_deg,ZoA_deg\n']);
for n = 1:numel(MAIN.tau_ns)
    for m = 1:numel(MAIN.ray_delay_ns(n,:))
        fprintf(fid,'%d,%d,%.6f,%d,%.9e,%.9e,%.6f,%.4f,%.4f\n', ...
            n, m, MAIN.ray_delay_ns(n,m), MAIN.ray_cell(n,m), MAIN.P_ray(n,m), ...
            A.w_ray(n,m), A.tau_rel_ns(n,m), A.aoa_deg(n,m), A.zoa_deg(n,m));
    end
end
fclose(fid);

% ---- the delay columns ---------------------------------------------------------------------
f = fullfile(C.res_dir,'column_statistics.csv');
fid = fopen(f,'w');
fprintf(fid,'delay_cell_l,the_delay_ns,the_expected_power,the_Doppler_bins,k_min,k_max,centroid_k,rms_k\n');
for j = 1:numel(MAIN.occupied_cells)
    l = MAIN.occupied_cells(j);
    p = MAIN.P_exp_signed(:,l+1);
    nz = find(p>0);
    ks = (-C.N/2:C.N/2-1).';
    kk = ks(nz);  pp = p(nz);
    tot = sum(pp);
    fprintf(fid,'%d,%.6f,%.9f,%d,%d,%d,%.4f,%.4f\n', l, l*MAIN.dtau_ns, sum(p), ...
        numel(nz), min(kk), max(kk), sum(kk.*pp)/tot, ...
        sqrt(sum(((kk-sum(kk.*pp)/tot).^2).*pp)/tot));
end
fclose(fid);

% ---- the node-count convergence -----------------------------------------------------------------
f = fullfile(C.res_dir,'node_convergence.csv');
fid = fopen(f,'w');
fprintf(fid,['item,value\nthe_n_theta_nodes,%d\nthe_n_theta_nodes_ref,%d\n' ...
    'the_L1_of_the_power_matrices,%.9e\nthe_L1_relative,%.9e\n' ...
    'the_support_is_identical,%d\n'], ...
    MAIN.n_theta_nodes, MAIN.n_theta_nodes_ref, MAIN.L1, MAIN.L1_rel, MAIN.support_identical);
fclose(fid);

% ---- the comparison with the previous round and the baseline -------------------------------------
f = fullfile(C.res_dir,'comparison_with_previous.csv');
fid = fopen(f,'w');
fprintf(fid,'item,value\n');
if ~isempty(PREV)
    fprintf(fid,'the_previous_round_cells,%d\n', nnz(PREV.P_exp_signed>0));
    fprintf(fid,'the_previous_round_columns,%d\n', sum(sum(PREV.P_exp_signed,1)>0));
    fprintf(fid,'the_L1_of_the_two_expected_power_maps,%.9e\n', ...
        sum(abs(MAIN.P_exp_signed(:)-PREV.P_exp_signed(:))));
    fprintf(fid,'the_max_relative_change_on_the_shared_cells,%.9e\n', ...
        local_maxrel(MAIN.P_exp_signed, PREV.P_exp_signed));
else
    fprintf(fid,'the_previous_round,"NOT AVAILABLE"\n');
end
fprintf(fid,'the_baseline_expected_power,%.15f\n', BASE.sum_expected);
fprintf(fid,'the_L1_of_the_baseline_and_this_round,%.9e\n', ...
    sum(abs(MAIN.P_exp_signed(:)-BASE.expected_power(:))));
fprintf(fid,'the_baseline_cells,%d\n', nnz(BASE.expected_power>0));
fprintf(fid,'this_round_cells,%d\n', nnz(MAIN.P_exp_signed>0));
fclose(fid);

% ---- the source hashes -------------------------------------------------------------------------------
f = fullfile(C.res_dir,'source_sha256.csv');
fid = fopen(f,'w');
fprintf(fid,'kind,path,sha256\n');
d = dir(fullfile(C.src_dir,'*.m'));
names = sort({d.name});
for i = 1:numel(names)
    fprintf(fid,'round_source,"%s",%s\n', fullfile(C.src_dir,names{i}), ...
        jc_sha256(fullfile(C.src_dir,names{i})));
end
fprintf(fid,'round_entry,"%s",%s\n', fullfile(C.root,'run_tdlc_joint_cluster_heatmap_20261111.m'), ...
    jc_sha256(fullfile(C.root,'run_tdlc_joint_cluster_heatmap_20261111.m')));
for t = {'ray_tdlc_table.csv','ray_cdlc_table.csv','ray_offset_table.csv'}
    p = fullfile(C.tables_dir,t{1});
    fprintf(fid,'spec_table,"%s",%s\n', p, jc_sha256(p));
end
fprintf(fid,'tr_38_901_pdf,"%s",%s\n', ...
    '<WORKTREE>/项目迁移/experiments/BGMRF_COMPRESSED_CLUSTER_STUDY_20261027/protocol/refs/tr_138901v180000p.pdf', ...
    jc_sha256('<WORKTREE>/项目迁移/experiments/BGMRF_COMPRESSED_CLUSTER_STUDY_20261027/protocol/refs/tr_138901v180000p.pdf'));
fprintf(fid,'tr_38_811_pdf,"%s",%s\n', ...
    '<WORKTREE>/项目迁移/experiments/BGMRF_LEO_NTN_OTFS_20261109/standard/38811-f40.pdf', ...
    jc_sha256('<WORKTREE>/项目迁移/experiments/BGMRF_LEO_NTN_OTFS_20261109/standard/38811-f40.pdf'));
fprintf(fid,'the_previous_round_mat,"%s",%s\n', ...
    '<WORKTREE>/channel_tdlc_angle_aware_dd_20261111/data/channel.mat', ...
    jc_sha256('<WORKTREE>/channel_tdlc_angle_aware_dd_20261111/data/channel.mat'));
fclose(fid);
end

% =====================================================================
function r = local_maxrel(P1,P2)
m = (P1>0) & (P2>0);
if ~any(m(:)), r = NaN; return; end
r = max(abs(P1(m)-P2(m))./P2(m));
end
% =====================================================================
function h = jc_sha256(f)
if exist(f,'file')~=2, h = ['MISSING:' f]; return; end
fid = fopen(f,'rb');
if fid<0, h = ['UNREADABLE:' f]; return; end
d0 = dir(f);  data = fread(fid,d0.bytes,'*uint8');  fclose(fid);
md = java.security.MessageDigest.getInstance('SHA-256');
md.update(data);
d = typecast(md.digest(),'uint8');
h = lower(reshape(dec2hex(d,2).',1,[]));
end
