function F = og_figures(C)
%OG_FIGURES -- THE FOUR FIGURES OF EXP-20261122-NTN-OFFGRID.
%
% IDENTITY: EXP-20261122-NTN-OFFGRID
%
% EVERY FIGURE'S SOURCE DATA IS WRITTEN BESIDE IT (data/<name>_source.csv),
% BUILT **IN THE SAME LOOP** THAT PLOTS IT, SO THE TABLE AND THE FIGURE
% CANNOT DIVERGE.
%
% THE FIGURES:
%   1 nmse_two_worlds_vs_snr_ntn       THE HEADLINE: THE PROXY WORLD (THE
%                                     PROGRAM's OWN RESULT) AGAINST THE
%                                     CONTINUOUS WORLD, THE SAME SEVEN ARMS.
%   2 nmse_occupied_two_worlds_ntn     THE OCCUPIED-CELL NMSE OF THE SAME
%                                     TWO WORLDS.
%   3 gain_mrf_vs_bg_two_criteria_ntn  THE BG+MRF-OVER-BG PAIRED GAIN IN THE
%                                     TWO WORLDS AND THE TWO CRITERIA.
%   4 floor_and_proxy_fidelity_ntn     THE PER-CASE FLOORS: THE SPLIT
%                                     CONVENTION (THE OBSERVATION
%                                     CONVENTION) AND THE MATCHED-FILTER
%                                     (DD-DOMAIN) CONVENTION (THE
%                                     DIAGNOSTIC).
%
% NO NON-ASCII LITERAL APPEARS IN THIS SOURCE.
F = struct();
F.the_figures = {};
S = og_summary(C);
if isempty(S)
    error('OG:FIG','the summary table is missing (run the STATS stage first)');
end
arms = C.arm_names;
snrs = S.snrs;
F = local_fig_worlds(C,S,arms,snrs,F);
F = local_fig_occupied(C,S,arms,snrs,F);
F = local_fig_gains(C,S,arms,snrs,F);
F = local_fig_floor(C,S,arms,snrs,F);
end
% ======================================================================
% THE SUMMARY READER
% ======================================================================
function S = og_summary(C)
S = struct();
fn = fullfile(C.res_dir,'summary_by_snr.csv');
if exist(fn,'file')~=2, return; end
[hdr, rows] = nt6_read_csv(fn);
w = find(strcmp(hdr,'the_world_id'),1);
s = find(strcmp(hdr,'the_scorer'),1);
a = find(strcmp(hdr,'the_arm'),1);
n = find(strcmp(hdr,'the_snr_dB'),1);
d = find(strcmp(hdr,'the_nmse_dB'),1);
lo = find(strcmp(hdr,'the_ci95_lo_dB'),1);
hi = find(strcmp(hdr,'the_ci95_hi_dB'),1);
oc = find(strcmp(hdr,'the_occ_nmse_dB'),1);
S.snrs = unique(str2double(rows(:,n)));
S.world = rows(:,w); S.scorer = rows(:,s); S.arm = rows(:,a);
S.snr = str2double(rows(:,n)); S.db = str2double(rows(:,d));
S.lo = str2double(rows(:,lo)); S.hi = str2double(rows(:,hi));
S.occ = str2double(rows(:,oc));
S.g = og_gain_table(C);
S.floor = og_floor_table(C);
end
% ======================================================================
% FIGURE 1 -- THE TWO WORLDS
% ======================================================================
function F = local_fig_worlds(C,S,arms,snrs,F)
fig = figure('Position',[100 100 1700 620],'Color','w');
combos = {'GRID','SC_I','(a) the proxy world (the integer-grid target)'; ...
          'OFFGRID','SC_C','(b) the continuous world (the off-grid target)'};
hdr = {'the_SNR_dB'}; rows = {};
for ip = 1:2
    ax = subplot(1,2,ip); hold(ax,'on');
    world = combos{ip,1}; sc = combos{ip,2};
    for ia = 1:numel(arms)
        [v,lo,hi] = local_series(S,world,sc,arms{ia},snrs);
        if ~any(isfinite(v)), continue; end
        patch(ax,snrs,hi,lo,C.arm_color(ia,:),'FaceAlpha',0.10, ...
            'EdgeColor','none','HandleVisibility','off');
        plot(ax,snrs,v,'-','Color',C.arm_color(ia,:),'LineWidth',1.8, ...
            'LineStyle',C.arm_ls{ia},'Marker',C.arm_marker{ia},'MarkerSize',6, ...
            'MarkerFaceColor','none','MarkerEdgeColor',C.arm_color(ia,:), ...
            'DisplayName',C.arm_display{ia});
        hdr{end+1} = sprintf('%s|%s|%s|dB',world,sc,arms{ia}); %#ok<AGROW>
        hdr{end+1} = sprintf('%s|%s|%s|ci95_lo_dB',world,sc,arms{ia}); %#ok<AGROW>
        hdr{end+1} = sprintf('%s|%s|%s|ci95_hi_dB',world,sc,arms{ia}); %#ok<AGROW>
    end
    grid(ax,'on');
    set(ax,'XLim',[min(snrs) max(snrs)],'XTick',snrs,'XMinorTick','off');
    xlabel(ax,'SNR (dB)','FontName',C.font,'FontSize',13);
    if ip==1, ylabel(ax,'full-grid NMSE (dB)','FontName',C.font,'FontSize',13); end
    title(ax,combos{ip,3},'FontName',C.font,'FontSize',11.5, ...
        'FontWeight','normal','Interpreter','none');
    ax.XAxis.Exponent = 0; ax.YAxis.Exponent = 0;
    if ip==2
        lg = legend(ax,C.arm_display,'Location','eastoutside');
        set(lg,'FontName',C.font,'FontSize',9.5,'Box','off','Interpreter','none');
    end
end
for is = 1:numel(snrs)
    r = {snrs(is)};
    for ic = 2:numel(hdr)
        p = strsplit(hdr{ic},'|');
        v = local_lookup(S,p{1},p{2},p{3},snrs(is),p{4});
        r{end+1} = v; %#ok<AGROW>
    end
    rows{end+1} = r; %#ok<AGROW>
end
text(0.42,-0.10,['The same seven arms, the same channels, the same seeds and the same budget; only the ' ...
    'target convention changes (proxy = integer grid, continuous = fractional-bin split).'], ...
    'Units','normalized','HorizontalAlignment','center','VerticalAlignment','top', ...
    'FontName',C.font,'FontSize',9.5,'Interpreter','none');
F = local_save(C,F,fig,'nmse_two_worlds_vs_snr_ntn',hdr,rows);
end
% ======================================================================
% FIGURE 2 -- THE OCCUPIED-CELL NMSE, THE TWO WORLDS
% ======================================================================
function F = local_fig_occupied(C,S,arms,snrs,F)
fig = figure('Position',[100 100 1700 620],'Color','w');
combos = {'GRID','SC_I','(a) the proxy world (the integer-grid target)'; ...
          'OFFGRID','SC_C','(b) the continuous world (the off-grid target)'};
hdr = {'the_SNR_dB'}; rows = {};
for ip = 1:2
    ax = subplot(1,2,ip); hold(ax,'on');
    world = combos{ip,1}; sc = combos{ip,2};
    for ia = 1:numel(arms)
        v = local_occ_lookup(S,world,sc,arms{ia},snrs);
        if ~any(isfinite(v)), continue; end
        plot(ax,snrs,v,'-','Color',C.arm_color(ia,:),'LineWidth',1.8, ...
            'LineStyle',C.arm_ls{ia},'Marker',C.arm_marker{ia},'MarkerSize',6, ...
            'MarkerFaceColor','none','MarkerEdgeColor',C.arm_color(ia,:), ...
            'DisplayName',C.arm_display{ia});
        hdr{end+1} = sprintf('%s|%s|%s|occ_dB',world,sc,arms{ia}); %#ok<AGROW>
    end
    grid(ax,'on');
    set(ax,'XLim',[min(snrs) max(snrs)],'XTick',snrs,'XMinorTick','off');
    xlabel(ax,'SNR (dB)','FontName',C.font,'FontSize',13);
    if ip==1, ylabel(ax,'occupied-cell NMSE (dB)','FontName',C.font,'FontSize',13); end
    title(ax,combos{ip,3},'FontName',C.font,'FontSize',11.5, ...
        'FontWeight','normal','Interpreter','none');
    ax.XAxis.Exponent = 0; ax.YAxis.Exponent = 0;
    if ip==2
        lg = legend(ax,C.arm_display,'Location','eastoutside');
        set(lg,'FontName',C.font,'FontSize',9.5,'Box','off','Interpreter','none');
    end
end
for is = 1:numel(snrs)
    r = {snrs(is)};
    for ic = 2:numel(hdr)
        p = strsplit(hdr{ic},'|');
        v = local_lookup(S,p{1},p{2},p{3},snrs(is),p{4});
        r{end+1} = v; %#ok<AGROW>
    end
    rows{end+1} = r; %#ok<AGROW>
end
text(0.42,-0.10,['The occupied-cell view of the same two worlds (the error on the cells where the ' ...
    'respective truth is non-zero).'],'Units','normalized','HorizontalAlignment','center', ...
    'VerticalAlignment','top','FontName',C.font,'FontSize',9.5,'Interpreter','none');
F = local_save(C,F,fig,'nmse_occupied_two_worlds_ntn',hdr,rows);
end
% ======================================================================
% FIGURE 3 -- THE PAIRED GAIN, THE TWO WORLDS AND THE TWO CRITERIA
% ======================================================================
function F = local_fig_gains(C,S,arms,snrs,F)
fig = figure('Position',[100 100 1200 720],'Color','w');
ax = axes; hold(ax,'on');
combos = {'GRID','SC_I','the proxy world, the integer-grid criterion'; ...
          'GRID','SC_C','the proxy world, the continuous criterion'; ...
          'OFFGRID','SC_I','the continuous world, the integer-grid criterion'; ...
          'OFFGRID','SC_C','the continuous world, the continuous criterion'};
cols = [0.00 0.35 0.75; 0.60 0.20 0.75; 0.90 0.00 0.35; 0.00 0.60 0.20];
lss = {'-','--','-.',':'};
hdr = {'the_SNR_dB'}; rows = {}; h = [];
for ic = 1:4
    world = combos{ic,1}; sc = combos{ic,2};
    [m,lo,hi] = local_gain_series(S,world,sc,'BG','BG+MRF',snrs);
    patch(ax,snrs,hi,lo,cols(ic,:),'FaceAlpha',0.10,'EdgeColor','none', ...
        'HandleVisibility','off');
    hh = plot(ax,snrs,m,'-','Color',cols(ic,:),'LineWidth',1.9,'LineStyle',lss{ic}, ...
        'Marker','o','MarkerSize',6,'MarkerFaceColor','none', ...
        'MarkerEdgeColor',cols(ic,:),'DisplayName',combos{ic,3});
    h(end+1) = hh; %#ok<AGROW>
    hdr{end+1} = sprintf('%s|%s|gain_dB',world,sc); %#ok<AGROW>
    hdr{end+1} = sprintf('%s|%s|gain_ci95_lo_dB',world,sc); %#ok<AGROW>
    hdr{end+1} = sprintf('%s|%s|gain_ci95_hi_dB',world,sc); %#ok<AGROW>
end
plot(ax,[min(snrs) max(snrs)],[0 0],':','Color',[0.35 0.35 0.35], ...
    'LineWidth',1.2,'HandleVisibility','off');
grid(ax,'on');
set(ax,'XLim',[min(snrs) max(snrs)],'XTick',snrs,'XMinorTick','off');
xlabel(ax,'SNR (dB)','FontName',C.font,'FontSize',13);
ylabel(ax,'paired gain BG+MRF over BG (dB)','FontName',C.font,'FontSize',13);
title(ax,'The BG+MRF-over-BG paired gain: the two worlds and the two criteria', ...
    'FontName',C.font,'FontSize',11.5,'FontWeight','normal','Interpreter','none');
ax.XAxis.Exponent = 0; ax.YAxis.Exponent = 0;
lg = legend(h,combos(:,3),'Location','southoutside','Orientation','horizontal');
set(lg,'FontName',C.font,'FontSize',9.5,'Box','off','Interpreter','none');
for is = 1:numel(snrs)
    r = {snrs(is)};
    for ic = 2:numel(hdr)
        p = strsplit(hdr{ic},'|');
        v = local_gain_lookup(S,p{1},p{2},'BG','BG+MRF',snrs(is),p{3});
        r{end+1} = v; %#ok<AGROW>
    end
    rows{end+1} = r; %#ok<AGROW>
end
text(0.5,-0.22,['Positive means BG+MRF is better. The bands are the 95 % pointwise paired ' ...
    'bootstrap intervals over the 40 channels (9999 replicates, seed 391028001).'], ...
    'Units','normalized','HorizontalAlignment','center','VerticalAlignment','top', ...
    'FontName',C.font,'FontSize',9.5,'Interpreter','none');
F = local_save(C,F,fig,'gain_mrf_vs_bg_two_criteria_ntn',hdr,rows);
end
% ======================================================================
% FIGURE 4 -- THE FLOORS
% ======================================================================
function F = local_fig_floor(C,S,arms,snrs,F)
fig = figure('Position',[100 100 1500 640],'Color','w');
hdr = {'the_case_id','the_split_floor_dB','the_split_outside_frac', ...
       'the_dirichlet_floor_dB','the_dirichlet_outside_frac'};
rows = {};
ax = subplot(1,2,1); hold(ax,'on');
if ~isempty(S.floor)
    x = 1:numel(S.floor);
    fd = nan(1,numel(S.floor)); od = nan(1,numel(S.floor));
    for i = 1:numel(S.floor)
        fd(i) = S.floor{i}{2}; od(i) = S.floor{i}{3};
        rows{end+1} = {S.floor{i}{1}, S.floor{i}{2}, S.floor{i}{3}, ...
            S.floor{i}{4}, S.floor{i}{5}}; %#ok<AGROW>
    end
    plot(ax,x,fd,'o-','Color',[0.00 0.35 0.75],'LineWidth',1.6,'MarkerSize',5, ...
        'MarkerFaceColor','none','DisplayName','the split convention (the observation convention)');
    plot(ax,x,od*0+nan,'s-','HandleVisibility','off');
    lg = legend(ax,'the split convention (the observation convention)', ...
        'Location','northwest');
    set(lg,'FontName',C.font,'FontSize',9.5,'Box','off','Interpreter','none');
    grid(ax,'on');
    xlabel(ax,'the 40 NTN channels','FontName',C.font,'FontSize',13);
    ylabel(ax,'the floor of the continuous criterion (dB)','FontName',C.font,'FontSize',13);
    title(ax,'(a) how far the integer-grid proxy is from the continuous truth', ...
        'FontName',C.font,'FontSize',11.5,'FontWeight','normal','Interpreter','none');
end
ax2 = subplot(1,2,2); hold(ax2,'on');
if ~isempty(S.floor)
    x = 1:numel(S.floor);
    of = nan(1,numel(S.floor)); od2 = nan(1,numel(S.floor));
    for i = 1:numel(S.floor)
        of(i) = S.floor{i}{4}; od2(i) = S.floor{i}{5};
    end
    plot(ax2,x,100*od2,'s-','Color',[0.00 0.35 0.75],'LineWidth',1.6,'MarkerSize',5, ...
        'MarkerFaceColor','none','DisplayName','the split convention');
    plot(ax2,x,100*of,'o-','Color',[0.85 0.33 0.10],'LineWidth',1.6,'MarkerSize',5, ...
        'MarkerFaceColor','none','DisplayName','the matched-filter (DD-domain) convention');
    lg = legend(ax2,'the split convention','the matched-filter (DD-domain) convention', ...
        'Location','northwest');
    set(lg,'FontName',C.font,'FontSize',9.5,'Box','off','Interpreter','none');
    grid(ax2,'on');
    xlabel(ax2,'the 40 NTN channels','FontName',C.font,'FontSize',13);
    ylabel(ax2,'the energy outside the candidate set (%)','FontName',C.font,'FontSize',13);
    title(ax2,'(b) the irrecoverable part (outside the candidate set)', ...
        'FontName',C.font,'FontSize',11.5,'FontWeight','normal','Interpreter','none');
end
text(0.42,-0.10,['The floor is the error of the BEST grid estimate of the continuous truth: the ' ...
    'price of the quantisation itself, and the interpretation ceiling of every ' ...
    'continuous-criterion number in this round.'],'Units','normalized', ...
    'HorizontalAlignment','center','VerticalAlignment','top','FontName',C.font, ...
    'FontSize',9.5,'Interpreter','none');
F = local_save(C,F,fig,'floor_and_proxy_fidelity_ntn',hdr,rows);
end
% ======================================================================
% THE SERIES AND THE LOOKUPS
% ======================================================================
function [v,lo,hi] = local_series(S,world,sc,arm,snrs)
v = nan(1,numel(snrs)); lo = v; hi = v;
for is = 1:numel(snrs)
    k = find(strcmp(S.world,world) & strcmp(S.scorer,sc) & strcmp(S.arm,arm) & ...
        S.snr==snrs(is),1);
    if isempty(k), continue; end
    v(is) = S.db(k); lo(is) = S.lo(k); hi(is) = S.hi(k);
end
end
% ------------------------------------------------------------------------
function v = local_occ_lookup(S,world,sc,arm,snrs)
v = nan(1,numel(snrs));
for is = 1:numel(snrs)
    k = find(strcmp(S.world,world) & strcmp(S.scorer,sc) & strcmp(S.arm,arm) & ...
        S.snr==snrs(is),1);
    if ~isempty(k), v(is) = S.occ(k); end
end
end
% ------------------------------------------------------------------------
function [m,lo,hi] = local_gain_series(S,world,sc,ref,new,snrs)
m = nan(1,numel(snrs)); lo = m; hi = m;
if isempty(S.g), return; end
for is = 1:numel(snrs)
    k = find(strcmp(S.g.world,world) & strcmp(S.g.scorer,sc) & ...
        strcmp(S.g.arm_new,new) & strcmp(S.g.arm_reference,ref) & ...
        S.g.snr==snrs(is),1);
    if isempty(k), continue; end
    m(is) = S.g.mean(k); lo(is) = S.g.lo(k); hi(is) = S.g.hi(k);
end
end
% ------------------------------------------------------------------------
function v = local_lookup(S,world,sc,arm,snr,what)
v = NaN;
k = find(strcmp(S.world,world) & strcmp(S.scorer,sc) & strcmp(S.arm,arm) & ...
    S.snr==snr,1);
if isempty(k), return; end
switch what
    case 'dB', v = S.db(k);
    case 'ci95_lo_dB', v = S.lo(k);
    case 'ci95_hi_dB', v = S.hi(k);
    case 'occ_dB', v = S.occ(k);
end
end
% ------------------------------------------------------------------------
function v = local_gain_lookup(S,world,sc,ref,new,snr,what)
v = NaN;
if isempty(S.g), return; end
k = find(strcmp(S.g.world,world) & strcmp(S.g.scorer,sc) & ...
    strcmp(S.g.arm_new,new) & strcmp(S.g.arm_reference,ref) & S.g.snr==snr,1);
if isempty(k), return; end
switch what
    case 'gain_dB', v = S.g.mean(k);
    case 'gain_ci95_lo_dB', v = S.g.lo(k);
    case 'gain_ci95_hi_dB', v = S.g.hi(k);
end
end
% ======================================================================
% THE TABLE READERS
% ======================================================================
function G = og_gain_table(C)
% A STRUCT BUILT WITH struct('field',{}) IS A **0-BY-0 STRUCT ARRAY**,
% NOT A 1-BY-1 STRUCT => THE FIELDS ARE ASSIGNED ONE BY ONE.
G = struct();
G.world = {}; G.scorer = {}; G.arm_new = {}; G.arm_reference = {};
G.snr = []; G.mean = []; G.lo = []; G.hi = [];
fn = fullfile(C.res_dir,'gains_by_snr.csv');
if exist(fn,'file')~=2, return; end
[hdr, rows] = nt6_read_csv(fn);
w = find(strcmp(hdr,'the_world_id'),1);
s = find(strcmp(hdr,'the_scorer'),1);
an = find(strcmp(hdr,'the_arm_new'),1);
ar = find(strcmp(hdr,'the_arm_reference'),1);
n = find(strcmp(hdr,'the_snr_dB'),1);
m = find(strcmp(hdr,'the_mean_gain_dB'),1);
lo = find(strcmp(hdr,'the_ci95_lo_dB'),1);
hi = find(strcmp(hdr,'the_ci95_hi_dB'),1);
for i = 1:size(rows,1)
    G.world{end+1} = rows{i,w}; %#ok<AGROW>
    G.scorer{end+1} = rows{i,s}; %#ok<AGROW>
    G.arm_new{end+1} = rows{i,an}; %#ok<AGROW>
    G.arm_reference{end+1} = rows{i,ar}; %#ok<AGROW>
    G.snr(end+1) = str2double(rows{i,n}); %#ok<AGROW>
    G.mean(end+1) = str2double(rows{i,m}); %#ok<AGROW>
    G.lo(end+1) = str2double(rows{i,lo}); %#ok<AGROW>
    G.hi(end+1) = str2double(rows{i,hi}); %#ok<AGROW>
end
end
% ------------------------------------------------------------------------
function F = og_floor_table(C)
F = {};
fn = fullfile(C.res_dir,'floor_by_case.csv');
if exist(fn,'file')~=2, return; end
[hdr, rows] = nt6_read_csv(fn);
c1 = find(strcmp(hdr,'the_case_id'),1);
c2 = find(strcmp(hdr,'the_floor_cont_dB'),1);
c3 = find(strcmp(hdr,'the_energy_cont_outside_frac'),1);
c4 = find(strcmp(hdr,'the_dirichlet_floor_dB'),1);
c5 = find(strcmp(hdr,'the_dirichlet_outside_frac'),1);
for i = 1:size(rows,1)
    F{end+1} = {rows{i,c1}, str2double(rows{i,c2}), str2double(rows{i,c3}), ...
        str2double(rows{i,c4}), str2double(rows{i,c5})}; %#ok<AGROW>
end
end
% ======================================================================
% THE SAVE (THE CANVAS IS EXPLICIT)
% ======================================================================
function F = local_save(C,F,fig,figname,hdr,rows)
set(fig,'PaperUnits','inches');
pos = get(fig,'Position');
W = pos(3)/96; H = pos(4)/96;
set(fig,'PaperSize',[W H],'PaperPosition',[0 0 W H]);
base = fullfile(C.fig_dir,figname);
print(fig,'-dpng','-r300',[base '.png']);
print(fig,'-dpdf','-painters',[base '.pdf']);
savefig(fig,[base '.fig']);
close(fig);
nt6_write_table(fullfile(C.data_dir,[figname '_source.csv']),hdr,rows);
% THE SAME SOURCE DATA AS A .mat (THE UPSTREAM ROUNDS' CONVENTION): THE
% HEADER AND THE ROWS, SO A READER CAN PICK IT UP WITHOUT THE CSV READER.
D = struct();
D.the_header = {hdr};
D.the_rows = {rows};
D.the_name = figname;
save(fullfile(C.data_dir,[figname '_source.mat']),'D','-v7');
F.the_figures{end+1} = struct('the_name',figname, ...
    'the_png',[base '.png'],'the_pdf',[base '.pdf'],'the_fig',[base '.fig'], ...
    'the_source',fullfile(C.data_dir,[figname '_source.csv']), ...
    'the_header',{hdr},'the_rows',{rows});
fprintf('  FIGURE: %s\n',figname);
end
