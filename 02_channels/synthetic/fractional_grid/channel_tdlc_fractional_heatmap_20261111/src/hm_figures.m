function F=hm_figures(C,R,D,loc,S)
% HM_FIGURES -- the three delivered figures.
%
%   F1  the full 64 x 128 DD grid of the pilot-equivalent response
%   F2  the local zoom of the same response (SAME response object, same
%       peak reference, same colour scale)
%   F3  the controlled single-path comparison: integer vs fractional
%       Doppler, and integer vs fractional delay
%
% DISPLAY RULES (identical for F1 and F2):
%   power        : abs(Y).^2
%   reference    : P_ref = max(abs(Y).^2) over the FULL grid (one value)
%   display value: 10*log10(abs(Y).^2 / P_ref)
%   floor        : values below the floor are drawn at the floor colour
%   exact zeros : drawn TRANSPARENT (the axes background shows through),
%                  so an exact zero is never confused with a small but
%                  non-zero value
%   no smoothing, no interpolation of missing values, no background
%   power, no removal of any row
%
% F.names / F.files list the exported artefacts.
F=struct('names',{{}},'files',{{}},'png',{{}},'pdf',{{}});
cmap=parula(256);
fn=hm_font();
x_full=((1:C.M)-(C.pilot_col0+1))*C.delta_tau_s*1e6;   % us, relative to the pilot
y_full=((1:C.N)-(C.pilot_row0+1))*C.delta_nu_hz;      % Hz, signed
bulk_us=C.ch_expected_bulk_delay*C.delta_tau_s*1e6;

% =====================================================================
% F1 -- the full grid
% =====================================================================
fig=figure('Visible','off','Color','w','Position',[100 100 1300 720], ...
    'DefaultAxesFontName',fn,'DefaultAxesFontSize',11);
ax=axes('Parent',fig);
hm_heatmap(ax,x_full,y_full,D.Zdb,D.P_ref,C.floor_dB,cmap);
hold(ax,'on');
% the transmitted pilot cell
h_pilot=plot(ax,0,0,'w+','MarkerSize',13,'LineWidth',1.6);
% the local zoom rectangle (drawn as a closed polyline: a Rectangle object
% cannot be a legend entry in R2023b)
xr1=x_full(loc.col_idx(1)); xr2=x_full(loc.col_idx(end));
yr1=y_full(loc.row_idx(1)); yr2=y_full(loc.row_idx(end));
h_zoom=plot(ax,[xr1 xr2 xr2 xr1 xr1],[yr1 yr1 yr2 yr2 yr1],'w-','LineWidth',1.6);
% the 840-cell receive window of the source round
l0=C.pilot_col0+C.ch_expected_bulk_delay;
wr=mod(C.pilot_row0+(C.win_k_min:C.win_k_max),C.N)+1;
wc=l0+(C.win_l_min:C.win_l_max)+1;
xw1=x_full(wc(1)); xw2=x_full(wc(end));
yw1=y_full(wr(1)); yw2=y_full(wr(end));
h_win=plot(ax,[xw1 xw2 xw2 xw1 xw1],[yw1 yw1 yw2 yw2 yw1],'w--','LineWidth',1.1);
% the bulk delay of the toolbox channel
h_bulk=plot(ax,[bulk_us bulk_us],[y_full(1) y_full(end)],':','Color',[1 1 1],'LineWidth',1.3);
cb=colorbar(ax); cb.Label.String='10 log_{10} ( |Y|^{2} / P_{ref} )  (dB)';
set(ax,'XTick',-30:5:30,'YTick',-7500:1500:7500);
xlabel(ax,'delay relative to the pilot  \tau_{rel}  (\mus)');
ylabel(ax,'Doppler  \nu  (Hz)');
title(ax,{'TDL-C noise-free pilot-equivalent DD response: the full 64 x 128 grid', ...
    sprintf('TDL-C, DS = %g ns, f_{max} = %g Hz; P_{ref} = %.4g (grid peak); display floor %g dB; exact zeros transparent', ...
    C.ch_delay_spread_s*1e9,C.ch_max_doppler_hz,D.P_ref,C.floor_dB)});
legend([h_pilot h_zoom h_win h_bulk],{'transmitted pilot cell (DD row 33, col 65)','local zoom of F2', ...
    '840-cell receive window of the source round','toolbox bulk delay (7 samples)'}, ...
    'Location','southoutside','Orientation','horizontal','Interpreter','none');
hold(ax,'off');
F=add_fig(F,C,'F1_full_grid_dd',fig);

% =====================================================================
% F2 -- the local zoom (the SAME response, the SAME P_ref, SAME colour scale)
% =====================================================================
fig=figure('Visible','off','Color','w','Position',[100 100 1300 720], ...
    'DefaultAxesFontName',fn,'DefaultAxesFontSize',11);
ax=axes('Parent',fig);
x_loc=x_full(loc.col_idx); y_loc=y_full(loc.row_idx);
hm_heatmap(ax,x_loc,y_loc,D.Zdb(loc.row_idx,loc.col_idx),D.P_ref,C.floor_dB,cmap);
hold(ax,'on');
h_pilot=plot(ax,0,0,'w+','MarkerSize',13,'LineWidth',1.6);
h_bulk=plot(ax,[bulk_us bulk_us],[y_loc(1) y_loc(end)],':','Color',[1 1 1],'LineWidth',1.3);
% the 24 physical path delays on the delay axis
d_us=(R.meta.effective_delays_samples)*C.delta_tau_s*1e6;
h_path=plot(ax,d_us(1),y_loc(1),'v','MarkerSize',5,'Color',[0.15 0.15 0.15], ...
    'MarkerFaceColor',[0.15 0.15 0.15]);
for p=2:numel(d_us)
    hp=plot(ax,d_us(p),y_loc(1),'v','MarkerSize',5,'Color',[0.15 0.15 0.15], ...
        'MarkerFaceColor',[0.15 0.15 0.15]);
    set(hp,'HandleVisibility','off');   % only the first one takes a legend entry
end
% the peak cell of the response
h_pk=plot(ax,x_full(D.peak_col),y_full(D.peak_row),'ws','MarkerSize',11,'LineWidth',1.6);
set(h_pk,'HandleVisibility','off');
txt=sprintf('peak cell: row %d (\\nu = %+.1f Hz), col %d (\\tau_{rel} = %+.4f us)\nestimated per-path Doppler: %.1f .. %+.1f Hz, all 24 off-grid;\neach path spreads over a Jakes band of +/- %g Hz around its centre', ...
    D.peak_row,y_full(D.peak_row),D.peak_col,x_full(D.peak_col),min(D.nus),max(D.nus),C.ch_max_doppler_hz);
text(ax,0.015,0.08,txt,'Units','normalized','VerticalAlignment','bottom','HorizontalAlignment','left', ...
    'BackgroundColor',[1 1 1],'EdgeColor',[0.6 0.6 0.6],'Margin',4,'FontSize',9);
cb=colorbar(ax); cb.Label.String='10 log_{10} ( |Y|^{2} / P_{ref} )  (dB)';
xlabel(ax,'delay relative to the pilot  \tau_{rel}  (\mus)');
ylabel(ax,'Doppler  \nu  (Hz)');
title(ax,{'Local zoom of the same pilot-equivalent DD response (identical P_{ref} and colour scale)', ...
    sprintf('rows %d..%d, cols %d..%d: %.2f%% of the response energy; the 24 ticks on the bottom axis are the physical path delays', ...
    loc.rows(1),loc.rows(2),loc.cols(1),loc.cols(2),100*D.local_energy_fraction)});
legend([h_pilot h_bulk h_path h_pk],{'transmitted pilot cell (DD row 33, col 65)', ...
    'toolbox bulk delay (7 samples)','physical path delay (24 paths)','peak cell of the response'}, ...
    'Location','southoutside','Orientation','horizontal','Interpreter','none');
hold(ax,'off');
F=add_fig(F,C,'F2_local_zoom',fig);

% =====================================================================
% F3 -- the controlled single-path comparison
% =====================================================================
c_int=hm_case(S,'id_delay');
c_fra=hm_case(S,'frac_delay');
c_di =hm_case(S,'dop_int');
c_df =hm_case(S,'dop_frac');
pref=max([c_int.peak_value c_fra.peak_value c_di.peak_value c_df.peak_value]);
rwin=25:45; cwin=60:88;
fig=figure('Visible','off','Color','w','Position',[100 100 1300 860], ...
    'DefaultAxesFontName',fn,'DefaultAxesFontSize',10);
t=tiledlayout(3,2,'TileSpacing','compact','Padding','compact');
t.Parent=fig;
axA=nexttile(t); hold(axA,'on');
hm_heatmap(axA,x_full(cwin),y_full(rwin),hm_db(c_int.P(rwin,cwin),pref),pref,C.floor_dB,cmap,'transparent');
title(axA,'(a) integer delay (7 samples), no Doppler');
ylabel(axA,'Doppler  \nu  (Hz)');
hold(axA,'off');
axB=nexttile(t); hold(axB,'on');
hm_heatmap(axB,x_full(cwin),y_full(rwin),hm_db(c_fra.P(rwin,cwin),pref),pref,C.floor_dB,cmap,'transparent');
title(axB,'(b) fractional delay (7.403 samples, 16-tap filter), no Doppler');
hold(axB,'off');
axC=nexttile(t); hold(axC,'on');
hm_heatmap(axC,x_full(cwin),y_full(rwin),hm_db(c_di.P(rwin,cwin),pref),pref,C.floor_dB,cmap,'transparent');
title(axC,sprintf('(c) integer Doppler f_{D} = %g Hz = %d \\Delta\\nu',S.fd_int,C.sp_integer_k));
xlabel(axC,'delay  \tau_{rel}  (\mus)'); ylabel(axC,'Doppler  \nu  (Hz)');
hold(axC,'off');
axD=nexttile(t); hold(axD,'on');
hm_heatmap(axD,x_full(cwin),y_full(rwin),hm_db(c_df.P(rwin,cwin),pref),pref,C.floor_dB,cmap,'transparent');
title(axD,sprintf('(d) fractional Doppler f_{D} = %g Hz = %.1f \\Delta\\nu',S.fd_frac,C.sp_integer_k+C.sp_fractional_offset));
xlabel(axD,'delay  \tau_{rel}  (\mus)');
hold(axD,'off');
cb=colorbar(axD); cb.Layout.Tile='east';
cb.Label.String='10 log_{10} ( |Y|^{2} / P_{ref} )  (dB)';

axE=nexttile(t); hold(axE,'on'); grid(axE,'on');
plot(axE,y_full,hm_prof_db(c_di.row_energy),'-o','LineWidth',1.6,'MarkerSize',4, ...
    'Color',[0.00 0.35 0.75]);
plot(axE,y_full,hm_prof_db(c_df.row_energy),'-s','LineWidth',1.6,'MarkerSize',4, ...
    'Color',[0.85 0.33 0.10]);
xlabel(axE,'Doppler  \nu  (Hz)');
ylabel(axE,'Doppler-row energy (dB)');
legend(axE,{'(c) integer Doppler','(d) fractional Doppler'},'Location','northwest','Interpreter','none');
title(axE,'(e) Doppler spreading (clipped at -120 dB)');
hold(axE,'off');

axF=nexttile(t); hold(axF,'on'); grid(axF,'on');
plot(axF,x_full,hm_prof_db(c_int.col_energy),'-o','LineWidth',1.6,'MarkerSize',4, ...
    'Color',[0.00 0.35 0.75]);
plot(axF,x_full,hm_prof_db(c_fra.col_energy),'-s','LineWidth',1.6,'MarkerSize',4, ...
    'Color',[0.85 0.33 0.10]);
xlabel(axF,'delay relative to the pilot  \tau_{rel}  (\mus)');
ylabel(axF,'delay-column energy (dB)');
legend(axF,{'(a) integer delay','(b) fractional delay'},'Location','northeast','Interpreter','none');
title(axF,'(f) delay spreading (clipped at -120 dB)');
hold(axF,'off');

title(t,{'Controlled single-path diagnostic: where the spreading of the pilot-equivalent DD response comes from', ...
    'in (a)-(d) only the cells at or above the -60 dB display floor are drawn;', ...
    'everything below it is the FFT round-off residue (about -310 dB), kept in the MAT file but not drawn'});

F=add_fig(F,C,'F3_singlepath_integer_vs_fractional',fig);
end

% =====================================================================
function hm_heatmap(ax,x,y,Z,P_ref,floor_dB,cmap,mode)
% The single place where the display truncation happens.  Z is the TRUE
% dB matrix (10*log10(|Y|^2/P_ref), -Inf for an exact zero).  The
% truncation is applied to a COPY; the caller keeps the true Z.
%
% mode 'floor'      (F1, F2): a cell below the floor is drawn at the
%                   floor colour; an EXACT zero is transparent, so the
%                   axes background shows through and an exact zero is
%                   never confused with a small but non-zero value.
% mode 'transparent'(F3): every cell below the floor is transparent.  The
%                   single-path diagnostic is the only place where the
%                   sub-floor content is the FFT round-off residue
%                   (about -310 dB); drawing it in the floor colour
%                   would present it as if it were structure.
if nargin<8, mode='floor'; end
Zc=max(Z,floor_dB);
Zc(~isfinite(Zc))=floor_dB;
h=imagesc(ax,x,y,Zc);
switch mode
    case 'transparent'
        set(h,'AlphaData',double(Z>=floor_dB),'Interpolation','nearest');
    otherwise
        set(h,'AlphaData',double(isfinite(Z)),'Interpolation','nearest');
end
set(h,'HandleVisibility','off');     % the image must not take a legend entry
set(ax,'YDir','normal');
axis(ax,'xy');
caxis(ax,[floor_dB 0]);
colormap(ax,cmap);
set(ax,'Color',[0.87 0.87 0.87]);      % the background seen through an exact zero
end

function Z=hm_db(P,pref)
Z=10*log10(P/pref);
Z(P==0)=-Inf;
end

function v=hm_prof_db(e)
e=e(:);
m=max(e);
v=10*log10(max(e,realmin)/m);
v(v<-120)=-120;      % the numerical floor is clipped for the profile plots
end

function c=hm_case(S,name)
k=find(strcmp({S.cases.name},name),1);
assert(~isempty(k),'HM:FIG_CASE','Single-path case %s not found',name);
c=S.cases(k);
end

function f=hm_font()
f='Microsoft YaHei';
try
    L=listfonts();
    if ~any(strcmp(L,f))
        f='Helvetica';
    end
catch
    f='Helvetica';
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
