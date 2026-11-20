function CK = tb_verify(C, out_file)
% TB_VERIFY  THE INDEPENDENT CHECK OF THE B ROUND, RE-READ FROM THE DISK.
%
% IDENTITY: channel_tdlc_B_final_20261111
%
% IT USES NO VARIABLE OF THE RUN: IT RE-READS data/channel.mat,
% data/figure_data.mat and the specification tables and RECOMPUTES every
% quantity it checks.
%
% THE CHECKS ARE THE ONES THE TASK ASKS FOR:
%   1 the 24 raw delays and powers against the TDL-C table;
%   2 the ray powers of every cluster sum to the cluster power;
%   3 the column sums of the 2-D expected power equal the quantised PDP;
%   4 the total expected power is 1;
%   5 every k and every l is an integer;
%   6 no Doppler overflow, no aliasing and no delay wrap;
%   7 the figure agrees with the saved complex channel CELL BY CELL.

rows = cell(0,1);
ch = load(fullfile(C.data_dir,'channel.mat'));
fd = load(fullfile(C.data_dir,'figure_data.mat'));
T = tb_spec_tables(C.tables_dir);

% ---- 1 the 24 raw delays and powers against the TDL-C table -----------------
d1 = max(abs(ch.tau_norm(:) - T.norm_delay));
p1 = max(abs(ch.tap_power_db(:) - T.tap_power_db));
add('TAP01','the 24 normalised delays against Table 7.7.2-3', ...
    sprintf('the max absolute difference = %.3e',d1), '0', 1e-12, verdict_le(d1,1e-12));
add('TAP02','the 24 powers (dB) against Table 7.7.2-3', ...
    sprintf('the max absolute difference = %.3e',p1), '0', 1e-12, verdict_le(p1,1e-12));
add('TAP03','the CDL-C clusters against the TDL-C taps (delay and power)', ...
    sprintf('delay diff %.3e, power diff %.3e',T.cdl_tdlc_delay_max_abs_diff,T.cdl_tdlc_power_max_abs_diff), ...
    '0', 1e-12, verdict_le(max(T.cdl_tdlc_delay_max_abs_diff,T.cdl_tdlc_power_max_abs_diff),1e-12));
add('TAP04','the 24 clusters carry the CDL-C angles of Table 7.7.1-3', ...
    sprintf('%d clusters, the AOA range %.1f..%.1f deg, the ZOA range %.1f..%.1f deg', ...
        numel(ch.aoa_cluster_deg), min(ch.aoa_cluster_deg), max(ch.aoa_cluster_deg), ...
        min(ch.zoa_cluster_deg), max(ch.zoa_cluster_deg)), 'reported', 0, 'NOTE');

% ---- 2 the ray powers of every cluster ---------------------------------------
ray_sum = sum(ch.ray_power,2);
P_cluster = 10.^(ch.tap_power_db/10);  P_cluster = P_cluster/sum(P_cluster);
e2 = max(abs(ray_sum(:)-P_cluster(:)));
add('RAY01','the 20 ray powers of every cluster sum to the cluster power', ...
    sprintf('the max absolute difference = %.3e',e2), '0', 1e-15, verdict_le(e2,1e-15));
e2b = max(abs(sum(ch.ray_power(:))-1));
add('RAY02','the total ray power is 1', sprintf('%.17g',sum(ch.ray_power(:))), '1', 1e-12, ...
    verdict_le(abs(sum(ch.ray_power(:))-1),1e-12));
add('RAY03','the number of rays', sprintf('%d clusters x %d rays = %d', ...
    ch.n_clusters, ch.n_rays, ch.n_clusters*ch.n_rays), '480', 0, ...
    verdict(ch.n_clusters*ch.n_rays,480,0));

% ---- 3 the column sums of the expected power equal the quantised PDP --------
colsum = sum(ch.P_exp_native,1);
pdp_merged = zeros(1,C.M);
for n = 1:numel(ch.l_n)
    pdp_merged(ch.l_n(n)+1) = pdp_merged(ch.l_n(n)+1) + P_cluster(n);
end
e3 = max(abs(colsum-pdp_merged));
add('PDP01','the column sums of the 2-D expected power equal the merged quantised PDP', ...
    sprintf('the max absolute difference = %.3e',e3), '0', 1e-15, verdict_le(e3,1e-15));
e3b = abs(sum(pdp_merged) - sum(P_cluster));
add('PDP02','the merging of the colliding taps keeps the total power', ...
    sprintf('sum(pdp_merged) = %.17g, sum(pdp_tap) = %.17g, the difference = %.3e', ...
        sum(pdp_merged),sum(P_cluster),e3b), '0', 1e-15, verdict_le(e3b,1e-15));
add('PDP03','the occupied delay columns after the quantisation', ...
    sprintf('%s',mat2str(find(pdp_merged>0)-1)), 'reported', 0, 'NOTE');
add('PDP04','the RMS delay spread before and after the delay rounding', ...
    sprintf('%.6f ns -> %.6f ns',ch.rms_original_ns,ch.rms_quantised_ns), 'reported', 0, 'NOTE');

% ---- 4 the total expected power ----------------------------------------------
e4 = abs(sum(ch.P_exp_native(:))-1);
add('TOT01','the total expected power is 1', sprintf('%.17g',sum(ch.P_exp_native(:))), '1', 1e-12, ...
    verdict_le(e4,1e-12));
add('TOT02','the realised energy of the single (un-normalised) realisation', ...
    sprintf('%.6f (the baseline normalised every realisation to 1)',ch.post_energy), 'reported', 0, 'NOTE');

% ---- 5 every k and every l is an integer --------------------------------------
e5k = max(abs(ch.k_nm(:)-fix(ch.k_nm(:))));
e5l = max(abs(ch.l_n(:)-fix(ch.l_n(:))));
add('INT01','every Doppler bin index is an integer', ...
    sprintf('the max deviation = %.3e',e5k), '0', 0, verdict(e5k,0,0));
add('INT02','every delay cell index is an integer', ...
    sprintf('the max deviation = %.3e',e5l), '0', 0, verdict(e5l,0,0));

% ---- 6 no overflow, no aliasing, no wrap ---------------------------------------
e6a = max(abs(ch.nu_hz(:))) - ch.fd_hz;
e6b = max(abs(ch.k_nm(:))) - floor(C.N/2);
e6c = max(ch.l_n(:)) - (C.M-1);
add('DOP01','no continuous Doppler exceeds fd', ...
    sprintf('max |nu| = %.6f Hz, fd = %.6f Hz',max(abs(ch.nu_hz(:))),ch.fd_hz), ...
    'max |nu| <= fd', 0, verdict_le(e6a,1e-9));
add('DOP02','no Doppler bin aliases on the grid', ...
    sprintf('max |k| = %d, the half grid is %d',max(abs(ch.k_nm(:))),floor(C.N/2)), ...
    'max |k| <= N/2', 0, verdict_le(e6b,0));
add('DOP03','no delay cell wraps around the grid', ...
    sprintf('max l = %d, the grid has %d cells',max(ch.l_n(:)),C.M), ...
    'max l <= M-1', 0, verdict_le(e6c,0));
e6d = max(abs(ch.doppler_err_hz(:))) - ch.dnu/2;
e6e = max(abs(ch.delay_err_ns(:))) - ch.dtau_ns/2;
add('DOP04','the Doppler quantisation error is within half a bin', ...
    sprintf('the max error = %.6f Hz, half a bin = %.6f Hz',max(abs(ch.doppler_err_hz(:))),ch.dnu/2), ...
    'within dnu/2', 0, verdict_le(e6d,1e-9));
add('DOP05','the delay quantisation error is within half a cell', ...
    sprintf('the max error = %.6f ns, half a cell = %.6f ns',max(abs(ch.delay_err_ns(:))),ch.dtau_ns/2), ...
    'within dtau/2', 0, verdict_le(e6e,1e-9));

% ---- 7 the figure agrees with the saved channel, cell by cell ----------------
Hc = fftshift(ch.H_native,1);
p2 = abs(Hc).^2;
Pdb = 10*log10(max(p2,realmin)/max(p2(:)));
Pdb(p2==0) = -Inf;
m7 = (~isinf(fd.F.Pdb)) | isinf(Pdb);
d7 = max(abs(fd.F.Pdb(m7)-Pdb(m7)));
z7 = sum(fd.F.is_zero(:) ~= (p2(:)==0));
add('FIG01','the figure data is the saved complex channel, cell by cell', ...
    sprintf('the max |dB| difference = %.3e over %d cells',d7,numel(m7)), '0', 1e-12, ...
    verdict_le(d7,1e-12));
add('FIG02','the exact zeros of the figure are the exact zeros of the channel', ...
    sprintf('%d cells disagree',z7), '0', 0, verdict(z7,0,0));
add('FIG03','the PNG, the PDF and the FIG exist', ...
    sprintf('%d / %d / %d bytes',file_size(fd.F.png),file_size(fd.F.pdf),file_size(fd.F.fig)), ...
    'present', 0, verdict_ge(min([file_size(fd.F.png),file_size(fd.F.pdf),file_size(fd.F.fig)]),1));
info = imfinfo(fd.F.png);
add('FIG04','the resolution of the PNG', ...
    sprintf('%.0f x %.0f px, the resolution tag %.0f %s',info.Width,info.Height, ...
        info.XResolution,info.ResolutionUnit), 'at least 1500 x 800 px', 0, ...
    verdict(info.Width>=1500 && info.Height>=800,1,0));

% ---- the structure that has to be reported, not gated ---------------------------
S = ch.S;
add('STR01','the strictly non-zero Doppler rows (EXPECTED power)', ...
    sprintf('%d of %d, k = %d..%d',S.n_rows_nz,C.N,S.k_min_global,S.k_max_global), 'reported', 0, 'NOTE');
add('STR02','the strictly non-zero Doppler rows (REALISED channel)', ...
    sprintf('%d of %d',S.n_rows_nz_real,C.N), 'reported', 0, 'NOTE');
add('STR03','the strictly non-zero delay columns (EXPECTED power)', ...
    sprintf('%d of %d -> the cells %s',S.n_cols_nz,C.M,mat2str(S.col)), 'reported', 0, 'NOTE');
add('STR04','the strictly non-zero delay columns (REALISED channel)', ...
    sprintf('%d of %d',S.n_cols_nz_real,C.M), 'reported', 0, 'NOTE');
add('STR05','the rows that are exactly zero INSIDE the support (expected / realised)', ...
    sprintf('%d / %d',S.empty_rows_inside_exp,S.empty_rows_inside_real), 'reported', 0, 'NOTE');
add('STR06','the columns that are exactly zero INSIDE the support (expected / realised)', ...
    sprintf('%d / %d',S.empty_cols_inside_exp,S.empty_cols_inside_real), 'reported', 0, 'NOTE');
add('STR07','the pairwise L1 difference of the normalised column spectra', ...
    sprintf('max %.4f, mean %.4f, the identical column pairs = %d', ...
        S.pairwise_l1_max,S.pairwise_l1_mean,S.n_identical_column_pairs), 'reported', 0, 'NOTE');
add('STR08','the per-cluster continuous Doppler centre (the angle awareness)', ...
    sprintf('from %.1f Hz to %.1f Hz over the 24 clusters', ...
        min(ch.cluster_nu_mean),max(ch.cluster_nu_mean)), 'reported', 0, 'NOTE');
add('STR09','the number of occupied DD cells', ...
    sprintf('%d (expected) / %d (realised), out of the %d cells of the grid; the baseline filled 221', ...
        ch.n_cells_exp, ch.n_cells_real, C.N*C.M), 'reported', 0, 'NOTE');
add('STR10','the rays per occupied cell', ...
    sprintf('%.2f rays per occupied cell on average (%d rays over %d cells)', ...
        ch.n_rays_total/ch.n_cells_exp, ch.n_rays_total, ch.n_cells_exp), 'reported', 0, 'NOTE');

% ---- the comparison with the baseline ------------------------------------------
add('BASE01','the baseline of this round (the figure the project was looking at)', ...
    sprintf('TDL-C, DS = 1000 ns, fd = 1875 Hz, seed %d, 221 non-zero cells, unit-energy realisations', ...
        C.baseline_seed), 'reported', 0, 'NOTE');
add('BASE02','the baseline put ONE common on-grid Jakes spectrum in every column', ...
    sprintf('this round: the occupied columns are %d and the per-column Doppler bin counts are %s', ...
        S.n_cols_nz,mat2str(S.col_n_bins_exp)), 'reported', 0, 'NOTE');

% ---- write ------------------------------------------------------------------------
fid = fopen(out_file,'w');
fprintf(fid,'THE INDEPENDENT CHECK OF channel_tdlc_B_final_20261111\n');
fprintf(fid,'THE CHECK RE-READS THE DELIVERED FILES FROM THE DISK AND RECOMPUTES\n');
fprintf(fid,'EVERYTHING IT CHECKS.  IT USES NO VARIABLE OF THE RUN.\n');
fprintf(fid,'============================================================\n\n');
npass = 0; nfail = 0; nnote = 0;
for j = 1:numel(rows)
    r = rows{j};
    fprintf(fid,'%-8s %s\n           value    : %s\n           reference: %s (tolerance %s)\n           verdict  : %s\n\n', ...
        r{1}, r{2}, r{3}, r{4}, r{5}, r{6});
    switch r{6}
        case 'PASS', npass = npass+1;
        case 'FAIL', nfail = nfail+1;
        otherwise, nnote = nnote+1;
    end
end
fprintf(fid,'============================================================\n');
fprintf(fid,'PASS %d   FAIL %d   NOTE %d   (total %d)\n',npass,nfail,nnote,numel(rows));
fclose(fid);
CK = struct('rows',{rows},'npass',npass,'nfail',nfail,'nnote',nnote);
fprintf('[tb_verify] PASS %d  FAIL %d  NOTE %d  -> %s\n',npass,nfail,nnote,out_file);

% =====================================================================
function add(id,desc,val,ref,tol,vd)
rows{end+1} = {id,desc,val,ref,tol,vd};
end
% =====================================================================
function v = verdict(val,ref,tol)
if ischar(ref) && strcmp(ref,'reported'), v = 'NOTE'; return; end
if tol==0
    if val==ref, v='PASS'; else, v='FAIL'; end
else
    if abs(val-ref)<=tol, v='PASS'; else, v='FAIL'; end
end
end
% =====================================================================
function v = verdict_le(val,ref)
if val<=ref, v='PASS'; else, v='FAIL'; end
end
% =====================================================================
function v = verdict_ge(val,ref)
if val>=ref, v='PASS'; else, v='FAIL'; end
end
% =====================================================================
function n = file_size(f)
if exist(f,'file')~=2, n = 0; return; end
d = dir(f);  n = d.bytes;
end
end
