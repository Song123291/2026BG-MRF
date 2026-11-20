function ray_figures(out,figdir,R,G,Jk,names,dss,nss,M,df,fd)
% RAY_FIGURES  THE FOUR DELIVERED FIGURE FAMILIES.
%
%   fig1  the original public Jakes construction against the ray model,
%         both at DS = 500 ns, on the SAME complete 64x128 grid and the SAME
%         colour scale
%   fig2  the ray model at DS = 300, 500 and 1000 ns
%   fig3  the ray model at N = 64 and N = 128 (finer Doppler resolution,
%         same physical maximum Doppler)
%   fig4  the per-column Doppler boundary and the 90% energy coverage
%         interval, as data
%
% EVERY FIGURE IS SAVED AS PNG, PDF AND FIG.  EVERY DD MAP IS THE COMPLETE
% MATRIX: NOTHING IS CROPPED AND NO SMALL WINDOW IS STRETCHED.

grey = 'light grey = exact zero (structural gap); nonzero cells below -60 dB are kept at the scale floor';
scl  = 'common colour scale [-60,0] dB, no per-panel normalisation';
base = ['ETSI TR 38.901 V18.0.0 clause 7.7.1 ray model | M=' num2str(M) ...
    ', df=15 kHz, dtau=520.833333 ns | unit realised energy per realisation | '];

% ---- FIG 1 : the control against the ray model ----------------------------
f1 = figure('Visible','off','Color','w','Position',[30 30 1900 780], ...
    'Name','Jakes vs ray','NumberTitle','off');
t1 = tiledlayout(f1,1,2,'TileSpacing','compact','Padding','compact');
nexttile(t1);
ax1 = draw_dd_power(Jk.P_exp_centred, { ...
    'CONTROL: the original public Jakes construction', ...
    'one common Jakes Doppler spectrum for every tap; expected power = wk * pl'' (separable, rank 1)', ...
    sprintf('TDL-C, DS 500 ns | expected nonzero %d / %d cells',nnz(Jk.P_exp_native>0),Jk.N*Jk.M)}, -60);
nexttile(t1);
ax2 = draw_dd_power(R{2}.P_exp_centred, { ...
    'RAY MODEL: 24 CDL-C clusters x 20 rays, clause 7.7.1', ...
    'ray angles and random coupling per clause 7.7.1, path Doppler per equation (7.5-25)', ...
    sprintf('TDL-C, DS 500 ns | expected nonzero %d / %d cells',nnz(R{2}.P_exp_native>0),R{2}.N*R{2}.M)}, -60);
cb = colorbar(ax2); cb.Layout.Tile='east';
cb.Label.String = '10 log10 E[|H|^2] (dB)';
sgtitle(t1, { ...
    'COMPLETE GRID, ORIGINAL JAKES SPECTRUM AGAINST THE CDL-C RAY MODEL (both DS = 500 ns)', ...
    [base 'fd=1875 Hz, dnu=234.375 Hz | ' scl ' | ' grey]}, ...
    'FontSize',10,'Interpreter','none');
exportgraphics(f1,fullfile(figdir,'fig1_Jakes_vs_ray_DS500_64x128.png'),'Resolution',150);
exportgraphics(f1,fullfile(figdir,'fig1_Jakes_vs_ray_DS500_64x128.pdf'),'ContentType','vector');
savefig(f1,fullfile(figdir,'fig1_Jakes_vs_ray_DS500_64x128.fig'));
close(f1);

% ---- FIG 2 : the delay-spread sensitivity --------------------------------
f2 = figure('Visible','off','Color','w','Position',[30 30 2100 760], ...
    'Name','DS sensitivity','NumberTitle','off');
t2 = tiledlayout(f2,1,3,'TileSpacing','compact','Padding','compact');
for j = 1:3
    nexttile(t2);
    a = draw_dd_power(R{j}.P_exp_centred, { ...
        sprintf('RAY MODEL, DS = %d ns',dss(j)), ...
        'the same physical rays and phases as every other panel', ...
        sprintf('expected nonzero %d | occupied delay cells %d', ...
            nnz(R{j}.P_exp_native>0),numel(R{j}.stats.col))}, -60);
    if j==3, axb = a; end
end
cb2 = colorbar(axb); cb2.Layout.Tile='east';
cb2.Label.String = '10 log10 E[|H|^2] (dB)';
sgtitle(t2, { ...
    'COMPLETE GRID, THE SAME PHYSICAL RAYS AT THREE DELAY SCALES (clause 7.7.3 scaling)', ...
    [base 'fd=1875 Hz | ' scl ' | ' grey]}, 'FontSize',10,'Interpreter','none');
exportgraphics(f2,fullfile(figdir,'fig2_ray_DS300_500_1000_64x128.png'),'Resolution',150);
exportgraphics(f2,fullfile(figdir,'fig2_ray_DS300_500_1000_64x128.pdf'),'ContentType','vector');
savefig(f2,fullfile(figdir,'fig2_ray_DS300_500_1000_64x128.fig'));
close(f2);

% ---- FIG 3 : the Doppler resolution --------------------------------------
f3 = figure('Visible','off','Color','w','Position',[30 30 1900 780], ...
    'Name','resolution','NumberTitle','off');
t3 = tiledlayout(f3,1,2,'TileSpacing','compact','Padding','compact');
nexttile(t3);
axc = draw_dd_power(R{2}.P_exp_centred, { ...
    'N = 64, dnu = 234.375 Hz', ...
    sprintf('expected nonzero %d / %d cells',nnz(R{2}.P_exp_native>0),R{2}.N*R{2}.M), ...
    sprintf('occupied delay cells %d',numel(R{2}.stats.col))}, -60);
nexttile(t3);
axd = draw_dd_power(R{4}.P_exp_centred, { ...
    'N = 128, dnu = 117.1875 Hz', ...
    sprintf('expected nonzero %d / %d cells',nnz(R{4}.P_exp_native>0),R{4}.N*R{4}.M), ...
    'SAME physical rays, SAME fd = 1875 Hz: only the resolution changes'}, -60);
cb3 = colorbar(axd); cb3.Layout.Tile='east';
cb3.Label.String = '10 log10 E[|H|^2] (dB)';
sgtitle(t3, { ...
    'COMPLETE GRID, DOPPLER RESOLUTION N = 64 AGAINST N = 128 (the physical maximum Doppler is unchanged)', ...
    [base 'fd=1875 Hz in both panels | ' scl ' | ' grey]}, 'FontSize',10,'Interpreter','none');
exportgraphics(f3,fullfile(figdir,'fig3_resolution_N64_vs_N128.png'),'Resolution',150);
exportgraphics(f3,fullfile(figdir,'fig3_resolution_N64_vs_N128.pdf'),'ContentType','vector');
savefig(f3,fullfile(figdir,'fig3_resolution_N64_vs_N128.fig'));
close(f3);

% ---- FIG 4 : the per-column Doppler boundary and the 90% interval --------
f4 = figure('Visible','off','Color','w','Position',[30 30 2100 700], ...
    'Name','column boundaries','NumberTitle','off');
t4 = tiledlayout(f4,1,3,'TileSpacing','compact','Padding','compact');
nexttile(t4);
local_boundary_panel(R{2}.stats, 'RAY MODEL, DS = 500 ns, N = 64', ...
    'every delay column has its own Doppler boundary');
nexttile(t4);
local_boundary_panel(Jk.stats, 'CONTROL: the public Jakes construction, DS = 500 ns', ...
    'every delay column shares ONE boundary');
nexttile(t4);
hold on;
cols = {'-','--','-.'};
for j = 1:3
    S = R{j}.stats;
    for q = 1:numel(S.col)
        plot([S.col(q) S.col(q)],[S.k90_lo(q) S.k90_hi(q)],cols{j}, ...
            'LineWidth',2.4,'Color',[0.10 0.35 0.75]);
    end
end
grid on; box on;
xlabel('delay cell l'); ylabel('signed Doppler bin k');
legend('DS = 300 ns','DS = 500 ns','DS = 1000 ns','Location','best');
title({'the 90% energy coverage interval of every occupied delay column', ...
    'the three delay scalings of the same physical rays'},'FontSize',9,'Interpreter','none');
sgtitle(t4, { ...
    'PER-COLUMN DOPPLER BOUNDARY AND 90% ENERGY COVERAGE, REPORTED AS DATA', ...
    'thin line = smallest to largest integer Doppler bin with positive expected power | ' ...
    'thick line = the shortest contiguous bin interval carrying 90% of the column energy'}, ...
    'FontSize',10,'Interpreter','none');
exportgraphics(f4,fullfile(figdir,'fig4_column_doppler_boundaries.png'),'Resolution',150);
exportgraphics(f4,fullfile(figdir,'fig4_column_doppler_boundaries.pdf'),'ContentType','vector');
savefig(f4,fullfile(figdir,'fig4_column_doppler_boundaries.fig'));
close(f4);
end

% ===========================================================================
function local_boundary_panel(S,ttl,sub)
hold on;
for j = 1:numel(S.col)
    plot([S.col(j) S.col(j)],[S.k_min(j) S.k_max(j)],'-','Color',[0.55 0.75 0.95],'LineWidth',1.2);
    plot([S.col(j) S.col(j)],[S.k90_lo(j) S.k90_hi(j)],'-','Color',[0.85 0.33 0.10],'LineWidth',4);
    plot(S.col(j),S.k_centroid(j),'o','Color',[0.05 0.05 0.05],'MarkerSize',4,'MarkerFaceColor','k');
end
grid on; box on;
xlabel('delay cell l'); ylabel('signed Doppler bin k');
title({ttl,sub},'FontSize',9,'Interpreter','none');
end
