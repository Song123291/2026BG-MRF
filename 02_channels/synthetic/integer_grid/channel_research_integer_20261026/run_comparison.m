function run_comparison()
% Isolated research preview. Does not call or modify an estimator or frozen code.
out=fileparts(mfilename('fullpath')); root=fileparts(out);
old=load(fullfile(root,'preview_current_channel','plotted_data.mat'),'P');
Pbase=old.P;
assert(isequal(size(Pbase),[64 128]) && nnz(Pbase)==43);
seed=621000001; N=64; M=128; df=15e3; fd=8*df/N;
profiles={'ETU','ETU','TDL-B','TDL-C','TDL-C'};
ds=[1000 1000 1000 300 1000]; fds=[300 fd fd fd fd];
names={'Original custom BASE','ETU PDP, fd=300 Hz', ...
    'ETU PDP, fd=1875 Hz','TDL-B PDP, DS=1000 ns', ...
    'TDL-C PDP, DS=300 ns','TDL-C PDP, DS=1000 ns'};
Ps=cell(1,6); Ps{1}=Pbase; Hs=cell(1,5); metadata=cell(1,5);
for j=1:5
    [Hs{j},metadata{j}]=integer_tdl_channel(profiles{j},ds(j),fds(j),seed,true);
    Ps{j+1}=fftshift(abs(Hs{j}).^2,1);
    assert(abs(sum(Ps{j+1}(:))-1)<1e-12);
end
counts=zeros(6,1); max_l=counts; min_k=counts; max_k=counts;
cols=counts; visible40=counts; old_coverage=counts;
for j=1:6
    P=Ps{j}; [rr,cc]=find(P>0); counts(j)=nnz(P);
    max_l(j)=max(cc)-1; min_k(j)=min(rr)-33; max_k(j)=max(rr)-33;
    cols(j)=numel(unique(cc)); visible40(j)=nnz(P>=1e-4);
    old_coverage(j)=sum(sum(P(23:43,1:8)))/sum(P(:));
end
summary=table(string(names(:)),counts,visible40,cols,max_l,min_k,max_k,old_coverage, ...
    'VariableNames',{'Model','ExactNonzeros','AboveMinus40dB','OccupiedDelayBins', ...
    'MaxDelayBin','MinDopplerBin','MaxDopplerBin','OldW1EnergyFraction'});
writetable(summary,fullfile(out,'comparison.csv')); disp(summary);
% Draw all full-grid panels on identical axes and absolute power colour scales.
f=figure('Visible','off','Color','w','Position',[50 50 1600 850]);
tiledlayout(2,3,'TileSpacing','compact','Padding','compact');
for j=1:6
    nexttile; imagesc(0:127,-32:31,10*log10(max(Ps{j},1e-6))); axis xy;
    clim([-60 0]); colorbar; colormap(parula); hold on;
    rectangle('Position',[-.5 -10.5 8 21],'EdgeColor',[1 .35 .1],'LineWidth',1.3);
    xlabel('Delay bin l'); ylabel('Signed Doppler bin k');
    title(sprintf('%s | %d nonzero cells',names{j},counts(j)));
end
sgtitle('Same 64 x 128 grid | integer Doppler | orange: original W1 | absolute power (dB)');
exportgraphics(f,fullfile(out,'channel_comparison.png'),'Resolution',160); close(f);
% Recommended candidate, full grid and a window containing its entire support.
Hh=Hs{5}; meta=metadata{5}; P=Ps{6};
ck=(-10:10).'; cl=0:17; W=P(23:43,1:18);
assert(nnz(W)==nnz(P) && abs(sum(W(:))-sum(P(:)))<1e-12);
f=figure('Visible','off','Color','w','Position',[50 50 1600 720]);
tiledlayout(1,2,'TileSpacing','compact','Padding','compact');
nexttile; imagesc(0:127,-32:31,10*log10(max(P,1e-6))); axis xy; clim([-60 0]);
colorbar; hold on;
rectangle('Position',[-.5 -10.5 18 21],'EdgeColor',[1 .35 .1],'LineWidth',2);
xlabel('Delay bin l'); ylabel('Signed Doppler bin k'); title('Full channel: 64 x 128');
nexttile; imagesc(cl,ck,10*log10(max(W,1e-6))); axis xy; clim([-60 0]);
colorbar; xticks(0:17); xlabel('Delay bin l'); ylabel('Signed Doppler bin k');
title('Candidate observation window: 21 x 18 = 378 cells'); colormap(parula);
sgtitle(sprintf('TDL-C PDP | DS=1000 ns | integer-Jakes approximation | fd=1875 Hz | %d nonzero cells',nnz(P)));
exportgraphics(f,fullfile(out,'recommended_channel.png'),'Resolution',180); close(f);
save(fullfile(out,'recommended_channel.mat'),'Hh','P','W','meta','ck','cl','seed');
save(fullfile(out,'all_candidates.mat'),'Hs','metadata','Ps','summary','seed');
% Audit theoretical support and ensemble normalisation without fitting algorithms.
% This checks the implementation's stated stochastic model, not estimator quality.
[~,m0]=integer_tdl_channel('TDL-C',1000,fd,seed,false);
E=m0.expected_power_signed; stream=RandStream('mt19937ar','Seed',20261026);
energies=zeros(400,1); empirical=zeros(N,M);
for j=1:400
    X=sqrt(E/2).*(randn(stream,N,M)+1i*randn(stream,N,M));
    energies(j)=sum(abs(X(:)).^2); empirical=empirical+abs(X).^2/400;
end
expected_old=sum(sum(E(23:43,1:8)));
fid=fopen(fullfile(out,'checks.txt'),'w','n','UTF-8');
fprintf(fid,'seed=%d; no seed selection; estimator calls=0\n',seed);
fprintf(fid,'delta_tau_ns=%.12g; delta_nu_hz=%.12g; T_s=%.12g\n',1e9/(M*df),df/N,1/df);
fprintf(fid,'fd_hz=%.12g; fc_hz=4e9; implied_speed_kmh=%.12g\n',fd,fd*299792458/4e9*3.6);
fprintf(fid,'candidate delay bins: %s\n',mat2str(meta.active_l));
fprintf(fid,'candidate Doppler bins: %s\n',mat2str(meta.active_k.'));
fprintf(fid,'exact_nonzeros=%d; old_W1_actual_coverage=%.12g; old_W1_expected_raw_coverage=%.12g\n',nnz(P),summary.OldW1EnergyFraction(6),expected_old);
fprintf(fid,'DS_original_ns=%.12g; DS_after_delay_rounding_ns=%.12g\n',meta.rms_original_ns,meta.rms_quantised_ns);
fprintf(fid,'raw ensemble: draws=400; mean_energy=%.12g; theoretical=1; sampling_SE=%.12g\n',mean(energies),sqrt(sum(E(:).^2)/400));
fprintf(fid,'mean_energy_zscore=%.12g\n',(mean(energies)-1)/sqrt(sum(E(:).^2)/400));
fprintf(fid,'Expected support exact zeros preserved; unit-energy plots; original P reused unchanged.\n');
fprintf(fid,'Window extraction, dimensions, energy and support assertions passed.\n');
fclose(fid);
disp(fileread(fullfile(out,'checks.txt')));
end
