function plot_two_figures(show_figures)
% Reproduce both figures using only the bundled plot_data.mat.
% Run plot_two_figures to display, edit, and export both MATLAB figures.
if nargin<1, show_figures=true; end
out=fileparts(mfilename('fullpath'));
D=load(fullfile(out,'plot_data.mat'));
vis='off'; if show_figures, vis='on'; end

H=fftshift(D.H,1); power=abs(H).^2;
ks=-32:31; ls=0:127; rk=abs(ks)<=10; cl=ls<=20;
assert(nnz(power(rk,cl))==221&&nnz(power)==221);
f=figure('Visible',vis,'Color','w','Units','centimeters','Position',[2 2 18 13.4]);
ax=axes(f,'Position',[.13 .15 .68 .73]);
im=imagesc(ax,ls(cl)*(1e6/1.92e6),ks(rk)*234.375,10*log10(power(rk,cl)));
im.AlphaData=double(power(rk,cl)>0); axis(ax,'xy');
set(ax,'Color',[.94 .95 .96],'FontName','Times New Roman','FontSize',12,'LineWidth',.8,...
    'XTick',0:2:10,'YTick',-2000:1000:2000,'TickDir','out','Layer','top');
box(ax,'on'); colormap(ax,parula(256)); clim(ax,[-60 -10]);
xlabel(ax,'时延 (μs)','FontName','Microsoft YaHei','FontSize',13);
ylabel(ax,'多普勒频移 (Hz)','FontName','Microsoft YaHei','FontSize',13);
title(ax,'TDL-C整数多普勒信道热力图','FontName','Microsoft YaHei','FontSize',15,'FontWeight','normal');
cb=colorbar(ax,'Position',[.85 .15 .025 .73]); cb.FontName='Times New Roman'; cb.FontSize=11;
cb.Ticks=-60:10:-10; cb.Label.String='功率 |H|² (dB)'; cb.Label.Interpreter='none';
cb.Label.FontName='Microsoft YaHei'; cb.Label.FontSize=12;
exportgraphics(f,fullfile(out,'TDLC_整数多普勒信道热力图.png'),'Resolution',600);
savefig(f,fullfile(out,'TDLC_整数多普勒信道热力图.fig'));
if ~show_figures, close(f); end

f=figure('Visible',vis,'Color','w','Units','centimeters','Position',[2 2 33 13]);
tl=tiledlayout(f,1,3,'TileSpacing','compact','Padding','compact');
for ip=1:3
    ax=nexttile(tl,ip); hold(ax,'on'); hh=gobjects(6,1);
    for ia=1:6
        xy=D.curve_data{ip,ia};
        hh(ia)=plot(ax,xy(1,:),xy(2,:),'DisplayName',D.names(ia),'Tag',D.keys(ia),...
            'Color',D.colors(ia,:),'LineStyle',D.styles{ia},'Marker',D.markers{ia},...
            'LineWidth',1.6,'MarkerSize',5.5,'MarkerFaceColor','w','MarkerEdgeColor',D.colors(ia,:));
    end
    set(ax,'FontName','Times New Roman','FontSize',12,'LineWidth',.85,'XLim',[0 30],...
        'XTick',0:5:30,'YLim',[-35 25],'YTick',-35:5:25,'TickDir','out','GridAlpha',.14);
    grid(ax,'on'); box(ax,'on');
    xlabel(ax,'等效观测 SNR (dB)','FontName','Microsoft YaHei','FontSize',12);
    ylabel(ax,'NMSE (dB)','FontName','Times New Roman','FontSize',13);
    title(ax,sprintf('(%c) P/Q = %.1f',char(96+ip),D.P(ip)/D.Q),...
        'FontName','Times New Roman','FontSize',14,'FontWeight','normal');
end
title(tl,'不同观测比例下六种算法的NMSE性能对比',...
    'FontName','Microsoft YaHei','FontSize',17,'FontWeight','normal');
lg=legend(ax,hh,cellstr(D.names),'NumColumns',6,'FontName','Times New Roman','FontSize',12,'Box','off','Interpreter','none');
lg.Layout.Tile='south';
exportgraphics(f,fullfile(out,'不同观测比例下六种算法的NMSE性能对比.png'),'Resolution',600);
savefig(f,fullfile(out,'不同观测比例下六种算法的NMSE性能对比.fig'));
if ~show_figures, close(f); end
end
