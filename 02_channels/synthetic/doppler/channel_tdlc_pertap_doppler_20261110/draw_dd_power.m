function ax = draw_dd_power(P, ttl, caxis_lo)
% DRAW_DD_POWER  Draw one COMPLETE 64x128 delay-Doppler power panel.
%
% P          64x128 non-negative power matrix in the CENTRED Doppler layout
%            (row r <-> signed Doppler bin k = r-33, column x <-> l = x-1).
% ttl        title (3-line cell array or string).
% caxis_lo  lower end of the colour scale in dB (the upper end is 0 dB).
%
% The WHOLE matrix is drawn: x = 1..128 (delay cell), y = 1..64 (Doppler
% row).  Nothing is cropped, nothing is magnified, no small window is passed
% off as the full grid.
%
% Exact zeros are made transparent so they show the light grey axes
% background (a structural gap, not a weak cell).  Nonzero cells keep their
% TRUE dB value: only the colour scale floors the weak ones, the data is
% never altered.  No smoothing, no interpolation, no filling.

if nargin < 3, caxis_lo = -60; end
A = P;
nz = A > 0;
D = -200*ones(size(A));            % sentinel for exact zeros (hidden below)
D(nz) = 10*log10(A(nz));
ax = gca;
h = imagesc(1:size(A,2), 1:size(A,1), D);
set(h,'AlphaData',double(nz),'Interpolation','nearest');
axis(ax,'ij');
set(ax,'Color',[0.86 0.86 0.86],'FontSize',9,'Box','on','TickDir','out');
xlim(ax,[1 size(A,2)]);
ylim(ax,[1 size(A,1)]);
set(ax,'XTick',1:16:128,'YTick',1:8:64);
xlabel(ax,'Delay cell   1..128    (l = x-1)');
ylabel(ax,'Doppler row   1..64    (k = y-33)');
caxis(ax,[caxis_lo 0]);
title(ax,ttl,'FontSize',9,'FontWeight','normal','Interpreter','none');
end
