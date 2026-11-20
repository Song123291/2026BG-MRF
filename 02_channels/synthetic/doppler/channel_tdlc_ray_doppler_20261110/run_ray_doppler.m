function run_ray_doppler()
% RUN_RAY_DOPPLER  BUILD, VERIFY, SAVE AND PLOT THE CDL-C RAY MODEL AND ITS
% CONTROLS.
%
% THE MODEL
%   24 CDL-C clusters x 20 rays, ray angles and the random coupling from
%   ETSI TR 138 901 V18.0.0 clause 7.7.1, the path Doppler of equation
%   (7.5-25), the delay scaling of equation (7.7-1), the ray phases of
%   clause 7.5 Step 10.  The rays are then quantised onto the integer
%   delay-Doppler grid and their complex coefficients are added coherently
%   inside a cell.
%
% THE CONTROLS
%   * the original public Jakes-spectrum construction, same PDP, same delay
%     scaling, same grid, same normalisation (DS = 500 ns);
%   * the ray model at DS = 300, 500 and 1000 ns;
%   * the ray model at N = 128 (finer Doppler resolution, SAME physical
%     maximum Doppler).
%
% ONE PHYSICAL GEOMETRY (angles, couplings, phases) IS SHARED BY ALL THE
% RAY RUNS, so the differences between them are parameter differences and
% not realisation differences.
%
% ZERO ESTIMATOR CALLS.  THE HISTORICAL GENERATORS AND RESULTS ARE READ-ONLY.
%
% Usage
%   addpath('<WORKTREE>/channel_tdlc_ray_doppler_20261110');
%   run_ray_doppler
%
% Writes: data/*.mat, figures/*.png|pdf|fig, *.csv, checks.txt

out = fileparts(mfilename('fullpath'));
datdir = fullfile(out,'data');
figdir = fullfile(out,'figures');
tabdir = fullfile(out,'tables');
if ~exist(datdir,'dir'), mkdir(datdir); end
if ~exist(figdir,'dir'), mkdir(figdir); end

% ---------------------------------------------------------------- parameters
M = 128;  df = 15e3;  fd = 1875;
N64 = 64;  N128 = 128;
DSlist = [300 500 1000];
% the seeds are fixed a priori and were NOT searched
seed_geometry = 20261110;
seed_phase    = 20261111;
seed_jakes    = 20261112;

% ------------------------------------------------- the shared physical rays
G = build_ray_geometry(struct('tables_dir',tabdir,'fd_hz',fd, ...
    'seed_geometry',seed_geometry,'seed_phase',seed_phase, ...
    'n_rays',20,'theta_v_deg',90,'phi_v_deg',0));

% ------------------------------------------------------- the model variants
names = {'RAY_DS300_N64','RAY_DS500_N64','RAY_DS1000_N64','RAY_DS500_N128'};
dss   = [300 500 1000 500];
nss   = [N64 N64 N64 N128];
nf    = 4;
R = cell(nf,1);
for j = 1:nf
    R{j} = build_ray_dd_channel(G, struct('N',nss(j),'M',M,'df_hz',df, ...
        'ds_ns',dss(j),'fd_hz',fd,'normalise_realisation',true));
end

% ------------------------------------------------------- the Jakes control
Jk = build_jakes_dd_channel(struct('N',N64,'M',M,'df_hz',df,'ds_ns',500, ...
    'fd_hz',fd,'seed',seed_jakes,'normalise_realisation',true));

% ------------------------------------------------------- inline verification
assert(G.counters.azimuth_wraps>0,'RAY:CHK:WRAP', ...
    'no azimuth angle wrapped, so the wrap rule was never exercised');
assert(max(abs(G.nu_hz(:)))<=fd+1e-9,'RAY:CHK:FD','a continuous Doppler exceeded fd');
assert(max(abs(R{2}.delay_err_ns))<=R{2}.dtau*1e9/2+1e-9,'RAY:CHK:DQ','a delay error exceeded dtau/2');
assert(max(abs(R{2}.doppler_err_hz(:)))<=R{2}.dnu/2+1e-9,'RAY:CHK:KQ','a Doppler error exceeded dnu/2');
for j = 1:nf
    assert(isequal(size(R{j}.H_native),[nss(j) M]),'RAY:CHK:SIZE','wrong channel size');
    assert(abs(R{j}.post_energy-1)<1e-12,'RAY:CHK:E','the realised energy is not one');
end
% the main model must have a positive expected column energy on every l = 0..8
occ_main = find(sum(R{2}.P_exp_centred,1)>0)-1;
assert(isequal(occ_main(:)',0:8),'RAY:CHK:OCC', ...
    'the DS = 500 ns model does not occupy l = 0..8, it occupies %s',mat2str(occ_main));
for l0 = 0:8
    assert(sum(R{2}.P_exp_centred(:,l0+1))>0,'RAY:CHK:EMPTYCOL','column %d has no expected energy',l0);
end

% ------------------------------------------------------- the column statistics
for j = 1:nf
    R{j}.stats = column_doppler_stats(R{j}.P_exp_centred, R{j}.dnu, 0.90);
end
Jk.stats = column_doppler_stats(Jk.P_exp_centred, Jk.dnu, 0.90);

% --------------------------------------------------------------- the tables
colTable = local_col_table('RAY_DS300_N64',R{1}.stats,R{1});
colTable = [colTable; local_col_table('RAY_DS500_N64',R{2}.stats,R{2})];
colTable = [colTable; local_col_table('RAY_DS1000_N64',R{3}.stats,R{3})];
colTable = [colTable; local_col_table('RAY_DS500_N128',R{4}.stats,R{4})];
colTable = [colTable; local_col_table('JAKES_DS500_N64',Jk.stats,Jk)];
writetable(colTable,fullfile(out,'column_doppler_stats.csv'));

% the per-ray physical record
rayTable = local_ray_table(G,R{2});
writetable(rayTable,fullfile(out,'ray_parameters_DS500.csv'));

% the model summary
sumTable = local_sum_table(names{1},R{1},G);
for j = 2:nf
    sumTable = [sumTable; local_sum_table(names{j},R{j},G)];
end
sumTable = [sumTable; local_sum_table('JAKES_DS500_N64',Jk,G)];
writetable(sumTable,fullfile(out,'model_summary.csv'));

% ------------------------------------------------------------------ the data
for j = 1:nf
    Hm = R{j};
    save(fullfile(datdir,sprintf('%s.mat',names{j})),'Hm','G','-v7');
end
save(fullfile(datdir,'all_ray_models.mat'),'R','G','Jk','names','dss','nss', ...
    'M','df','fd','seed_geometry','seed_phase','seed_jakes','-v7');

% ------------------------------------------------------------------ figures
ray_figures(out,figdir,R,G,Jk,names,dss,nss,M,df,fd);

% --------------------------------------------------- the independent verify
verify_ray_doppler(out);

fprintf('\nRAY_RUN_OK  dir=%s\n',out);
fprintf('  DS = 500 ns occupied delay cells : %s (no internal gap)\n',mat2str(occ_main));
fprintf('  azimuth wraps / zenith reflections: %d / %d\n', ...
    G.counters.azimuth_wraps,G.counters.zenith_reflections);
for j = 1:nf
    fprintf('  %-16s N=%3d M=%3d DS=%4d ns  nonzero %4d  energy %.12f\n', ...
        names{j},nss(j),M,dss(j),nnz(abs(R{j}.H_native)>0),R{j}.post_energy);
end
fprintf('  figures: %s\n',fullfile(figdir,'fig1_Jakes_vs_ray_DS500_64x128.png'));
close all;
end

% ===========================================================================
function T = local_col_table(name,S,H)
n = numel(S.col);
T = table();
Model = repmat(string(name),n,1);
DelayCell = S.col(:);
TotalPower = S.total_power(:);
KMin = S.k_min(:);  KMax = S.k_max(:);
NCells = S.n_bins(:);
CentroidK = S.k_centroid(:);
RmsK = S.rms_bins(:);
RmsHz = S.rms_hz(:);
K90Lo = S.k90_lo(:);  K90Hi = S.k90_hi(:);
K90Width = S.k90_width(:);
K90LoHz = S.k90_lo_hz(:);  K90HiHz = S.k90_hi_hz(:);
N = repmat(H.N,n,1);  M = repmat(H.M,n,1);
DSns = repmat(H.ds_ns,n,1);  DnuHz = repmat(H.dnu,n,1);
T = table(Model,DelayCell,TotalPower,KMin,KMax,NCells,CentroidK,RmsK,RmsHz, ...
    K90Lo,K90Hi,K90Width,K90LoHz,K90HiHz,N,M,DSns,DnuHz);
end

% ===========================================================================
function T = local_ray_table(G,H)
[ncl,nr] = size(G.nu_hz);
n = ncl*nr;
Cluster = zeros(n,1); Ray = zeros(n,1);
AoaDeg = zeros(n,1);  ZoaDeg = zeros(n,1);
AlphaAoa = zeros(n,1);  AlphaZoa = zeros(n,1);
NuHz = zeros(n,1);  KBin = zeros(n,1);  DopplerErrHz = zeros(n,1);
DelayCell = zeros(n,1);  DelayNs = zeros(n,1);  DelayErrNs = zeros(n,1);
RayPower = zeros(n,1);  PhaseRad = zeros(n,1);
idx = 0;
for c = 1:ncl
    for m = 1:nr
        idx = idx+1;
        Cluster(idx)=c;  Ray(idx)=m;
        AoaDeg(idx)=G.aoa_deg(c,m);  ZoaDeg(idx)=G.zoa_deg(c,m);
        AlphaAoa(idx)=G.alpha_aoa(c,m);  AlphaZoa(idx)=G.alpha_zoa(c,m);
        NuHz(idx)=G.nu_hz(c,m);  KBin(idx)=H.k_nm(c,m);
        DopplerErrHz(idx)=H.doppler_err_hz(c,m);
        DelayCell(idx)=H.l_n(c);  DelayNs(idx)=H.tau_ns(c);
        DelayErrNs(idx)=H.delay_err_ns(c);
        RayPower(idx)=G.ray_power(c,m);  PhaseRad(idx)=G.phase_rad(c,m);
    end
end
T = table(Cluster,Ray,AoaDeg,ZoaDeg,AlphaAoa,AlphaZoa,NuHz,KBin,DopplerErrHz, ...
    DelayCell,DelayNs,DelayErrNs,RayPower,PhaseRad);
end

% ===========================================================================
function T = local_sum_table(name,H,G)
S = H.stats;
T = table(string(name),H.N,H.M,H.df_hz,H.ds_ns,H.fd_hz,H.dnu,H.dtau*1e9, ...
    nnz(H.P_exp_native>0),nnz(abs(H.H_native)>0),sum(H.P_exp_native(:)), ...
    H.post_energy,H.scale,min(S.k_min),max(S.k_max),numel(S.col), ...
    'VariableNames',{'Model','N','M','df_hz','DS_ns','fd_hz','dnu_hz','dtau_ns', ...
    'ExpectedNonzeros','RealisedNonzeros','ExpectedTotalPower','RealisedEnergy', ...
    'NormalisationScale','GlobalKmin','GlobalKmax','OccupiedDelayColumns'});
end
