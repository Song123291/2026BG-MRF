function F = jc_figures(C, MAIN, ALT, BASE, PREV)
% JC_FIGURES  THE MAIN HEAT MAP AND THE COMPARISON FIGURE.
%
% IDENTITY: channel_tdlc_joint_cluster_20261111
%
% THE MAIN FIGURE IS THE REALISED COMPLEX CHANNEL |H|^2 OF THE SINGLE FIXED
% REALISATION OF THE MAIN CONFIGURATION (THE RAW ONE, WHOSE ENERGY IS NOT
% FORCED): 10*log10(|H|^2/max|H|^2) ON THE FULL N x M GRID, THE COLOUR SCALE
% [-60, 0] dB RELATIVE TO THE GLOBAL PEAK, THE EXACT ZEROS LIGHT GREY, THE
% WEAK NON-ZERO VALUES AT THEIR TRUE VALUE, NO SMOOTHING, NO INTERPOLATION,
% NO BACKGROUND FILL, NO CROPPING.  ONLY THE DOPPLER AXIS IS SHIFTED; THE
% SIGNED ROW r CARRIES THE BIN k = r - 33.
%
% THE COMPARISON FIGURE PUTS FOUR STATES SIDE BY SIDE, EACH WITH ITS OWN
% GRID AND ITS OWN PHYSICAL CONDITIONS STATED IN ITS TITLE:
%   (1) the original TDL-C construction (the common Jakes outer product),
%   (2) the previous round's angle-aware model (the 351 cells),
%   (3) the joint model of this round on the main grid,
%   (4) the joint model of this round on the alternative grid, around the
%       strongest cluster (a stated window), with the same cluster of the
%       main grid next to it (the stated window).

fig_dir = C.fig_dir;
if exist(fig_dir,'dir')~=7, mkdir(fig_dir); end
M = MAIN.M;  N = MAIN.N;

% ================= the main figure =============================================
p2 = abs(MAIN.H_signed).^2;
pmax = max(p2(:));
assert(pmax>0,'JC:FIG','the realisation is empty');
Pdb = 10*log10(max(p2,realmin)/pmax);
is_zero = (p2 == 0);
Pdb(is_zero) = -Inf;
alpha = double(~is_zero);

f = figure('Visible','off','Color',[0.93 0.93 0.93],'Position',[80 80 1500 820]);
set(f,'Renderer','painters');
ax = axes('Parent',f,'Position',[0.070 0.205 0.845 0.680]);
set(ax,'Color',[0.93 0.93 0.93]);
himg = imagesc(ax, 1:M, 1:N, Pdb);
if isprop(himg,'Interpolation'), set(himg,'Interpolation','nearest'); end
set(ax,'YDir','normal');
caxis(ax,[-60 0]);
colormap(ax,parula(256));
hcb = colorbar(ax,'Position',[0.930 0.205 0.016 0.680]);
set(get(hcb,'Title'),'String','|H|^2 (dB rel. peak)');
set(himg,'AlphaData',alpha);
xlabel(ax,'delay column index  (l = 1..128)','FontSize',13);
ylabel(ax,'Doppler row index  (signed,  k = r - 33)','FontSize',13);
set(ax,'FontSize',12,'LineWidth',1,'XLim',[0.5 M+0.5],'YLim',[0.5 N+0.5]);
title(ax,'the joint delay-Doppler extension model of the TDL-C PDP (the main grid)', ...
    'FontSize',14);
text(0.070, 0.012, { ...
    sprintf('M = 128, N = 64, the subcarrier spacing 15 kHz (the delay cell %.6f ns, the Doppler cell %.3f Hz), DS = 1000 ns, the 24 taps of Table 7.7.2-3 scaled by equation (7.7-1)', MAIN.dtau_ns, MAIN.dnu_hz), ...
    sprintf('fc = 20 GHz, v = 400 km/h -> fd = %.9f Hz = %.6f Doppler cells; the alias-free range is +-%.1f Hz, so the margin is %.3f Hz', MAIN.fd_hz, MAIN.fd_hz/MAIN.dnu_hz, MAIN.alias_free_hz, MAIN.margin_hz), ...
    sprintf('the intra-cluster delay spread c_DS = %.3f ns (TR 38.811 Table 6.7.2-1b, Ka band) = %.5f delay cells: THE CURRENT GRID CANNOT RESOLVE IT', MAIN.c_ds_ns, MAIN.c_ds_ns/MAIN.dtau_ns), ...
    sprintf('the occupancy: %d rows, %d columns, %d cells (%d interior empty columns); the 99 %% energy sits in %d cells', MAIN.n_rows_strict, MAIN.n_cols_strict, MAIN.n_cells_strict, MAIN.interior_empty_cols, MAIN.n_cells_99), ...
    'the plotted realisation is the RAW one (its energy is NOT forced); the unit-energy version is delivered alongside it'}, ...
    'Units','normalized','FontSize',8,'Interpreter','none', ...
    'VerticalAlignment','bottom','HorizontalAlignment','left');
png = fullfile(fig_dir,'channel_heatmap_joint.png');
pdf = fullfile(fig_dir,'channel_heatmap_joint.pdf');
fig = fullfile(fig_dir,'channel_heatmap_joint.fig');
exportgraphics(f,png,'Resolution',300);
exportgraphics(f,pdf,'ContentType','vector');
savefig(f,fig);
close(f);

% ================= the comparison figure =========================================
f = figure('Visible','off','Color','w','Position',[50 50 2000 1250]);
set(f,'Renderer','painters');
tl = tiledlayout(f,2,3,'TileSpacing','compact','Padding','compact');

% (1) the original TDL-C construction (the common Jakes outer product)
ax1 = nexttile(tl);
draw_map(ax1, abs(BASE.H_signed).^2, BASE.N, BASE.M, ...
    sprintf('(1) the original TDL-C: the common Jakes outer product (the expected power closes to %.6f)', BASE.sum_expected));
% (2) the previous round's 351-cell angle-aware model
ax2 = nexttile(tl);
draw_map(ax2, abs(PREV.H_signed).^2, C.N, C.M, ...
    sprintf('(2) the previous round: the angle-aware model, %d cells', nnz(PREV.P_exp_signed>0)));
% (3) the joint model on the main grid
ax3 = nexttile(tl);
draw_map(ax3, p2, MAIN.N, MAIN.M, ...
    sprintf('(3) this round, the joint model, the main grid: %d cells', MAIN.n_cells_strict));
% (4) the joint model on the alternative grid, around the strongest cluster
ax4 = nexttile(tl);
[c0,c1,r0,r1,tc,nstr] = local_window(MAIN, ALT);
draw_map(ax4, abs(ALT.H_signed(r0:r1,c0:c1)).^2, (r1-r0+1), (c1-c0+1), ...
    sprintf('(4) the ALTERNATIVE grid: the columns %d..%d (%.1f..%.1f ns), %d rows', ...
    c0,c1,(c0-1)*ALT.dtau_ns,c1*ALT.dtau_ns,r1-r0+1));
% (5) the same cluster on the main grid
ax5 = nexttile(tl);
m0 = max(1,min(MAIN.M-2,round(tc/MAIN.dtau_ns)-1));
draw_map(ax5, abs(MAIN.H_signed(:,m0:m0+2)).^2, MAIN.N, 3, ...
    sprintf('(5) the SAME cluster on the MAIN grid: the columns %d..%d (%.1f..%.1f ns): ONE delay cell', ...
    m0,m0+2,(m0-1)*MAIN.dtau_ns,(m0+2)*MAIN.dtau_ns));
% (6) the text panel
ax6 = nexttile(tl);
axis(ax6,'off');
text(0.0,1.0, { ...
    'THE PHYSICAL CONDITIONS OF EVERY PANEL', '', ...
    sprintf('(1) the original TDL-C: the common Jakes spectrum for every tap, the grid M = %d, N = %d, df = %g Hz, fd = %.3f Hz', BASE.M, BASE.N, C.df_hz, BASE.fd_hz), ...
    sprintf('    its expected power closes to %.6f (the untreated baseline loses 2.85 %%)', BASE.sum_expected), ...
    sprintf('(2) the previous round: the same grid, the per-tap angle-aware spectrum'), ...
    sprintf('(3) this round: the same grid, the joint per-ray model'), ...
    sprintf('    (the delay, the arrival direction and the power of every ray come from the same draw)'), ...
    sprintf('(4) the alternative grid: M = %d, N = %d, df = %.1f Hz, the delay cell %.4f ns', ALT.M, ALT.N, ALT.df_hz, ALT.dtau_ns), ...
    sprintf('    the bandwidth %.2f MHz, the frame %.4f ms', ALT.bandwidth_hz/1e6, ALT.frame_s*1e3), ...
    '', ...
    'THE COST OF THE ALTERNATIVE GRID', ...
    sprintf('  the delay cell: %.4f ns -> %.4f ns  (x%.1f)', MAIN.dtau_ns, ALT.dtau_ns, MAIN.dtau_ns/ALT.dtau_ns), ...
    sprintf('  the bandwidth: %.3f MHz -> %.2f MHz  (x%.1f)', MAIN.bandwidth_hz/1e6, ALT.bandwidth_hz/1e6, ALT.bandwidth_hz/MAIN.bandwidth_hz), ...
    sprintf('  the Doppler cell: %.3f Hz -> %.3f Hz  (x%.2f)', MAIN.dnu_hz, ALT.dnu_hz, ALT.dnu_hz/MAIN.dnu_hz), ...
    sprintf('  the frame: %.4f ms -> %.4f ms ; the cells: %d -> %d', ...
        MAIN.frame_s*1e3, ALT.frame_s*1e3, MAIN.M, ALT.M), ...
    sprintf('  the occupied delay columns: %d -> %d', MAIN.n_cols_strict, ALT.n_cols_strict), ...
    '', ...
    sprintf('the reason: c_DS = %.3f ns is %.5f of the main delay cell', MAIN.c_ds_ns, MAIN.c_ds_ns/MAIN.dtau_ns), ...
    sprintf('    and %.3f of the alternative one', MAIN.c_ds_ns/ALT.dtau_ns), ...
    'the panels have DIFFERENT grids and physical conditions: they are not samples of one scenario'}, ...
    'Units','normalized','FontSize',8,'Interpreter','none', ...
    'VerticalAlignment','top','HorizontalAlignment','left');
sgtitle(tl, { ...
    'the joint delay-Doppler model against the original TDL-C construction and against the previous round', ...
    'the exact zeros are light grey; no smoothing, no interpolation, no background fill; every panel states its own grid and its own physical conditions'}, ...
    'FontSize',11);
pngC = fullfile(fig_dir,'channel_comparison.png');
pdfC = fullfile(fig_dir,'channel_comparison.pdf');
figC = fullfile(fig_dir,'channel_comparison.fig');
exportgraphics(f,pngC,'Resolution',300);
exportgraphics(f,pdfC,'ContentType','vector');
savefig(f,figC);
close(f);

F = struct();
F.main = struct('Pdb',Pdb,'alpha',alpha,'is_zero',is_zero,'pmax',pmax, ...
    'png',png,'pdf',pdf,'fig',fig);
F.comparison = struct('png',pngC,'pdf',pdfC,'fig',figC);
F.alt_window = [c0 c1 r0 r1];
end

% =====================================================================
function draw_map(ax, P, N, M, ttl)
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
ylabel(ax,'Doppler row index','FontSize',10);
set(ax,'FontSize',10,'LineWidth',1,'XLim',[0.5 M+0.5],'YLim',[0.5 N+0.5]);
hcb = colorbar(ax);
set(get(hcb,'Title'),'String','dB');
title(ax,ttl,'FontSize',9);
end
% =====================================================================
function [c0,c1,r0,r1,tc,nstr] = local_window(MAIN, ALT)
% THE WINDOW OF THE ALTERNATIVE GRID AROUND THE STRONGEST CLUSTER: ITS
% DELAY CELLS PLUS SIXTEEN ON EACH SIDE, AND THE DOPPLER ROWS THAT CARRY
% THE POWER OF THAT WINDOW.
[~,nstr] = max(MAIN.P_tap);              % the strongest cluster
tc = MAIN.tau_ns(nstr);                  % its centre delay (ns)
cc = round(tc/ALT.dtau_ns);
c0 = max(1,cc-16);  c1 = min(ALT.M,cc+16);
nz = find(sum(ALT.P_exp_signed(:,c0:c1),2)>0);
r0 = max(nz(1)-3,1);  r1 = min(nz(end)+3,ALT.N);
end
