function expansion_figures(out,figdir,E,C,A,P)
% EXPANSION_FIGURES  THE DELIVERED FIGURES OF THE PHYSICAL EXPANSION ROUND.
%
% EVERY DELAY-DOPPLER MAP IS THE COMPLETE N x M MATRIX: NOTHING IS CROPPED,
% NO AXIS IS BROKEN AND NO LOCAL MATRIX IS STRETCHED.  THE TWO PHYSICAL
% GROUPS GET THEIR OWN FIGURES, SO A CASE OF ONE GROUP IS NEVER PRESENTED
% AS A REPEAT OF THE OTHER.  THE POWER REFERENCE AND THE COLOUR SCALE ARE
% THE SAME FOR EVERY PANEL OF A FIGURE, AND THE REFERENCE IS THE SAME FOR
% THE EXPECTED AND THE REALISED MAPS OF THE SAME FIGURE.

grey = 'light grey = exact zero (structural gap); nonzero cells below -60 dB are kept at the scale floor';
dB = @(P) 10*log10(max(P,realmin));

ia = find(C.groupA & strcmp(C.grid,'G0'));
ib = find(C.groupB & strcmp(C.grid,'G0'));

% ---- FIG 1 : the expected power of the 2 GHz compatibility group ---------
expansion_panel_set(figdir,'fig1_groupA_expected_power',E,ia,C, ...
    'group A expected power', 1, grey);
% ---- FIG 2 : the expected power of the 28 GHz ground group ---------------
expansion_panel_set(figdir,'fig2_groupB_expected_power',E,ib,C, ...
    'group B expected power', 1, grey);
% ---- FIG 3 : the realised channel of the 2 GHz group ----------------------
expansion_panel_set(figdir,'fig3_groupA_realised_channel',E,ia,C, ...
    'group A realised complex channel', 2, grey);
% ---- FIG 4 : the realised channel of the 28 GHz group --------------------
expansion_panel_set(figdir,'fig4_groupB_realised_channel',E,ib,C, ...
    'group B realised complex channel', 2, grey);

% ---- FIG 5 : the number of non-zero Doppler rows and their fraction ------
f5 = figure('Visible','off','Color','w','Position',[30 30 1700 720], ...
    'Name','row fraction','NumberTitle','off');
t5 = tiledlayout(f5,1,2,'TileSpacing','compact','Padding','compact');
nexttile(t5);
labels = cell(numel(E),1);
vals = zeros(numel(E),1);
for ic = 1:numel(E)
    labels{ic} = sprintf('%s\nN=%d',E{ic}.label,E{ic}.N);
    vals(ic) = E{ic}.stats_continuous.n_rows_nonzero;
end
bar(1:numel(E),vals,'FaceColor',[0.15 0.40 0.75]);
grid on; box on;
xlabel('case'); ylabel('non-zero Doppler rows');
xticks(1:numel(E)); xticklabels(labels);
title({'the number of STRICTLY non-zero Doppler rows', ...
    'the continuous PAS model; the physical fd sets the span'},'FontSize',9,'Interpreter','none');
nexttile(t5);
vals2 = zeros(numel(E),1);
for ic = 1:numel(E)
    vals2(ic) = E{ic}.stats_continuous.row_fraction;
end
bar(1:numel(E),vals2,'FaceColor',[0.85 0.40 0.15]);
grid on; box on;
xlabel('case'); ylabel('non-zero rows / N');
xticks(1:numel(E)); xticklabels(labels);
title({'the same count as a fraction of the Doppler rows', ...
    'the fraction falls when N grows, because the resolution grows'}, ...
    'FontSize',9,'Interpreter','none');
sgtitle(t5, { ...
    'HOW MANY DOPPLER ROWS THE PHYSICAL CASES OCCUPY (the grid is N x M, the rows are the Doppler bins)', ...
    ['the count follows the physical fd and the grid: fd/Delta_nu bins are physically reachable | ' grey]}, ...
    'FontSize',10,'Interpreter','none');
exportgraphics(f5,fullfile(figdir,'fig5_nonzero_doppler_rows.png'),'Resolution',150);
exportgraphics(f5,fullfile(figdir,'fig5_nonzero_doppler_rows.pdf'),'ContentType','vector');
savefig(f5,fullfile(figdir,'fig5_nonzero_doppler_rows.fig'));
close(f5);

% ---- FIG 6 : the per-column 90% and 99% energy boundaries ---------------
f6 = figure('Visible','off','Color','w','Position',[30 30 1700 760], ...
    'Name','column energy bounds','NumberTitle','off');
t6 = tiledlayout(f6,1,2,'TileSpacing','compact','Padding','compact');
nexttile(t6);
hold on;
for ic = 1:numel(E)
    S = E{ic}.stats_continuous;
    for j = 1:S.n_cols_nonzero
        plot([S.col(j) S.col(j)],[S.k_lo(j,1) S.k_hi(j,1)],'-','Color',[0.10 0.35 0.75],'LineWidth',1.6);
        plot([S.col(j) S.col(j)],[S.k_lo(j,2) S.k_hi(j,2)],'--','Color',[0.85 0.33 0.10],'LineWidth',1.2);
        plot(S.col(j),S.centroid_k(j),'k.','MarkerSize',8);
    end
end
grid on; box on;
xlabel('delay cell l'); ylabel('signed Doppler bin k');
title({'the per-column energy boundaries of the continuous model', ...
    'solid = the 90% energy interval, dashed = the 99% interval, dot = the power centroid'}, ...
    'FontSize',9,'Interpreter','none');
nexttile(t6);
hold on;
for ic = 1:numel(E)
    S = E{ic}.stats_continuous;
    for j = 1:S.n_cols_nonzero
        plot(S.col(j),S.rms_bins(j),'.','Color',[0.15 0.55 0.25],'MarkerSize',10);
    end
end
grid on; box on;
xlabel('delay cell l'); ylabel('rms Doppler spread (bins)');
title({'the rms Doppler spread of every occupied column', ...
    'the columns differ because every tap owns its angular range'}, ...
    'FontSize',9,'Interpreter','none');
sgtitle(t6, { ...
    'PER-COLUMN DOPPLER ENERGY BOUNDARIES (the boundaries are data, not a rank of a power matrix)', ...
    ['the continuous model: "TDL-C power delay profile with a literature-supported continuous PAS, integer DD extension" | ' grey]}, ...
    'FontSize',10,'Interpreter','none');
exportgraphics(f6,fullfile(figdir,'fig6_column_energy_boundaries.png'),'Resolution',150);
exportgraphics(f6,fullfile(figdir,'fig6_column_energy_boundaries.pdf'),'ContentType','vector');
savefig(f6,fullfile(figdir,'fig6_column_energy_boundaries.fig'));
close(f6);

% ---- FIG 7 : the grid experiment ----------------------------------------
ig = find(strcmp(C.grid,'G0') | strcmp(C.grid,'G1') | strcmp(C.grid,'G2') | strcmp(C.grid,'G3'));
labels = cell(numel(ig),1);
for q = 1:numel(ig)
    labels{q} = sprintf('%s\n%s',C.case_label{ig(q)},C.grid{ig(q)});
end
f7 = figure('Visible','off','Color','w','Position',[30 30 1700 720], ...
    'Name','grid experiment','NumberTitle','off');
t7 = tiledlayout(f7,1,2,'TileSpacing','compact','Padding','compact');
nexttile(t7);
v1 = zeros(numel(ig),1);  v2 = zeros(numel(ig),1);
for q = 1:numel(ig)
    v1(q) = E{ig(q)}.stats_continuous.n_rows_nonzero;
    v2(q) = E{ig(q)}.stats_continuous.row_fraction;
end
bar(1:numel(ig),v1,'FaceColor',[0.15 0.40 0.75]); grid on; box on;
xlabel('case'); ylabel('non-zero Doppler rows');
xticks(1:numel(ig)); xticklabels(labels);
title({'the non-zero Doppler rows on the four grids', ...
    'a finer resolution (larger N) splits the same physics over more rows'}, ...
    'FontSize',9,'Interpreter','none');
nexttile(t7);
bar(1:numel(ig),v2,'FaceColor',[0.85 0.40 0.15]); grid on; box on;
xlabel('case'); ylabel('non-zero rows / N');
xticks(1:numel(ig)); xticklabels(labels);
title({'the same count as a fraction of the grid', ...
    'the physical Doppler range does not change: fd is fixed by fc and v'}, ...
    'FontSize',9,'Interpreter','none');
sgtitle(t7, { ...
    'THE GRID EXPERIMENT: G0 (M=128,N=64), G1 (M=128,N=128), G2 (M=128,N=256), G3 (M=256,N=128), Delta_f = 15 kHz fixed', ...
    ['N grows the Doppler resolution AND the observation window, M grows the bandwidth AND the delay resolution; neither adds a physical path nor raises fd | ' grey]}, ...
    'FontSize',10,'Interpreter','none');
exportgraphics(f7,fullfile(figdir,'fig7_grid_experiment.png'),'Resolution',150);
exportgraphics(f7,fullfile(figdir,'fig7_grid_experiment.pdf'),'ContentType','vector');
savefig(f7,fullfile(figdir,'fig7_grid_experiment.fig'));
close(f7);
end

% ===========================================================================
function expansion_panel_set(figdir,fname,E,idx,C,what,model,grey)
% ONE FIGURE, ONE PHYSICAL GROUP, ONE MODEL, THE COMPLETE N x M MAPS.
modelname = {'the continuous PAS model','the standard 20-ray reference programme'};
if model==1
    P = cell(numel(idx),1);
    for q = 1:numel(idx), P{q} = E{idx(q)}.Pcont_centred; end
    tag = 'EXPECTED POWER  10 log10 E[|H|^2] (dB)';
else
    P = cell(numel(idx),1);
    for q = 1:numel(idx), P{q} = abs(E{idx(q)}.Href_native).^2; end
    tag = 'REALISED CHANNEL  10 log10 |H|^2 (dB)';
end
n = numel(idx);
ncol = min(4,max(1,n));
nrow = ceil(n/ncol);
f = figure('Visible','off','Color','w','Position',[30 30 2400 300+420*nrow], ...
    'Name',fname,'NumberTitle','off');
t = tiledlayout(f,nrow,ncol,'TileSpacing','compact','Padding','compact');
for q = 1:n
    nexttile(t);
    e = E{idx(q)};
    if model==2
        H = fftshift(e.Href_native,1);
        Pq = abs(H).^2;
    else
        Pq = P{q};
    end
    ax = draw_dd_power(Pq, { ...
        e.label, ...
        sprintf('fc=%.0f GHz, v=%.0f km/h, fd=%.3f Hz, DS=%d ns, M=%d, N=%d', ...
            e.fc_Hz/1e9,e.v_kmh,e.fd_Hz,e.ds_ns,e.M,e.N), ...
        sprintf('%s | %d non-zero Doppler rows | %d non-zero delay cells', ...
            modelname{model},e.stats_continuous.n_rows_nonzero,e.stats_continuous.n_cols_nonzero)}, ...
        -60);
    % the 90% energy boundaries are DRAWN ON TOP as ANNOTATION ONLY; the
    % underlying data is not modified
    S = e.stats_continuous;
    hold(ax,'on');
    for j = 1:S.n_cols_nonzero
        plot(ax,[S.col(j) S.col(j)],[S.k_lo(j,1) S.k_hi(j,1)],'w--','LineWidth',1.0);
    end
    hold(ax,'off');
end
cb = colorbar(ax); cb.Layout.Tile='east';
cb.Label.String = tag;
sgtitle(t, { ...
    sprintf('%s - %s',upper(what),strjoin(unique(cellfun(@(x) x.group,E(idx),'UniformOutput',false)),', ')), ...
    ['complete N x M maps, x = 1:M, y = 1:N, nothing cropped | common colour scale [-60,0] dB, no per-panel normalisation | ' grey]}, ...
    'FontSize',10,'Interpreter','none');
exportgraphics(f,fullfile(figdir,[fname '.png']),'Resolution',150);
exportgraphics(f,fullfile(figdir,[fname '.pdf']),'ContentType','vector');
savefig(f,fullfile(figdir,[fname '.fig']));
close(f);
end
