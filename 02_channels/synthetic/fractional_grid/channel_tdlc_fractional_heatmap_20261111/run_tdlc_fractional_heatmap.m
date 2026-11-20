% RUN_TDLC_FRACTIONAL_HEATMAP -- the single entry point of this round.
%
%   TDL-C fractional Doppler heatmap for the opening report.
%   Directory: <WORKTREE>/channel_tdlc_fractional_heatmap_20261111
%
% WHAT IT DOES (and ONLY this):
%   1. builds ONE noise-free pilot-only transmission through the standard
%      5G Toolbox TDL-C channel (fractional path delays, continuous
%      per-path Doppler, time-correlated path gains) of the FIRST
%      development channel of the source waveform round;
%   2. demodulates it to the full 64 x 128 delay-Doppler grid;
%   3. runs the controlled single-path diagnostic (integer vs fractional
%      Doppler, integer vs fractional delay);
%   4. runs the verification battery;
%   5. writes the raw complex response, the tables and the three figures.
%
% NO algorithm, NO estimator, NO performance scan is run here.
%
% RUN IT:
%   matlab -batch "run('<WORKTREE>/channel_tdlc_fractional_heatmap_20261111/run_tdlc_fractional_heatmap.m')"
%   or open this file in MATLAB and press Run.
%
% The source waveform round is READ ONLY; nothing is written into it.

this_dir=fileparts(mfilename('fullpath'));
if isempty(this_dir)
    this_dir=pwd;
end
addpath(fullfile(this_dir,'src'));
fprintf('=== TDL-C fractional Doppler heatmap round ===\n');
fprintf('entry: %s\n',this_dir);

C=hm_config();
for d={C.data,C.figures,C.results,C.report,C.protocol}
    if ~exist(d{1},'dir'), mkdir(d{1}); end
end
fprintf('channel index ci = %d (%s), fading seed = %d\n',C.ci,C.ci_role,C.seed_channel);

% ---------------------------------------------------------------------
% 1. the physical link and the pilot-equivalent DD response
% ---------------------------------------------------------------------
fprintf('\n[1] building the noise-free pilot-equivalent DD response ...\n');
R=hm_response(C);
fprintf('    bulk delay (ChannelFilterDelay) = %d samples\n',R.meta.bulk_delay_samples);
fprintf('    paths = %d, path filter = %d x %d, taps per path = %s\n', ...
    R.meta.n_paths,R.meta.pf_rows,R.meta.pf_cols,mat2str(R.meta.pf_taps_per_path));
fprintf('    sum |Y|^2 = %.6f, peak |Y|^2 = %.6f\n',sum(R.P(:)),max(R.P(:)));

% ---------------------------------------------------------------------
% 2. the controlled single-path diagnostic
% ---------------------------------------------------------------------
fprintf('\n[2] the controlled single-path diagnostic ...\n');
S=hm_singlepath(C,R.F,R.pf);
for i=1:numel(S.cases)
    c=S.cases(i);
    fprintf('    %-12s f_D = %8.2f Hz -> peak cell (row %2d, col %2d), energy %.6f\n', ...
        c.name,c.fd_hz,c.peak_row,c.peak_col,c.total_energy);
end

% ---------------------------------------------------------------------
% 3. the local zoom window
% ---------------------------------------------------------------------
loc=hm_local_window(C,R.P);
fprintf('\n[3] local zoom window: rows %d..%d, cols %d..%d\n', ...
    loc.rows(1),loc.rows(2),loc.cols(1),loc.cols(2));

% ---------------------------------------------------------------------
% 4. the verification battery
% ---------------------------------------------------------------------
fprintf('\n[4] verification battery\n');
[rows,D]=hm_checks(C,R,S,loc);
for i=1:numel(rows)
    if rows(i).pass
        fprintf('    PASS  %-4s %-32s  %s\n',rows(i).id,rows(i).name,rows(i).detail);
    else
        fprintf('    FAIL  %-4s %-32s  %s\n',rows(i).id,rows(i).name,rows(i).detail);
    end
end
hm_write_csv(fullfile(C.results,'CHECKS.csv'),rows, ...
    {'id','name','value','tol','pass','detail'});

% ---------------------------------------------------------------------
% 5. the raw complex response and the tables
% ---------------------------------------------------------------------
x_full=((1:C.M)-(C.pilot_col0+1))*C.delta_tau_s*1e6;
y_full=((1:C.N)-(C.pilot_row0+1))*C.delta_nu_hz;
OUT=struct();
OUT.identity=C.identity;
OUT.Y=R.Y;                       % the raw complex response (64 x 128)
OUT.P=R.P;                       % its true power, untouched by any display rule
OUT.meta=R.meta;
OUT.pf=R.pf;
OUT.tau_rel_us=x_full; OUT.nu_hz=y_full;
OUT.P_ref=D.P_ref; OUT.floor_dB=C.floor_dB;
OUT.local=loc; OUT.sp=S; OUT.diag=D; OUT.config=C; OUT.checks=rows;
OUT.fig_data=hm_figure_data(C,R,D,loc,S);
save(fullfile(C.data,'tdlc_fractional_pilot_response.mat'),'OUT','-v7.3');
fprintf('\n[5] raw response saved: %s\n',fullfile(C.data,'tdlc_fractional_pilot_response.mat'));

% per-path table
pt=struct('path',{},'delay_ns',{},'delay_samples',{},'effective_delay_samples',{}, ...
    'tau_rel_us',{},'dd_column',{},'avg_path_gain_db',{},'doppler_hz_est',{},'doppler_cell_est',{});
for p=1:R.meta.n_paths
    ds=R.meta.path_delays_samples(p); es=R.meta.effective_delays_samples(p);
    pt(end+1)=struct('path',p,'delay_ns',R.meta.path_delays_s(p)*1e9,'delay_samples',ds, ...
        'effective_delay_samples',es,'tau_rel_us',es*C.delta_tau_s*1e6, ...
        'dd_column',C.pilot_col0+1+round(es),'avg_path_gain_db',R.meta.path_gains_db(p), ...
        'doppler_hz_est',D.nus(p),'doppler_cell_est',D.nus(p)/C.delta_nu_hz); %#ok<AGROW>
end
hm_write_csv(fullfile(C.results,'path_table.csv'),pt, ...
    {'path','delay_ns','delay_samples','effective_delay_samples','tau_rel_us', ...
    'dd_column','avg_path_gain_db','doppler_hz_est','doppler_cell_est'});

% row and column profiles
rp=struct('row',{},'doppler_cell',{},'nu_hz',{},'energy',{},'energy_db_re_peak',{});
for r=1:C.N
    rp(end+1)=struct('row',r,'doppler_cell',r-33,'nu_hz',y_full(r), ...
        'energy',sum(R.P(r,:)),'energy_db_re_peak',10*log10(sum(R.P(r,:))/max(sum(R.P(:))))); %#ok<AGROW>
end
hm_write_csv(fullfile(C.results,'doppler_row_profile.csv'),rp, ...
    {'row','doppler_cell','nu_hz','energy','energy_db_re_peak'});
cp=struct('col',{},'delay_cell',{},'tau_rel_us',{},'energy',{},'energy_db_re_peak',{});
for c=1:C.M
    cp(end+1)=struct('col',c,'delay_cell',c-1,'tau_rel_us',x_full(c), ...
        'energy',sum(R.P(:,c)),'energy_db_re_peak',10*log10(sum(R.P(:,c))/max(sum(R.P(:))))); %#ok<AGROW>
end
hm_write_csv(fullfile(C.results,'delay_column_profile.csv'),cp, ...
    {'col','delay_cell','tau_rel_us','energy','energy_db_re_peak'});

% single-path summary
sp=struct('case_name',{},'fd_hz',{},'fd_over_dnu',{},'peak_row',{},'peak_col',{}, ...
    'peak_value',{},'total_energy',{},'rows_above_0p1pct',{},'cols_above_0p1pct',{}, ...
    'energy_in_peak_row',{},'description',{});
for i=1:numel(S.cases)
    c=S.cases(i);
    [~,~,~,nr,nc]=hm_conc(c.P);
    sp(end+1)=struct('case_name',c.name,'fd_hz',c.fd_hz,'fd_over_dnu',c.fd_hz/C.delta_nu_hz, ...
        'peak_row',c.peak_row,'peak_col',c.peak_col,'peak_value',c.peak_value, ...
        'total_energy',c.total_energy,'rows_above_0p1pct',nr,'cols_above_0p1pct',nc, ...
        'energy_in_peak_row',c.row_energy(c.row_peak)/sum(c.row_energy), ...
        'description',c.desc); %#ok<AGROW>
end
hm_write_csv(fullfile(C.results,'singlepath_summary.csv'),sp, ...
    {'case_name','fd_hz','fd_over_dnu','peak_row','peak_col','peak_value','total_energy', ...
    'rows_above_0p1pct','cols_above_0p1pct','energy_in_peak_row','description'});

% the display rule, recorded
dr=struct('quantity',{},'value',{},'note',{});
dr(end+1)=struct('quantity','P_ref','value',D.P_ref,'note','the peak of |Y|^2 over the full 64x128 grid; shared by F1 and F2');
dr(end+1)=struct('quantity','display_floor_dB','value',C.floor_dB,'note','cells below the floor are drawn at the floor colour');
dr(end+1)=struct('quantity','exact_zero_cells','value',D.n_exact_zero_cells,'note','drawn transparent (the axes background shows through)');
dr(end+1)=struct('quantity','exact_zero_doppler_rows','value',D.n_zero_rows,'note','rows whose energy is exactly 0');
dr(end+1)=struct('quantity','exact_zero_delay_columns','value',D.n_zero_cols,'note','columns whose energy is exactly 0');
dr(end+1)=struct('quantity','nonzero_cells_below_floor','value',D.n_below_floor,'note','non-zero but below the display floor; distinct from the exact zeros');
dr(end+1)=struct('quantity','cells_at_or_above_floor','value',C.N*C.M-D.n_below_floor-D.n_exact_zero_cells,'note','drawn with the full colour map');
hm_write_csv(fullfile(C.results,'display_rule.csv'),dr,{'quantity','value','note'});

% the parameters, as a machine-readable record
pj=struct();
pj.round=C.identity; pj.created='2026-11-11';
pj.source_round='BGMRF_TDLC_OTFS_WAVEFORM_FRACTIONAL_V2_20261106';
pj.source_round_read_only=true;
pj.channel_index=C.ci; pj.channel_role=C.ci_role; pj.fading_seed=C.seed_channel;
pj.N=C.N; pj.M=C.M; pj.subcarrier_spacing_Hz=C.df; pj.sample_rate_Hz=C.fs_Hz;
pj.frame_samples=C.frame_samples; pj.frame_duration_s=C.frame_duration_s;
pj.cp_samples=C.cp_samples; pj.pilot_dd_row=C.pilot_row0+1; pj.pilot_dd_col=C.pilot_col0+1;
pj.delay_cell_s=C.delta_tau_s; pj.doppler_cell_Hz=C.delta_nu_hz;
pj.delay_profile=C.ch_delay_profile; pj.delay_spread_s=C.ch_delay_spread_s;
pj.max_doppler_hz=C.ch_max_doppler_hz; pj.fc_Hz=C.fc_Hz;
pj.speed_kmh=C.speed_kmh; pj.num_sinusoids=C.ch_num_sinusoids;
pj.bulk_delay_samples=R.meta.bulk_delay_samples;
pj.P_ref=D.P_ref; pj.display_floor_dB=C.floor_dB;
pj.local_rows=loc.rows; pj.local_cols=loc.cols;
pj.local_energy_fraction=D.local_energy_fraction;
pj.window_840_energy_fraction=D.window_energy_fraction;
pj.checks_total=numel(rows); pj.checks_failed=sum(~[rows.pass]);
fid=fopen(fullfile(C.protocol,'PARAMETERS.json'),'w');
fprintf(fid,'%s\n',jsonencode(pj));
fclose(fid);

% ---------------------------------------------------------------------
% 6. the figures
% ---------------------------------------------------------------------
fprintf('\n[6] figures\n');
Fg=hm_figures(C,R,D,loc,S);
for i=1:numel(Fg.names)
    fprintf('    %s  -> %s (.png .pdf .fig)\n',Fg.names{i},fullfile(C.figures,Fg.names{i}));
end

% ---------------------------------------------------------------------
% summary
% ---------------------------------------------------------------------
nf=sum(~[rows.pass]);
fprintf('\n=== summary ===\n');
fprintf('checks            : %d total, %d failed\n',numel(rows),nf);
fprintf('response energy   : %.6f (peak %.6f)\n',sum(R.P(:)),max(R.P(:)));
fprintf('840-cell coverage : %.4f%%\n',100*D.window_energy_fraction);
fprintf('local coverage    : %.4f%%\n',100*D.local_energy_fraction);
fprintf('exact zero cells  : %d ; non-zero below the floor: %d\n', ...
    D.n_exact_zero_cells,D.n_below_floor);
if nf>0
    error('HM:CHECKS_FAILED','%d of %d checks FAILED -- see results/CHECKS.csv',nf,numel(rows));
end
fprintf('all checks passed\n');
