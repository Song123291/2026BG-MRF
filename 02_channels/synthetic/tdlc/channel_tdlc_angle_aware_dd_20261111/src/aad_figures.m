function F = aad_figures(C, out, B)
% AAD_FIGURES  THE MAIN HEAT MAP AND THE RAW-CHANNEL COMPARISON.
%
% IDENTITY: channel_tdlc_angle_aware_dd_20261111
%
% THE MAIN FIGURE IS THE REALISED COMPLEX CHANNEL |H|^2 OF THE SINGLE
% FIXED REALISATION OF THIS ROUND (THE RAW ONE, THE ENERGY OF WHICH IS NOT
% FORCED TO ANY VALUE): 10*log10(|H|^2/max|H|^2) ON THE FULL N x M GRID,
% THE COLOUR SCALE [-60, 0] dB RELATIVE TO THE GLOBAL PEAK, THE EXACT
% ZEROS LIGHT GREY, THE WEAK NON-ZERO VALUES KEPT AT THEIR TRUE VALUE, NO
% SMOOTHING, NO INTERPOLATION, NO BACKGROUND FILL, NO CROPPING.  ONLY THE
% DOPPLER AXIS IS SHIFTED; THE SIGNED ROW r CARRIES THE BIN k = r - 33.
%
% THE COMPARISON FIGURE PUTS THE COMMON JAKES CONSTRUCTION (the outer
% product wk*pl.') OF THE BASELINE AND THIS ROUND SIDE BY SIDE: THE TWO RAW
% REALISATIONS, THE TWO EXPECTED POWER MAPS AND THE TWO DOPPLER PROFILES.
% THE TWO CHANNELS SHARE THE SAME STANDARD NORMAL ARRAYS (the same seed),
% SO THE DIFFERENCE IS PURELY THE EXPECTED POWER MAP.
%
% THE ANNOTATIONS ARE PLAIN TEXT (NO TEX COMMANDS): THE TEX INTERPRETER OF
% MATLAB READS A BACKSLASH+n AS A LINE BREAK.

fig_dir = C.fig_dir;
if exist(fig_dir,'dir')~=7, mkdir(fig_dir); end
M = C.M;  N = C.N;

% ================= the main figure =============================================
p2 = abs(out.H_signed).^2;                    % the SIGNED layout, row r <-> k = r-33
pmax = max(p2(:));
assert(pmax>0,'AAD:FIG','the realisation is empty');
Pdb = 10*log10(max(p2,realmin)/pmax);
is_zero = (p2 == 0);
Pdb(is_zero) = -Inf;
alpha = double(~is_zero);

f = figure('Visible','off','Color',[0.93 0.93 0.93],'Position',[80 80 1500 820]);
set(f,'Renderer','painters');
ax = axes('Parent',f,'Position',[0.070 0.200 0.845 0.685]);
set(ax,'Color',[0.93 0.93 0.93]);
himg = imagesc(ax, 1:M, 1:N, Pdb);
if isprop(himg,'Interpolation'), set(himg,'Interpolation','nearest'); end
set(ax,'YDir','normal');
caxis(ax,[-60 0]);
colormap(ax,parula(256));
hcb = colorbar(ax,'Position',[0.930 0.200 0.016 0.685]);
set(get(hcb,'Title'),'String','|H|^2 (dB rel. peak)');
set(himg,'AlphaData',alpha);
xlabel(ax,'delay column index  (l = 1..128)','FontSize',13);
ylabel(ax,'Doppler row index  (signed,  k = r - 33)','FontSize',13);
set(ax,'FontSize',12,'LineWidth',1,'XLim',[0.5 M+0.5],'YLim',[0.5 N+0.5]);
title(ax,'the angle-aware integer DD extension model based on the TDL-C PDP', ...
    'FontSize',14);
text(0.070, 0.012, { ...
    sprintf('M = 128, N = 64, the subcarrier spacing 15 kHz (the delay cell %.6f ns, the Doppler cell %.3f Hz), DS = 1000 ns, the 24 taps of Table 7.7.2-3 scaled by equation (7.7-1)', out.dtau_ns, out.dnu_hz), ...
    sprintf('fc = 20 GHz, v = 400 km/h, c = 299792458 m/s  ->  fd = %.9f Hz = %.6f Doppler cells (NOT rounded to a cell); the 13 quantised delay columns: %s', out.fd_hz, out.fd_hz/out.dnu_hz, mat2str(out.occupied_l)), ...
    'the plotted realisation is the RAW one (its energy is NOT forced); the unit-energy version (the baseline convention) is delivered alongside it and differs only by the global factor 1/sqrt(the raw energy)', ...
    'the exact zeros are light grey; no smoothing, no interpolation, no background fill; only the Doppler axis is shifted'}, ...
    'Units','normalized','FontSize',8,'Interpreter','none', ...
    'VerticalAlignment','bottom','HorizontalAlignment','left');
png = fullfile(fig_dir,'channel_heatmap_angle_aware.png');
pdf = fullfile(fig_dir,'channel_heatmap_angle_aware.pdf');
fig = fullfile(fig_dir,'channel_heatmap_angle_aware.fig');
exportgraphics(f,png,'Resolution',300);
exportgraphics(f,pdf,'ContentType','vector');
savefig(f,fig);
close(f);

% ================= the comparison figure =========================================
ks = (-N/2:N/2-1).';                 % the signed Doppler bins
f = figure('Visible','off','Color','w','Position',[50 50 2000 1250]);
set(f,'Renderer','painters');
tl = tiledlayout(f,2,3,'TileSpacing','compact','Padding','compact');

% (1) the baseline, the raw realisation
ax1 = nexttile(tl);
draw_map(ax1, abs(B.H_signed).^2, M, N, '(1) the baseline: the common Jakes outer product');
% (2) this round, the raw realisation
ax2 = nexttile(tl);
draw_map(ax2, p2, M, N, '(2) this round: the angle-aware per-tap spectrum');
% (3) the aggregate Doppler profile
ax3 = nexttile(tl);
pa = sum(out.P_exp_signed,2);
pb = sum(B.expected_power,2);
plot_profile(ax3, ks, pa, pb, B, 'the aggregate Doppler profile (all delay columns)');
% (4) the baseline, the expected power
ax4 = nexttile(tl);
draw_map(ax4, B.expected_power, M, N, '(3) the baseline: the expected power (the outer product)');
% (5) this round, the expected power
ax5 = nexttile(tl);
draw_map(ax5, out.P_exp_signed, M, N, '(4) this round: the expected power');
% (6) the first delay column
ax6 = nexttile(tl);
pc_a = out.P_exp_signed(:,1);
pc_b = B.expected_power(:,1);
plot_profile(ax6, ks, pc_a, pc_b, B, 'the first delay column (l = 0): the Doppler profile');

sgtitle(tl, { ...
    'the angle-aware integer DD extension model against the common Jakes construction of the baseline', ...
    'the same grid, the same PDP and the same standard normal arrays (the same seed): the difference is the expected power map; the exact zeros are light grey'}, ...
    'FontSize',11);
pngC = fullfile(fig_dir,'channel_heatmap_angle_aware_comparison.png');
pdfC = fullfile(fig_dir,'channel_heatmap_angle_aware_comparison.pdf');
figC = fullfile(fig_dir,'channel_heatmap_angle_aware_comparison.fig');
exportgraphics(f,pngC,'Resolution',300);
exportgraphics(f,pdfC,'ContentType','vector');
savefig(f,figC);
close(f);

F = struct();
F.main = struct('Pdb',Pdb,'alpha',alpha,'is_zero',is_zero,'pmax',pmax, ...
    'png',png,'pdf',pdf,'fig',fig);
F.comparison = struct('png',pngC,'pdf',pdfC,'fig',figC);
F.aggregate = struct('angle_aware',pa,'baseline',pb,'k',ks);
F.column1 = struct('angle_aware',pc_a,'baseline',pc_b,'k',ks);
end

% =====================================================================
function draw_map(ax, P, M, N, ttl)
p = P;
pmax = max(p(:));
Db = 10*log10(max(p,realmin)/pmax);
z = (p == 0);
Db(z) = -Inf;
h = imagesc(ax, 1:M, 1:N, Db);
if isprop(h,'Interpolation'), set(h,'Interpolation','nearest'); end
set(ax,'YDir','normal');
caxis(ax,[-60 0]);
colormap(ax,parula(256));
set(h,'AlphaData',double(~z));
set(ax,'Color',[0.93 0.93 0.93]);
xlabel(ax,'delay column index','FontSize',10);
ylabel(ax,'Doppler row index (k = r - 33)','FontSize',10);
set(ax,'FontSize',10,'LineWidth',1,'XLim',[0.5 M+0.5],'YLim',[0.5 N+0.5]);
hcb = colorbar(ax);
set(get(hcb,'Title'),'String','dB');
title(ax,ttl,'FontSize',10);
end
% =====================================================================
function plot_profile(ax, ks, pa, pb, B, ttl)
da = 10*log10(max(pa,realmin)/max(pa));
db = 10*log10(max(pb,realmin)/max(pb));
da(pa==0) = NaN;  db(pb==0) = NaN;
plot(ax, ks, da, '-', 'LineWidth', 1.6, 'Color', [0.00 0.45 0.74]); hold(ax,'on');
plot(ax, ks, db, '-', 'LineWidth', 1.6, 'Color', [0.85 0.33 0.10]);
grid(ax,'on');  box(ax,'on');
xlabel(ax,'the signed Doppler bin k','FontSize',10);
ylabel(ax,'dB rel. the maximum of the profile','FontSize',10);
set(ax,'FontSize',10,'LineWidth',1,'XLim',[ks(1) ks(end)],'YLim',[-70 2]);
legend(ax,{'this round (angle-aware)','the baseline (the common Jakes)'},'FontSize',9,'Location','southeast');
title(ax,ttl,'FontSize',10);
text(0.02, 0.62, sprintf('the baseline drops %.3f %% of the Jakes power: its band [31.5*dnu, 32.5*dnu) has no row', ...
    100*B.lost_power_fraction), 'Units','normalized','FontSize',8,'Interpreter','none', ...
    'BackgroundColor',[1 1 1],'VerticalAlignment','top');
end
