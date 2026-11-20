function generate_nmse_curves(showFigures,snrMax)
% MATLAB-native curves from the SAME frozen EQSNR round as the channel plots.
% generate_nmse_curves          : display and export SNR_eq = 0:5:30 dB.
% generate_nmse_curves(true,50) : display and export the full 0:5:50 dB range.
if nargin<1, showFigures=true; end
if nargin<2, snrMax=30; end
assert(ismember(snrMax,[30 50]));
dst=fileparts(mfilename('fullpath'));
root=fileparts(fileparts(dst));
experiment=fullfile(root,'项目迁移','experiments', ...
    'BGMRF_TDLC_OTFS_EQSNR_PQ_KNOWNNOISE_L1_20261102');
source=fullfile(experiment,'results','summary_by_matrix.csv');
local=fullfile(dst,'source_summary_by_matrix.csv');
if isfile(source)
    T=readtable(source,'TextType','string');
    copyfile(source,local);
else
    T=readtable(local,'TextType','string');
end
assert(height(T)==594);
assert(all(T.n_valid==70));
assert(all(isfinite(T.mean_linear_nmse) & T.mean_linear_nmse>0));
assert(max(abs(10*log10(T.mean_linear_nmse)-T.mean_nmse_dB))<1e-10);

% Recompute every available mean from the original 41580 individual fits.
rawFile=fullfile(experiment,'results','fit_results.csv');
mean_error=NaN; raw_verified=false;
if isfile(rawFile)
    R=readtable(rawFile,'TextType','string');
    assert(height(R)==41580);
    key=R(:,{'matrix_id','ci','P','SNR_eq_dB','arm'});
    assert(height(unique(key))==height(R));
    assert(all(isfinite(R.nmse_full) & R.nmse_full>0));
    recalc=zeros(height(T),1);
    for j=1:height(T)
        mask=R.matrix_id==T.matrix_id(j) & R.P==T.P(j) & ...
            R.SNR_eq_dB==T.SNR_eq_dB(j) & R.arm==T.arm(j);
        assert(nnz(mask)==70);
        recalc(j)=mean(R.nmse_full(mask));
    end
    mean_error=max(abs(10*log10(recalc)-T.mean_nmse_dB));
    assert(mean_error<1e-10); raw_verified=true;
end

arms=["UAMP_BG_EMV","UAMP_MRF_EMV","GMD_GAMP_SBL", ...
    "UAMP_PCPRIOR","UAMP_HBPRIOR","UAMP_NIGPRIOR"];
labels={'BG + v-EM','BG+MRF + v-EM','GMD-GAMP-SBL', ...
    'UAMP-PC-SBL','UAMP-HB-VBI','UAMP-NIG-SBL'};
colors=[0 .35 .75; .85 .33 .10; 0 .60 .20; .60 .20 .75; .45 .45 .45; .90 .60 .00];
styles={'-','--','-.',':','-','--'};
markers={'o','s','^','d','v','p'};
Pgrid=[420 588 756];
S=T(T.SNR_eq_dB>=0 & T.SNR_eq_dB<=snrMax,:);
S.plotted_nmse_dB=10*log10(S.mean_linear_nmse);
S=sortrows(S,{'matrix_id','P','arm','SNR_eq_dB'});
assert(height(S)==3*3*6*numel(0:5:snrMax));
yRange=[5*floor(min(S.plotted_nmse_dB)/5),5*ceil(max(S.plotted_nmse_dB)/5)];
source_rows=S;
save(fullfile(dst,sprintf('NMSE_source_0_%ddB.mat',snrMax)), ...
    'source_rows','source','arms','labels','Pgrid','yRange','raw_verified','mean_error');
writetable(S,fullfile(dst,sprintf('NMSE_source_0_%ddB.csv',snrMax)),'Encoding','UTF-8');
if showFigures, vis='on'; else, vis='off'; end
files={}; counts=[];

% Main report: one uncluttered figure per observation count, matrix 1.
for ip=1:3
    P=Pgrid(ip);
    f=figure('Visible',vis,'Color','w','Units','centimeters', ...
        'Position',[2 2 18.5 15],'Name',sprintf('NMSE–SNR P=%d',P),'NumberTitle','off');
    ax=axes(f,'Position',[.13 .30 .82 .57]);
    hh=draw_curves(ax,S,1,P,arms,labels,colors,styles,markers);
    format_axis(ax,snrMax,yRange);
    title(ax,sprintf('TDL-C 信道估计性能（P/Q=%.1f）',P/840), ...
        'FontName','Microsoft YaHei','FontSize',15,'FontWeight','normal');
    lg=legend(ax,hh,labels,'Location','southoutside','NumColumns',2, ...
        'FontName','Arial','FontSize',10,'Interpreter','none','Box','off');
    lg.AutoUpdate='off';
    ax.Position=[.13 .30 .82 .57];
    name=sprintf('TDLC_NMSE_SNR_0_%ddB_P%d',snrMax,P);
    export_native(f,dst,name); files{end+1}=name; %#ok<AGROW>
    counts(end+1)=verify_native(dst,name,S,1,P,arms); %#ok<AGROW>
    if ~showFigures, close(f); end
end

% Appendix: preserve matrix identity, with three P values side by side.
for mid=1:3
    f=figure('Visible',vis,'Color','w','Units','centimeters', ...
        'Position',[2 2 31 15],'Name',sprintf('NMSE–SNR matrix %d',mid),'NumberTitle','off');
    tl=tiledlayout(f,1,3,'Padding','compact','TileSpacing','compact');
    for ip=1:3
        ax=nexttile(tl);
        hh=draw_curves(ax,S,mid,Pgrid(ip),arms,labels,colors,styles,markers);
        format_axis(ax,snrMax,yRange); ax.FontSize=11;
        title(ax,sprintf('P/Q=%.1f',Pgrid(ip)/840),'FontSize',13,'FontWeight','normal');
    end
    title(tl,sprintf('TDL-C 信道估计性能（矩阵 %d）',mid), ...
        'FontName','Microsoft YaHei','FontSize',15,'FontWeight','normal');
    lg=legend(hh,labels,'NumColumns',3,'FontName','Arial','FontSize',10, ...
        'Interpreter','none','Box','off');
    lg.Layout.Tile='south'; lg.AutoUpdate='off';
    name=sprintf('TDLC_NMSE_SNR_0_%ddB_matrix%d_allP',snrMax,mid);
    export_native(f,dst,name); files{end+1}=name; %#ok<AGROW>
    counts(end+1)=verify_native(dst,name,S,mid,Pgrid,arms); %#ok<AGROW>
    if ~showFigures, close(f); end
end
verification=table(string(files(:)),counts(:), ...
    'VariableNames',{'figure','verified_points'});
writetable(verification,fullfile(dst,sprintf('FIG_verification_0_%ddB.csv',snrMax)));
fid=fopen(fullfile(dst,sprintf('MATLAB_verification_0_%ddB.txt',snrMax)),'w','n','UTF-8');
fprintf(fid,'MATLAB: %s\nSource: %s\n',version,source);
fprintf(fid,'Original round: known noise, 70 channels, 3 matrices, L_obs=1, Tmax=30.\n');
fprintf(fid,'Individual fits available and recomputed: %d\n',raw_verified);
fprintf(fid,'Maximum recomputed mean discrepancy: %.3e dB\n',mean_error);
fprintf(fid,'NMSE = 10log10(mean(linear NMSE across 70 channels)).\n');
fprintf(fid,'SNR_eq range: 0:5:%d dB\n',snrMax);
fprintf(fid,'Six algorithms; source points: %d; new solver fits: 0.\n',height(S));
fprintf(fid,'Saved FIG XData/YData exactly equal the source for all %d plotted points.\n',sum(counts));
fprintf(fid,'Marker face and edge colors match curve colors. No smoothing or clipping.\n');
fclose(fid);
fprintf('Generated %d MATLAB FIGs; %d plotted points verified; mean error %.3e dB.\n', ...
    numel(files),sum(counts),mean_error);
end

function hh=draw_curves(ax,S,mid,P,arms,labels,colors,styles,markers)
hold(ax,'on'); hh=gobjects(6,1);
for ia=1:6
    rows=S(S.matrix_id==mid & S.P==P & S.arm==arms(ia),:);
    rows=sortrows(rows,'SNR_eq_dB');
    hh(ia)=plot(ax,rows.SNR_eq_dB,rows.plotted_nmse_dB, ...
        'LineStyle',styles{ia},'Color',colors(ia,:), ...
        'Marker',markers{ia},'MarkerFaceColor',colors(ia,:), ...
        'MarkerEdgeColor',colors(ia,:),'MarkerSize',6,'LineWidth',1.7, ...
        'DisplayName',labels{ia},'Tag',sprintf('m%d_P%d_a%d',mid,P,ia));
end
end

function format_axis(ax,snrMax,yRange)
set(ax,'FontName','Arial','FontSize',12,'LineWidth',.8, ...
    'XLim',[0 snrMax],'XTick',0:5:snrMax,'YLim',yRange, ...
    'XGrid','on','YGrid','on','GridAlpha',.18);
xlabel(ax,'SNR_{eq} (dB)','FontSize',13);
ylabel(ax,'NMSE (dB)','FontSize',13); box(ax,'on');
end

function export_native(f,dst,name)
savefig(f,fullfile(dst,[name '.fig']));
exportgraphics(f,fullfile(dst,[name '.png']),'Resolution',600);
exportgraphics(f,fullfile(dst,[name '_preview.png']),'Resolution',130);
print(f,fullfile(dst,[name '.svg']),'-dsvg');
end

function n=verify_native(dst,name,S,mid,Pgrid,arms)
f=openfig(fullfile(dst,[name '.fig']),'new','invisible'); n=0;
for P=Pgrid
    for ia=1:6
        h=findall(f,'Tag',sprintf('m%d_P%d_a%d',mid,P,ia));
        assert(numel(h)==1);
        rows=S(S.matrix_id==mid & S.P==P & S.arm==arms(ia),:);
        rows=sortrows(rows,'SNR_eq_dB');
        assert(isequal(h.XData(:),rows.SNR_eq_dB));
        assert(isequal(h.YData(:),rows.plotted_nmse_dB));
        assert(isequal(h.Color,h.MarkerFaceColor) && isequal(h.Color,h.MarkerEdgeColor));
        n=n+height(rows);
    end
end
close(f);
end
