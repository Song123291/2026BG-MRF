function ax = dd_heat_panel(P, lvec, kvec, ttl)
% DD_HEAT_PANEL  Draw one delay-Doppler power panel on the current tile.
%
% P      full power matrix, rows = signed Doppler k = -32..31, cols = l = 0..127
% lvec   delay bins to show
% kvec   signed Doppler bins to show
% Exact zeros are made transparent through AlphaData, so they show the light
% grey axes background.
% Nonzero cells below -60 dB are kept and clipped to the colour-scale floor.
% No smoothing, no interpolation, no filling of empty cells.

rows = kvec - (-32) + 1;
cols = lvec + 1;
Pw = P(rows, cols);
nz = Pw > 0;
C = zeros(size(Pw));
C(nz) = max(10*log10(Pw(nz)), -60);
ax = gca;
h=imagesc(lvec, kvec, C);
set(h,'AlphaData',double(nz),'Interpolation','nearest');
axis(ax,'xy');
set(ax,'Color',[0.86 0.86 0.86],'FontSize',8,'Box','on','TickDir','out');
xlabel(ax,'Delay bin l');
ylabel(ax,'Signed Doppler bin k');
caxis(ax,[-60 0]);
title(ax,ttl,'FontSize',8,'FontWeight','normal','Interpreter','none');
end
