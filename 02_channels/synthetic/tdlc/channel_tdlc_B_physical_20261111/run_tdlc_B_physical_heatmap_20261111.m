function run_tdlc_B_physical_heatmap_20261111()
% RUN_TDLC_B_PHYSICAL_HEATMAP_20261111  THE UNIFIED ENTRY.
%
% IDENTITY: channel_tdlc_B_physical_20261111
%
% IT BUILDS, IN THIS ORDER:
%   1 the SHARED CDL-C rays (the cluster angles, the 20 rays per cluster,
%     the random pairing and the initial phases), with the seeds that the
%     previous B round registered;
%   2 the FIVE CHECKS of the public satellite Doppler and of its ideal
%     compensation;
%   3 the three cases R0, P1 and P2, each with ITS OWN resolution and
%     motion;
%   4 the main heat map (P2) and the three-case comparison figure;
%   5 the delivered files and the independent check.

here = fileparts(mfilename('fullpath'));
addpath(fullfile(here,'src'));
C = bp_config();
for d = {C.data_dir, C.fig_dir, C.res_dir, C.log_dir, C.doc_dir}
    if exist(d{1},'dir')~=7, mkdir(d{1}); end
end
t0 = tic;
logf = fullfile(C.log_dir,'run_log.txt');
lf = fopen(logf,'w');
fprintf(lf,'channel_tdlc_B_physical_20261111\nstarted: %s\n\n', datestr(now));

% ---- the global rng state, before and after (it must not move) -----------------
rng_before = rng;

% ---- 1 the shared rays ------------------------------------------------------------
G = bp_ray_geometry(C);
fprintf(lf,'the shared rays: %d clusters x %d rays = %d\n', G.n_clusters, G.n_rays, G.n_clusters*G.n_rays);
fprintf(lf,'  the azimuth wraps: %d, the zenith reflections: %d\n', ...
    G.counters.azimuth_wraps, G.counters.zenith_reflections);
fprintf(lf,'  the seeds: the angle pairing %d, the phases %d\n', G.seed_angle_pair, G.seed_phase);

% ---- 2 the compensation checks ------------------------------------------------------
CMP = bp_compensation_check(C, G);
save(fullfile(C.data_dir,'compensation_check.mat'),'CMP','-v7.3');
fprintf(lf,'\nthe public satellite Doppler:\n');
for i = 1:numel(C.cases)
    c = C.cases{i};
    fprintf(lf,'  %s: f_sat = %12.4f Hz, the local fd = %12.4f Hz, the half grid = %9.1f Hz\n', ...
        c.name, c.f_sat_hz, c.fd_hz, c.N/2*c.dnu_hz);
end
fprintf(lf,'  the compensation checks: %d rows\n', numel(CMP.rows));

% ---- 3 the three cases ---------------------------------------------------------------
results = cell(1,3);
for i = 1:numel(C.cases)
    c = C.cases{i};
    out = bp_build_channel(C, G, i);
    results{i} = out;
    fprintf(lf,'\ncase %s: the grid %d x %d, df = %g kHz (dtau = %.6f ns, dnu = %.3f Hz)\n', ...
        c.name, c.N, c.M, c.df_hz/1e3, c.dtau_s*1e9, c.dnu_hz);
    fprintf(lf,'  the frame without CP: N/df = %.9f s\n', c.frame_s);
    fprintf(lf,'  the non-zero rows %d, the non-zero columns %d, the occupied cells %d\n', ...
        out.S.n_rows_nz, out.S.n_cols_nz, out.n_cells_exp);
    fprintf(lf,'  the empty rows inside the support: %d, the empty columns: %d\n', ...
        out.S.empty_rows_inside_exp, out.S.empty_cols_inside_exp);
    fprintf(lf,'  the realised energy (NOT normalised): %.6f\n', out.post_energy);
    fprintf(lf,'  the RMS delay spread: %.6f ns -> %.6f ns after the delay rounding\n', ...
        out.rms_original_ns, out.rms_quantised_ns);
    fprintf(lf,'  the Doppler drift inside one frame: %.4f Hz = %.4f of a cell\n', ...
        out.nu_drift_in_frame_hz, out.nu_drift_in_frame_ratio);
end

rng_after = rng;
e_rng = 0;
try
    if isstruct(rng_before) && isfield(rng_before,'State')
        e_rng = max(abs(rng_before.State(:)-rng_after.State(:)));
    else
        e_rng = max(abs(rng_before(:)-rng_after(:)));
    end
catch
    e_rng = NaN;
end
fprintf(lf,'\nthe global rng state difference: %.3e\n', e_rng);

% ---- 4 the figures ---------------------------------------------------------------------
F = bp_figure(C, results, C.fig_dir);
main = results{3};
Hc = fftshift(main.H_native,1);
p2 = abs(Hc).^2;
Pdb = 10*log10(max(p2,realmin)/max(p2(:)));
Pdb(p2==0) = -Inf;
m7 = (~isinf(F.main.Pdb)) | isinf(Pdb);
max_main_diff_dB = max(abs(F.main.Pdb(m7)-Pdb(m7)));
fprintf(lf,'the main figure: %s\n', F.main.png);
fprintf(lf,'the comparison figure: %s\n', F.comparison.png);

% ---- 5 the delivered files -----------------------------------------------------------------
ncase = numel(results);
case_name = cell(1,ncase);  case_info = cell(1,ncase);
H_native = cell(1,ncase);   H_centred = cell(1,ncase);
P_exp_native = cell(1,ncase); P_exp_centred = cell(1,ncase);
g_ray = cell(1,ncase);      k_nm = cell(1,ncase);   l_n = cell(1,ncase);
nu_local = cell(1,ncase);   nu_total = cell(1,ncase); nu_res = cell(1,ncase);
tau_ns = cell(1,ncase);     tap_power_db = cell(1,ncase);
aoa_deg = cell(1,ncase);    perm_aoa = cell(1,ncase); phase_rad = cell(1,ncase);
k_uncomp_max_abs = zeros(1,ncase);
S = cell(1,ncase);
for i = 1:ncase
    o = results{i};
    case_name{i} = o.case_name;   case_info{i} = C.cases{i};
    H_native{i} = o.H_native;     H_centred{i} = o.H_centred;
    P_exp_native{i} = o.P_exp_native;  P_exp_centred{i} = o.P_exp_centred;
    g_ray{i} = o.g_ray;   k_nm{i} = o.k_nm;   l_n{i} = o.l_n;
    nu_local{i} = o.nu_local;  nu_total{i} = o.nu_total;  nu_res{i} = o.nu_res;
    tau_ns{i} = o.tau_ns;      tap_power_db{i} = G.tap_power_db;
    aoa_deg{i} = G.aoa_deg;    perm_aoa{i} = G.perm_aoa;  phase_rad{i} = G.phase_rad;
    k_uncomp_max_abs(i) = o.k_uncomp_max_abs;
    S{i} = o.S;
    % the three original MAT files, one per case
    case_data = struct('identity',C.identity,'case_name',o.case_name,'case_info',C.cases{i}, ...
        'H_native',o.H_native,'H_centred',o.H_centred, ...
        'P_exp_native',o.P_exp_native,'P_exp_centred',o.P_exp_centred, ...
        'g_ray',o.g_ray,'k_nm',o.k_nm,'l_n',o.l_n, ...
        'tau_ns',o.tau_ns,'delay_err_ns',o.delay_err_ns, ...
        'nu_local',o.nu_local,'nu_total',o.nu_total,'nu_res',o.nu_res, ...
        'doppler_err_hz',o.doppler_err_hz,'f_sat_hz',o.f_sat_hz, ...
        'rms_original_ns',o.rms_original_ns,'rms_quantised_ns',o.rms_quantised_ns, ...
        'post_energy',o.post_energy,'n_cells_exp',o.n_cells_exp,'n_cells_real',o.n_cells_real, ...
        'pdp_tap',o.pdp_tap,'pdp_quantised',o.pdp_quantised,'S',o.S,'G',G,'C',C);
    save(fullfile(C.data_dir,sprintf('channel_%s.mat',o.case_name)),'case_data','-v7.3');
end
rng_state_before = rng_before;  rng_state_after = rng_after;
save(fullfile(C.data_dir,'channel.mat'), ...
    'case_name','case_info','H_native','H_centred','P_exp_native','P_exp_centred', ...
    'g_ray','k_nm','l_n','nu_local','nu_total','nu_res','tau_ns','tap_power_db', ...
    'aoa_deg','perm_aoa','phase_rad','k_uncomp_max_abs','S','G','C', ...
    'rng_state_before','rng_state_after','-v7.3');
save(fullfile(C.data_dir,'figure_data.mat'),'F','max_main_diff_dB','-v7.3');

bp_write_tables(C, G, results, CMP);
fprintf(lf,'\nthe tables were written\n');
fclose(lf);

% ---- the independent check -----------------------------------------------------------------
CK = bp_verify(C, fullfile(C.root,'checks.txt'));
fprintf('\n=== DONE in %.1f s: the check is PASS %d / FAIL %d ===\n', toc(t0), CK.npass, CK.nfail);
end
