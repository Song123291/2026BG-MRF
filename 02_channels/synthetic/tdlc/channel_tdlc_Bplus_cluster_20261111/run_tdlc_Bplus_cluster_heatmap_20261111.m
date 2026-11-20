function run_tdlc_Bplus_cluster_heatmap_20261111()
% RUN_TDLC_BPLUS_CLUSTER_HEATMAP_20261111  THE UNIFIED ENTRY.
%
% IDENTITY: channel_tdlc_Bplus_cluster_20261111
%
% THE ORDER
%   1 the RESOLVABILITY CHECK (bplus_feasibility): every candidate model,
%     every candidate c_DS and every candidate grid, with the FULL cost
%     of the grid.  THE FIGURES COME AFTER THIS CHECK AND THE CHECK IS
%     NOT MODIFIED BY THE FIGURES.
%   2 the RAY-COUNT CONVERGENCE of the expected power map.
%   3 the MAIN case and the two references.
%   4 the figures, the delivered files and the independent check.

here = fileparts(mfilename('fullpath'));
addpath(fullfile(here,'src'));
C = bplus_config();
for d = {C.data_dir, C.fig_dir, C.res_dir, C.log_dir, C.doc_dir}
    if exist(d{1},'dir')~=7, mkdir(d{1}); end
end
t0 = tic;
lf = fopen(fullfile(C.log_dir,'run_log.txt'),'w');
fprintf(lf,'channel_tdlc_Bplus_cluster_20261111\nstarted: %s\n\n', datestr(now));
fprintf(lf,'the physical conditions (the registered ones of the previous round)\n');
fprintf(lf,'  fc = %g Hz, vUE = %g km/h, fd = %.6f Hz, f_sat = %.4f Hz (ideally compensated)\n', ...
    C.fc_hz, C.v_UE_kmh, C.fd_hz, C.f_sat_hz);
fprintf(lf,'  the nominal cluster delay scale DS = %g ns, N = %d, df = %g Hz\n', ...
    C.ds_ns, C.N, C.df_hz);

% ---- 1 the resolvability check ------------------------------------------------
fprintf('\n=== THE RESOLVABILITY CHECK ===\n');
fprintf(lf,'\nTHE RESOLVABILITY CHECK\n');
FE = bplus_feasibility(C,true);
f = fullfile(C.res_dir,'feasibility.csv');
fid = fopen(f,'w');
fprintf(fid,['model,cDS_name,cDS_ns,M,N,df_hz,dtau_ns,dnu_hz,bandwidth_hz,frame_s,' ...
    'max_delay_s,alias_free_doppler_hz,intra_delay_std_ns,intra_delay_p05_p95_width_ns,' ...
    'intra_doppler_std_hz,delay_scale_in_cells,doppler_scale_in_cells,' ...
    'mean_delay_cols_per_cluster,max_delay_cols_per_cluster,' ...
    'mean_doppler_rows_per_cluster,max_doppler_rows_per_cluster,resolvable,cDS_status\n']);
for j = 1:numel(FE)
    r = FE{j};
    fprintf(fid,'%s,%s,%g,%d,%d,%g,%.9f,%.6f,%.6f,%.9f,%.9f,%.1f,%.6f,%.6f,%.4f,%.6f,%.4f,%.4f,%.4f,%.4f,%d,"%s"\n', ...
        r{1},r{2},r{3},r{4},r{5},r{6},r{7},r{8},r{9},r{10},r{11},r{12},r{13},r{14}, ...
        r{15},r{16},r{17},r{18},r{19},r{20},r{21},r{22});
end
fclose(fid);

% ---- 2 the ray-count convergence ---------------------------------------------
fprintf('\n=== THE RAY-COUNT CONVERGENCE (model B, the main c_DS, the main grid) ===\n');
fprintf(lf,'\nTHE RAY-COUNT CONVERGENCE\n');
MAIN_CDS = 'UMa_NLOS_20GHz';
MAIN_M = 128;
conv_rows = cell(0,1);
prev = [];
n_rays_main = C.M_rays_candidates(end);
for nr = C.M_rays_candidates
    o = bplus_build_channel(C,'B',MAIN_CDS,MAIN_M,nr,'TR_7.7-1',false);
    P = o.P_exp_native;
    if isempty(prev)
        dmax = NaN; dmean = NaN; dmax_main = NaN; dmean_main = NaN;
    else
        m = (P>0) & (prev>0);
        if any(m(:))
            rel = abs(P(m)-prev(m))./prev(m);
            dmax = max(rel);  dmean = mean(rel);
        else
            dmax = NaN;  dmean = NaN;
        end
        % THE CONVERGENCE IS JUDGED ON THE MAIN CELLS (the expected power
        % above 1e-4); the growth of the support is the appearance of the
        % weak tail, not a change of the main structure.
        mm = (P>1e-4) & (prev>1e-4);
        if any(mm(:))
            relm = abs(P(mm)-prev(mm))./prev(mm);
            dmax_main = max(relm);  dmean_main = mean(relm);
        else
            dmax_main = NaN;  dmean_main = NaN;
        end
    end
    conv_rows{end+1} = {nr, dmax, dmean, dmax_main, dmean_main, nnz(P), nnz(P>1e-4)}; %#ok<AGROW>
    fprintf('  %4d rays per cluster: the cells %d (the main cells %d), the max relative change of ALL the cells %.3e, of the MAIN cells %.3e\n', ...
        nr, nnz(P), nnz(P>1e-4), dmax, dmax_main);
    prev = P;
    % THE FIRST COUNT WHOSE MAIN CELLS ARE CONVERGED IS SELECTED
    if ~isnan(dmax_main) && dmax_main <= 0.05
        n_rays_main = nr;
        break;
    end
end
fprintf('  the selected ray count: %d\n', n_rays_main);
f = fullfile(C.res_dir,'ray_count_convergence.csv');
fid = fopen(f,'w');
fprintf(fid,'rays_per_cluster,max_rel_change_all_cells,mean_rel_change_all_cells,max_rel_change_main_cells,mean_rel_change_main_cells,occupied_cells,occupied_main_cells\n');
for j = 1:numel(conv_rows)
    r = conv_rows{j};
    fprintf(fid,'%d,%.6e,%.6e,%.6e,%.6e,%d,%d\n', r{1}, r{2}, r{3}, r{4}, r{5}, r{6}, r{7});
end
fclose(fid);

% ---- 3 the main case and the references ------------------------------------
fprintf('\n=== THE MAIN CASE AND THE REFERENCES ===\n');
fprintf(lf,'\nTHE CASES\n');
MAIN = bplus_build_channel(C,'B',MAIN_CDS,MAIN_M,n_rays_main,'TR_7.7-1',true);
REF_UMI = bplus_build_channel(C,'B','UMi_NLOS',MAIN_M,n_rays_main,'TR_7.7-1',true);
REF_A = bplus_build_channel(C,'A',MAIN_CDS,MAIN_M,20,'TR_7.7-1',true);            % the specification as it stands
REF_P2 = bplus_build_channel(C,'P2REF',MAIN_CDS,128,20,'TR_7.7-1',true);          % the P2 of the previous round under (7.7-1)
REF_P2_OLD = bplus_build_channel(C,'P2REF',MAIN_CDS,128,20,'TAU_MODEL_TIMES_DS',true); % the previous round AS IT WAS
fprintf(lf,'\nthe cases are stored\n');

% ---- 4 the figures, the files and the check -------------------------------------
F = bplus_figures(C, MAIN, REF_A, REF_P2, REF_P2_OLD, REF_UMI, MAIN_CDS, MAIN_M);
fprintf(lf,'\nthe main figure: %s\n', F.main.png);

save(fullfile(C.data_dir,'channel_Bplus.mat'),'MAIN','REF_A','REF_P2','REF_P2_OLD','REF_UMI','F','C','-v7.3');
bplus_write_tables(C, MAIN, REF_A, REF_P2, REF_P2_OLD, REF_UMI, FE, conv_rows);
fclose(lf);
CK = bplus_verify(C, fullfile(C.root,'checks.txt'));
fprintf('\n=== DONE in %.1f s: the check is PASS %d / FAIL %d ===\n', toc(t0), CK.npass, CK.nfail);
end
