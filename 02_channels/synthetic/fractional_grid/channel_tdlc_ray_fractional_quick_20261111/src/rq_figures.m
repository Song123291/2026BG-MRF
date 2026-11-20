function F=rq_figures(C,P,R,Rint,D,loc)
% RQ_FIGURES -- the three delivered figures.
%
%   F1  the full 64 x 128 DD grid of the pilot-equivalent response
%   F2  the local zoom of the SAME response (same peak reference, same
%       colour scale)
%   F3  the integer-Doppler / continuous-Doppler comparison of the SAME
%       rays (one shared reference and one shared colour scale)
%
% DISPLAY RULES (identical for F1 and F2):
%   power         abs(Y).^2
%   reference     P_ref = max(abs(Y).^2) over the FULL grid (one value,
%                 shared by F1 and F2)
%   display value 10*log10(abs(Y).^2 / P_ref)
%   range         [C.floor_dB, 0] dB, one colour bar per figure
%   exact zeros   drawn TRANSPARENT (the axes background shows through),
%                 so an exact zero is never confused with a small but
%                 non-zero value
%   no smoothing, no interpolation, no background power, no filling of
%   zero rows; the deep fades and the sidelobe ripples are as computed
%
% THE FIGURES CARRY ONLY A TITLE, THE AXES AND ONE COLOUR BAR.  The
% parameters and the explanation are in the caption file.
F=struct('names',{{}},'files',{{}},'png',{{}},'pdf',{{}});
cmap=parula(256);
fn=rq_font();
x_full=((1:C.M)-(C.pilot_col0+1))*C.dtau_s*1e6;   % us, relative to the pilot
y_full=((1:C.N)-(C.pilot_row0+1))*C.dnu_hz;       % Hz, signed

% =====================================================================
% F1 -- the full grid
% =====================================================================
fig=figure('Visible','off','Color','w','Position',[100 100 1300 720], ...
    'DefaultAxesFontName',fn,'DefaultAxesFontSize',11);
ax=axes('Parent',fig);
rq_heatmap(ax,x_full,y_full,D.Zdb,D.P_ref,C.floor_dB,cmap);
hold(ax,'on');
plot(ax,0,0,'w+','MarkerSize',12,'LineWidth',1.5);
xr1=x_full(loc.col_idx(1)); xr2=x_full(loc.col_idx(end));
yr1=y_full(loc.row_idx(1)); yr2=y_full(loc.row_idx(end));
plot(ax,[xr1 xr2 xr2 xr1 xr1],[yr1 yr1 yr2 yr2 yr1],'w-','LineWidth',1.4);
cb=colorbar(ax); cb.Label.String='10 log_{10}( |Y|^{2} / P_{ref} )  (dB)';
set(ax,'XTick',-15:5:15,'YTick',-15000:3000:15000);
plain_axes(ax);
xlabel(ax,'相对导频的时延 \tau_{rel}  (\mu s)');
ylabel(ax,'有符号多普勒 \nu  (Hz)');
title(ax,'TDL-C PDP 与 CDL-C 角度参考下，整数时延、连续多普勒有限射线模型的导频等效 DD 响应（完整 64×128 网格）');
hold(ax,'off');
F=add_fig(F,C,'F1_full_dd_response',fig);

% =====================================================================
% F2 -- the local zoom (the SAME response, the SAME P_ref, the SAME scale)
% =====================================================================
fig=figure('Visible','off','Color','w','Position',[100 100 1300 720], ...
    'DefaultAxesFontName',fn,'DefaultAxesFontSize',11);
ax=axes('Parent',fig);
x_loc=x_full(loc.col_idx); y_loc=y_full(loc.row_idx);
rq_heatmap(ax,x_loc,y_loc,D.Zdb(loc.row_idx,loc.col_idx),D.P_ref,C.floor_dB,cmap);
hold(ax,'on');
plot(ax,0,0,'w+','MarkerSize',12,'LineWidth',1.5);
for n=1:numel(P.l_n)
    plot(ax,P.l_n(n)*C.dtau_s*1e6,y_loc(1),'v','MarkerSize',5, ...
        'Color',[0.15 0.15 0.15],'MarkerFaceColor',[0.15 0.15 0.15]);
end
cb=colorbar(ax); cb.Label.String='10 log_{10}( |Y|^{2} / P_{ref} )  (dB)';
plain_axes(ax);
xlabel(ax,'相对导频的时延 \tau_{rel}  (\mu s)');
ylabel(ax,'有符号多普勒 \nu  (Hz)');
title(ax,'局部放大：整数时延、连续多普勒有限射线模型的导频等效 DD 响应');
hold(ax,'off');
F=add_fig(F,C,'F2_local_zoom',fig);

% =====================================================================
% F3 -- integer Doppler vs continuous Doppler, the SAME rays
% =====================================================================
Pint=abs(Rint.Y).^2;
Pref3=max([max(Pint(:)) max(R.P(:))]);
Zint=10*log10(max(Pint,realmin)/Pref3); Zint(Pint==0)=-Inf;
Zcon=10*log10(max(R.P,realmin)/Pref3);  Zcon(R.P==0)=-Inf;
fig=figure('Visible','off','Color','w','Position',[100 100 1500 620], ...
    'DefaultAxesFontName',fn,'DefaultAxesFontSize',10);
t=tiledlayout(fig,1,3,'TileSpacing','compact','Padding','compact');
axA=nexttile(t); hold(axA,'on');
rq_heatmap(axA,x_full,y_full,Zint,Pref3,C.floor_dB,cmap);
plain_axes(axA);
title(axA,'(a) 整数多普勒（频率取整到格）');
hold(axA,'off');
axB=nexttile(t); hold(axB,'on');
rq_heatmap(axB,x_full,y_full,Zcon,Pref3,C.floor_dB,cmap);
plain_axes(axB);
title(axB,'(b) 连续多普勒（本轮主图）');
hold(axB,'off');
cb=colorbar(axB); cb.Layout.Tile='east';
cb.Label.String='10 log_{10}( |Y|^{2} / P_{ref} )  (dB)';
axC=nexttile(t); hold(axC,'on'); grid(axC,'on');
ri=10*log10(max(sum(Pint,2),realmin)/max(sum(Pint(:))));
rc=10*log10(max(sum(R.P,2),realmin)/max(sum(R.P(:))));
ri(ri<-120)=-120; rc(rc<-120)=-120;
plot(axC,y_full,ri,'-o','LineWidth',1.5,'MarkerSize',3,'Color',[0.00 0.35 0.75]);
plot(axC,y_full,rc,'-s','LineWidth',1.5,'MarkerSize',3,'Color',[0.85 0.33 0.10]);
plain_axes(axC);
xlabel(axC,'有符号多普勒 \nu  (Hz)');
ylabel(axC,'多普勒行能量 (dB)');
legend(axC,{'(a) 整数多普勒','(b) 连续多普勒'},'Location','northeast');
title(axC,'(c) 多普勒行能量剖面（截断于 -120 dB）');
hold(axC,'off');
F=add_fig(F,C,'F3_integer_vs_continuous_doppler',fig);
end

% =====================================================================
function rq_heatmap(ax,x,y,Z,P_ref,floor_dB,cmap)
% The single place where the display truncation happens.  Z is the TRUE dB
% matrix (10*log10(|Y|^2/P_ref), -Inf for an exact zero).  The truncation
% is applied to a COPY; the caller keeps the true Z.
Zc=max(Z,floor_dB);
Zc(~isfinite(Zc))=floor_dB;
h=imagesc(ax,x,y,Zc);
set(h,'AlphaData',double(isfinite(Z)),'Interpolation','nearest');
set(h,'HandleVisibility','off');
set(ax,'YDir','normal');
axis(ax,'xy');
caxis(ax,[floor_dB 0]);
colormap(ax,cmap);
set(ax,'Color',[0.87 0.87 0.87]);      % the background seen through an exact zero
end

function f=rq_font()
f='Microsoft YaHei';
try
    L=listfonts();
    if ~any(strcmp(L,f)), f='Helvetica'; end
catch
    f='Helvetica';
end
end

function plain_axes(ax)
% No 1e4 / 1e5 exponent on the axes: the physical units are written out.
try
    ax.XAxis.Exponent=0;
    ax.YAxis.Exponent=0;
catch
end
end

function F=add_fig(F,C,name,fig)
f=fullfile(C.figures,[name '.fig']);
set(fig,'PaperPositionMode','auto');
savefig(fig,f);
exportgraphics(fig,fullfile(C.figures,[name '.png']),'Resolution',300);
exportgraphics(fig,fullfile(C.figures,[name '.pdf']),'ContentType','vector');
close(fig);
F.names{end+1}=name;
F.files{end+1}=f;
F.png{end+1}=fullfile(C.figures,[name '.png']);
F.pdf{end+1}=fullfile(C.figures,[name '.pdf']);
end
