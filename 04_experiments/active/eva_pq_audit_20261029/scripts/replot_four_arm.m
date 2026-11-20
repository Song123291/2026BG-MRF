function replot_four_arm(dstRoot)
% REPLOT_FOUR_ARM -- regenerate the four-arm figure from the SAVED data.
%
% This entry point NEVER runs a solver: it reads
%   <dstRoot>/plot_data_four_arm.mat   (the curves, the CI, the summary)
% and rewrites the PNG / PDF / FIG.  The four arms are GMD-GAMP-SBL,
% UAMP-PC-SBL, UAMP-HB-VBI and UAMP-NIG-SBL; BG+anisotropic MRF is not in
% this figure (it remains in the five-arm delivery and in the source data).
%
%   matlab -batch "addpath('<audit>/scripts'); replot_four_arm('<dstRoot>')"
%
% 2026-10-30
if nargin < 1 || isempty(dstRoot)
    dstRoot = '<WORKTREE>/eva_pq_four_arm_audit_20261030';
end
S = load(fullfile(dstRoot,'plot_data_four_arm.mat'));
pd = S.pd;
cols = [0.1647 0.4706 0.8392; 0.9216 0.4078 0.2039; 0.1059 0.6863 0.4784; ...
        0.9294 0.6314 0.0000];
mk = {'o','s','^','d'}; ls = {'-','--','-.',':'};
ink1 = [0.043 0.043 0.043]; ink2 = [0.322 0.318 0.306]; gridc = [0.90 0.90 0.88];
snrs = pd.snr_dB; arms = pd.arms;
fig = figure('Color','w','Position',[100 100 1200 800]);
ax = axes('Parent',fig,'Position',[0.095 0.235 0.875 0.635]);
hold(ax,'on');
for ai = 1:numel(arms)
    v = pd.ci_lo_db(:,ai); w = pd.ci_hi_db(:,ai);
    ok = isfinite(v) & isfinite(w);
    if ~any(ok), continue; end
    idx = find(ok); brk = [0, find(diff(idx)>1), numel(idx)];
    for b = 1:numel(brk)-1
        seg = idx(brk(b)+1:brk(b+1));
        fill(ax, [snrs(seg) fliplr(snrs(seg))], [v(seg); flipud(w(seg))], cols(ai,:), ...
             'FaceAlpha', 0.10, 'EdgeColor','none', 'HandleVisibility','off');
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
title(ax, sprintf(['物理EVA四算法诊断比较——固定预算快照，收敛验收未通过' ...
    '\n（%d 个信道 × %d 个 SNR 点，完整；BG+各向异性MRF 已从本图移除）'], ...
    max(pd.n_channels_per_point(:)), numel(snrs)), 'Color', ink1, 'FontSize', 12.5, ...
    'FontWeight','normal');
lg = legend(ax, 'Location','southoutside', 'Orientation','horizontal');
set(lg, 'Color','none','EdgeColor','none','TextColor',ink2,'FontSize',10,'Box','off', ...
    'Interpreter','none');
xlim(ax, [min(snrs) max(snrs)]);
parts = {};
for si = 1:numel(snrs)
    parts{end+1} = sprintf('%g dB:%d', snrs(si), pd.n_channels_per_point(si,1));
end
cap1 = ['Budget: the frozen T_{max,outer}=30 outer iterations; the FINAL iteration is used (no iteration is cherry-picked, no sample is deleted, no smoothing, no monotonicity forcing).  P = 256 < Q = 425.'];
cap2 = sprintf(['Channels per SNR point (of 20): %s.  Points with no sample stay as gaps.'], strjoin(parts,'  '));
cap3 = ['Statistic: the LINEAR NMSE is averaged over the channels first, then 10log10; the shaded band is the'];
cap4 = ['per-channel bootstrap 95\% interval (2000 resamples of the channels).  The measured received SNR is'];
cap5 = ['stored separately (not used on the x axis).  The convergence acceptance (C1-C5) failed for every arm,'];
cap6 = ['so this is a fixed-budget diagnostic snapshot, NOT a formal, converged or 100-channel comparison.'];
text(ax, 0.0, -0.215, {cap1,cap2,cap3,cap4,cap5,cap6}, 'Units','normalized', ...
     'FontSize',8.5,'Color',ink2,'VerticalAlignment','top', ...
     'HorizontalAlignment','left','Interpreter','tex');
set(fig, 'PaperUnits','inches','PaperPosition',[0 0 8.6 5.9], 'PaperPositionMode','manual');
exportgraphics(fig, fullfile(dstRoot,'nmse_vs_snr_four_arm.png'), 'Resolution', 200);
exportgraphics(fig, fullfile(dstRoot,'nmse_vs_snr_four_arm.pdf'), 'ContentType','vector');
savefig(fig, fullfile(dstRoot,'nmse_vs_snr_four_arm.fig'));
fprintf('replotted the four-arm figure from %s (no solver was run)\n', dstRoot);
end
