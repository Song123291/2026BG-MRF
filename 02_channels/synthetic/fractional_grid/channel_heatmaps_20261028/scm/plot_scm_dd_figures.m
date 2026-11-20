function figs = plot_scm_dd_figures(res, outdir, tag)
% PLOT_SCM_DD_FIGURES  Extra DD heat-map figures for the 3GPP cluster model.
%
% Same conventions as the six integer-grid figures of this directory:
%   10log10(|H|^2), common [-60,0] dB scale, exact zeros light grey,
%   no smoothing, no interpolation, no filling of empty cells.
%
% RES is the struct returned by build_scm_dd_channel:
%   RES.P      : 64x128 aggregate power, rows = signed k = -32..31, cols = l
%   RES.Pelem  : cell array of per-element power maps (same layout)
%   RES.elems  : labels of the per-element maps
%
% Produces
%   <tag>_full_and_local.png     aggregate map, full grid + local window
%   <tag>_spacevariant.png       per-array-element maps + the aggregate
%
% ZERO estimator calls.

N=64; M=128;
llab=0:127; klab=-32:31;
lloc=0:63;  kloc=-10:10;
zero_note='light grey = exact zero (no ray in that cell); nonzero cells below -60 dB are kept at the scale floor';

% ---- aggregate: full grid + local window ---------------------------------
f=figure('Visible','off','Color','w','Position',[30 30 1600 760], ...
    'Name',[tag ' aggregate'],'NumberTitle','off');
t=tiledlayout(f,1,2,'TileSpacing','compact','Padding','compact');
nexttile(t);
axL=dd_heat_panel(res.P,llab,klab,{'full grid: l = 0:127, k = -32:31', ...
    res.title_line1, res.title_line2});
nexttile(t);
axL=dd_heat_panel(res.P,lloc,kloc,{'local view: l = 0:63, k = -10:10', ...
    res.title_line1, res.title_line2});
cb=colorbar(axL); cb.Layout.Tile='east';
cb.Label.String='10 log10 |H|^2 (dB)';
sgtitle(t,{sprintf('%s | 10log10(|H|^2), common [-60,0] dB, unit total energy',tag), ...
    'light grey = exact zero (no ray in that cell) | NOT the full standard model, see README section 9'}, ...
    'FontSize',9,'Interpreter','none');
exportgraphics(f,fullfile(outdir,sprintf('%s_full_and_local.png',tag)),'Resolution',170);
close(f);

% ---- space variant across the antenna array -------------------------------
ne=numel(res.Pelem);
if ne>1
    ncol=min(ne,3); nrow=ceil((ne+1)/ncol);
    f=figure('Visible','off','Color','w','Position',[30 30 1800 900], ...
        'Name',[tag ' space variant'],'NumberTitle','off');
    t=tiledlayout(f,nrow,ncol,'TileSpacing','compact','Padding','compact');
    for j=1:ne
        nexttile(t);
        axL=dd_heat_panel(res.Pelem{j},lloc,kloc, ...
            {sprintf('%s (array element)',res.elems{j}),res.title_line2, ...
             sprintf('nonzero %d cells | above -40 dB: %d cells', ...
                 nnz(res.Pelem{j}>0),nnz(res.Pelem{j}>1e-4))});
    end
    nexttile(t);
    axL=dd_heat_panel(res.P,lloc,kloc,{'sum over the array elements (aggregate)', ...
        res.title_line2, sprintf('nonzero %d cells | above -40 dB: %d cells', ...
            nnz(res.P>0),nnz(res.P>1e-4))});
    cb=colorbar(axL); cb.Layout.Tile='east';
    cb.Label.String='10 log10 |H|^2 (dB)';
    sgtitle(t,sprintf(['SPACE VARIANT ACROSS THE ANTENNA ARRAY | %s | %s | ' ...
        'same absolute scale [-60,0] dB for every element'],res.title_line1,zero_note), ...
        'FontSize',10,'Interpreter','none');
    exportgraphics(f,fullfile(outdir,sprintf('%s_spacevariant.png',tag)),'Resolution',170);
    close(f);
end
figs=true;
end
