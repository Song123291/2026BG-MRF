% RUN_TDLC_RAY_FRACTIONAL_QUICK -- the single entry point of this round.
%
%   TDL-C PDP + CDL-C angle reference, INTEGER DELAY and CONTINUOUS
%   DOPPLER finite-ray model: the noise-free pilot-equivalent DD response.
%   Directory: <WORKTREE>/channel_tdlc_ray_fractional_quick_20261111
%
% WHAT IT DOES (and ONLY this):
%   1. reads the per-ray complex gains, the integer delays and the
%      CONTINUOUS per-ray Doppler of case P2 of the read-only round
%      channel_tdlc_B_physical_20261111;
%   2. builds the explicit time-varying scalar ray channel and propagates
%      ONE noise-free pilot-only OTFS frame through it;
%   3. demodulates to the full 64 x 128 delay-Doppler grid;
%   4. runs the same rays with the frequencies rounded to the grid, as the
%      only comparison variable;
%   5. runs the single-path axis checks and the verification battery;
%   6. writes the raw complex response, the tables and the three figures.
%
% NO estimator, NO fading process, NO noise, NO performance scan, NO seed
% search and NO cross-realisation averaging is performed here.
%
% RUN IT:
%   matlab -batch "run('<WORKTREE>/channel_tdlc_ray_fractional_quick_20261111/run_tdlc_ray_fractional_quick.m')"
%
% The source round is READ ONLY; nothing is written into it.

this_dir=fileparts(mfilename('fullpath'));
if isempty(this_dir), this_dir=pwd; end
addpath(fullfile(this_dir,'src'));
fprintf('=== TDL-C ray fractional Doppler quick round ===\n');
fprintf('entry: %s\n',this_dir);

C=rq_config();
for d={C.data,C.figures,C.results,C.report,C.protocol}
    if ~exist(d{1},'dir'), mkdir(d{1}); end
end

% ---------------------------------------------------------------------
% 1. the ray parameters (read only)
% ---------------------------------------------------------------------
fprintf('\n[1] reading the ray parameters of case %s (read only) ...\n',C.case_name);
P=rq_load_p2(C);
fprintf('    source: %s\n',C.source_mat);
fprintf('    rays: %d clusters x %d rays, sum |alpha|^2 = %.12f\n', ...
    C.n_clusters,C.n_rays,sum(abs(P.g_ray(:)).^2));
fprintf('    integer delays: %d .. %d samples\n',min(P.l_n),max(P.l_n));
fprintf('    continuous Doppler: %.1f .. %+.1f Hz (max |nu|/dnu = %.3f)\n', ...
    min(P.nu_res(:)),max(P.nu_res(:)),max(abs(P.nu_res(:)))/C.dnu_hz);
fprintf('    the public satellite shift %.1f Hz is already compensated in nu_res\n',P.f_sat_hz);

% ---------------------------------------------------------------------
% 2. the two responses
% ---------------------------------------------------------------------
fprintf('\n[2] building the responses ...\n');
R=rq_response(C,P,P.nu_res);                        % continuous Doppler
nu_int=round(P.nu_res/C.dnu_hz)*C.dnu_hz;           % the only comparison variable
Rint=rq_response(C,P,nu_int);                      % integer Doppler
fprintf('    continuous : sum |Y|^2 = %.6f, peak %.6f\n',sum(R.P(:)),max(R.P(:)));
fprintf('    integer    : sum |Y|^2 = %.6f, peak %.6f\n',sum(Rint.P(:)),max(Rint.P(:)));

% ---------------------------------------------------------------------
% 3. the single-path axis checks
% ---------------------------------------------------------------------
fprintf('\n[3] the single-path axis, origin and sign checks ...\n');
S=rq_singlepath(C);
for i=1:numel(S.cases)
    c=S.cases(i);
    fprintf('    %-6s delay %2d, f_D = %9.3f Hz -> peak cell (row %2d, col %3d), energy %.6f\n', ...
        c.name,c.delay,c.nu,c.peak_row,c.peak_col,c.total_energy);
end

% ---------------------------------------------------------------------
% 4. the local window
% ---------------------------------------------------------------------
loc=rq_local_window(C,R.P);
fprintf('\n[4] local zoom window: rows %d..%d, cols %d..%d\n', ...
    loc.row_idx(1),loc.row_idx(end),loc.col_idx(1),loc.col_idx(end));

% ---------------------------------------------------------------------
% 5. the verification battery
% ---------------------------------------------------------------------
fprintf('\n[5] verification battery\n');
[rows,D]=rq_checks(C,P,R,Rint,S,loc);
for i=1:numel(rows)
    if rows(i).pass
        fprintf('    PASS  %-4s %-28s  %s\n',rows(i).id,rows(i).name,rows(i).detail);
    else
        fprintf('    FAIL  %-4s %-28s  %s\n',rows(i).id,rows(i).name,rows(i).detail);
    end
end
rq_write_csv(fullfile(C.results,'CHECKS.csv'),rows, ...
    {'id','name','value','tol','pass','detail'});

% ---------------------------------------------------------------------
% 6. the raw complex response and the ray parameters
% ---------------------------------------------------------------------
OUT=struct();
OUT.identity=C.identity;
OUT.Y=R.Y;                       % the raw complex response (64 x 128)
OUT.P=R.P;                       % its true power, untouched by any display rule
OUT.Y_integer=Rint.Y;            % the same rays with the frequencies rounded
OUT.P_integer=Rint.P;
OUT.tau_rel_us=x_full_us(C);     % the axes
OUT.nu_hz=((1:C.N)-(C.pilot_row0+1))*C.dnu_hz;
OUT.P_ref=D.P_ref; OUT.floor_dB=C.floor_dB;
OUT.local=loc; OUT.diag=D; OUT.config=C; OUT.checks=rows;
OUT.ray=struct('g_ray',P.g_ray,'l_n',P.l_n,'nu_res',P.nu_res, ...
    'nu_res_over_dnu',P.nu_res_over_dnu,'frac_offgrid',P.frac_offgrid, ...
    'nu_integerised',nu_int,'tau_ns',P.tau_ns,'ray_power',P.G.ray_power, ...
    'phase_rad',P.G.phase_rad,'aoa_deg',P.G.aoa_deg,'zoa_deg',P.G.zoa_deg, ...
    'rho',P.G.rho,'f_sat_hz',P.f_sat_hz);
OUT.singlepath=S;
OUT.time_reference=C.time_reference;
OUT.doppler_sign=C.doppler_sign;
OUT.delay_rotation_order=C.delay_rotation_order;
save(fullfile(C.data,'tdlc_ray_fractional_dd_response.mat'),'OUT','-v7.3');
fprintf('\n[6] raw response and ray parameters saved: %s\n', ...
    fullfile(C.data,'tdlc_ray_fractional_dd_response.mat'));

% the per-ray table
rt=struct('cluster',{},'ray',{},'l_n',{},'tau_ns',{},'tau_rel_us',{}, ...
    'ray_power',{},'phase_rad',{},'nu_res_hz',{},'nu_over_dnu',{}, ...
    'offgrid_cells',{},'nu_integer_hz',{},'aoa_deg',{},'zoa_deg',{},'rho',{});
for n=1:C.n_clusters
    for m=1:C.n_rays
        rt(end+1)=struct('cluster',n,'ray',m,'l_n',P.l_n(n),'tau_ns',P.tau_ns(n), ...
            'tau_rel_us',P.l_n(n)*C.dtau_s*1e6,'ray_power',P.G.ray_power(n,m), ...
            'phase_rad',P.G.phase_rad(n,m),'nu_res_hz',P.nu_res(n,m), ...
            'nu_over_dnu',P.nu_res_over_dnu(n,m),'offgrid_cells',P.frac_offgrid(n,m), ...
            'nu_integer_hz',nu_int(n,m),'aoa_deg',P.G.aoa_deg(n,m), ...
            'zoa_deg',P.G.zoa_deg(n,m),'rho',P.G.rho(n,m)); %#ok<AGROW>
    end
end
rq_write_csv(fullfile(C.results,'ray_table.csv'),rt, ...
    {'cluster','ray','l_n','tau_ns','tau_rel_us','ray_power','phase_rad', ...
    'nu_res_hz','nu_over_dnu','offgrid_cells','nu_integer_hz','aoa_deg','zoa_deg','rho'});

% the row and column profiles
rp=struct('row',{},'doppler_cell',{},'nu_hz',{},'energy',{},'energy_db_re_peak',{});
rowE=sum(R.P,2);
for r=1:C.N
    rp(end+1)=struct('row',r,'doppler_cell',r-33,'nu_hz',OUT.nu_hz(r), ...
        'energy',rowE(r),'energy_db_re_peak',10*log10(rowE(r)/max(rowE))); %#ok<AGROW>
end
rq_write_csv(fullfile(C.results,'doppler_row_profile.csv'),rp, ...
    {'row','doppler_cell','nu_hz','energy','energy_db_re_peak'});
cp=struct('col',{},'delay_cell',{},'tau_rel_us',{},'energy',{},'energy_db_re_peak',{});
colE=sum(R.P,1);
for c=1:C.M
    cp(end+1)=struct('col',c,'delay_cell',c-1,'tau_rel_us',OUT.tau_rel_us(c), ...
        'energy',colE(c),'energy_db_re_peak',10*log10(colE(c)/max(colE))); %#ok<AGROW>
end
rq_write_csv(fullfile(C.results,'delay_column_profile.csv'),cp, ...
    {'col','delay_cell','tau_rel_us','energy','energy_db_re_peak'});

% the display rule
dr=struct('quantity',{},'value',{},'note',{});
dr(end+1)=struct('quantity','P_ref','value',D.P_ref,'note','the peak of |Y|^2 over the full 64x128 grid of the continuous-Doppler response; shared by F1 and F2');
dr(end+1)=struct('quantity','display_floor_dB','value',C.floor_dB,'note','the cells below the floor are drawn at the floor colour');
dr(end+1)=struct('quantity','exact_zero_cells','value',D.n_exact_zero_cells,'note','drawn transparent (the axes background shows through)');
dr(end+1)=struct('quantity','exact_zero_doppler_rows','value',D.n_zero_rows,'note','rows whose energy is exactly 0');
dr(end+1)=struct('quantity','exact_zero_delay_columns','value',D.n_zero_cols,'note','columns whose energy is exactly 0');
dr(end+1)=struct('quantity','nonzero_cells_below_floor','value',D.n_below_floor,'note','non-zero but below the display floor; distinct from the exact zeros');
dr(end+1)=struct('quantity','cells_at_or_above_floor','value',C.N*C.M-D.n_below_floor-D.n_exact_zero_cells,'note','drawn with the full colour map');
rq_write_csv(fullfile(C.results,'display_rule.csv'),dr,{'quantity','value','note'});

% the parameters, machine readable
pj=struct();
pj.round=C.identity; pj.created='2026-11-11';
pj.source_round=C.source_round; pj.source_mat=C.source_mat; pj.source_case=C.case_name;
pj.fc_hz=C.fc_hz; pj.v_UE_kmh=C.v_UE_kmh; pj.ds_ns=C.ds_ns;
pj.n_clusters=C.n_clusters; pj.n_rays=C.n_rays;
pj.N=C.N; pj.M=C.M; pj.df_hz=C.df_hz; pj.fs_hz=C.fs_hz;
pj.dtau_s=C.dtau_s; pj.dnu_hz=C.dnu_hz; pj.frame_s=C.frame_s;
pj.fd_hz=C.fd_hz; pj.f_sat_hz=P.f_sat_hz;
pj.cp_samples=C.cp_samples; pj.max_integer_delay_samples=max(P.l_n);
pj.pilot_dd_row=C.pilot_row0+1; pj.pilot_dd_col=C.pilot_col0+1;
pj.time_reference=C.time_reference; pj.doppler_sign=C.doppler_sign;
pj.delay_rotation_order=C.delay_rotation_order;
pj.P_ref=D.P_ref; pj.display_floor_dB=C.floor_dB;
pj.local_rows=loc.rows; pj.local_cols=loc.cols;
pj.local_energy_fraction=D.local_energy_fraction;
pj.outside_local_energy=D.outside_local_energy;
pj.total_energy=D.total_energy; pj.peak_value=D.peak_value;
pj.peak_row=D.peak_row; pj.peak_col=D.peak_col;
pj.checks_total=numel(rows); pj.checks_failed=sum(~[rows.pass]);
fid=fopen(fullfile(C.protocol,'PARAMETERS.json'),'w');
fprintf(fid,'%s\n',jsonencode(pj));
fclose(fid);

% ---------------------------------------------------------------------
% 7. the figures
% ---------------------------------------------------------------------
fprintf('\n[7] figures\n');
Fg=rq_figures(C,P,R,Rint,D,loc);
for i=1:numel(Fg.names)
    fprintf('    %s -> %s (.png .pdf .fig)\n',Fg.names{i},fullfile(C.figures,Fg.names{i}));
end

% ---------------------------------------------------------------------
% summary
% ---------------------------------------------------------------------
nf=sum(~[rows.pass]);
fprintf('\n=== summary ===\n');
fprintf('checks               : %d total, %d failed\n',numel(rows),nf);
fprintf('response energy      : %.6f (peak %.6f at row %d, col %d)\n', ...
    D.total_energy,D.peak_value,D.peak_row,D.peak_col);
fprintf('local window coverage: %.4f%% (outside %.4f%%, kept in the data)\n', ...
    100*D.local_energy_fraction,100*D.outside_local_energy);
fprintf('exact zero cells     : %d ; non-zero below the floor: %d\n', ...
    D.n_exact_zero_cells,D.n_below_floor);
if nf>0
    error('RQ:CHECKS_FAILED','%d of %d checks FAILED -- see results/CHECKS.csv',nf,numel(rows));
end
fprintf('all checks passed\n');

% =====================================================================
function x=x_full_us(C)
x=((1:C.M)-(C.pilot_col0+1))*C.dtau_s*1e6;
end
