function F = bp_figure(C, results, fig_dir)
% BP_FIGURE  THE MAIN HEAT MAP (P2) AND THE THREE-CASE COMPARISON.
%
% IDENTITY: channel_tdlc_B_physical_20261111
%
% THE MAIN FIGURE SHOWS THE FIRST FIXED REALISATION OF CASE P2:
%     10*log10(|H|^2 / max|H|^2) on the full 64 x 128 grid,
% the colour scale [-60, 0] dB, the exact zeros light grey, the weak
% non-zero values kept at their true value, no smoothing, no
% interpolation, no zero filling and no cropping.  ONLY THE DOPPLER AXIS
% IS SHIFTED; the centred row r carries the signed bin k = r - 33.
%
% THE COMPARISON FIGURE SHOWS THE THREE CASES ON THE SAME GRID AND THE
% SAME COLOUR SCALE.  THE THREE PANELS ARE **NOT** THREE SAMPLES OF ONE
% PHYSICAL SCENARIO: they differ in the subcarrier spacing, in the motion
% and in the Doppler scale, and each panel says so.

if nargin<4 || isempty(fig_dir), fig_dir = C.fig_dir; end
if exist(fig_dir,'dir')~=7, mkdir(fig_dir); end

% ---- the main figure : case P2, the first realisation -------------------------
F = struct();
main = results{3};                      % P2
c = main.case_info;
Hc = fftshift(main.H_native,1);
p2 = abs(Hc).^2;
pmax = max(p2(:));
assert(pmax>0,'BP:FIG:EMPTY','the realisation is empty');
Pdb = 10*log10(max(p2,realmin)/pmax);
is_zero = (p2 == 0);
Pdb(is_zero) = -Inf;
alpha = double(~is_zero);

f = figure('Visible','off','Color',[0.93 0.93 0.93],'Position',[80 80 1500 800]);
ax = axes('Parent',f,'Position',[0.068 0.175 0.845 0.715]);
set(ax,'Color',[0.93 0.93 0.93]);
himg = imagesc(ax, 1:c.M, 1:c.N, Pdb);
set(ax,'YDir','normal');
caxis(ax,[-60 0]);
colormap(ax,parula(256));
hcb = colorbar(ax,'Position',[0.928 0.175 0.016 0.715]);
set(get(hcb,'Title'),'String','|H|^2 (dB rel. peak)');
set(himg,'AlphaData',alpha);
set(ax,'Color',[0.93 0.93 0.93]);
xlabel(ax,'delay column index  (l = 1..128)','FontSize',13);
ylabel(ax,'Doppler row index  (signed,  k = r - 33)','FontSize',13);
set(ax,'FontSize',12,'LineWidth',1,'XLim',[0.5 c.M+0.5],'YLim',[0.5 c.N+0.5]);
title(ax,'TDL-C-based angle-aware integer DD channel','FontSize',14);
text(0.068, 0.012, { ...
    sprintf('case P2: 20 GHz downlink, 500 km/h terminal, \\Delta f = 30 kHz (\\Delta\\tau = %.6f ns, \\Delta\\nu = %.3f Hz), DS = 1000 ns, 20 rays per cluster', c.dtau_s*1e9, c.dnu_hz), ...
    sprintf('ideal common satellite-Doppler compensation (f_sat = %.1f Hz at 20 GHz, removed); the local Doppler of the terminal motion is kept', c.f_sat_hz), ...
    'TDL-C PDP and CDL-C angles are a statistical extension of the standard tables; this is NOT a complete standard NTN channel and NOT a measured link reproduction.'}, ...
    'Units','normalized','FontSize',8,'Interpreter','none', ...
    'VerticalAlignment','bottom','HorizontalAlignment','left');
png = fullfile(fig_dir,'channel_heatmap_physical.png');
pdf = fullfile(fig_dir,'channel_heatmap_physical.pdf');
fig = fullfile(fig_dir,'channel_heatmap_physical.fig');
exportgraphics(f,png,'Resolution',300);
exportgraphics(f,pdf,'ContentType','vector');
savefig(f,fig);
close(f);
F.main = struct('Pdb',Pdb,'alpha',alpha,'is_zero',is_zero,'pmax',pmax, ...
    'png',png,'pdf',pdf,'fig',fig);

% ---- the comparison figure : R0, P1 and P2 ---------------------------------------
f = figure('Visible','off','Color','w','Position',[60 60 1900 700]);
tl = tiledlayout(f,1,3,'TileSpacing','compact','Padding','compact');
names = {'R0','P1','P2'};
for i = 1:3
    r = results{i};  cc = r.case_info;
    Hr = fftshift(r.H_native,1);
    pr = abs(Hr).^2;
    Pdr = 10*log10(max(pr,realmin)/max(pr(:)));
    zr = (pr == 0);
    Pdr(zr) = -Inf;
    axr = nexttile(tl);
    him = imagesc(axr, 1:cc.M, 1:cc.N, Pdr);
    set(axr,'YDir','normal');
    caxis(axr,[-60 0]);
    colormap(axr,parula(256));
    set(him,'AlphaData',double(~zr));
    set(axr,'Color',[0.93 0.93 0.93]);
    xlabel(axr,'delay column index','FontSize',11);
    ylabel(axr,'Doppler row index (k = r - 33)','FontSize',11);
    set(axr,'FontSize',10,'LineWidth',1,'XLim',[0.5 cc.M+0.5],'YLim',[0.5 cc.N+0.5]);
    hcb2 = colorbar(axr);
    set(get(hcb2,'Title'),'String','dB');
    title(axr, sprintf('%s  |  \\Delta f = %g kHz  |  fd = %.1f Hz  |  %s', ...
        names{i}, cc.df_hz/1e3, cc.fd_hz, ...
        bp_case_caption(cc)), 'FontSize',10);
end
sgtitle(tl, { ...
    'Three cases of the TDL-C angle-aware integer DD channel: they differ in the resolution, in the motion and in the Doppler scale', ...
    'they are NOT three samples of one physical scenario; the exact zeros are light grey; no smoothing, no interpolation, no zero filling'}, ...
    'FontSize',11);
pngC = fullfile(fig_dir,'channel_heatmap_comparison_R0_P1_P2.png');
pdfC = fullfile(fig_dir,'channel_heatmap_comparison_R0_P1_P2.pdf');
figC = fullfile(fig_dir,'channel_heatmap_comparison_R0_P1_P2.fig');
exportgraphics(f,pngC,'Resolution',300);
exportgraphics(f,pdfC,'ContentType','vector');
savefig(f,figC);
close(f);
F.comparison = struct('png',pngC,'pdf',pdfC,'fig',figC);
end

% =====================================================================
function s = bp_case_caption(c)
if isnan(c.fc_hz)
    s = 'statistical baseline, no carrier and no speed';
else
    s = sprintf('fc = %g GHz, vUE = %g km/h', c.fc_hz/1e9, c.v_UE_kmh);
end
end
