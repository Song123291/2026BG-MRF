function run_scm_figures()
% RUN_SCM_FIGURES  Extra DD heat-map figures for the 3GPP cluster model.
%
% SCENARIO (the user's choice): UMi-street canyon, NLOS.
%
% DEFAULTS CHOSEN FOR THE ITEMS THE USER LEFT OPEN (all stated in the
% figure captions and in README section 9):
%   fc = 3.5 GHz      the 3GPP NR FR1 evaluation band used for UMi
%   speed            two configurations are produced:
%       v = 3 km/h   the UMi scenario value of Table 7.2-1
%       v = 160.6 m/s (578.4 km/h), chosen so that fc*v/c = 1875 Hz, i.e. the
%                     same Doppler scale as the six integer-grid models of this
%                     directory
%   UE array         single antenna (the per-element DD power map does not
%                     depend on the array: the array only adds a unit-modulus
%                     phase per ray, so it changes the frequency response, not
%                     the delay-Doppler power map)
%   BS               a single point at 10 m (Table 7.2-1); the departure side
%                     is not modelled, which is exact for a single-antenna UE
%   UE height 1.5 m, d2D drawn uniformly in [10, 200] m (Table 7.2-1)
%
% The space-variant figure moves the UE along a straight trajectory with the
% cluster set kept fixed (the same seed), which is the space-variation of the
% SCM WITHOUT its spatial-consistency procedure (7.6.3); that omission is
% stated on the figure.
%
% ZERO estimator calls.

scmdir=fileparts(mfilename('fullpath'));
out=fileparts(scmdir);
figdir=fullfile(out,'figures');
datdir=fullfile(out,'data');
if ~exist(figdir,'dir'), mkdir(figdir); end
if ~exist(datdir,'dir'), mkdir(datdir); end
addpath(scmdir); addpath(out);
csv=fullfile('<WORKTREE>','项目迁移','experiments', ...
    'BGMRF_COMPRESSED_CLUSTER_STUDY_20261027','protocol','refs','trl_ray_offset_table.csv');
assert(exist(csv,'file')==2,'SCM:CSV','ray offset table not found');

c=299792458; fc=3.5e9; seed=621000001;
v_std=3/3.6;                              % Table 7.2-1, UMi-street canyon
v_aligned=1875*c/fc;                      % fd = 1875 Hz, the main grid's scale
cfgs={struct('tag','UMiNLOS_fc3p5_v3kmh','fc',fc,'v',v_std,'ds',NaN), ...
      struct('tag','UMiNLOS_fc3p5_fd1875','fc',fc,'v',v_aligned,'ds',NaN), ...
      struct('tag','UMiNLOS_fc3p5_fd1875_DS1000','fc',fc,'v',v_aligned,'ds',1000)};

log_lines={};
rows=[];
% ---- check every transcribed Table 7.5-6 / 7.4.1-1 value against the text --
tblchk=evalc('scm_check_table_values(fullfile(scmdir,''tables''));');
log_lines{end+1}='  table values verified against the committed -table extracts:';
log_lines{end+1}=strtrim(tblchk);
for j=1:numel(cfgs)
    cfg=scm_base_cfg(cfgs{j}.fc,cfgs{j}.v,seed,csv);
    if ~isnan(cfgs{j}.ds), cfg.ds_target_ns=cfgs{j}.ds; end
    res=build_scm_dd_channel(cfg);
    % ---- verification ----------------------------------------------------
    ok=verify_scm_dd_channel(res,cfg);
    assert(ok,'SCM:VERIFY','verification failed for %s',cfgs{j}.tag);
    % ---- consistency statistics -----------------------------------------
    ds_ratio=res.meta.realised_ds_ns/(res.lsp.DS*1e9);
    asa_ratio=res.meta.realised_aoa_spread_deg/res.lsp.ASA;
    zsa_ratio=res.meta.realised_zoa_spread_deg/res.lsp.ZSA;
    log_lines{end+1}=sprintf(['  %-24s DS %.3f ns (drawn %.3f) | ASA %.2f deg (drawn %.2f) ' ...
        '| ZSA %.2f deg (drawn %.2f) | rays %d | Doppler %.1f..%.1f Hz'], ...
        cfgs{j}.tag,res.meta.realised_ds_ns,res.lsp.DS*1e9, ...
        res.meta.realised_aoa_spread_deg,res.lsp.ASA, ...
        res.meta.realised_zoa_spread_deg,res.lsp.ZSA, ...
        numel(res.rays.doppler),res.meta.doppler_min_hz,res.meta.doppler_max_hz);
    % ---- save ------------------------------------------------------------
    res.title_line1='UMi-street canyon NLOS, TR 38.901 clause 7.5 fast-fading subset';
    if isnan(cfgs{j}.ds)
        res.title_line2=sprintf('fc = %.1f GHz, v = %.1f m/s (fd = %.0f Hz), seed %d', ...
            cfgs{j}.fc/1e9,cfgs{j}.v,cfgs{j}.fc*cfgs{j}.v/c,seed);
    else
        res.title_line2=sprintf('fc = %.1f GHz, v = %.1f m/s (fd = %.0f Hz), delays scaled to %g ns', ...
            cfgs{j}.fc/1e9,cfgs{j}.v,cfgs{j}.fc*cfgs{j}.v/c,cfgs{j}.ds);
    end
    save(fullfile(datdir,sprintf('SCM_%s.mat',cfgs{j}.tag)),'res','cfg','-v7');
    % ---- figure ----------------------------------------------------------
    plot_scm_dd_figures(res,figdir,cfgs{j}.tag);
    rows=[rows; j cfgs{j}.fc cfgs{j}.v cfgs{j}.fc*cfgs{j}.v/c nnz(res.P>0) ...
        nnz(res.P>1e-4) res.meta.realised_ds_ns res.meta.realised_aoa_spread_deg ...
        res.meta.doppler_min_hz res.meta.doppler_max_hz res.meta.realised_zoa_spread_deg]; %#ok<AGROW>
end

%% ---- space variant along a trajectory (same clusters, moving UE) -----------
cfg=scm_base_cfg(cfgs{3}.fc,cfgs{3}.v,seed,csv);
cfg.ds_target_ns=cfgs{3}.ds;
npos=6; step=20;                          % metres along the velocity direction
x0=cfg.dist_m*cos(cfg.az_ut_rad); y0=cfg.dist_m*sin(cfg.az_ut_rad);
vx=cos(cfg.v_az_rad); vy=sin(cfg.v_az_rad);
Ps=cell(npos,1); labels=cell(npos,1);
for i=1:npos
    s=(i-1)*step;
    xp=x0+s*vx; yp=y0+s*vy;
    c2=cfg; c2.dist_m=hypot(xp,yp); c2.az_ut_rad=atan2(yp,xp);
    r2=build_scm_dd_channel(c2);
    Ps{i}=r2.P;
    labels{i}=sprintf('position %d (+%d m along the trajectory)',i,s);
end
plot_scm_spacevariant(Ps,labels,figdir,'UMiNLOS_fc3p5_fd1875_DS1000', ...
    sprintf('3GPP TR 38.901 clause 7.5 fast-fading subset, UMi-street canyon NLOS | fc = %.1f GHz, v = %.1f m/s (fd = 1875 Hz), delays scaled to a 1000 ns rms delay spread', ...
    cfgs{3}.fc/1e9,cfgs{3}.v), ...
    'the same clusters are kept while the UE moves: this is the space variation WITHOUT the 7.6.3 spatial-consistency procedure');

%% ---- parameter table --------------------------------------------------------
fid=fopen(fullfile(out,'scm_parameters.csv'),'w');
fprintf(fid,'tag,fc_hz,v_ms,fd_hz,ds_target_ns,exact_nonzero_cells,above_minus40dB,realised_ds_ns,realised_aoa_spread_deg,realised_zoa_spread_deg,doppler_min_hz,doppler_max_hz\n');
for j=1:numel(cfgs)
    fprintf(fid,'%s,%.0f,%.4f,%.3f,%g,%d,%d,%.6f,%.4f,%.4f,%.4f,%.4f\n', ...
        cfgs{j}.tag,cfgs{j}.fc,cfgs{j}.v,cfgs{j}.fc*cfgs{j}.v/c,cfgs{j}.ds, ...
        rows(j,5),rows(j,6),rows(j,7),rows(j,8),rows(j,11),rows(j,9),rows(j,10));
end
fclose(fid);

fid=fopen(fullfile(out,'scm_checks.txt'),'w','n','UTF-8');
fprintf(fid,'RUN_SCM_FIGURES\n');
fprintf(fid,'Scenario: UMi-street canyon NLOS (user choice).\n');
fprintf(fid,'TR 38.901 V18.0.0, PDF SHA-256 983c5c4028f64fc41012ce4c8d20db91184e3cb80962f07d3b56615c9de7daaa.\n');
fprintf(fid,'Zero estimator calls. No historical file was modified.\n');
fprintf(fid,'\nPER CONFIGURATION\n');
for j=1:numel(log_lines), fprintf(fid,'%s\n',log_lines{j}); end
fprintf(fid,'\nThe DD quantisation l = round(tau/dtau), k = round(nu/dnu) is this study''s rule.\n');
fprintf(fid,'TR 38.901 defines no delay-Doppler grid.\n');
fclose(fid);
disp(fileread(fullfile(out,'scm_checks.txt')));
fprintf('SCM_RUN_OK  figures in %s\n',figdir);
end

function cfg = scm_base_cfg(fc,v,seed,csv)
cfg=struct('N',64,'M',128,'df',15e3,'fc_hz',fc,'v_ms',v,'seed',seed, ...
    'hbs_m',10,'hut_m',1.5,'dist_m',150,'az_ut_rad',deg2rad(120), ...
    'v_az_rad',deg2rad(30),'v_el_rad',0,'ray_offset_csv',csv);
rs=RandStream('mt19937ar','Seed',seed+7);
cfg.dist_m=10+190*rand(rs);            % Table 7.2-1: min BS-UT distance 10 m, ISD 200 m
end
