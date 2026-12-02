function F = pv_figures(C)
%PV_FIGURES -- THE EIGHT FIGURES OF THE ROUND.
%
% IDENTITY: EXP-20261122-NTN-PCVARIANTS
%
% EVERY FIGURE IS DRAWN **FROM A DELIVERED TABLE ON DISK**, NEVER FROM AN
% IN-MEMORY ARRAY, SO THE PLOT AND THE TABLE CANNOT DISAGREE. THE SOURCE
% DATA IS WRITTEN NEXT TO EACH FIGURE (data/<name>_source.csv AND .mat),
% SO THE FIGURE CAN BE RE-COMPUTED INDEPENDENTLY.
%
%   1 nmse_vs_snr_seven_arms_ntn        the FULL-GRID NMSE of the seven arms
%   2 nmse_occupied_vs_snr_ntn           the FULL-GRID and the OCCUPIED-CELL NMSE
%   3 alpha_ratio_in_out_vs_snr_ntn      the alpha in/out ratio of the four PC builds
%   4 alpha_ceiling_rate_vs_snr_ntn      the alpha ceiling touch rate
%   5 nmse_trajectory_vs_round_ntn       the per-round NMSE trajectory
%   6 gain_paper_rel_vs_b001_ntn         the paired gain paper_rel vs b = 0.01
%   7 gain_mrf_vs_bg_ntn                 the paired gain BG+MRF vs BG
%   8 cost_wall_and_iters_ntn           the wall clock and the actual iterations
%
% NO annotation() (IT IS NOT AVAILABLE IN A HEADLESS MATLAB ON THIS
% MACHINE): THE CAPTION IS A TEXT OBJECT ON AN INVISIBLE FULL-FIGURE AXES.
%
% THE LEGEND NEVER COVERS THE DATA: THE CANDIDATE LOCATIONS ARE TESTED
% AGAINST THE DATA POINTS AND THE FIRST FREE ONE IS USED; IF NONE IS FREE
% THE LEGEND GOES OUTSIDE THE AXES. THE LEGEND IS **ALWAYS** BOUND BY
% EXPLICIT HANDLES (R2023b's Legend HAS NO Entries PROPERTY, SO THE
% ENTRY/OBJECT BINDING CANNOT BE READ BACK AND MUST BE WRITTEN THAT WAY).
F = {};
F{end+1} = pv_fig1(C);
F{end+1} = pv_fig2(C);
F{end+1} = pv_fig3(C);
F{end+1} = pv_fig4(C);
F{end+1} = pv_fig5(C);
F{end+1} = pv_fig6(C);
F{end+1} = pv_fig7(C);
F{end+1} = pv_fig8(C);
fprintf('  FIGURES: %d written\n',numel(F));
end
% =========================================================================
function files = pv_fig1(C)
% FIGURE 1: THE FULL-GRID NMSE OF THE SEVEN ARMS.
[hdr,rows] = pv_read(fullfile(C.res_dir,'summary_by_snr.csv'));
snrs = pv_snrs(rows,hdr);
arms = C.arm_names;
nA = numel(arms);
Y = nan(nA,numel(snrs)); LO = Y; HI = Y;
for r = 1:size(rows,1)
    ia = find(strcmp(arms,pv_str(rows(r,:),hdr,'the_arm')),1);
    is = find(snrs==pv_num(rows(r,:),hdr,'the_snr_dB'),1);
    if isempty(ia) || isempty(is), continue; end
    Y(ia,is) = pv_num(rows(r,:),hdr,'the_nmse_dB');
    LO(ia,is) = pv_num(rows(r,:),hdr,'the_ci95_lo_dB');
    HI(ia,is) = pv_num(rows(r,:),hdr,'the_ci95_hi_dB');
end
fig = pv_newfig();
ax = pv_axes(fig,C,[0.085 0.300 0.735 0.645]);
h = pv_plot(ax,snrs,Y,LO,HI,C,C.arm_display,arms);
set(ax,'YLim',pv_ylim(Y,LO,HI),'XTick',snrs);
grid(ax,'on');
xlabel(ax,'Observation SNR (dB)','FontName',C.font,'FontSize',13);
ylabel(ax,'NMSE (dB)','FontName',C.font,'FontSize',13);
title(ax,'NMSE against the observation SNR: the seven arms on the NTN-CDL-B channel', ...
    'FontName',C.font,'FontSize',11.5,'FontWeight','normal','Interpreter','none');
pv_legend(ax,h,C.arm_display,snrs,Y,LO,HI);
cap = { ...
  'the NTN-CDL-B channel (S-band LEO downlink), 40 channels, the SNR grid 0:5:30 dB; Q = 340 candidate cells, P = 238 measurements.', ...
  'the public satellite Doppler is COMPENSATED (perfect knowledge, no estimator); the NMSE is on the full 128 x 1024 grid.', ...
  'the bands are the 95% channel bootstrap intervals (9999 replicates, seed 391028001, pointwise).', ...
  'the target is the INTEGER-GRID PATH GRID (a proxy): the absolute levels are NOT comparable with the TDL-C figure.'};
pv_caption(fig,cap);
files = pv_export(fig,C,'nmse_vs_snr_seven_arms_ntn','SNR_dB',C.arm_names, ...
    {'_dB','_ci95_lo_dB','_ci95_hi_dB'},{snrs,Y,LO,HI}, ...
    'the full-grid NMSE of the seven arms (the delivered summary table)');
end
% =========================================================================
function files = pv_fig2(C)
% FIGURE 2: THE FULL-GRID AND THE OCCUPIED-CELL NMSE (THE PC FAMILY).
[hdr,rows] = pv_read(fullfile(C.res_dir,'occupied_cell_by_snr.csv'));
snrs = pv_snrs(rows,hdr);
arms = C.arm_instrumented_names;
nA = numel(arms);
YF = nan(nA,numel(snrs)); YO = nan(nA,numel(snrs)); YOLO = YO; YOHI = YO;
for r = 1:size(rows,1)
    ia = find(strcmp(arms,pv_str(rows(r,:),hdr,'the_arm')),1);
    is = find(snrs==pv_num(rows(r,:),hdr,'the_snr_dB'),1);
    if isempty(ia) || isempty(is), continue; end
    YF(ia,is) = pv_num(rows(r,:),hdr,'the_nmse_dB');
    YO(ia,is) = pv_num(rows(r,:),hdr,'the_nmse_occupied_dB');
    YOLO(ia,is) = pv_num(rows(r,:),hdr,'the_ci95_lo_dB');
    YOHI(ia,is) = pv_num(rows(r,:),hdr,'the_ci95_hi_dB');
end
fig = pv_newfig();
ax1 = pv_axes(fig,C,[0.085 0.620 0.735 0.320]);
ax2 = pv_axes(fig,C,[0.085 0.200 0.735 0.320]);
h1 = pv_plot(ax1,snrs,YF,[],[],C,C.arm_display_pc,arms);
h2 = pv_plot(ax2,snrs,YO,YOLO,YOHI,C,C.arm_display_pc,arms);
set(ax1,'YLim',pv_ylim(YF,[],[]),'XTick',snrs);
set(ax2,'YLim',pv_ylim(YO,YOLO,YOHI),'XTick',snrs);
grid(ax1,'on'); grid(ax2,'on');
ylabel(ax1,'NMSE (dB)','FontName',C.font,'FontSize',12);
ylabel(ax2,'NMSE on the occupied cells (dB)','FontName',C.font,'FontSize',12);
xlabel(ax2,'Observation SNR (dB)','FontName',C.font,'FontSize',12);
title(ax1,'(a) the full grid', ...
    'FontName',C.font,'FontSize',11,'FontWeight','normal','Interpreter','none');
title(ax2,'(b) the occupied cells only (the true occupied candidate cells)', ...
    'FontName',C.font,'FontSize',11,'FontWeight','normal','Interpreter','none');
pv_legend(ax1,h1,C.arm_display_pc,snrs,YF,[],[]);
pv_legend(ax2,h2,C.arm_display_pc,snrs,YO,YOLO,YOHI);
cap = { ...
  'the FOUR PC BUILDS ONLY: the occupied-cell NMSE needs the ESTIMATE VECTOR.', ...
  'the parent rounds'' delivered artefacts do not carry it, and re-fitting their slots is out of scope here.', ...
  'the occupied-cell NMSE is ||h_hat(occ) - h(occ)||^2 / ||h(occ)||^2 on the cells where the truth is nonzero.', ...
  'the full-grid NMSE also carries the irreducible truth outside the candidate cells.', ...
  'both panels are the mean over the 40 channels; the band is the 95% channel bootstrap interval.'};
pv_caption(fig,cap);
files = pv_export(fig,C,'nmse_occupied_vs_snr_ntn','SNR_dB',C.arm_instrumented_names, ...
    {'_full_grid_dB','_occupied_dB','_ci95_lo_dB','_ci95_hi_dB'}, ...
    {snrs,YF,YO,YOLO,YOHI}, ...
    'the full-grid and the occupied-cell NMSE of the four PC builds');
end
% =========================================================================
function files = pv_fig3(C)
% FIGURE 3: THE ALPHA IN/OUT RATIO OF THE FOUR PC BUILDS.
[hdr,rows] = pv_read(fullfile(C.res_dir,'alpha_mechanism_by_snr.csv'));
snrs = pv_snrs(rows,hdr);
arms = C.arm_instrumented_names;
nA = numel(arms);
Y = nan(nA,numel(snrs));
for r = 1:size(rows,1)
    ia = find(strcmp(arms,pv_str(rows(r,:),hdr,'the_arm')),1);
    is = find(snrs==pv_num(rows(r,:),hdr,'the_snr_dB'),1);
    if isempty(ia) || isempty(is), continue; end
    Y(ia,is) = pv_num(rows(r,:),hdr,'the_alpha_ratio_in_out');
end
fig = pv_newfig();
ax = pv_axes(fig,C,[0.085 0.300 0.735 0.645]);
h = pv_plot(ax,snrs,Y,[],[],C,C.arm_display_pc,arms);
set(ax,'YLim',pv_ylim(Y,[],[]),'XTick',snrs);
grid(ax,'on');
xlabel(ax,'Observation SNR (dB)','FontName',C.font,'FontSize',13);
ylabel(ax,'mean(alpha | support) / mean(alpha | outside)','FontName',C.font,'FontSize',13);
title(ax,'The hyper-parameter field of the four PC builds: the in-support / off-support alpha ratio', ...
    'FontName',C.font,'FontSize',11.5,'FontWeight','normal','Interpreter','none');
pv_legend(ax,h,C.arm_display_pc,snrs,Y,[],[]);
cap = { ...
  'the ratio is mean(alpha on the true occupied cells) / mean(alpha on the off-support cells),', ...
  'measured at the LAST round (the definition of the fairness-audit round, CLM-NTN-008).', ...
  'a ratio BELOW 1 MEANS THE PRIOR FIELD IS INVERTED: the off-support cells carry the LARGER hyper-parameter.', ...
  'the alpha ceiling is (a+1)/b, so the absolute rate b DECIDES THE SCALE OF THIS FIELD:', ...
  'the b = 0.01 builds have a ceiling of 200 and the b = 1e-4 build one of 20000.'};
pv_caption(fig,cap);
files = pv_export(fig,C,'alpha_ratio_in_out_vs_snr_ntn','SNR_dB',C.arm_instrumented_names, ...
    {'_alpha_ratio_in_out'},{snrs,Y}, ...
    'the in-support / off-support alpha ratio of the four PC builds');
end
% =========================================================================
function files = pv_fig4(C)
% FIGURE 4: THE ALPHA CEILING TOUCH RATE.
[hdr,rows] = pv_read(fullfile(C.res_dir,'alpha_mechanism_by_snr.csv'));
snrs = pv_snrs(rows,hdr);
arms = C.arm_instrumented_names;
nA = numel(arms);
YC = nan(nA,numel(snrs)); Y2 = nan(nA,numel(snrs));
for r = 1:size(rows,1)
    ia = find(strcmp(arms,pv_str(rows(r,:),hdr,'the_arm')),1);
    is = find(snrs==pv_num(rows(r,:),hdr,'the_snr_dB'),1);
    if isempty(ia) || isempty(is), continue; end
    YC(ia,is) = pv_num(rows(r,:),hdr,'the_ceiling_rate');
    Y2(ia,is) = pv_num(rows(r,:),hdr,'the_rate_alpha_ge_200');
end
fig = pv_newfig();
ax1 = pv_axes(fig,C,[0.085 0.620 0.735 0.320]);
ax2 = pv_axes(fig,C,[0.085 0.200 0.735 0.320]);
h1 = pv_plot(ax1,snrs,YC,[],[],C,C.arm_display_pc,arms);
h2 = pv_plot(ax2,snrs,Y2,[],[],C,C.arm_display_pc,arms);
set(ax1,'YLim',pv_ylim(YC,[],[]),'XTick',snrs);
set(ax2,'YLim',pv_ylim(Y2,[],[]),'XTick',snrs);
grid(ax1,'on'); grid(ax2,'on');
ylabel(ax1,'fraction of the cells at the ceiling','FontName',C.font,'FontSize',11);
ylabel(ax2,'fraction of the cells with alpha >= 200','FontName',C.font,'FontSize',11);
xlabel(ax2,'Observation SNR (dB)','FontName',C.font,'FontSize',12);
title(ax1,'(a) at ITS OWN ceiling (a+1)/b_eff', ...
    'FontName',C.font,'FontSize',11,'FontWeight','normal','Interpreter','none');
title(ax2,'(b) at the FIXED threshold 200 (the b = 0.01 ceiling)', ...
    'FontName',C.font,'FontSize',11,'FontWeight','normal','Interpreter','none');
pv_legend(ax1,h1,C.arm_display_pc,snrs,YC,[],[]);
pv_legend(ax2,h2,C.arm_display_pc,snrs,Y2,[],[]);
cap = { ...
  'panel (a): a cell COUNTS WHEN alpha >= 0.999 * (a+1)/b_eff,', ...
  'b_eff BEING THE RATE ACTUALLY USED IN THAT ROUND (it moves for the scale-relative build).', ...
  'panel (b): the same field at a FIXED threshold (200 = the ceiling of the b = 0.01 build),', ...
  'WHICH IS THE ONLY CROSS-BUILD COMPARISON, because the ceilings differ by two orders of magnitude.', ...
  'the ceiling IS the mechanism by which the absolute rate b acts: with b = 0.01 the off-support cells are pinned near it.'};
pv_caption(fig,cap);
files = pv_export(fig,C,'alpha_ceiling_rate_vs_snr_ntn','SNR_dB',C.arm_instrumented_names, ...
    {'_own_ceiling_rate','_rate_alpha_ge_200'},{snrs,YC,Y2}, ...
    'the alpha ceiling touch rate of the four PC builds');
end
% =========================================================================
function files = pv_fig5(C)
% FIGURE 5: THE PER-ROUND NMSE TRAJECTORY.
[hdr,rows] = pv_read(fullfile(C.res_dir,'trajectory_by_snr_round.csv'));
snrs = pv_snrs(rows,hdr);
arms = C.arm_instrumented_names;
nA = numel(arms);
rounds = 1:30;
show_snrs = [0 10 20 30];
fig = pv_newfig();
pos = [0.085 0.605 0.395 0.325; 0.585 0.605 0.395 0.325; ...
       0.085 0.200 0.395 0.325; 0.585 0.200 0.395 0.325];
src = {}; drows = {};
for ip = 1:numel(show_snrs)
    snr = show_snrs(ip);
    Y = nan(nA,numel(rounds));
    for r = 1:size(rows,1)
        if abs(pv_num(rows(r,:),hdr,'the_snr_dB')-snr)>0, continue; end
        ia = find(strcmp(arms,pv_str(rows(r,:),hdr,'the_arm')),1);
        it = pv_num(rows(r,:),hdr,'the_round');
        if isempty(ia), continue; end
        Y(ia,it) = pv_num(rows(r,:),hdr,'the_nmse_dB');
    end
    ax = pv_axes(fig,C,pos(ip,:));
    h = pv_plot(ax,rounds,Y,[],[],C,C.arm_display_pc,arms);
    set(ax,'YLim',pv_ylim(Y,[],[]),'XTick',[1 5 10 20 30]);
    grid(ax,'on');
    ylabel(ax,'NMSE (dB)','FontName',C.font,'FontSize',11);
    if ip>=3
        xlabel(ax,'outer iteration','FontName',C.font,'FontSize',11);
    else
        % THE TOP ROW SHARES THE X AXIS WITH THE BOTTOM ROW: ITS TICK
        % LABELS ARE SUPPRESSED, OTHERWISE THEY COLLIDE WITH THE BOTTOM
        % ROW's PANEL TITLES.
        set(ax,'XTickLabel',[]);
    end
    title(ax,sprintf('(%c) %g dB',char(96+ip),snr), ...
        'FontName',C.font,'FontSize',11,'FontWeight','normal','Interpreter','none');
    pv_legend(ax,h,C.arm_display_pc,rounds,Y,[],[]);
    src{ip} = {rounds, Y}; %#ok<AGROW>
    for ia = 1:nA
        for it = 1:numel(rounds)
            drows{end+1} = {snr, rounds(it), arms{ia}, Y(ia,it)}; %#ok<AGROW>
        end
    end
end
cap = { ...
  'the per-round NMSE (the mean over the 40 channels, the linear NMSE first and then 10log10) OF THE FOUR PC BUILDS ON THE SAME OBSERVATION.', ...
  'the budget is 30 OUTER ITERATIONS FOR EVERY BUILD and EVERY round is marked; the top row shares the x axis with the bottom row.', ...
  'the four SNRs shown are 0, 10, 20 and 30 dB; the full 7 x 30 grid is in results/trajectory_by_snr_round.csv.'};
pv_caption(fig,cap);
files = pv_export_rows(fig,C,'nmse_trajectory_vs_round_ntn', ...
    {'the_snr_dB','the_round','the_arm','the_nmse_dB'},drows, ...
    'the per-round NMSE trajectory of the four PC builds');
end
% =========================================================================
function files = pv_fig6(C)
% FIGURE 6: THE PAIRED GAIN paper_rel VS b = 0.01.
files = pv_gain_figure(C,'PC-SBL(paper_rel)','PC-SBL', ...
    'gain_paper_rel_vs_b001_ntn', ...
    'Paired gain of PC-SBL (paper_rel) against PC-SBL (b = 0.01)', ...
    { ...
    'the SAME 40 NTN channels and the SAME compensated observation for both builds;', ...
    'the gain is NMSE_dB(b = 0.01) - NMSE_dB(paper_rel), so POSITIVE MEANS paper_rel IS BETTER.', ...
    'the paired bootstrap resamples the CHANNEL (9999 replicates, seed 391028001); the intervals are POINTWISE (no family-wise correction).', ...
    'the zero line is drawn: the question is WHERE the gain becomes significant.'});
end
% =========================================================================
function files = pv_fig7(C)
% FIGURE 7: THE PAIRED GAIN BG+MRF VS BG.
files = pv_gain_figure(C,'BG+MRF','BG', ...
    'gain_mrf_vs_bg_ntn', ...
    'Paired gain of BG+MRF against BG', ...
    { ...
    'the SAME 40 NTN channels and the SAME compensated observation for both arms;', ...
    'the gain is NMSE_dB(BG) - NMSE_dB(BG+MRF), so POSITIVE MEANS BG+MRF IS BETTER.', ...
    'the paired bootstrap resamples the CHANNEL (9999 replicates, seed 391028001); the intervals are POINTWISE (no family-wise correction).', ...
    'the zero line is drawn: the question is WHERE the gain becomes significant.'});
end
% =========================================================================
function files = pv_gain_figure(C,arm_new,arm_ref,figname,title_txt,cap)
[hdr,rows] = pv_read(fullfile(C.res_dir,'gains_by_snr.csv'));
snrs = pv_snrs(rows,hdr);
Y = nan(1,numel(snrs)); LO = Y; HI = Y;
for r = 1:size(rows,1)
    if ~strcmp(pv_str(rows(r,:),hdr,'the_arm_new'),arm_new), continue; end
    if ~strcmp(pv_str(rows(r,:),hdr,'the_arm_reference'),arm_ref), continue; end
    is = find(snrs==pv_num(rows(r,:),hdr,'the_snr_dB'),1);
    if isempty(is), continue; end
    Y(is) = pv_num(rows(r,:),hdr,'the_mean_gain_dB');
    LO(is) = pv_num(rows(r,:),hdr,'the_ci95_lo_dB');
    HI(is) = pv_num(rows(r,:),hdr,'the_ci95_hi_dB');
end
fig = pv_newfig();
ax = pv_axes(fig,C,[0.085 0.300 0.735 0.645]);
lab = {sprintf('%s vs %s',arm_new,arm_ref)};
% THE GAIN CURVE WEARS **THE COLOUR OF THE "NEW" ARM**, SO IT CAN BE
% READ AGAINST THE OTHER FIGURES OF THE ROUND.
ic = find(strcmp(C.arm_names,arm_new),1);
if isempty(ic), ic = 1; end
gcol = C.arm_color(ic,:);
h = pv_plot(ax,snrs,Y,LO,HI,C,lab,{arm_new},gcol);
plot(ax,[min(snrs) max(snrs)],[0 0],':','Color',[0.35 0.35 0.35],'LineWidth',1.2,'HandleVisibility','off');
yl = pv_ylim(Y,LO,HI);
yl = [min([yl(1),0]), max([yl(2),0])];
set(ax,'YLim',yl,'XTick',snrs);
grid(ax,'on');
xlabel(ax,'Observation SNR (dB)','FontName',C.font,'FontSize',13);
ylabel(ax,'Paired gain (dB)','FontName',C.font,'FontSize',13);
title(ax,title_txt,'FontName',C.font,'FontSize',11.5,'FontWeight','normal','Interpreter','none');
pv_legend(ax,h,lab,snrs,Y,LO,HI);
pv_caption(fig,cap);
drows = {};
for is = 1:numel(snrs)
    drows{end+1} = {snrs(is), arm_new, arm_ref, Y(is), LO(is), HI(is)}; %#ok<AGROW>
end
files = pv_export_rows(fig,C,figname, ...
    {'the_snr_dB','the_arm_new','the_arm_reference','the_mean_gain_dB', ...
     'the_ci95_lo_dB','the_ci95_hi_dB'},drows, ...
    sprintf('the paired gain of %s against %s',arm_new,arm_ref));
end
% =========================================================================
function files = pv_fig8(C)
% FIGURE 8: THE WALL CLOCK AND THE ACTUAL ITERATIONS.
[hdr,rows] = pv_read(fullfile(C.res_dir,'cost_by_snr.csv'));
snrs = pv_snrs(rows,hdr);
arms = C.arm_names;
nA = numel(arms);
W = nan(nA,numel(snrs)); IT = W;
for r = 1:size(rows,1)
    ia = find(strcmp(arms,pv_str(rows(r,:),hdr,'the_arm')),1);
    is = find(snrs==pv_num(rows(r,:),hdr,'the_snr_dB'),1);
    if isempty(ia) || isempty(is), continue; end
    W(ia,is) = pv_num(rows(r,:),hdr,'the_mean_wall_s');
    IT(ia,is) = pv_num(rows(r,:),hdr,'the_mean_iters');
end
fig = pv_newfig();
ax1 = pv_axes(fig,C,[0.085 0.620 0.735 0.320]);
ax2 = pv_axes(fig,C,[0.085 0.200 0.735 0.320]);
h1 = pv_plot(ax1,snrs,W,[],[],C,C.arm_display,arms);
h2 = pv_plot(ax2,snrs,IT,[],[],C,C.arm_display,arms);
set(ax1,'YScale','log');
ylw = pv_ylim(W,[],[]);
% A LOG AXIS HAS NO NEGATIVE LOWER LIMIT (MATLAB IGNORES IT AND WARNS),
% SO THE PADDED LOWER BOUND IS CLAMPED TO HALF THE SMALLEST VALUE.
wmin = min(W(:));
if isfinite(wmin) && wmin > 0, ylw(1) = max(ylw(1), 0.5*wmin); end
set(ax1,'YLim',ylw,'XTick',snrs);
% THE ITERATIONS PANEL IS **ZERO-BASED** (0 .. 33): EVERY ARM OF THIS
% ROUND RAN THE FULL BUDGET, AND AN AUTO-SCALED AXIS WOULD DRAW SEVEN
% FLAT LINES AT 30 ON A +-0.3 WINDOW, WHICH SAYS NOTHING. THE ZERO-BASED
% AXIS MAKES "ALL OF THEM RAN THE FULL 30" THE VISIBLE READING, AND AN
% ARM THAT HAD STOPPED EARLY WOULD STILL BE VISIBLE.
it_max = max(IT(:));
if ~isfinite(it_max) || it_max < 1, it_max = 1; end
set(ax2,'YLim',[0 max(33, 1.1*it_max)],'XTick',snrs);
grid(ax1,'on'); grid(ax2,'on');
ylabel(ax1,'mean wall clock per slot (s)','FontName',C.font,'FontSize',11);
ylabel(ax2,'mean actual outer iterations','FontName',C.font,'FontSize',11);
xlabel(ax2,'Observation SNR (dB)','FontName',C.font,'FontSize',12);
title(ax1,'(a) the wall clock (LOG SCALE)', ...
    'FontName',C.font,'FontSize',11,'FontWeight','normal','Interpreter','none');
title(ax2,'(b) the actual outer iterations (the budget is 30)', ...
    'FontName',C.font,'FontSize',11,'FontWeight','normal','Interpreter','none');
pv_legend(ax1,h1,C.arm_display,snrs,W,[],[]);
pv_legend(ax2,h2,C.arm_display,snrs,IT,[],[]);
cap = { ...
  'the wall clock of the FIVE REUSED ARMS was measured in the PARENT ROUNDS (the two fitted builds here),', ...
  'so it COMPARES HARDWARE AND LOAD, NOT JUST THE ALGORITHMS.', ...
  'the actual iterations are the outer rounds the arm really ran (below 30 means it STOPPED EARLY on its own rule).', ...
  'the wall clock is a REPORTED METRIC of this project, not a performance claim about the algorithms.'};
pv_caption(fig,cap);
files = pv_export(fig,C,'cost_wall_and_iters_ntn','SNR_dB',C.arm_names, ...
    {'_mean_wall_s','_mean_iters'},{snrs,W,IT}, ...
    'the wall clock and the actual iterations of the seven arms');
end
% =========================================================================
function fig = pv_newfig()
fig = figure('Visible','off','Color','w', ...
    'Position',[80 60 1180 760],'Units','pixels');
end
function ax = pv_axes(fig,C,pos)
ax = axes('Parent',fig,'Units','normalized','Position',pos, ...
    'FontName',C.font,'FontSize',12,'LineWidth',1.0,'Box','on');
hold(ax,'on');
end
function h = pv_plot(ax,x,Y,LO,HI,C,labels,keys,colors)
% PLOT THE CURVES (AND THE BANDS WHEN THEY EXIST) AND RETURN THE HANDLES
% **IN THE ORDER OF THE ARM LIST** (THE LEGEND IS BOUND TO THEM).
%
% keys ARE THE **ARM NAMES** OF THE ROWS: THE COLOUR, THE LINE STYLE AND
% THE MARKER ARE LOOKED UP **BY NAME**, NOT BY THE ROW INDEX, SO THAT THE
% SAME ARM WEARS THE SAME STYLE IN EVERY FIGURE OF THE ROUND (THE PC
% FAMILY'S FIGURES PLOT FOUR ARMS AND THE SEVEN-ARM FIGURE PLOTS SEVEN,
% AND AN INDEX-BASED LOOKUP WOULD SHIFT THE STYLES).
if nargin < 8 || isempty(keys), keys = labels; end
if nargin < 9, colors = []; end
[col,ls,mk] = pv_style(C,keys);
nA = size(Y,1);
h = [];
for ia = 1:nA
    if ~any(isfinite(Y(ia,:))), continue; end
    if ~isempty(LO) && all(isfinite(LO(ia,:)))
        patch(ax,x,HI(ia,:),LO(ia,:),col(ia,:), ...
            'FaceAlpha',0.10,'EdgeColor','none','HandleVisibility','off');
    end
    hh = plot(ax,x,Y(ia,:),'-','Color',col(ia,:), ...
        'LineWidth',1.9,'LineStyle',ls{ia},'Marker',mk{ia}, ...
        'MarkerSize',6,'MarkerFaceColor','none','MarkerEdgeColor',col(ia,:));
    set(hh,'DisplayName',labels{ia});
    h(end+1) = hh; %#ok<AGROW>
end
if ~isempty(colors) && size(colors,1)==nA
    for ia = 1:numel(h)
        set(h(ia),'Color',colors(ia,:),'MarkerEdgeColor',colors(ia,:));
    end
end
ax.XAxis.Exponent = 0; ax.YAxis.Exponent = 0;
end
% ------------------------------------------------------------------------
function [col,ls,mk] = pv_style(C,keys)
% THE STYLE OF EVERY ARM, **BY NAME**. AN UNKNOWN NAME FALLS BACK ON THE
% FIRST ARM (AND THE CALLER ALWAYS PASSES A KNOWN NAME).
n = numel(keys);
col = zeros(n,3); ls = cell(1,n); mk = cell(1,n);
for i = 1:n
    k = find(strcmp(C.arm_names,keys{i}),1);
    if isempty(k), k = 1; end
    col(i,:) = C.arm_color(k,:);
    ls{i} = C.arm_ls{k};
    mk{i} = C.arm_marker{k};
end
end
function yl = pv_ylim(Y,LO,HI)
v = Y(:); v = v(isfinite(v));
if isempty(v), v = [-30 0]; end
yl = [min(v), max(v)];
if ~isempty(LO)
    w = LO(:); w = w(isfinite(w));
    if ~isempty(w), yl = [min(yl(1),min(w)), max(yl(2),max(w))]; end
end
if ~isempty(HI)
    w = HI(:); w = w(isfinite(w));
    if ~isempty(w), yl = [min(yl(1),min(w)), max(yl(2),max(w))]; end
end
% THE PAD IS **PROPORTIONAL**: A FIXED FLOOR (e.g. 0.6) WOULD DRAW A RATE
% IN [0, 0.01] ON A +-0.6 AXIS AND HIDE THE WHOLE EFFECT.
rng = max(yl)-min(yl);
if rng <= 0, pad = 0.5; else, pad = 0.08*rng; end
yl = [min(yl)-pad, max(yl)+pad];
end
function pv_legend(ax,hMain,labels,snrs,Y,LO,HI)
% THE FIRST CANDIDATE LOCATION WHOSE BOX DOES NOT CONTAIN A DATA POINT;
% THE LEGEND IS **EXPLICITLY BOUND** TO THE DATA HANDLES.
if isempty(hMain), return; end
cands = {'northeast','northwest','southeast','southwest','north','south', ...
         'east','west','best'};
yl = get(ax,'YLim'); xl = get(ax,'XLim');
loc = '';
for k = 1:numel(cands)
    box = pv_box(cands{k},xl,yl);
    if isempty(box), continue; end
    bad = false;
    for ia = 1:size(Y,1)
        x = snrs(:); y = Y(ia,:)';
        if isempty(LO)
            lo = nan(size(y)); hi = nan(size(y));
        else
            lo = LO(ia,:)'; hi = HI(ia,:)';
        end
        for i = 1:numel(x)
            if ~isfinite(x(i)) || ~isfinite(y(i)), continue; end
            if x(i)>=box(1) && x(i)<=box(3) && y(i)>=box(2) && y(i)<=box(4)
                bad = true; break;
            end
            if isfinite(lo(i)) && x(i)>=box(1) && x(i)<=box(3) && lo(i)>=box(2) && lo(i)<=box(4)
                bad = true; break;
            end
            if isfinite(hi(i)) && x(i)>=box(1) && x(i)<=box(3) && hi(i)>=box(2) && hi(i)<=box(4)
                bad = true; break;
            end
        end
        if bad, break; end
    end
    if ~bad, loc = cands{k}; break; end
end
if isempty(loc), loc = 'best'; end
lg = legend(hMain,labels,'Location',loc);
set(lg,'FontName','Times New Roman','FontSize',10.5,'Box','off','Interpreter','none');
end
function b = pv_box(loc,xl,yl)
w = 0.34; h = 0.30;
switch loc
    case 'northeast', b = [xl(2)-w*(xl(2)-xl(1)), yl(2)-h*(yl(2)-yl(1)), xl(2), yl(2)];
    case 'northwest', b = [xl(1), yl(2)-h*(yl(2)-yl(1)), xl(1)+w*(xl(2)-xl(1)), yl(2)];
    case 'southeast', b = [xl(2)-w*(xl(2)-xl(1)), yl(1), xl(2), yl(1)+h*(yl(2)-yl(1))];
    case 'southwest', b = [xl(1), yl(1), xl(1)+w*(xl(2)-xl(1)), yl(1)+h*(yl(2)-yl(1))];
    otherwise, b = [];
end
end
function pv_caption(fig,cap)
% THE CAPTION IS **THREE OR FOUR SHORT LINES** ON AN INVISIBLE FULL-
% FIGURE AXES: A SINGLE LONG LINE IS CENTRED AND THEREFORE **CUT AT BOTH
% ENDS** (IT LOOKS LIKE THE TEXT WAS EATEN).
axc = axes('Parent',fig,'Position',[0 0 1 1],'Visible','off','Color','none', ...
    'XColor','none','YColor','none');
text(axc,0.5,0.004,cap,'Units','normalized','HorizontalAlignment','center', ...
    'VerticalAlignment','bottom','FontName','Times New Roman','FontSize',9, ...
    'Interpreter','none');
end
function files = pv_export(fig,C,figname,xname,arms,suffixes,src,src_desc)
% BUILD THE SOURCE ROWS FROM THE PACK AND EXPORT.
%   src = {x, M1, M2, ..., Mk} AND suffixes HAS k ENTRIES: THE SOURCE
%   TABLE HAS THE COLUMN xname FOLLOWED, FOR EVERY ARM, BY THE k MATRICES
%   (IN THE ORDER OF suffixes). THE HEADER IS BUILT FROM THE SAME LIST,
%   SO THE COLUMNS CANNOT SHIFT.
k = numel(suffixes);
assert(numel(src)==k+1,'PV:EXPORT', ...
    'the source pack of %s has %d entries, expected %d',figname,numel(src),k+1);
x = src{1};
nA = numel(arms);
hdr = {xname, 'the_arm'};
for j = 1:k
    hdr{end+1} = suffixes{j}; %#ok<AGROW>
end
rows = {};
for is = 1:numel(x)
    for ia = 1:nA
        r = {x(is), arms{ia}};
        for j = 1:k
            M = src{j+1};
            if isempty(M), r{end+1} = NaN; else, r{end+1} = M(ia,is); end %#ok<AGROW>
        end
        rows{end+1} = r; %#ok<AGROW>
    end
end
files = pv_export_rows(fig,C,figname,hdr,rows,src_desc);
end
function files = pv_export_rows(fig,C,figname,src_hdr,rows,src_desc)
figdir = C.fig_dir; datadir = C.data_dir;
if ~exist(figdir,'dir'), mkdir(figdir); end
if ~exist(datadir,'dir'), mkdir(datadir); end
set(fig,'PaperUnits','inches');
pos = get(fig,'Position');
W = pos(3)/96; H = pos(4)/96;
set(fig,'PaperSize',[W H],'PaperPosition',[0 0 W H]);
base = fullfile(figdir,figname);
print(fig,'-dpng','-r300',[base '.png']);
print(fig,'-dpdf','-painters',[base '.pdf']);
savefig(fig,[base '.fig']);
close(fig);
nt6_write_table(fullfile(datadir,[figname '_source.csv']),src_hdr,rows);
D = struct();
D.the_description = src_desc;
D.the_header = src_hdr;
D.the_rows = rows;
save(fullfile(datadir,[figname '_source.mat']),'D','-v7');
files = {[base '.png'],[base '.pdf'],[base '.fig'], ...
    fullfile(datadir,[figname '_source.csv'])};
end
function [hdr,rows] = pv_read(fn)
[hdr,rows] = nt6_read_csv(fn);
end
function snrs = pv_snrs(rows,hdr)
v = [];
for i = 1:size(rows,1)
    v(end+1) = pv_num(rows(i,:),hdr,'the_snr_dB'); %#ok<AGROW>
end
snrs = sort(unique(v));
end
function v = pv_num(row,hdr,name)
c = find(strcmp(hdr,name),1);
assert(~isempty(c),'PV:FIG','the column %s is missing',name);
v = str2double(char(row{c}));
end
function s = pv_str(row,hdr,name)
c = find(strcmp(hdr,name),1);
assert(~isempty(c),'PV:FIG','the column %s is missing',name);
s = char(row{c});
end
