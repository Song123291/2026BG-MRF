function F = tb_figure(C, H_native, out_dir)
% TB_FIGURE  THE FULL-GRID INTEGER DD CHANNEL HEAT MAP.
%
% IDENTITY: channel_tdlc_B_final_20261111
%
% THE FIGURE SHOWS THE REALISED COMPLEX CHANNEL, NOT THE EXPECTED POWER:
%     |H[k,l]|^2  of the single realisation with the fixed seeds.
%
% THE FULL 64 x 128 GRID IS SHOWN:
%   x = the delay column index 1..128,  y = the Doppler row index 1..64;
%   ONLY THE DOPPLER AXIS IS SHIFTED (the centred map is fftshift of the
%   native one along the rows), and the centred row r carries the signed
%   Doppler bin k = r - N/2 - 1 = r - 33;
%   the y axis points UP, there is NO transpose, NO cropping and NO
%   rescaling of the data.
%
% THE COLOUR SCALE IS THE RELATIVE POWER IN dB, 10*log10(|H|^2/max|H|^2),
% ON THE FIXED RANGE [-60, 0].  THE EXACT ZEROS ARE SHOWN LIGHT GREY (they
% are made transparent so that the light grey background shows through);
% THE DATA THEMSELVES ARE NOT TOUCHED, the weak NON-ZERO values keep their
% true value and are only clipped by the display floor.  THERE IS NO
% SMOOTHING, NO INTERPOLATION, NO ZERO FILLING AND NO ALPHA DATA THAT
% FAKES AN IRREGULAR SUPPORT.

if nargin<3 || isempty(out_dir), out_dir = C.fig_dir; end
if exist(out_dir,'dir')~=7, mkdir(out_dir); end
N = C.N;  M = C.M;

Hc = fftshift(H_native,1);                 % ONLY the Doppler axis is shifted
p2 = abs(Hc).^2;
pmax = max(p2(:));
assert(pmax>0,'TB:FIG:EMPTY','the realisation is empty');
Pdb = 10*log10(max(p2,realmin)/pmax);
is_zero = (p2 == 0);
% the exact zeros carry -Inf; they are made transparent instead
Pdb(is_zero) = -Inf;
alpha = double(~is_zero);

f = figure('Visible','off','Color',[0.93 0.93 0.93],'Position',[80 80 1500 760]);
ax = axes('Parent',f,'Position',[0.068 0.145 0.845 0.735]);
set(ax,'Color',[0.93 0.93 0.93]);
himg = imagesc(ax, 1:M, 1:N, Pdb);
set(ax,'YDir','normal');
caxis(ax,[-60 0]);
colormap(ax,parula(256));
hcb = colorbar(ax,'Position',[0.928 0.145 0.016 0.735]);
set(get(hcb,'Title'),'String','|H|^2 (dB rel. peak)');
set(himg,'AlphaData',alpha);
set(ax,'Color',[0.93 0.93 0.93]);
xlabel(ax,'delay column index  (l = 1..128)','FontSize',13);
ylabel(ax,'Doppler row index  (signed,  k = r - 33)','FontSize',13);
set(ax,'FontSize',12,'LineWidth',1,'XLim',[0.5 M+0.5],'YLim',[0.5 N+0.5]);
title(ax,'TDL-C-based angle-aware integer DD channel','FontSize',14);
text(0.068, 0.012, { ...
    'TDL-C power delay profile (TR 38.901 Table 7.7.2-3, DS = 1000 ns) | CDL-C cluster angles (Table 7.7.1-3) | 20 rays per cluster (Table 7.5-3) | fd = 1875 Hz | integer DD approximation', ...
    'the realised |H|^2 of one realisation; the exact zeros are light grey; no smoothing, no interpolation, no zero filling'}, ...
    'Units','normalized','FontSize',8,'Interpreter','none', ...
    'VerticalAlignment','bottom','HorizontalAlignment','left');

png = fullfile(out_dir,'channel_heatmap.png');
pdf = fullfile(out_dir,'channel_heatmap.pdf');
fig = fullfile(out_dir,'channel_heatmap.fig');
exportgraphics(f,png,'Resolution',300);
exportgraphics(f,pdf,'ContentType','vector');
savefig(f,fig);
close(f);

% the data that the figure was drawn from, so that the check can compare
% the figure with the saved channel CELL BY CELL
F = struct('Pdb',Pdb,'alpha',alpha,'is_zero',is_zero, ...
    'pmax',pmax,'png',png,'pdf',pdf,'fig',fig, ...
    'x_range',[1 M],'y_range',[1 N],'clim',[-60 0],'cmap','parula');
end
