function figs = plot_scm_spacevariant(Ps, labels, outdir, tag, title1, title2)
% PLOT_SCM_SPACEVARIANT  Space-variation figure: the DD map at several
% positions of the same realisation, on the common local axes.
%
% Same colour conventions as the rest of this directory: 10log10(|H|^2),
% common [-60,0] dB scale, exact zeros light grey, no smoothing, no
% interpolation, no filling.

lloc=0:63; kloc=-10:10;
n=numel(Ps);
ncol=3; nrow=ceil(n/ncol);
f=figure('Visible','off','Color','w','Position',[30 30 1700 900], ...
    'Name',[tag ' space variant'],'NumberTitle','off');
t=tiledlayout(f,nrow,ncol,'TileSpacing','compact','Padding','compact');
for i=1:n
    nexttile(t);
    axL=dd_heat_panel(Ps{i},lloc,kloc,{labels{i}, ...
        sprintf('nonzero %d cells | above -40 dB: %d cells', ...
            nnz(Ps{i}>0),nnz(Ps{i}>1e-4))});
end
cb=colorbar(axL); cb.Layout.Tile='east';
cb.Label.String='10 log10 |H|^2 (dB)';
sgtitle(t,{sprintf('%s | %s',tag,title1), ...
    sprintf('%s | light grey = exact zero | NOT the full standard model, see README section 9',title2)}, ...
    'FontSize',9,'Interpreter','none');
exportgraphics(f,fullfile(outdir,sprintf('%s_spacevariant.png',tag)),'Resolution',170);
close(f);
figs=true;
end
