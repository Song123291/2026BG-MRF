function F = bplus_figures(C, MAIN, REF_A, REF_P2, REF_P2_OLD, REF_UMI, cds_name, M)
% BPLUS_FIGURES  THE MAIN HEAT MAP AND THE FOUR-PANEL COMPARISON.
%
% IDENTITY: channel_tdlc_Bplus_cluster_20261111
%
% THE MAIN FIGURE IS THE REALISED COMPLEX CHANNEL |H|^2 OF THE FIRST
% FIXED REALISATION OF THE MAIN CASE: 10*log10(|H|^2/max|H|^2) on the
% FULL N x M grid, the colour scale [-60, 0] dB, the exact zeros light
% grey, the weak non-zero values kept at their true value, no smoothing,
% no interpolation, no background fill, no cropping.  ONLY THE DOPPLER AXIS
% IS SHIFTED; the centred row r carries the signed bin k = r - 33.
%
% THE COMPARISON FIGURE PUTS THE PREVIOUS ROUND'S P2, THE SPECIFICATION
% AS IT STANDS (MODEL A), THE SENSITIVITY REFERENCE AND THE MAIN CASE
% ON THE SAME GRID AND THE SAME COLOUR SCALE.  THE FOUR PANELS ARE **NOT**
% FOUR SAMPLES OF ONE SCENARIO: EACH ONE CARRIES ITS OWN MODEL AND ITS
% OWN PARAMETERS IN ITS TITLE.

if nargin<8 || isempty(M), M = MAIN.M; end
fig_dir = C.fig_dir;
if exist(fig_dir,'dir')~=7, mkdir(fig_dir); end

% ================= the main figure =============================================
Hc = fftshift(MAIN.H_native,1);
p2 = abs(Hc).^2;
pmax = max(p2(:));
assert(pmax>0,'BPLUS:FIG','the realisation is empty');
Pdb = 10*log10(max(p2,realmin)/pmax);
is_zero = (p2 == 0);
Pdb(is_zero) = -Inf;
alpha = double(~is_zero);

f = figure('Visible','off','Color',[0.93 0.93 0.93],'Position',[80 80 1500 800]);
ax = axes('Parent',f,'Position',[0.068 0.185 0.845 0.70]);
set(ax,'Color',[0.93 0.93 0.93]);
himg = imagesc(ax, 1:MAIN.M, 1:MAIN.N, Pdb);
set(ax,'YDir','normal');
caxis(ax,[-60 0]);
colormap(ax,parula(256));
hcb = colorbar(ax,'Position',[0.928 0.185 0.016 0.70]);
set(get(hcb,'Title'),'String','|H|^2 (dB rel. peak)');
set(himg,'AlphaData',alpha);
set(ax,'Color',[0.93 0.93 0.93]);
xlabel(ax,'delay column index  (l = 1..128)','FontSize',13);
ylabel(ax,'Doppler row index  (signed,  k = r - 33)','FontSize',13);
set(ax,'FontSize',12,'LineWidth',1,'XLim',[0.5 MAIN.M+0.5],'YLim',[0.5 MAIN.N+0.5]);
title(ax,'TDL-C-based angle-aware integer DD channel','FontSize',14);
text(0.068, 0.012, { ...
    sprintf('B+ cluster model (clause 7.6.2.2 joint delay-angle, equation (7.6-6)): every cluster carries an intra-cluster delay spread c_DS = %.2f ns and its own continuous ray angles', MAIN.cDS_s*1e9), ...
    sprintf('20 GHz Ka downlink, 500 km/h terminal, fd = %.1f Hz, ideal common satellite-Doppler compensation, \\Delta f = 30 kHz (\\Delta\\tau = %.6f ns, \\Delta\\nu = %.3f Hz), DS = 1000 ns', C.fd_hz, MAIN.dtau_ns, MAIN.dnu), ...
    'the c_DS value is a SENSITIVITY REFERENCE (TR 38.901 Table 7.5-6, UMa NLOS at 20 GHz); this is a statistical extension, not an NTN-calibrated parameter set'}, ...
    'Units','normalized','FontSize',8,'Interpreter','tex', ...
    'VerticalAlignment','bottom','HorizontalAlignment','left');
png = fullfile(fig_dir,'channel_heatmap_Bplus.png');
pdf = fullfile(fig_dir,'channel_heatmap_Bplus.pdf');
fig = fullfile(fig_dir,'channel_heatmap_Bplus.fig');
exportgraphics(f,png,'Resolution',300);
exportgraphics(f,pdf,'ContentType','vector');
savefig(f,fig);
close(f);

% ================= the comparison figure =========================================
cases = {REF_P2_OLD, REF_P2, REF_A, REF_UMI, MAIN};
caps = { ...
    {'the previous round AS IT WAS: tau = tau_model x DS', '(numerically identical: the denominator of (7.7-1) is 1)'}, ...
    {'the previous round with equation (7.7-1):', 'tau = tau_model x DS/RMS(tau_model) (RMS DS = 1000 ns)'}, ...
    {'model A (the specification as it stands, 7.5.2 Step 8):', 'the sub-clusters of the TWO strongest clusters only'}, ...
    {'model B, SENSITIVITY REFERENCE', 'c_DS = 11 ns (UMi-Street-Canyon NLOS)'}, ...
    {'model B, MAIN', 'c_DS = 0.25 ns (UMa NLOS at 20 GHz)'}};
f = figure('Visible','off','Color','w','Position',[50 50 2000 1250]);
tl = tiledlayout(f,2,3,'TileSpacing','compact','Padding','compact');
for i = 1:5
    r = cases{i};
    Hr = fftshift(r.H_native,1);
    pr = abs(Hr).^2;
    Pdr = 10*log10(max(pr,realmin)/max(pr(:)));
    zr = (pr == 0);
    Pdr(zr) = -Inf;
    axr = nexttile(tl);
    him = imagesc(axr, 1:r.M, 1:r.N, Pdr);
    set(axr,'YDir','normal');
    caxis(axr,[-60 0]);
    colormap(axr,parula(256));
    set(him,'AlphaData',double(~zr));
    set(axr,'Color',[0.93 0.93 0.93]);
    xlabel(axr,'delay column index','FontSize',10);
    ylabel(axr,'Doppler row index (k = r - 33)','FontSize',10);
    set(axr,'FontSize',10,'LineWidth',1,'XLim',[0.5 r.M+0.5],'YLim',[0.5 r.N+0.5]);
    hcb2 = colorbar(axr);
    set(get(hcb2,'Title'),'String','dB');
    title(axr, sprintf('%d) rows %d, cols %d, cells %d, RMS DS %.2f ns', ...
        i, r.S.n_rows_nz, r.S.n_cols_nz, r.S.n_cells_exp, r.rms_ds_ns), 'FontSize',9);
    text(0.02, 0.97, caps{i}, 'Units','normalized','FontSize',7,'Interpreter','none', ...
        'VerticalAlignment','top','HorizontalAlignment','left','BackgroundColor',[1 1 1]);
end
axn = nexttile(tl);
axis(axn,'off');
text(0.02,0.92, { ...
    'WHAT THE PANELS SHOW', ...
    '', ...
    '1) the previous round exactly: its delay', '   scaling tau_model x DS; it is numerically', '   identical to (7.7-1), because the', '   normalised delays of Table 7.7.2-3 have a', '   power-weighted RMS of 0.999995822;', ...
    '2) the same channel written as (7.7-1):', '   tau = tau_model x DS/RMS(tau_model);', ...
    '3) the specification as it stands: the', '   intra-cluster delay spread of (7.5-26)', '   applies to the TWO STRONGEST clusters only;', ...
    '4) the joint delay-angle model of 7.6.2.2', '   with a sensitivity reference c_DS;', ...
    '5) the MAIN case: the same model with the', '   standard UMa NLOS value at 20 GHz;', ...
    '', ...
    'the panels differ in the MODEL, in the c_DS', 'and in the delay scaling: they are NOT samples', 'of one scenario.', ...
    '', ...
    'the intra-cluster DELAY spread is far below', 'the delay cell at EVERY candidate grid (see', 'feasibility.csv): the limit is the c_DS, not', 'the resolution.  The intra-cluster DOPPLER spread', 'is 3.4 cells and IS resolved.'}, ...
    'Units','normalized','FontSize',8,'Interpreter','none','VerticalAlignment','top','HorizontalAlignment','left');
sgtitle(tl, { ...
    'B+ cluster model against the previous round and against the specification as it stands', ...
    'the exact zeros are light grey; no smoothing, no interpolation, no background fill; every panel has its own model and parameters'}, ...
    'FontSize',11);
pngC = fullfile(fig_dir,'channel_heatmap_Bplus_comparison.png');
pdfC = fullfile(fig_dir,'channel_heatmap_Bplus_comparison.pdf');
figC = fullfile(fig_dir,'channel_heatmap_Bplus_comparison.fig');
exportgraphics(f,pngC,'Resolution',300);
exportgraphics(f,pdfC,'ContentType','vector');
savefig(f,figC);
close(f);

F = struct();
F.main = struct('Pdb',Pdb,'alpha',alpha,'is_zero',is_zero,'pmax',pmax, ...
    'png',png,'pdf',pdf,'fig',fig);
F.comparison = struct('png',pngC,'pdf',pdfC,'fig',figC);
end
