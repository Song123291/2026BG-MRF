function ax = draw_dd_power(P, ttl, caxis_lo, klo, khi)
% DRAW_DD_POWER  DRAW ONE COMPLETE delay-Doppler POWER PANEL.
%
% P          N x M power matrix in the CENTRED row order: row r carries the
%            signed Doppler bin k = r - N/2 - 1, column x carries the delay
%            cell l = x-1.
% ttl        title (cell array of strings).
% caxis_lo  lower end of the colour scale in dB (the upper end is 0 dB).
% klo,khi   the signed Doppler bins to label on the y axis (the axis itself
%            stays the row index 1..N).
%
% THE WHOLE MATRIX IS DRAWN: x = 1..M, y = 1..N.  Nothing is cropped and no
% small window is passed off as the full grid.
%
% Exact zeros are made transparent so they show the light grey axes
% background (a structural gap, not a weak cell).  Nonzero cells keep their
% TRUE dB value; only the colour scale floors the weak ones, the data is
% never altered.  No smoothing, no interpolation, no filling.

if nargin < 3 || isempty(caxis_lo), caxis_lo = -60; end
[N,M] = size(P);
A = P;
nz = A > 0;
D = -200*ones(size(A));          % sentinel for the exact zeros (hidden below)
D(nz) = 10*log10(A(nz));
ax = gca;
h = imagesc(1:M, 1:N, D);
set(h,'AlphaData',double(nz),'Interpolation','nearest');
axis(ax,'ij');
set(ax,'Color',[0.86 0.86 0.86],'FontSize',9,'Box','on','TickDir','out');
xlim(ax,[1 M]);
ylim(ax,[1 N]);
if M >= 128
    set(ax,'XTick',1:16:M);
else
    set(ax,'XTick',1:16:M);
end
set(ax,'YTick',1:max(1,round(N/8)):N);
xlabel(ax,sprintf('Delay cell   1..%d    (l = x-1)',M));
ylabel(ax,sprintf('Doppler row   1..%d    (k = y-%d)',N,N/2+1));
caxis(ax,[caxis_lo 0]);
title(ax,ttl,'FontSize',9,'FontWeight','normal','Interpreter','none');
if nargin >= 5 && ~isempty(klo)
    % mark the signed Doppler bins of interest on the y axis
    hold(ax,'on');
    plot(ax,[0 M+1],[klo klo],'w--','LineWidth',1.0);
    plot(ax,[0 M+1],[khi khi],'w--','LineWidth',1.0);
    hold(ax,'off');
end
end
