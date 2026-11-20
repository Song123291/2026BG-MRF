function stats_eva_validation(root)
if nargin<1, root=fileparts(mfilename('fullpath')); end
D=load(fullfile(root,'checkpoint.mat'));
assert(all(D.done));
nc=size(D.nmse,1); ns=size(D.nmse,2); na=size(D.nmse,3);
rs=RandStream('mt19937ar','Seed',921028999);
idx=randi(rs,nc,nc,2000);
curves=zeros(ns,na); lo=curves; hi=curves; dbmean=curves;
rows=cell(ns*na,8); n=0;
for ia=1:na
 for is=1:ns
  v=D.nmse(:,is,ia); curves(is,ia)=10*log10(mean(v)); dbmean(is,ia)=mean(10*log10(v));
  boot=sort(10*log10(mean(v(idx),1)));
  lo(is,ia)=boot(50); hi(is,ia)=boot(1950);
  n=n+1; rows(n,:)={D.C.snrs_dB(is),D.names{ia},curves(is,ia),lo(is,ia),hi(is,ia),dbmean(is,ia),mean(D.runtime(:,is,ia)),mean(D.iters(:,is,ia))};
 end
end
T=cell2table(rows,'VariableNames',{'pilot_snr_dB','algorithm','NMSE_linear_mean_dB','CI95_low','CI95_high','mean_NMSE_dB','mean_runtime_s','mean_iterations'});
writetable(T,fullfile(root,'curve.csv')); disp(T);
f=figure('Visible','off','Color','w','Position',[100 100 1150 760]);
ax=axes(f,'Position',[.11 .25 .84 .61]); hold(ax,'on'); grid(ax,'on'); box(ax,'on');
colors=[.30 .30 .30; .82 .12 .12; .15 .48 .75; .5 .2 .65; .85 .58 .08; .12 .62 .62; .25 .6 .25];
markers={'o','s','^','d','v','>','p'};
for ia=1:na
 errorbar(ax,D.C.snrs_dB,curves(:,ia),curves(:,ia)-lo(:,ia),hi(:,ia)-curves(:,ia), ...
  ['-' markers{ia}],'Color',colors(ia,:),'LineWidth',1.7,'MarkerSize',6,'CapSize',5,'DisplayName',D.names{ia});
end
xlabel(ax,'Pilot-symbol reference SNR (dB)'); ylabel(ax,'NMSE (dB), 10 log_{10}(mean linear NMSE)');
title(ax,{'Physical EVA / CP-OTFS: P = 128 < Q = 182',sprintf('%d channels | 30 outer iterations maximum | paired observations',nc)});
legend(ax,'Location','southwest','Interpreter','none','FontSize',10);
set(ax,'FontName','Arial','FontSize',12,'XTick',D.C.snrs_dB,'XLim',[0 30]);
annotation(f,'textbox',[.10 .035 .86 .13],'String',{ ...
 'Bars: pointwise 95% channel bootstrap intervals (2000 resamples). One frame; no L=64 averaging.', ...
 sprintf('Truncated-model residual: %.1f%%--%.1f%%. Window energy: %.1f%%--%.1f%%.',100*min(D.model),100*max(D.model),100*min(D.window),100*max(D.window)), ...
 'BG/MRF: attached fixed provisional priors. Other UAMP curves are frozen prior-derived algorithms.', ...
 'BG/MRF have large final relative updates: these are fixed-budget snapshots, not converged performance.'}, ...
 'EdgeColor','none','FontSize',10,'Interpreter','none');
exportgraphics(f,fullfile(root,'EVA_SNR_NMSE.png'),'Resolution',180);
exportgraphics(f,fullfile(root,'EVA_SNR_NMSE.pdf'),'ContentType','vector');
savefig(f,fullfile(root,'EVA_SNR_NMSE.fig')); close(f);
gain=curves(:,1)-curves(:,2);
gain_lo=zeros(ns,1); gain_hi=gain_lo;
for is=1:ns
 bg=D.nmse(:,is,1); ani=D.nmse(:,is,2);
 gb=sort(10*log10(mean(bg(idx),1)./mean(ani(idx),1)));
 gain_lo(is)=gb(50); gain_hi(is)=gb(1950);
end
writetable(table(D.C.snrs_dB(:),gain,gain_lo,gain_hi,'VariableNames',{'pilot_snr_dB','BG_minus_AniMRF_dB','paired_CI95_low','paired_CI95_high'}),fullfile(root,'BG_vs_AniMRF_gain.csv'));
fid=fopen(fullfile(root,'summary.txt'),'w');
fprintf(fid,'channels=%d algorithms=%d evaluations=%d\n',nc,na,nc*ns*na);
fprintf(fid,'window_energy min=%.8g mean=%.8g max=%.8g\n',min(D.window),mean(D.window),max(D.window));
fprintf(fid,'model_residual min=%.8g mean=%.8g max=%.8g\n',min(D.model),mean(D.model),max(D.model));
fprintf(fid,'physical_reconstruction_error max=%.8g\n',max(D.physical));
fprintf(fid,'model residual >0.15: %d/%d; window energy <0.95: %d/%d\n',nnz(D.model>.15),nc,nnz(D.window<.95),nc);
fprintf(fid,'BG-minus-AniMRF gain per SNR (positive favors MRF): '); fprintf(fid,'%.5f ',gain); fprintf(fid,'\n');
fclose(fid);
end
