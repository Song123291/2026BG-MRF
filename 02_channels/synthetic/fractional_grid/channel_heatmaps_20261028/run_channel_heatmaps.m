function run_channel_heatmaps()
% RUN_CHANNEL_HEATMAPS  Build, verify and plot the six integer-grid DD channels.
%
%   N=64, M=128, df=15 kHz;  dtau = 1/(M*df) = 520.833333 ns;
%   dnu = df/N = 234.375 Hz;  fd = 1875 Hz = 8*dnu;  integer Doppler k = -8:8;
%   seed = 621000001;  every realisation normalised to unit total energy.
%
% ZERO estimator calls.  The deliverable compares CHANNEL STRUCTURE only.
% Existing figure windows are never closed; only figures created here are
% closed, and only by their own handle.
%
% Usage
%   addpath('<WORKTREE>/channel_heatmaps_20261028');
%   run_channel_heatmaps
%
% Writes: data/*.mat, figures/*.png, channel_parameters.csv,
%         parameter_sources.csv, checks.txt

out = fileparts(mfilename('fullpath'));
datdir = fullfile(out,'data');
figdir = fullfile(out,'figures');
if ~exist(datdir,'dir'), mkdir(datdir); end
if ~exist(figdir,'dir'), mkdir(figdir); end

N=64; M=128; df=15e3; fd=1875; seed=621000001;
dtau=1/(M*df); dnu=df/N; tau_exp=5e-6;
exp_nonzeros=[102 221 408 680 1088 170].';

ids = {'TDL-C_300ns','TDL-C_1000ns','EXP_24bins','EXP_40bins','EXP_64bins','TDL-B_1000ns'};
pdp = {'TDL-C','TDL-C','EXP','EXP','EXP','TDL-B'};
ds  = [300 1000 NaN NaN NaN 1000];
nt  = [NaN NaN 24 40 64 NaN];
tau = [NaN NaN tau_exp tau_exp tau_exp NaN];

Hs=cell(6,1); Ms=cell(6,1); Ps=cell(6,1);
nz=zeros(6,1); a40=zeros(6,1); a40ge=zeros(6,1);
occ=zeros(6,1); maxl=zeros(6,1); rms0=zeros(6,1); rmsq=zeros(6,1);
maxd=zeros(6,1); maxdq=zeros(6,1); energy=zeros(6,1);
labels=cell(6,1); sub2=cell(6,1);

for j=1:6
    spec=struct('pdp',pdp{j},'ds_ns',ds(j),'n_taps',nt(j), ...
        'tau_decay_s',tau(j),'fd_hz',fd);
    [H,meta]=build_dd_channel(spec,seed,true);
    P=fftshift(abs(H).^2,1);          % rows -> signed k = -32..31
    Hs{j}=H; Ms{j}=meta; Ps{j}=P;
    nz(j)=nnz(P);
    a40(j)=nnz(P>1e-4);
    a40ge(j)=nnz(P>=1e-4);
    occ(j)=numel(meta.active_l);
    maxl(j)=max(meta.active_l);
    rms0(j)=meta.rms_original_ns;
    rmsq(j)=meta.rms_quantised_ns;
    maxd(j)=meta.max_delay_original_ns;
    maxdq(j)=meta.max_delay_quantised_ns;
    energy(j)=sum(abs(H(:)).^2);
    if strcmp(pdp{j},'EXP')
        labels{j}=sprintf('Exponential PDP (custom research model), %d delay bins',nt(j));
        sub2{j}=sprintf('P_l ~ exp(-l*dtau/5 us); 5 us = power decay constant | fd = %g Hz',fd);
    else
        labels{j}=sprintf('%s, target RMS delay spread %g ns',pdp{j},ds(j));
        sub2{j}=sprintf('integer-grid approximation of the standard PDP | fd = %g Hz',fd);
    end
end

% ---------------------------------------------------------------- verification
assert(all(nz==exp_nonzeros),'HEATMAP:COUNTS', ...
    'nonzero counts %s do not match the expected %s',mat2str(nz.'),mat2str(exp_nonzeros.'));
for j=1:6
    assert(isequal(size(Hs{j}),[N M]));
    assert(abs(energy(j)-1)<1e-12);
    assert(all(Ms{j}.active_k>=-8 & Ms{j}.active_k<=8));
    assert(all(Ms{j}.active_k==round(Ms{j}.active_k)));
    assert(nnz(Ms{j}.doppler_power(Ms{j}.doppler_power>0))==17);
    % the local window must contain the entire support of every model
    W=Ps{j}((-10:10)+33,1:64);
    assert(nnz(W)==nz(j),'HEATMAP:LOCAL','local window truncates model %s',ids{j});
end

% ------------------------------------------------------------------ save data
for j=1:6
    H=Hs{j}; meta=Ms{j}; P=Ps{j};
    save(fullfile(datdir,sprintf('%s.mat',ids{j})),'H','P','meta','-v7');
end
H_all=cell(6,1); meta_all=cell(6,1); P_all=cell(6,1);
for j=1:6, H_all{j}=Hs{j}; meta_all{j}=Ms{j}; P_all{j}=Ps{j}; end
save(fullfile(datdir,'all_channels.mat'),'H_all','meta_all','P_all', ...
    'ids','pdp','ds','nt','tau','seed','fd','df','N','M','dtau','dnu','-v7');

% ---------------------------------------------------------------------- CSV
Model=string(ids(:));
PDP=string(pdp(:));
Source=strings(6,1);
for j=1:6
    if strcmp(pdp{j},'EXP')
        Source(j)="custom exponential PDP research model (not a 3GPP profile)";
    else
        Source(j)="3GPP TR 38.901 V18.0.0, 7.7.2; integer-grid approximation";
    end
end
TargetRMS_DS_ns=ds(:); ExpoDecayTau_us=tau(:)*1e6; ExpoDelayBins=nt(:);
fd_hz=repmat(fd,6,1); dnu_hz=repmat(dnu,6,1); dtau_ns=repmat(dtau*1e9,6,1);
Ncol=repmat(N,6,1); Mcol=repmat(M,6,1); df_hz=repmat(df,6,1);
SeedCol=repmat(seed,6,1);
OccupiedDelayBins=occ; MaxDelayBin=maxl;
MaxDelay_original_ns=maxd; MaxDelay_quantised_ns=maxdq;
RMS_DS_original_ns=rms0; RMS_DS_quantised_ns=rmsq;
ExactNonzeros=nz; SupportExpected=exp_nonzeros; SupportMatches=string(nz==exp_nonzeros);
NonzeroFraction=nz/(N*M); AboveMinus40dB=a40; TotalEnergy=energy;
ActiveDopplerBins=strings(6,1); ActiveDelayBins=strings(6,1);
for j=1:6
    ActiveDopplerBins(j)="k="+string(min(Ms{j}.active_k))+":"+string(max(Ms{j}.active_k));
    ActiveDelayBins(j)=string(mat2str(Ms{j}.active_l));
end
Notes=strings(6,1);
for j=1:6
    if strcmp(pdp{j},'EXP')
        Notes(j)="5 us is the power decay constant, NOT the truncated RMS delay spread";
    else
        Notes(j)="target RMS delay spread refers to the un-quantised standard PDP";
    end
end
summary=table(Model,PDP,Source,TargetRMS_DS_ns,ExpoDecayTau_us,ExpoDelayBins, ...
    fd_hz,dnu_hz,dtau_ns,Ncol,Mcol,df_hz,SeedCol,OccupiedDelayBins,MaxDelayBin, ...
    MaxDelay_original_ns,MaxDelay_quantised_ns,RMS_DS_original_ns,RMS_DS_quantised_ns, ...
    ExactNonzeros,SupportExpected,SupportMatches,NonzeroFraction,AboveMinus40dB, ...
    TotalEnergy,ActiveDopplerBins,ActiveDelayBins,Notes);
writetable(summary,fullfile(out,'channel_parameters.csv'));

srcTable=table( ...
    ["N";"M";"df (subcarrier spacing)";"dtau = 1/(M*df)";"dnu = df/N";"fd (max Doppler)";"Doppler index k";"TDL-B / TDL-C tap tables";"target RMS delay spread";"exponential PDP";"exponential decay constant";"seed";"realisation normalisation";"Jakes spectrum binning";"integer Doppler";"colour scale";"-40 dB reference";"nonzero count expectation"], ...
    [string(N);string(M);"15 kHz";"520.833333 ns";"234.375 Hz";"1875 Hz (= 8*dnu)";"-8:8, 17 bins";"3GPP TR 38.901 V18.0.0, 7.7.2";"300 ns / 1000 ns (delays scaled by it)";"P_l proportional to exp(-l*dtau/5 us) on l=0:(ncol-1)";"5 us (power decay constant)";"621000001";"unit total energy per realisation";"continuous Jakes spectrum integrated over nearest-bin intervals";"nu = k*dnu exactly, no fractional leakage";"10log10(|H|^2), common [-60,0] dB";"relative to unit total energy of the full channel";"102/221/408/680/1088/170"], ...
    ["project parameter";"project parameter";"project parameter";"derived";"derived";"this study";"derived from fd = 8*dnu"; ...
     "standard (ETSI TR 138 901 V18.0.0)";"standard, scaled as in the 20261026 round";"custom research model, defined in this round"; ...
     "custom research model, defined in this round";"fixed for all six models";"existing convention (integer_tdl_channel.m)";"existing convention (integer_tdl_channel.m)"; ...
     "existing convention (integer_tdl_channel.m)";"fixed, identical for every panel";"definition, not a detection threshold"; ...
     "stated in the task, matched by construction"], ...
    'VariableNames',{'Parameter','Value','Source'});
writetable(srcTable,fullfile(out,'parameter_sources.csv'));

% ------------------------------------------------------------------ figures
klab=-32:31; llab=0:127;
kloc=-10:10; lloc=0:63;
zero_note='light grey = exact zero (structural gap); nonzero cells below -60 dB are kept at the scale floor';

f1=figure('Visible','off','Color','w','Position',[30 30 1800 1000], ...
    'Name','Full 64x128 DD grid','NumberTitle','off');
t1=tiledlayout(f1,2,3,'TileSpacing','compact','Padding','compact');
for j=1:6
    nexttile(t1);
    ttl={labels{j},sub2{j},sprintf('nonzero %d / %d cells (%.2f%%) | above -40 dB: %d cells', ...
        nz(j),N*M,100*nz(j)/(N*M),a40(j))};
    axLast=dd_heat_panel(Ps{j},llab,klab,ttl);
end
cb=colorbar(axLast); cb.Layout.Tile='east';
cb.Label.String='10 log10 |H|^2 (dB)';
sgtitle(t1,sprintf(['FULL GRID | l = 0:127, k = -32:31 | N=64, M=128, df=15 kHz | dnu=234.375 Hz, fd=1875 Hz | ' ...
    'unit total energy per realisation, common scale [-60,0] dB, no per-panel normalisation | %s'],zero_note), ...
    'FontSize',10,'Interpreter','none');
exportgraphics(f1,fullfile(figdir,'fig1_full_grid_2x3.png'),'Resolution',160);

f2=figure('Visible','off','Color','w','Position',[30 30 1800 1000], ...
    'Name','Local DD view','NumberTitle','off');
t2=tiledlayout(f2,2,3,'TileSpacing','compact','Padding','compact');
for j=1:6
    nexttile(t2);
    ttl={labels{j},sub2{j},sprintf('nonzero %d / %d cells (%.2f%%) | above -40 dB: %d cells', ...
        nz(j),N*M,100*nz(j)/(N*M),a40(j))};
    axLast=dd_heat_panel(Ps{j},lloc,kloc,ttl);
end
cb=colorbar(axLast); cb.Layout.Tile='east';
cb.Label.String='10 log10 |H|^2 (dB)';
sgtitle(t2,sprintf(['LOCAL VIEW | l = 0:63, k = -10:10 | identical absolute scale [-60,0] dB for all six models | ' ...
    'the window contains the complete support of every model | %s'],zero_note), ...
    'FontSize',10,'Interpreter','none');
exportgraphics(f2,fullfile(figdir,'fig2_local_grid_2x3.png'),'Resolution',160);

for j=1:6
    fp=figure('Visible','off','Color','w','Position',[30 30 1600 760], ...
        'Name',ids{j},'NumberTitle','off');
    tp=tiledlayout(fp,1,2,'TileSpacing','compact','Padding','compact');
    nexttile(tp);
    dd_heat_panel(Ps{j},llab,klab,{'full grid: l = 0:127, k = -32:31',labels{j}, ...
        sprintf('nonzero %d cells | above -40 dB: %d cells',nz(j),a40(j))});
    nexttile(tp);
    axLast=dd_heat_panel(Ps{j},lloc,kloc,{'local view: l = 0:63, k = -10:10',labels{j}, ...
        sprintf('nonzero %d cells | above -40 dB: %d cells',nz(j),a40(j))});
    cbp=colorbar(axLast); cbp.Layout.Tile='east';
    cbp.Label.String='10 log10 |H|^2 (dB)';
    sgtitle(tp,sprintf('%s | %s | %s',ids{j},sub2{j},zero_note), ...
        'FontSize',10,'Interpreter','none');
    exportgraphics(fp,fullfile(figdir,sprintf('%s_full_and_local.png',ids{j})),'Resolution',170);
    close(fp);
end

% --------------------------------------------------------------- verification
verify_channel_heatmaps(out);

fprintf('\nHEATMAP_RUN_OK  dir=%s\n',out);
fprintf('  nonzero counts : %s (expected %s)\n',mat2str(nz.'),mat2str(exp_nonzeros.'));
fprintf('  energy per realisation: max |E-1| = %.3e\n',max(abs(energy-1)));
fprintf('  figures: %s\n',fullfile(figdir,'fig1_full_grid_2x3.png'));
fprintf('  figures: %s\n',fullfile(figdir,'fig2_local_grid_2x3.png'));
fprintf('  the two comparison figures stay open; no other window was closed.\n');

f1.Visible='on'; f2.Visible='on';
figure(f1); figure(f2);
end
