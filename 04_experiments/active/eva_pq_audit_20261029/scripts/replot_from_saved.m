function replot_from_saved(dstRoot)
% REPLOT_FROM_SAVED -- regenerate the diagnostic figure from the SAVED data.
%
% This entry point NEVER runs a solver: it reads
%     <dstRoot>/plot_data_diagnostic.mat   (the curves, the CI and the summary)
%     <dstRoot>/per_sample_diagnostic.csv (the per-sample table)
% and rewrites the PNG / PDF / FIG.  Use it to change the styling, to add the
% auxiliary-convention figure, or to regenerate after a data update.
%
%   matlab -batch "addpath('<audit>/scripts'); replot_from_saved('<dstRoot>')"
%
% 2026-10-30
if nargin < 1 || isempty(dstRoot)
    dstRoot = '<WORKTREE>/eva_pq_plot_delivery_20261030';
end
srcRoot = '<WORKTREE>/eva_pq_audit_20261029';
S = load(fullfile(dstRoot, 'plot_data_diagnostic.mat'));
pd = S.plotData;

nMin = min(pd.n_channels_per_point(:));
nMax = max(pd.n_channels_per_point(:));
partial = ~pd.complete_20;
if partial
    ttl = sprintf(['物理EVA五算法诊断比较——固定预算快照，收敛验收未通过' ...
        '\n（部分结果：各 SNR 点的实际信道数见图注，未满 20 个）']);
else
    ttl = '物理EVA五算法诊断比较——固定预算快照，收敛验收未通过';
end
[fig, ax] = make_figure(pd, ttl, nMin, nMax, partial);
exportgraphics(fig, fullfile(dstRoot, 'nmse_vs_snr_diagnostic.png'), 'Resolution', 200);
exportgraphics(fig, fullfile(dstRoot, 'nmse_vs_snr_diagnostic.pdf'), 'ContentType','vector');
savefig(fig, fullfile(dstRoot, 'nmse_vs_snr_diagnostic.fig'));
fprintf('replotted from the saved data in %s (no solver was run)\n', dstRoot);

% ------------------------------------------------------------------ the
% auxiliary-convention figure (the per-channel dB mean), same convention
aux = pd.aux_mean_db;
snrs = pd.snr_dB; arms = pd.arms;
cols = [0.1647 0.4706 0.8392; 0.9216 0.4078 0.2039; 0.1059 0.6863 0.4784; ...
        0.9294 0.6314 0.0000; 0.9098 0.4824 0.6431];
mk = {'o','s','^','d','v'}; ls = {'-','--','-.',':','-'};
ink1 = [0.043 0.043 0.043]; ink2 = [0.322 0.318 0.306]; gridc = [0.90 0.90 0.88];
fig2 = figure('Color','w','Position',[100 100 1200 800]);
ax2 = axes('Parent',fig2,'Position',[0.095 0.235 0.875 0.635]);
hold(ax2,'on');
for ai = 1:numel(arms)
    plot(ax2, snrs, aux(:,ai), '-', 'Color', cols(ai,:), 'LineWidth', 2, ...
         'Marker', mk{ai}, 'MarkerSize', 7, 'MarkerFaceColor', cols(ai,:), ...
         'MarkerEdgeColor','w', 'LineStyle', ls{ai}, 'DisplayName', arms{ai});
end
grid(ax2,'on'); ax2.GridLineStyle='-'; ax2.GridColor=gridc; ax2.GridAlpha=1;
ax2.Box='off'; ax2.XColor=ink2; ax2.YColor=ink2;
ax2.FontName='Helvetica'; ax2.FontSize=11; ax2.TickDir='out'; ax2.LineWidth=0.75;
xlabel(ax2, 'Pilot-symbol-energy referenced SNR  (dB)', 'Color', ink1, 'FontSize', 12);
ylabel(ax2, 'NMSE  (dB)', 'Color', ink1, 'FontSize', 12);
if partial
    auxTitle = sprintf(['物理EVA五算法诊断比较——辅助口径（逐通道 dB 均值），固定预算快照，收敛验收未通过' ...
        '\n（部分结果：各 SNR 点的实际信道数见图注，未满 20 个）']);
else
    auxTitle = sprintf(['物理EVA五算法诊断比较——辅助口径（逐信道 dB 均值），固定预算快照，收敛验收未通过' ...
        '\n（%d 个信道 × %d 个 SNR 点，完整）'], nMax, numel(snrs));
end
title(ax2, auxTitle, 'Color', ink1, 'FontSize', 12.5, 'FontWeight','normal');
lg = legend(ax2, 'Location','southoutside', 'Orientation','horizontal');
set(lg, 'Color','none','EdgeColor','none','TextColor',ink2,'FontSize',10,'Box','off', ...
    'Interpreter','none');
xlim(ax2, [min(snrs) max(snrs)]);
parts = {};
for si = 1:numel(snrs)
    parts{end+1} = sprintf('%g dB:%d', snrs(si), pd.n_channels_per_point(si,1));
end
if partial
    capA1 = ['Budget: the frozen T_{max,outer}=30 outer iterations; the FINAL iteration is used (no iteration is cherry-picked).'];
    capA2 = sprintf('Channels per SNR point (of 20): %s.  Points with no sample stay as gaps.', strjoin(parts,'  '));
else
    capA1 = ['Budget: the frozen T_{max,outer}=30 outer iterations; the FINAL iteration is used (no iteration is cherry-picked).'];
    capA2 = sprintf('Channels per SNR point: %d (complete).', nMax);
end
text(ax2, 0.0, -0.215, { ...
    capA1, capA2, ...
    'Statistic: the per-channel dB mean (the auxiliary convention); the main curve in the other figure averages the LINEAR NMSE first.', ...
    'The convergence acceptance (C1-C5) failed for every arm: fixed-budget diagnostic snapshot, NOT a formal comparison.'}, ...
    'Units','normalized','FontSize',8.5,'Color',ink2,'VerticalAlignment','top', ...
    'HorizontalAlignment','left','Interpreter','tex');
set(fig2, 'PaperUnits','inches','PaperPosition',[0 0 8.6 5.9], 'PaperPositionMode','manual');
exportgraphics(fig2, fullfile(dstRoot,'nmse_vs_snr_diagnostic_aux.png'), 'Resolution', 200);
exportgraphics(fig2, fullfile(dstRoot,'nmse_vs_snr_diagnostic_aux.pdf'), 'ContentType','vector');
savefig(fig2, fullfile(dstRoot,'nmse_vs_snr_diagnostic_aux.fig'));
fprintf('auxiliary figure written\n');
end

% =======================================================================
function [fig, ax] = make_figure(pd, ttl, nMin, nMax, partial)
cols = [0.1647 0.4706 0.8392; 0.9216 0.4078 0.2039; 0.1059 0.6863 0.4784; ...
        0.9294 0.6314 0.0000; 0.9098 0.4824 0.6431];
mk = {'o','s','^','d','v'}; ls = {'-','--','-.',':','-'};
ink1 = [0.043 0.043 0.043]; ink2 = [0.322 0.318 0.306]; gridc = [0.90 0.90 0.88];
snrs = pd.snr_dB; arms = pd.arms;
fig = figure('Color','w','Position',[100 100 1200 800]);
ax = axes('Parent',fig,'Position',[0.095 0.235 0.875 0.635]);
hold(ax,'on');
for ai = 1:numel(arms)
    v = pd.ci_lo_db(:,ai); w = pd.ci_hi_db(:,ai);
    ok = isfinite(v) & isfinite(w);
    if ~any(ok), continue; end
    idx = find(ok);
    brk = [0, find(diff(idx) > 1), numel(idx)];
    for b = 1:numel(brk)-1
        seg = idx(brk(b)+1:brk(b+1));
        fill(ax, [snrs(seg) fliplr(snrs(seg))], [v(seg); flipud(w(seg))], ...
             cols(ai,:), 'FaceAlpha', 0.10, 'EdgeColor','none', 'HandleVisibility','off');
    end
end
for ai = 1:numel(arms)
    plot(ax, snrs, pd.curve_db(:,ai), '-', 'Color', cols(ai,:), 'LineWidth', 2, ...
         'Marker', mk{ai}, 'MarkerSize', 7, 'MarkerFaceColor', cols(ai,:), ...
         'MarkerEdgeColor','w', 'LineStyle', ls{ai}, 'DisplayName', arms{ai});
end
grid(ax,'on'); ax.GridLineStyle='-'; ax.GridColor=gridc; ax.GridAlpha=1;
ax.Box='off'; ax.XColor=ink2; ax.YColor=ink2;
ax.FontName='Helvetica'; ax.FontSize=11; ax.TickDir='out'; ax.LineWidth=0.75;
xlabel(ax, 'Pilot-symbol-energy referenced SNR  (dB)', 'Color', ink1, 'FontSize', 12);
ylabel(ax, 'NMSE  (dB)', 'Color', ink1, 'FontSize', 12);
title(ax, ttl, 'Color', ink1, 'FontSize', 12.5, 'FontWeight','normal');
lg = legend(ax, 'Location','southoutside', 'Orientation','horizontal');
set(lg, 'Color','none','EdgeColor','none','TextColor',ink2,'FontSize',10,'Box','off', ...
    'Interpreter','none');
xlim(ax, [min(snrs) max(snrs)]);
nPer = pd.n_channels_per_point(:,1);
parts = {};
for si = 1:numel(snrs)
    parts{end+1} = sprintf('%g dB:%d', snrs(si), nPer(si));
end
if partial
    cap1 = ['Budget: the frozen T_{max,outer}=30 outer iterations; the FINAL iteration is used ' ...
        '(no iteration is cherry-picked, no sample is deleted, no smoothing, no monotonicity forcing).  P = 256 < Q = 425.'];
    cap2 = sprintf(['Channels per SNR point (of 20): %s.  Points with no sample stay as gaps.'], strjoin(parts,'  '));
else
    cap1 = ['Budget: the frozen T_{max,outer}=30 outer iterations; the FINAL iteration is used ' ...
        '(no iteration is cherry-picked, no sample is deleted, no smoothing, no monotonicity forcing).  P = 256 < Q = 425.'];
    cap2 = sprintf(['Channels per SNR point: %d (complete).'], nMax);
end
cap3 = ['Statistic: the LINEAR NMSE is averaged over the channels first, then 10log10; the shaded band is the'];
cap4 = ['per-channel bootstrap 95\% interval (2000 resamples of the channels).  The measured received SNR is'];
cap5 = ['stored separately (not used on the x axis).  The convergence acceptance (C1-C5) failed for every arm,'];
cap6 = ['so this is a fixed-budget diagnostic snapshot, NOT a formal, converged or 100-channel comparison.'];
text(ax, 0.0, -0.215, {cap1, cap2, cap3, cap4, cap5, cap6}, 'Units','normalized', ...
     'FontSize', 8.5, 'Color', ink2, 'VerticalAlignment','top', ...
     'HorizontalAlignment','left', 'Interpreter','tex');
set(fig, 'PaperUnits','inches','PaperPosition',[0 0 8.6 5.9], 'PaperPositionMode','manual');
end
