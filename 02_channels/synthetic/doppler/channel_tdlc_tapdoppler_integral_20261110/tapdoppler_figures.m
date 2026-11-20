function tapdoppler_figures(out,figdir,R,A,fdlist,N,M,df,DS)
% TAPDOPPLER_FIGURES  THE THREE DELIVERED FIGURE FAMILIES.
%
%   fig1  the EXPECTED delay-Doppler power of the three maximum Doppler
%         ranges, complete 64x128, one common colour scale
%   fig2  the power of ONE REALISED COMPLEX CHANNEL, the same three ranges,
%         the same complete 64x128 and the same colour scale
%   fig3  the per-column Doppler boundaries of the three ranges
%
% EVERY FIGURE IS SAVED AS PNG, PDF AND FIG.  EVERY DD MAP IS THE COMPLETE
% MATRIX: NOTHING IS CROPPED AND NO SMALL WINDOW IS STRETCHED.  THE AXES AND
% THE COLOUR SCALE ARE THE SAME IN EVERY PANEL OF EVERY FIGURE.

grey = 'light grey = exact zero (structural gap); nonzero cells below -60 dB are kept at the scale floor';
scl  = 'common colour scale [-60,0] dB, no per-panel normalisation';
base = ['TDL-C tap spectrum, integer Doppler interval integration | M=' num2str(M) ...
    ', N=' num2str(N) ', df=15 kHz, dtau=520.833333 ns | DS=' num2str(DS) ' ns | '];

labels = cell(numel(fdlist),1);
for j = 1:numel(fdlist)
    labels{j} = sprintf('fd = %g Hz',fdlist(j));
end

% ---- FIG 1 : the expected power ------------------------------------------
f1 = figure('Visible','off','Color','w','Position',[30 30 2100 760], ...
    'Name','expected power','NumberTitle','off');
t1 = tiledlayout(f1,1,3,'TileSpacing','compact','Padding','compact');
for j = 1:numel(fdlist)
    H = R{j};
    nexttile(t1);
    a = draw_dd_power(H.P_exp_centred, { ...
        labels{j}, ...
        'the integral of each tap''s angular power distribution over the integer Doppler intervals', ...
        sprintf('expected nonzero %d / %d cells | %d Doppler rows used', ...
            nnz(H.P_exp_native>0),N*M,H.n_rows)}, -60);
    if j==numel(fdlist), axb = a; end
end
cb = colorbar(axb); cb.Layout.Tile='east';
cb.Label.String = '10 log10 E[|H|^2] (dB)';
sgtitle(t1, { ...
    'EXPECTED DELAY-DOPPLER POWER AT THREE MAXIMUM DOPPLER RANGES (complete 64x128)', ...
    [base 'the delay axis and the power delay profile are the ORIGINAL TDL-C ones | ' scl ' | ' grey]}, ...
    'FontSize',10,'Interpreter','none');
exportgraphics(f1,fullfile(figdir,'fig1_expected_power_three_fd.png'),'Resolution',150);
exportgraphics(f1,fullfile(figdir,'fig1_expected_power_three_fd.pdf'),'ContentType','vector');
savefig(f1,fullfile(figdir,'fig1_expected_power_three_fd.fig'));
close(f1);

% ---- FIG 2 : one realised complex channel --------------------------------
f2 = figure('Visible','off','Color','w','Position',[30 30 2100 760], ...
    'Name','realised channel','NumberTitle','off');
t2 = tiledlayout(f2,1,3,'TileSpacing','compact','Padding','compact');
for j = 1:numel(fdlist)
    H = R{j};
    nexttile(t2);
    a = draw_dd_power(abs(H.H_centred).^2, { ...
        labels{j}, ...
        'ONE realisation: an independent circular complex Gaussian in every occupied cell', ...
        sprintf('realised nonzero %d / %d cells | total energy %.6f', ...
            nnz(abs(H.H_native)>0),N*M,H.post_energy)}, -60);
    if j==numel(fdlist), axc = a; end
end
cb2 = colorbar(axc); cb2.Layout.Tile='east';
cb2.Label.String = '10 log10 |H|^2 (dB)';
sgtitle(t2, { ...
    'POWER OF ONE REALISED COMPLEX CHANNEL AT THREE MAXIMUM DOPPLER RANGES (complete 64x128)', ...
    ['the SAME complex Gaussian field is used in the three panels, so the panels differ only ' ...
     'by the tap spectrum | ' scl ' | ' grey]}, ...
    'FontSize',10,'Interpreter','none');
exportgraphics(f2,fullfile(figdir,'fig2_realised_channel_three_fd.png'),'Resolution',150);
exportgraphics(f2,fullfile(figdir,'fig2_realised_channel_three_fd.pdf'),'ContentType','vector');
savefig(f2,fullfile(figdir,'fig2_realised_channel_three_fd.fig'));
close(f2);

% ---- FIG 3 : the per-column Doppler boundaries ----------------------------
f3 = figure('Visible','off','Color','w','Position',[30 30 1800 700], ...
    'Name','column boundaries','NumberTitle','off');
t3 = tiledlayout(f3,1,2,'TileSpacing','compact','Padding','compact');
nexttile(t3);
hold on;                     % WITHOUT THIS EVERY plot CLEARS THE AXES
cols = {'-','--','-.'};
cl   = [0.10 0.35 0.75; 0.85 0.33 0.10; 0.15 0.55 0.25];
for j = 1:numel(fdlist)
    H = R{j};
    for l0 = 0:M-1
        if ~H.col_has(l0+1), continue; end
        plot([l0 l0],[H.col_lo(l0+1) H.col_hi(l0+1)],cols{j}, ...
            'LineWidth',2.4,'Color',cl(j,:));
    end
end
grid on; box on;
xlim([0 M-1]);
xlabel('delay cell l'); ylabel('signed Doppler bin k');
title({'the Doppler span of every occupied delay column', ...
    'the span is set by the angular range of the taps in that column | solid fd=1875, dashed fd=3750, dash-dot fd=5625 Hz'}, ...
    'FontSize',9,'Interpreter','none');
nexttile(t3);
hold on;
hh = gobjects(numel(fdlist),1);
for j = 1:numel(fdlist)
    H = R{j};
    hh(j) = plot(H.k_axis,H.row_power,'-','LineWidth',1.4,'Color',cl(j,:));
end
grid on; box on;
xlabel('signed Doppler bin k'); ylabel('power in the Doppler row');
legend(hh,labels{:},'Location','best');
set(gca,'XTick',(-32:4:31));
title({'the power of every Doppler row', ...
    'the rows outside the support of every tap are exactly zero'}, ...
    'FontSize',9,'Interpreter','none');
sgtitle(t3, { ...
    'PER-COLUMN DOPPLER BOUNDARIES AND THE DOPPLER ROW POWER', ...
    'the boundary of a column is its own angular range, not a shared rectangular mask'}, ...
    'FontSize',10,'Interpreter','none');
exportgraphics(f3,fullfile(figdir,'fig3_column_boundaries_and_row_power.png'),'Resolution',150);
exportgraphics(f3,fullfile(figdir,'fig3_column_boundaries_and_row_power.pdf'),'ContentType','vector');
savefig(f3,fullfile(figdir,'fig3_column_boundaries_and_row_power.fig'));
close(f3);
end
