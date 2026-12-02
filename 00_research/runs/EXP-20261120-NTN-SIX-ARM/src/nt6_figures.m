function F = nt6_figures(C, which)
%NT6_FIGURES -- THE SIX-ALGORITHM FIGURE AND THE GAIN FIGURE.
%
% IDENTITY: EXP-20261120-NTN-SIX-ARM (AND ITS DERIVED CURVE ROUND)
%
% THE FIGURES ARE DRAWN **FROM THE SUMMARY TABLE ON DISK** (results/
% summary_by_snr.csv AND results/gains_by_snr.csv), NOT FROM ANY IN-MEMORY
% ARRAY, SO THE PLOT AND THE TABLE CANNOT DISAGREE. THE SOURCE DATA IS
% WRITTEN NEXT TO IT, SO THE FIGURE CAN BE RE-COMPUTED INDEPENDENTLY.
%
% FIGURE 1: THE SIX ARMS' NMSE (dB) AGAINST THE SNR, WITH THE 95 %
%   CHANNEL-BOOTSTRAP BANDS.
% FIGURE 2: THE PAIRED GAINS (BG+MRF MINUS EVERY OTHER ARM, IN dB) AGAINST
%   THE SNR, WITH THE SAME BANDS. THE ZERO LINE IS DRAWN, BECAUSE THE
%   QUESTION OF THIS FIGURE IS **WHERE** THE GAIN CROSSES ZERO.
%
% THE LEGEND NEVER COVERS THE DATA: THE CANDIDATE LOCATIONS ARE TESTED
% AGAINST THE DATA POINTS AND THE FIRST FREE ONE IS USED; IF NONE IS FREE
% THE LEGEND GOES OUTSIDE THE AXES.
%
% NO annotation() (IT IS NOT AVAILABLE IN A HEADLESS MATLAB ON THIS
% MACHINE): THE CAPTION IS A TEXT OBJECT WITH NORMALIZED UNITS.
if nargin<2 || isempty(which), which = 'main'; end
which = lower(which);
arm_names = C.arm_names;
arm_color = C.arm_color;
arm_ls = C.arm_ls;
arm_marker = C.arm_marker;
figdir = fullfile(C.root,'figures');
datadir = fullfile(C.root,'data');
if ~exist(figdir,'dir'), mkdir(figdir); end
if ~exist(datadir,'dir'), mkdir(datadir); end

% ---- READ THE TABLES FROM DISK ----------------------------------------
if strcmp(which,'main')
    fn = fullfile(C.res_dir,'summary_by_snr.csv');
    assert(exist(fn,'file')==2,'NT6:FIG','the summary %s is missing',fn);
    [hdr, rows] = nt6_read_csv(fn);
    snr = sort(unique(local_num_col(rows,hdr,'the_snr_dB')));
    nA = numel(arm_names);
    Y = nan(nA,numel(snr)); LO = Y; HI = Y; ML = Y; NC = zeros(1,numel(snr));
    for r = 1:size(rows,1)
        ia = find(strcmp(arm_names, local_str(rows(r,:),hdr,'the_arm')), 1);
        is = find(snr==local_num(rows(r,:),hdr,'the_snr_dB'), 1);
        if isempty(ia) || isempty(is), continue; end
        Y(ia,is)  = local_num(rows(r,:),hdr,'the_nmse_dB');
        LO(ia,is) = local_num(rows(r,:),hdr,'the_ci95_lo_dB');
        HI(ia,is) = local_num(rows(r,:),hdr,'the_ci95_hi_dB');
        ML(ia,is) = local_num(rows(r,:),hdr,'the_mean_nmse_linear');
        NC(is) = local_num(rows(r,:),hdr,'the_n_common_valid');
    end
    cap = local_caption(C, 'main');
    figname = 'nmse_vs_snr_six_algorithms_ntn';
    ylab = 'NMSE (dB)';
    title_txt = sprintf(['NMSE against the observation SNR: the six algorithms on the ' ...
        'NTN-CDL-B channel (the integer-grid path-grid target)']);
    plot_rows = Y; plot_lo = LO; plot_hi = HI;
    labels = arm_names;
    xtitle = 'Observation SNR (dB)';
else
    fn = fullfile(C.res_dir,'gains_by_snr.csv');
    assert(exist(fn,'file')==2,'NT6:FIG','the gains table %s is missing',fn);
    [hdr, rows] = nt6_read_csv(fn);
    snr = sort(unique(local_num_col(rows,hdr,'the_snr_dB')));
    refs = {};
    for r = 1:size(rows,1)
        a = local_str(rows(r,:),hdr,'the_arm_reference');
        if ~any(strcmp(refs,a)), refs{end+1} = a; end %#ok<AGROW>
    end
    nA = numel(refs);
    Y = nan(nA,numel(snr)); LO = Y; HI = Y;
    for r = 1:size(rows,1)
        ia = find(strcmp(refs, local_str(rows(r,:),hdr,'the_arm_reference')), 1);
        is = find(snr==local_num(rows(r,:),hdr,'the_snr_dB'), 1);
        if isempty(ia) || isempty(is), continue; end
        Y(ia,is)  = local_num(rows(r,:),hdr,'the_mean_gain_dB');
        LO(ia,is) = local_num(rows(r,:),hdr,'the_ci95_lo_dB');
        HI(ia,is) = local_num(rows(r,:),hdr,'the_ci95_hi_dB');
    end
    cap = local_caption(C, 'gains');
    figname = 'paired_gain_vs_snr_ntn';
    ylab = 'Paired gain (dB)';
    title_txt = sprintf(['Paired gain of BG+MRF against every other arm ' ...
        '(positive = BG+MRF better; the band is the 95%% channel bootstrap)']);
    plot_rows = Y; plot_lo = LO; plot_hi = HI;
    labels = refs;
    xtitle = 'Observation SNR (dB)';
end

% ---- THE FIGURE ----------------------------------------------------------
fig = figure('Visible','off','Color','w', ...
    'Position',[80 60 1180 760],'Units','pixels');
ax = axes('Parent',fig,'Units','normalized','Position',[0.085 0.300 0.735 0.645], ...
    'FontName',C.font,'FontSize',12,'LineWidth',1.0,'Box','on');
hold(ax,'on');
yl = [min(LO(:)), max(HI(:))];
yl = yl(isfinite(yl));
if isempty(yl), yl = [-30 0]; end
if strcmp(which,'gains')
    yl = [min([yl(1),0]), max([yl(2),0])];
end
pad = max(0.6,0.08*(max(yl)-min(yl)));
ylim = [min(yl)-pad, max(yl)+pad];
hMain = [];
for ia = 1:nA
    if ~any(isfinite(plot_rows(ia,:))), continue; end
    patch(ax, snr, plot_hi(ia,:), plot_lo(ia,:), arm_color(ia,:), ...
        'FaceAlpha',0.10,'EdgeColor','none','HandleVisibility','off');
    h = plot(ax, snr, plot_rows(ia,:), '-', 'Color',arm_color(ia,:), ...
        'LineWidth',1.9,'LineStyle',arm_ls{ia},'Marker',arm_marker{ia}, ...
        'MarkerSize',6,'MarkerFaceColor','none','MarkerEdgeColor',arm_color(ia,:), ...
        'DisplayName',labels{ia});
    hMain(end+1) = h; %#ok<AGROW>
end
if strcmp(which,'gains')
    plot(ax, [min(snr) max(snr)], [0 0], ':', 'Color',[0.35 0.35 0.35], ...
        'LineWidth',1.2,'HandleVisibility','off');
end
grid(ax,'on');
set(ax,'XLim',[min(snr) max(snr)],'YLim',ylim, 'XTick',snr,'XMinorTick','off');
xlabel(ax, xtitle,'FontName',C.font,'FontSize',13);
ylabel(ax, ylab,'FontName',C.font,'FontSize',13);
title(ax, title_txt, 'FontName',C.font,'FontSize',11.5,'FontWeight','normal','Interpreter','none');
ax.XAxis.Exponent = 0; ax.YAxis.Exponent = 0;
% ---- THE LEGEND (THE FIRST FREE LOCATION, EXPLICIT HANDLES) --------------
loc = local_legend_place(ax, snr, plot_rows, plot_lo, plot_hi);
if strcmp(loc,'outside')
    lg = legend(hMain, labels, 'Location','eastoutside');
else
    lg = legend(hMain, labels, 'Location',loc);
end
set(lg,'FontName',C.font,'FontSize',10.5,'Box','off','Interpreter','none');
% ---- THE CAPTION (A TEXT OBJECT: annotation() IS NOT AVAILABLE HERE) ----
text(ax, 0.5, -0.205, cap, 'Units','normalized','HorizontalAlignment','center', ...
    'VerticalAlignment','top','FontName',C.font,'FontSize',9.5,'Interpreter','none');
% ---- THE EXPORTS (print() WITH AN EXPLICIT PAPER SIZE: THE CANVAS IS EXACT)
set(fig,'PaperUnits','inches');
pos = get(fig,'Position');
W = pos(3)/96; H = pos(4)/96;
set(fig,'PaperSize',[W H],'PaperPosition',[0 0 W H]);
base = fullfile(figdir,figname);
print(fig, '-dpng', '-r300', [base '.png']);
print(fig, '-dpdf', '-painters', [base '.pdf']);
savefig(fig, [base '.fig']);
close(fig);
% ---- THE SOURCE DATA ------------------------------------------------------
out = {'SNR_dB'};
for ia = 1:nA
    out{end+1} = [labels{ia} '_dB']; %#ok<AGROW>
    out{end+1} = [labels{ia} '_ci95_lo_dB']; %#ok<AGROW>
    out{end+1} = [labels{ia} '_ci95_hi_dB']; %#ok<AGROW>
end
drows = {};
for is = 1:numel(snr)
    r = {snr(is)};
    for ia = 1:nA
        r = [r, plot_rows(ia,is), plot_lo(ia,is), plot_hi(ia,is)]; %#ok<AGROW>
    end
    drows{end+1} = r; %#ok<AGROW>
end
nt6_write_table(fullfile(datadir,[figname '_source.csv']), out, drows);
D = struct();
D.snr_dB = snr; D.the_labels = labels;
D.the_value_dB = plot_rows; D.the_ci95_lo_dB = plot_lo; D.the_ci95_hi_dB = plot_hi;
D.the_caption = cap; D.the_legend_location = loc;
save(fullfile(datadir,[figname '_source.mat']),'D','-v7');
F = struct();
F.the_figure_files = {[base '.png'],[base '.pdf'],[base '.fig']};
F.the_source_data = fullfile(datadir,[figname '_source.csv']);
F.the_caption = cap; F.the_legend_location = loc;
end
% =========================================================================
function cap = local_caption(C, which)
% THE CAPTION IS **THREE SHORT LINES**: A SINGLE LONG LINE IS CENTRED AND
% THEREFORE **CUT AT BOTH ENDS** (IT LOOKS LIKE THE TEXT WAS EATEN).
if strcmp(which,'gains')
    cap = { ...
      sprintf('the SAME %d NTN channels and the SAME compensated observation as the 3-point round; the SNR grid is 0:5:30 dB in 5 dB steps.', local_n_channels(C)), ...
      'the paired bootstrap resamples the CHANNEL (9999 replicates); the intervals are pointwise (no family-wise correction).', ...
      'the target is the INTEGER-GRID PATH GRID (a proxy): the absolute levels are NOT comparable with the TDL-C figure.'};
else
    cap = { ...
      sprintf('the NTN-CDL-B channel (S-band LEO downlink), %d channels, the SNR grid 0:5:30 dB; Q = %d candidate cells, P = %d measurements.', local_n_channels(C), local_q(C), local_p(C)), ...
      'the public satellite Doppler is COMPENSATED (perfect knowledge, no estimator); the NMSE is on the full 128 x 1024 grid.', ...
      'the target is the INTEGER-GRID PATH GRID (a proxy): the absolute levels are NOT comparable with the TDL-C figure; the bands are the 95% channel bootstrap intervals.', ...
      'CAUTION: PC-SBL is the source round''s PC_CANDIDATE_UAMPE (b = 0.01), a KNOWN-DEFECTIVE build => its plateau is an inherited defect, NOT evidence against the PC prior.'};
end
end
% =========================================================================
function n = local_n_channels(C)
[hdr, rows] = nt6_read_csv(fullfile(C.res_dir,'summary_by_snr.csv'));
v = local_num_col(rows,hdr,'the_n_common_valid');
n = max(v);
end
function q = local_q(C)
% THE CANDIDATE-CELL COUNT AND THE MEASUREMENT COUNT LIVE IN THE PER-CASE
% TABLE (THE SUMMARY TABLE HAS NEITHER).
[hdr, rows] = nt6_read_csv(fullfile(C.res_dir,'per_case_all.csv'));
q = local_num(rows(1,:),hdr,'the_Q');
end
function p = local_p(C)
[hdr, rows] = nt6_read_csv(fullfile(C.res_dir,'per_case_all.csv'));
p = local_num(rows(1,:),hdr,'the_P');
end
% =========================================================================
function v = local_num(row, hdr, name)
c = find(strcmp(hdr,name),1);
assert(~isempty(c),'NT6:FIG','the column %s is missing',name);
v = str2double(char(row{c}));
end
function s = local_str(row, hdr, name)
c = find(strcmp(hdr,name),1);
assert(~isempty(c),'NT6:FIG','the column %s is missing',name);
s = char(row{c});
end
function v = local_num_col(rows, hdr, name)
v = [];
for i = 1:size(rows,1)
    v(end+1) = local_num(rows(i,:),hdr,name); %#ok<AGROW>
end
end
% =========================================================================
function loc = local_legend_place(ax, snr, Y, LO, HI)
% THE FIRST CANDIDATE LOCATION WHOSE BOX DOES NOT CONTAIN A DATA POINT.
cands = {'northeast','northwest','southeast','southwest','east'};
yl = get(ax,'YLim'); xl = get(ax,'XLim');
for k = 1:numel(cands)
    box = local_box(cands{k}, xl, yl);
    if isempty(box), continue; end
    bad = false;
    for ia = 1:size(Y,1)
        x = snr(:); y = Y(ia,:)'; lo = LO(ia,:)'; hi = HI(ia,:)';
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
    if ~bad, loc = cands{k}; return; end
end
loc = 'outside';
end
% =========================================================================
function b = local_box(loc, xl, yl)
w = 0.34; h = 0.30;
switch loc
    case 'northeast', b = [xl(2)-w*(xl(2)-xl(1)), yl(2)-h*(yl(2)-yl(1)), xl(2), yl(2)];
    case 'northwest', b = [xl(1), yl(2)-h*(yl(2)-yl(1)), xl(1)+w*(xl(2)-xl(1)), yl(2)];
    case 'southeast', b = [xl(2)-w*(xl(2)-xl(1)), yl(1), xl(2), yl(1)+h*(yl(2)-yl(1))];
    case 'southwest', b = [xl(1), yl(1), xl(1)+w*(xl(2)-xl(1)), yl(1)+h*(yl(2)-yl(1))];
    otherwise, b = [];
end
end
