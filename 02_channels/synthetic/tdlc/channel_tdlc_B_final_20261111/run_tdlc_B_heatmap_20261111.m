function run_tdlc_B_heatmap_20261111()
% RUN_TDLC_B_HEATMAP_20261111  THE UNIFIED ENTRY OF THE B ROUND.
%
% IDENTITY: channel_tdlc_B_final_20261111
%
% IT BUILDS, IN THIS ORDER:
%   1 the CDL-C cluster angles and the standard 20 rays per cluster
%      (clause 7.7.1 and clause 7.5, the seeds fixed in advance);
%   2 the integer delay-Doppler channel: the TDL-C delays scaled by the
%      baseline DS (clause 7.7.3 equation (7.7-1)), the rays quantised
%      onto the integer grid and added COHERENTLY cell by cell;
%   3 the expected power map, accumulated independently;
%   4 the full 64 x 128 heat map of the realised |H|^2;
%   5 the delivered files (the raw complex channel, the ray table, the
%      parameter table, the column statistics) and the independent check.

here = fileparts(mfilename('fullpath'));
addpath(fullfile(here,'src'));
C = tb_config();
for d = {C.data_dir, C.fig_dir, C.res_dir, C.log_dir}
    if exist(d{1},'dir')~=7, mkdir(d{1}); end
end
t0 = tic;
logf = fullfile(C.log_dir,'run_log.txt');
lf = fopen(logf,'w');
fprintf(lf,'channel_tdlc_B_final_20261111\nstarted: %s\n\n', datestr(now));

% ---- 1 the rays ---------------------------------------------------------------
G = tb_ray_geometry(C);
fprintf(lf,'the rays: %d clusters x %d rays = %d\n', G.n_clusters, G.n_rays, G.n_clusters*G.n_rays);
fprintf(lf,'  the azimuth wraps: %d, the zenith reflections: %d\n', ...
    G.counters.azimuth_wraps, G.counters.zenith_reflections);
fprintf(lf,'  the per-cluster Doppler centre ranges from %.1f Hz to %.1f Hz\n', ...
    min(G.cluster_nu_mean), max(G.cluster_nu_mean));

% ---- 2 and 3 the integer DD channel --------------------------------------------
out = tb_build_channel(C, G);
S = out.S;
fprintf(lf,'the channel: %d strictly non-zero rows (%d realised), %d columns (%d realised)\n', ...
    S.n_rows_nz, S.n_rows_nz_real, S.n_cols_nz, S.n_cols_nz_real);
fprintf(lf,'  the empty rows inside the support: %d (expected) / %d (realised)\n', ...
    S.empty_rows_inside_exp, S.empty_rows_inside_real);
fprintf(lf,'  the empty columns inside the support: %d (expected) / %d (realised)\n', ...
    S.empty_cols_inside_exp, S.empty_cols_inside_real);
fprintf(lf,'  the realised energy (NOT normalised): %.6f\n', out.post_energy);
fprintf(lf,'  the RMS delay spread: %.6f ns -> %.6f ns after the delay rounding\n', ...
    out.rms_original_ns, out.rms_quantised_ns);

% ---- 4 the figure ----------------------------------------------------------------
F = tb_figure(C, out.H_native, C.fig_dir);
fprintf(lf,'the figure: %s\n', F.png);

% ---- 5 the delivered files ---------------------------------------------------------
tau_norm = G.tau_norm;
tap_power_db = G.tap_power_db;
aoa_cluster_deg = G.aoa_cluster_deg;
zoa_cluster_deg = G.zoa_cluster_deg;
ray_power = G.ray_power;
n_clusters = G.n_clusters;
n_rays = G.n_rays;
l_n = out.l_n;
nu_hz = G.nu_hz;
k_nm = out.k_nm;
doppler_err_hz = out.doppler_err_hz;
delay_err_ns = out.delay_err_ns;
dnu = out.dnu;  dtau = out.dtau;  dtau_ns = out.dtau_ns;
fd_hz = C.fd_hz;
rms_original_ns = out.rms_original_ns;
rms_quantised_ns = out.rms_quantised_ns;
post_energy = out.post_energy;
cluster_nu_mean = G.cluster_nu_mean;
n_cells_exp = out.n_cells_exp;
n_cells_real = out.n_cells_real;
n_rays_total = out.n_rays_total;
H_native = out.H_native;
P_exp_native = out.P_exp_native;
save(fullfile(C.data_dir,'channel.mat'), ...
    'H_native','P_exp_native','tau_norm','tap_power_db','aoa_cluster_deg','zoa_cluster_deg', ...
    'ray_power','n_clusters','n_rays','l_n','nu_hz','k_nm','doppler_err_hz','delay_err_ns', ...
    'dnu','dtau','dtau_ns','fd_hz','rms_original_ns','rms_quantised_ns','post_energy', ...
    'cluster_nu_mean','n_cells_exp','n_cells_real','n_rays_total','G','S','C','-v7.3');
save(fullfile(C.data_dir,'figure_data.mat'),'F','-v7.3');

tb_write_parameters(C);
tb_write_tables(C, G, out);
fprintf(lf,'\nthe tables were written\n');

% ---- the independent check ---------------------------------------------------------
fprintf(lf,'\n');
fclose(lf);
CK = tb_verify(C, fullfile(C.root,'checks.txt'));
fprintf('\n=== DONE in %.1f s: the check is PASS %d / FAIL %d ===\n', toc(t0), CK.npass, CK.nfail);
end
