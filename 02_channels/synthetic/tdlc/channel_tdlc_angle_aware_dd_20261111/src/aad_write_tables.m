function aad_write_tables(C, out, B)
% AAD_WRITE_TABLES  THE DELIVERED TABLES OF THIS ROUND.
%
% IDENTITY: channel_tdlc_angle_aware_dd_20261111

% ---- the parameters -------------------------------------------------------------
f = fullfile(C.root,'parameters.csv');
fid = fopen(f,'w');
fprintf(fid,'item,value,source\n');
fprintf(fid,'model_name,"%s",this round\n', out.model_name);
fprintf(fid,'identity,%s,this round\n', C.identity);
fprintf(fid,'M,%d,task\n', C.M);
fprintf(fid,'N,%d,task\n', C.N);
fprintf(fid,'df_hz,%g,task\n', C.df_hz);
fprintf(fid,'dtau_ns,%.9f,1/(M*df)\n', out.dtau_ns);
fprintf(fid,'dnu_hz,%.6f,df/N\n', out.dnu_hz);
fprintf(fid,'ds_ns,%g,task (the wanted RMS delay spread)\n', C.ds_ns);
fprintf(fid,'the_24_taps,"Table 7.7.2-3, read from the extracted table",ETSI TR 138 901 V18.0.0\n');
fprintf(fid,'the_delay_scaling_factor_ns,%.6f,equation (7.7-1): DS/RMS(tau_model) with RMS = %.9f\n', ...
    out.scale_ns, out.rms_norm_model);
fprintf(fid,'fc_hz,%g,task\n', C.fc_hz);
fprintf(fid,'v_kmh,%g,task\n', C.v_kmh);
fprintf(fid,'c_mps,%g,the defined speed of light\n', C.c0_mps);
fprintf(fid,'fd_hz,%.9f,fc*(v/3.6)/c, NEVER rounded to a cell\n', out.fd_hz);
fprintf(fid,'fd_in_cells,%.6f,fd/dnu (it is NOT an integer)\n', out.fd_hz/out.dnu_hz);
fprintf(fid,'theta_v_deg,%g,horizontal UT motion\n', C.theta_v_deg);
fprintf(fid,'phi_v_deg,%g,the velocity azimuth\n', C.phi_v_deg);
fprintf(fid,'n_rays,%d,clause 7.7.1\n', C.n_rays);
fprintf(fid,'seed_geometry,%d,fixed in advance\n', C.seed_geometry);
fprintf(fid,'seed_realisation,%d,fixed in advance\n', C.seed_realisation);
fprintf(fid,'n_theta_nodes,%d,the composite Simpson node count of the result\n', out.n_theta_nodes);
fprintf(fid,'n_theta_nodes_ref,%d,the reference node count of the convergence check\n', out.n_theta_nodes_ref);
fprintf(fid,'the_raw_realisation_energy,%.9f,the energy of the RAW realisation (NOT forced)\n', out.raw_energy);
fprintf(fid,'the_unit_energy_realisation,"delivered alongside the raw one",the baseline convention: the realisation is divided by its own total energy\n');
fprintf(fid,'the_occupied_delay_columns,%d,"%s"\n', numel(out.occupied_l), mat2str(out.occupied_l));
fprintf(fid,'the_occupied_doppler_rows,%d,every row of the signed layout carries power\n', ...
    sum(sum(out.P_exp_signed,2) > 0));
fprintf(fid,'the_occupied_cells,%d,the non-zero cells of the expected power map\n', nnz(out.P_exp_signed > 0));
fprintf(fid,'the_rms_ds_quantised_ns,%.9f,the RMS delay spread of the quantised PDP\n', ...
    local_rms(out.pl, out.occupied_l, out.dtau_ns));
fprintf(fid,'the_baseline,"%s",the common Jakes construction wk*pl.'' of the read-only folder\n', B.source);
fprintf(fid,'the_baseline_lost_power_fraction,%.9f,the band [31.5*dnu, 32.5*dnu) has no row in the 64 signed bins\n', B.lost_power_fraction);
fprintf(fid,'the_baseline_precondition,"fd < (N/2-0.5)*dnu = %.6f Hz",the fd of this round is %.9f Hz: the baseline refuses it\n', ...
    B.nyquist_edge_hz, out.fd_hz);
fclose(fid);

% ---- the 24 taps ----------------------------------------------------------------
f = fullfile(C.res_dir,'tap_table.csv');
fid = fopen(f,'w');
fprintf(fid,['tap_index,norm_delay,power_db,power,scaled_delay_ns,delay_cell_l,' ...
    'quantisation_error_ns,cluster_power,k_min,k_max,n_bins,centroid_k,rms_k,k99_lo,k99_hi\n']);
for n = 1:numel(out.l_n)
    fprintf(fid,'%d,%.6f,%.3f,%.9f,%.6f,%d,%.6f,%.9f,%d,%d,%d,%.4f,%.4f,%d,%d\n', ...
        n, out.tau_norm(n), 10*log10(out.P_tap(n)), out.P_tap(n), out.tau_ns(n), ...
        out.l_n(n), out.delay_err_ns(n), out.A.P_cluster(n), ...
        out.tap_k_min(n), out.tap_k_max(n), out.tap_n_bins(n), ...
        out.tap_centroid(n), out.tap_rms(n), out.tap_k99_lo(n), out.tap_k99_hi(n));
end
fclose(fid);

% ---- the delay columns ------------------------------------------------------------
f = fullfile(C.res_dir,'column_statistics.csv');
fid = fopen(f,'w');
fprintf(fid,['delay_cell_l,delay_ns,quantised_pdp_power,n_doppler_bins,k_min,k_max,' ...
    'centroid_k,rms_k,k99_lo,k99_hi,L1_3201_vs_1601\n']);
for j = 1:numel(out.occupied_l)
    l = out.occupied_l(j);
    fprintf(fid,'%d,%.6f,%.9f,%d,%d,%d,%.4f,%.4f,%d,%d,%.6e\n', ...
        l, l*out.dtau_ns, out.pl(l+1), out.col_n_bins(j), out.col_k_min(j), ...
        out.col_k_max(j), out.col_centroid(j), out.col_rms(j), ...
        out.col_k99_lo(j), out.col_k99_hi(j), out.col_L1(j));
end
fclose(fid);

% ---- the Doppler rows --------------------------------------------------------------
ks = (-C.N/2:C.N/2-1).';
pa = sum(out.P_exp_signed,2);
pb = sum(B.expected_power,2);
f = fullfile(C.res_dir,'doppler_rows.csv');
fid = fopen(f,'w');
fprintf(fid,'row_index,signed_k,angle_aware_power,baseline_power,difference\n');
for r = 1:C.N
    fprintf(fid,'%d,%d,%.9e,%.9e,%.9e\n', r, ks(r), pa(r), pb(r), pa(r)-pb(r));
end
fclose(fid);

% ---- the node-count convergence ------------------------------------------------------
f = fullfile(C.res_dir,'node_convergence.csv');
fid = fopen(f,'w');
fprintf(fid,['item,value\nn_theta_nodes,%d\nn_theta_nodes_ref,%d\n' ...
    'L1_the_power_matrices,%.9e\nL1_relative,%.9e\n' ...
    'the_support_is_identical,%d\nthe_non_zero_cell_set_is_identical,%d\n' ...
    'the_read_only_precheck_L1,5.98e-06\n'], ...
    out.n_theta_nodes, out.n_theta_nodes_ref, out.L1, out.L1_rel, ...
    out.support_identical, out.support_cells_identical);
fclose(fid);

% ---- the baseline comparison ----------------------------------------------------------
f = fullfile(C.res_dir,'baseline_comparison.csv');
fid = fopen(f,'w');
fprintf(fid,'item,value\n');
fprintf(fid,'the_baseline_source,"%s"\n', B.source);
fprintf(fid,'the_baseline_precondition_fd_lt_%.6f,%d\n', B.nyquist_edge_hz, B.baseline_precondition_ok);
fprintf(fid,'the_baseline_sum_of_wk,%.12f\n', B.sum_wk);
fprintf(fid,'the_baseline_lost_power_fraction,%.12f\n', B.lost_power_fraction);
fprintf(fid,'the_baseline_lost_power_absolute,%.12e\n', B.lost_power_absolute);
fprintf(fid,'the_expected_power_of_this_round,%.12f\n', sum(out.P_exp_signed(:)));
fprintf(fid,'the_expected_power_of_the_baseline,%.12f\n', sum(B.expected_power(:)));
fprintf(fid,'the_L1_of_the_two_expected_power_maps,%.9e\n', ...
    sum(abs(out.P_exp_signed(:)-B.expected_power(:))));
fprintf(fid,'the_cells_of_this_round,%d\n', nnz(out.P_exp_signed > 0));
fprintf(fid,'the_cells_of_the_baseline,%d\n', nnz(B.expected_power > 0));
fprintf(fid,'the_rows_of_this_round,%d\n', sum(sum(out.P_exp_signed,2) > 0));
fprintf(fid,'the_rows_of_the_baseline,%d\n', sum(sum(B.expected_power,2) > 0));
fclose(fid);

% ---- the source hashes -----------------------------------------------------------------
f = fullfile(C.res_dir,'source_sha256.csv');
fid = fopen(f,'w');
fprintf(fid,'kind,path,sha256\n');
d = dir(fullfile(C.src_dir,'*.m'));
names = sort({d.name});
for i = 1:numel(names)
    fprintf(fid,'round_source,"%s",%s\n', fullfile(C.src_dir,names{i}), aad_sha256(fullfile(C.src_dir,names{i})));
end
fprintf(fid,'round_entry,"%s",%s\n', fullfile(C.root,'run_tdlc_angle_aware_dd_heatmap_20261111.m'), ...
    aad_sha256(fullfile(C.root,'run_tdlc_angle_aware_dd_heatmap_20261111.m')));
for t = {'ray_tdlc_table.csv','ray_cdlc_table.csv','ray_offset_table.csv'}
    p = fullfile(C.tables_dir,t{1});
    fprintf(fid,'spec_table,"%s",%s\n', p, aad_sha256(p));
end
fprintf(fid,'tr_38_901_pdf,"%s",%s\n', ...
    '<WORKTREE>/项目迁移/experiments/BGMRF_COMPRESSED_CLUSTER_STUDY_20261027/protocol/refs/tr_138901v180000p.pdf', ...
    aad_sha256('<WORKTREE>/项目迁移/experiments/BGMRF_COMPRESSED_CLUSTER_STUDY_20261027/protocol/refs/tr_138901v180000p.pdf'));
fprintf(fid,'the_read_only_integrator,"%s",%s\n', ...
    '<WORKTREE>/channel_tdlc_tapdoppler_integral_20261110/tap_doppler_integral.m', ...
    aad_sha256('<WORKTREE>/channel_tdlc_tapdoppler_integral_20261110/tap_doppler_integral.m'));
fprintf(fid,'the_read_only_baseline,"%s",%s\n', ...
    '<WORKTREE>/channel_research_integer_20261026/integer_tdl_channel.m', ...
    aad_sha256('<WORKTREE>/channel_research_integer_20261026/integer_tdl_channel.m'));
fclose(fid);
end

% =====================================================================
function r = local_rms(pl, occupied_l, dtau_ns)
w = pl(occupied_l+1);
tau = occupied_l*dtau_ns;
mu = sum(w.*tau);
r = sqrt(sum(w.*(tau-mu).^2));
end
% =====================================================================
function h = aad_sha256(f)
if exist(f,'file')~=2, h = ['MISSING:' f]; return; end
fid = fopen(f,'rb');
if fid<0, h = ['UNREADABLE:' f]; return; end
d0 = dir(f);  data = fread(fid,d0.bytes,'*uint8');  fclose(fid);
md = java.security.MessageDigest.getInstance('SHA-256');
md.update(data);
d = typecast(md.digest(),'uint8');
h = lower(reshape(dec2hex(d,2).',1,[]));
end
