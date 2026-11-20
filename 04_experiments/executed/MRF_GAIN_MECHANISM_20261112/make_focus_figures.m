function make_focus_figures()
here=fileparts(mfilename('fullpath')); res=fullfile(here,'results_full');
T=readtable(fullfile(res,'samples.csv'),'TextType','string');
G=readtable(fullfile(res,'paired_gains.csv'),'TextType','string');
P=readtable(fullfile(res,'secondary_profile_gains.csv'),'TextType','string');
figdir=fullfile(here,'figures'); if ~exist(figdir,'dir'), mkdir(figdir); end
scenes=unique(T.scene,'stable'); names=unique(T.arm,'stable'); snrs=unique(T.snr_db);
f=figure('Visible','off','Color','w','Position',[100 100 1450 800]);
tiledlayout(2,4,'TileSpacing','compact','Padding','compact');
colors=lines(numel(names));
for ss=1:numel(scenes)
    nexttile; hold on; grid on;
    for a=1:numel(names)
        yy=nan(size(snrs));
        for j=1:numel(snrs)
            q=T(T.scene==scenes(ss)&T.experiment=="TURBO"&T.arm==names(a)&T.snr_db==snrs(j),:);
            if ~any(q.failed), yy(j)=10*log10(mean(q.nmse)); end
        end
        plot(snrs,yy,'-o','Color',colors(a,:),'LineWidth',1.3,'MarkerSize',4);
    end
    title(strrep(scenes(ss),'_',' ')); xlabel('per-observation SNR (dB)'); ylabel('NMSE (dB)');
end
nexttile; axis off;
for a=1:numel(names)
    plot(NaN,NaN,'-o','Color',colors(a,:),'DisplayName',strrep(names(a),'_',' ')); hold on;
end
legend('Location','northwest','FontSize',9);
axis off;
sgtitle('Controlled mechanism experiment: identical Turbo likelihood; 16 evaluation channels');
exportgraphics(f,fullfile(figdir,'controlled_nmse.png'),'Resolution',180); close(f);
f=figure('Visible','off','Color','w','Position',[100 100 1350 620]);
hold on; grid on;
cc=["paper_adjacency","calibrated_adjacency","correct_neighbors"];
for j=1:4
    m=nan(size(scenes)); lo=m; hi=m;
    for ss=1:numel(scenes)
        if j<4
            q=G(G.scene==scenes(ss)&G.experiment=="TURBO"&G.snr_db==0&G.contrast==cc(j),:);
        else
            q=P(P.scene==scenes(ss)&P.experiment=="TURBO"&P.snr_db==0,:);
        end
        m(ss)=q.gain_db; lo(ss)=q.ci_low_db; hi(ss)=q.ci_high_db;
    end
    x=(1:numel(scenes))+(j-2.5)*.16;
    errorbar(x,m,m-lo,hi-m,'o','LineWidth',1.3,'MarkerSize',6,'CapSize',7);
end
yline(0,'k:'); xticks(1:numel(scenes)); xticklabels(strrep(scenes,'_',' ')); xtickangle(18);
ylabel('gain (dB): positive favors informative MRF');
legend({'paper-parameter MRF vs marginal-matched BG','calibrated MRF vs calibrated BG', ...
    'correct graph vs permuted graph','calibrated MRF vs spatial-profile BG (secondary)'},'Location','best');
title('Turbo, per-observation SNR=0 dB; paired pointwise 95% bootstrap intervals');
exportgraphics(f,fullfile(figdir,'adjacency_gains.png'),'Resolution',180); close(f);
end
