function ep5_make_figures()
% EP5_MAKE_FIGURES -- the deliverable figures of the formal comparison.
%
%   Figure 1 (main curve) : mean of the LINEAR NMSE over the 100 test
%       channels, then 10log10, with a per-channel bootstrap 95% band.
%   Figure 2 (auxiliary)   : the per-channel dB mean (the second reporting
%       convention required by the task).
%
%   Design rules followed: one y-axis per figure, five categorical hues in
%   the fixed slot order, thin marks, a legend always present, solid hairline
%   recessive grid, CI bands as a 10% wash, identity carried by the marker
%   shape and the line style as well as by the colour.
%
% 2026-10-29
here = fileparts(mfilename('fullpath'));
root = fileparts(here);
addpath(fullfile(root, 'src'));

resdir = fullfile(root, 'results');
figdir = fullfile(root, 'figures');
if ~isfolder(figdir), mkdir(figdir); end

S = load(fullfile(resdir, 'formal_results.mat'));
out = S.out;
snrs = out.snr;
arms = out.arms;

% the categorical palette (light mode slots 1..5, fixed order)
cols = [0.1647 0.4706 0.8392;    % 1 blue    #2a78d6
        0.9216 0.4078 0.2039;    % 2 orange  #eb6834
        0.1059 0.6863 0.4784;    % 3 aqua    #1baf7a
        0.9294 0.6314 0.0000;    % 4 yellow  #eda100
        0.9098 0.4824 0.6431];   % 5 magenta #e87ba4
mk   = {'o','s','^','d','v'};
ls   = {'-','--','-.',':','-'};

ink1 = [0.043 0.043 0.043];       % text primary
ink2 = [0.322 0.318 0.306];       % text secondary
gridc = [0.90 0.90 0.88];         % one step off the surface

curve = out.curve;                 % snr x arm, main 口径 (dB)
if isfield(out,'n_channels'), nChan = out.n_channels; else, nChan = 100; end
aux   = out.aux;                   % snr x arm, auxiliary 口径 (dB)
ci    = out.ci;                    % snr x arm x 2

% ---------------------------------------------------------------- figure 1
f1 = figure('Color','w','Position',[100 100 1000 620]);
ax1 = axes('Parent',f1,'Position',[0.085 0.175 0.885 0.755]);
hold(ax1,'on');
for ai = 1:numel(arms)
    fill(ax1, [snrs fliplr(snrs)], [ci(:,ai,1); flipud(ci(:,ai,2))], cols(ai,:), ...
         'FaceAlpha', 0.10, 'EdgeColor','none', 'HandleVisibility','off');
end
for ai = 1:numel(arms)
    plot(ax1, snrs, curve(:,ai), '-', 'Color', cols(ai,:), 'LineWidth', 2, ...
         'Marker', mk{ai}, 'MarkerSize', 7, 'MarkerFaceColor', cols(ai,:), ...
         'MarkerEdgeColor','w', 'LineStyle', ls{ai}, ...
         'DisplayName', arms{ai});
end
grid(ax1,'on'); ax1.GridLineStyle = '-'; ax1.GridColor = gridc; ax1.GridAlpha = 1;
ax1.Box = 'off';
ax1.XColor = ink2; ax1.YColor = ink2;
ax1.FontName = 'Helvetica'; ax1.FontSize = 11; ax1.TickDir = 'out';
ax1.LineWidth = 0.75;
xlabel(ax1, 'Pilot-referenced SNR  (dB)', 'Color', ink1, 'FontSize', 12);
ylabel(ax1, 'NMSE  (dB)', 'Color', ink1, 'FontSize', 12);
title(ax1, sprintf('Physical EVA channel, P = 256 < Q = 425, %d diagnostic channels', nChan), ...
      'Color', ink1, 'FontSize', 12.5, 'FontWeight','normal');
lg = legend(ax1, 'Location','southoutside', 'Orientation','horizontal'); set(lg, ...
     'Color','none', 'EdgeColor','none', 'TextColor', ink2, 'FontSize', 10, ...
     'Box','off', 'Interpreter','none');
xlim(ax1, [min(snrs) max(snrs)]);
set(f1, 'PaperUnits','inches','PaperPosition',[0 0 7.4 4.6], ...
        'PaperPositionMode','manual');
exportgraphics(f1, fullfile(figdir,'nmse_vs_snr_main.png'), 'Resolution', 200);
exportgraphics(f1, fullfile(figdir,'nmse_vs_snr_main.pdf'), 'ContentType','vector');
savefig(f1, fullfile(figdir,'nmse_vs_snr_main.fig'));

% ---------------------------------------------------------------- figure 2
f2 = figure('Color','w','Position',[100 100 1000 620]);
ax2 = axes('Parent',f2,'Position',[0.085 0.175 0.885 0.755]);
hold(ax2,'on');
for ai = 1:numel(arms)
    plot(ax2, snrs, aux(:,ai), '-', 'Color', cols(ai,:), 'LineWidth', 2, ...
         'Marker', mk{ai}, 'MarkerSize', 7, 'MarkerFaceColor', cols(ai,:), ...
         'MarkerEdgeColor','w', 'LineStyle', ls{ai}, ...
         'DisplayName', arms{ai});
end
grid(ax2,'on'); ax2.GridLineStyle = '-'; ax2.GridColor = gridc; ax2.GridAlpha = 1;
ax2.Box = 'off';
ax2.XColor = ink2; ax2.YColor = ink2;
ax2.FontName = 'Helvetica'; ax2.FontSize = 11; ax2.TickDir = 'out';
ax2.LineWidth = 0.75;
xlabel(ax2, 'Pilot-referenced SNR  (dB)', 'Color', ink1, 'FontSize', 12);
ylabel(ax2, 'NMSE  (dB)', 'Color', ink1, 'FontSize', 12);
title(ax2, sprintf('Auxiliary convention: per-channel dB mean (same %d channels)', nChan), ...
      'Color', ink1, 'FontSize', 12.5, 'FontWeight','normal');
lg = legend(ax2, 'Location','southoutside', 'Orientation','horizontal'); set(lg, ...
     'Color','none', 'EdgeColor','none', 'TextColor', ink2, 'FontSize', 10, ...
     'Box','off', 'Interpreter','none');
xlim(ax2, [min(snrs) max(snrs)]);
set(f2, 'PaperUnits','inches','PaperPosition',[0 0 7.4 4.6], ...
        'PaperPositionMode','manual');
exportgraphics(f2, fullfile(figdir,'nmse_vs_snr_aux.png'), 'Resolution', 200);
exportgraphics(f2, fullfile(figdir,'nmse_vs_snr_aux.pdf'), 'ContentType','vector');
savefig(f2, fullfile(figdir,'nmse_vs_snr_aux.fig'));

% also dump the plotted numbers as a table view (the relief rule: the data
% are available as text, not only as colour)
fid = fopen(fullfile(resdir, 'figure_data.csv'), 'w');
fprintf(fid, 'snr_db,arm,main_nmse_db,ci_lo_db,ci_hi_db,aux_nmse_db\n');
for si = 1:numel(snrs)
    for ai = 1:numel(arms)
        fprintf(fid, '%g,%s,%g,%g,%g,%g\n', snrs(si), arms{ai}, curve(si,ai), ...
            ci(si,ai,1), ci(si,ai,2), aux(si,ai));
    end
end
fclose(fid);

fprintf('figures written to %s\n', figdir);
disp(table(snrs(:), curve(:,1), curve(:,2), curve(:,3), curve(:,4), curve(:,5), ...
    'VariableNames', {'snr_dB','GMD_GAMP_SBL','UAMP_PC_SBL','UAMP_HB_VBI', ...
    'UAMP_NIG_SBL','BG_ANISO_MRF'}));
end
