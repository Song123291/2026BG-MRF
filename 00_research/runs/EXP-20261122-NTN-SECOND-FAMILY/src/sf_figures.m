function sf_figures(C)
%SF_FIGURES -- THE FOUR FIGURES OF EXP-20261122-NTN-SECOND-FAMILY.
%
% IDENTITY: EXP-20261122-NTN-SECOND-FAMILY
%
% EVERY FIGURE IS DRAWN **ONLY** FROM A SOURCE TABLE IN data/, AND THE
% SOURCE TABLE IS A **PROJECTION OF THE DELIVERED TABLE** (results/): THE
% FIGURE'S NUMBERS ARE THEREFORE THE DELIVERED NUMBERS BY CONSTRUCTION,
% AND GATE G12 RE-PROVES IT CELL BY CELL.
%
% THE FIGURES
%   1 nmse_vs_snr_nine_arms_family2     THE NINE ARMS ON THE SECOND FAMILY.
%   2 gain_mrf_vs_bg_two_families        BG+MRF AGAINST BG: THE FIRST
%                                         FAMILY (READ-ONLY ROWS) AND THE
%                                         SECOND FAMILY (THIS ROUND).
%   3 gain_nocoupling_vs_coupled_by_rate THE OI-013 PAIRINGS: THE COUPLED
%                                         ARM AGAINST ITS NO-COULING
%                                         COUNTERPART, THREE RATE
%                                         VERSIONS. **POSITIVE = THE
%                                         COUPLING HELPS.**
%   4 cost_wall_and_iters_family2        THE WALL CLOCK AND THE ACTUAL
%                                         ITERATION COUNT.
if ~exist(C.fig_dir,'dir'), mkdir(C.fig_dir); end
if ~exist(C.data_dir,'dir'), mkdir(C.data_dir); end
sf_fig1(C);
sf_fig2(C);
sf_fig3(C);
sf_fig4(C);
fprintf('  FIGURES: 4 written\n');
end
% ------------------------------------------------------------------------
function sf_fig1(C)
S = local_table(C,'summary_by_snr.csv');
rows = {};
for ia = 1:numel(C.arm_names)
    for is = 1:numel(C.ntn.snr_grid)
        k = local_find(S,'the_arm',C.arm_names{ia},'the_snr_dB',C.ntn.snr_grid(is));
        if isempty(k), continue; end
        rows{end+1} = {C.arm_names{ia},C.arm_ids{ia},C.ntn.snr_grid(is), ...
            local_num(S,'the_nmse_dB',k), local_num(S,'the_ci95_lo_dB',k), ...
            local_num(S,'the_ci95_hi_dB',k)}; %#ok<AGROW>
    end
end
local_write(C,'nmse_vs_snr_nine_arms_family2', ...
    {'the_arm','the_algorithm_id','the_snr_dB','the_nmse_dB','the_ci95_lo_dB','the_ci95_hi_dB'},rows);
f = figure('Position',[100 100 1250 800],'Color','w');
ax = axes('Parent',f); hold(ax,'on');
h = gobjects(numel(C.arm_names),1);
yl = [-60 0];
for ia = 1:numel(C.arm_names)
    [x,y,lo,hi] = local_series(rows,C.arm_names{ia});
    h(ia) = errorbar(ax,x,y,y-lo,hi-y,'LineStyle','none','Marker','none','Color',C.arm_color(ia,:));
    plot(ax,x,y,'LineStyle',C.arm_ls{ia},'LineWidth',1.6,'Color',C.arm_color(ia,:), ...
        'Marker',C.arm_marker{ia},'MarkerSize',6,'MarkerFaceColor','none');
    yl(1) = min(yl(1),min(lo(isfinite(lo))));
    yl(2) = max(yl(2),max(hi(isfinite(hi))));
end
yl(1) = floor(yl(1)/5)*5; yl(2) = ceil(yl(2)/5)*5;
set(ax,'YLim',yl,'XLim',[min(C.ntn.snr_grid)-1 max(C.ntn.snr_grid)+1], ...
    'FontName',C.font,'FontSize',12,'LineWidth',1.0,'Box','on');
grid(ax,'on'); ax.GridAlpha = 0.25;
xlabel(ax,'SNR (dB)','FontName',C.font,'FontSize',13);
ylabel(ax,'full-grid NMSE (dB)','FontName',C.font,'FontSize',13);
title(ax,'Nine arms on the SECOND channel family (TR 38.811 Urban NLOS, S band, 30 deg)', ...
    'FontName',C.font,'FontSize',13,'FontWeight','bold');
lg = legend(ax,h(:),C.arm_display,'Location','eastoutside');
set(lg,'FontName',C.font,'FontSize',9);
local_export(C,f,'nmse_vs_snr_nine_arms_family2');
end
% ------------------------------------------------------------------------
function sf_fig2(C)
G = local_table(C,'gains_paired_by_snr.csv');
labcol = local_col(G,'the_pair_label');
famcol = local_col(G,'the_channel_family');
snrcol = local_col(G,'the_snr_dB');
mcol   = local_col(G,'the_mean_gain_dB');
locol  = local_col(G,'the_ci95_lo_dB');
hicol  = local_col(G,'the_ci95_hi_dB');
rows = {};
for i = 1:size(G.data,1)
    if ~strcmp(G.data{i,labcol},'BG+MRF vs BG'), continue; end
    rows{end+1} = {G.data{i,famcol}, G.data{i,labcol}, str2double(G.data{i,snrcol}), ...
        str2double(G.data{i,mcol}), str2double(G.data{i,locol}), ...
        str2double(G.data{i,hicol})}; %#ok<AGROW>
end
local_write(C,'gain_mrf_vs_bg_two_families', ...
    {'the_channel_family','the_pair_label','the_snr_dB','the_mean_gain_dB','the_ci95_lo_dB','the_ci95_hi_dB'},rows);
f = figure('Position',[100 100 1150 750],'Color','w');
ax = axes('Parent',f); hold(ax,'on');
fams = {'FAMILY1','FAMILY2'};
labs = {'family 1: Dense Urban NLOS, 50 deg (read-only rows)', ...
        'family 2: Urban NLOS, 30 deg (this round)'};
cols = [0.45 0.45 0.45; 0.85 0.33 0.10];
mk = {'o','s'};
h = gobjects(2,1);
for i = 1:2
    x = []; y = []; lo = []; hi = [];
    for j = 1:numel(rows)
        if strcmp(rows{j}{1},fams{i})
            x(end+1) = rows{j}{3}; y(end+1) = rows{j}{4};
            lo(end+1) = rows{j}{5}; hi(end+1) = rows{j}{6};
        end
    end
    [x,y,lo,hi] = local_sort4(x,y,lo,hi);
    h(i) = errorbar(ax,x,y,y-lo,hi-y,'LineStyle','none','Marker','none','Color',cols(i,:));
    plot(ax,x,y,'-','LineWidth',1.8,'Color',cols(i,:),'Marker',mk{i},'MarkerSize',7, ...
        'MarkerFaceColor','none');
end
plot(ax,[-1 31],[0 0],'--','Color',[0.3 0.3 0.3],'LineWidth',1.0,'HandleVisibility','off');
set(ax,'XLim',[-1 31],'FontName',C.font,'FontSize',12,'LineWidth',1.0,'Box','on');
grid(ax,'on'); ax.GridAlpha = 0.25;
xlabel(ax,'SNR (dB)','FontName',C.font,'FontSize',13);
ylabel(ax,'paired gain  NMSE(BG) - NMSE(BG+MRF)  (dB)','FontName',C.font,'FontSize',13);
title(ax,'BG+MRF against BG: the gain shape on the second channel family', ...
    'FontName',C.font,'FontSize',13,'FontWeight','bold');
lg = legend(ax,h(:),labs,'Location','southwest');
set(lg,'FontName',C.font,'FontSize',10);
local_export(C,f,'gain_mrf_vs_bg_two_families');
end
% ------------------------------------------------------------------------
function sf_fig3(C)
G = local_table(C,'gains_paired_by_snr.csv');
labcol = local_col(G,'the_pair_label');
famcol = local_col(G,'the_channel_family');
snrcol = local_col(G,'the_snr_dB');
mcol   = local_col(G,'the_mean_gain_dB');
locol  = local_col(G,'the_ci95_lo_dB');
hicol  = local_col(G,'the_ci95_hi_dB');
labs3 = {'coupling vs no-coupling (b=0.01 absolute)', ...
         'coupling vs no-coupling (b=1e-4 absolute)', ...
         'coupling vs no-coupling (b=1e-4 scale-relative)'};
rows = {};
for i = 1:size(G.data,1)
    if isempty(strfind(G.data{i,labcol},'coupling vs no-coupling')), continue; end
    rows{end+1} = {G.data{i,famcol}, G.data{i,labcol}, ...
        str2double(G.data{i,snrcol}), str2double(G.data{i,mcol}), ...
        str2double(G.data{i,locol}), str2double(G.data{i,hicol})}; %#ok<AGROW>
end
local_write(C,'gain_nocoupling_vs_coupled_by_rate', ...
    {'the_channel_family','the_pair_label','the_snr_dB','the_mean_gain_dB','the_ci95_lo_dB','the_ci95_hi_dB'},rows);
f = figure('Position',[100 100 1150 750],'Color','w');
ax = axes('Parent',f); hold(ax,'on');
cols = [0.60 0.20 0.75; 0.90 0.00 0.35; 0.00 0.55 0.75];
mk = {'s','d','^'};
short = {'b=0.01 absolute','b=1e-4 absolute','b=1e-4 scale-relative'};
h = gobjects(3,1);
for i = 1:3
    x = []; y = []; lo = []; hi = [];
    for j = 1:numel(rows)
        if strcmp(rows{j}{1},'FAMILY2') && strcmp(rows{j}{2},labs3{i})
            x(end+1) = rows{j}{3}; y(end+1) = rows{j}{4};
            lo(end+1) = rows{j}{5}; hi(end+1) = rows{j}{6};
        end
    end
    [x,y,lo,hi] = local_sort4(x,y,lo,hi);
    h(i) = errorbar(ax,x,y,y-lo,hi-y,'LineStyle','none','Marker','none','Color',cols(i,:));
    plot(ax,x,y,'-','LineWidth',1.8,'Color',cols(i,:),'Marker',mk{i},'MarkerSize',7,'MarkerFaceColor','none');
end
plot(ax,[-1 31],[0 0],'--','Color',[0.3 0.3 0.3],'LineWidth',1.0,'HandleVisibility','off');
set(ax,'XLim',[-1 31],'FontName',C.font,'FontSize',12,'LineWidth',1.0,'Box','on');
grid(ax,'on'); ax.GridAlpha = 0.25;
xlabel(ax,'SNR (dB)','FontName',C.font,'FontSize',13);
ylabel(ax,'paired gain  NMSE(no coupling) - NMSE(coupled)  (dB)','FontName',C.font,'FontSize',13);
title(ax,'The prior coupling against the no-coupling build, three rate versions (positive = the coupling helps)', ...
    'FontName',C.font,'FontSize',12,'FontWeight','bold');
lg = legend(ax,h(:),short,'Location','southwest');
set(lg,'FontName',C.font,'FontSize',10);
local_export(C,f,'gain_nocoupling_vs_coupled_by_rate');
end
% ------------------------------------------------------------------------
function sf_fig4(C)
S = local_table(C,'cost_by_snr.csv');
rows = {};
for ia = 1:numel(C.arm_names)
    for is = 1:numel(C.ntn.snr_grid)
        k = local_find(S,'the_arm',C.arm_names{ia},'the_snr_dB',C.ntn.snr_grid(is));
        if isempty(k), continue; end
        rows{end+1} = {C.arm_names{ia},C.arm_ids{ia},C.ntn.snr_grid(is), ...
            local_num(S,'the_mean_wall_s',k), local_num(S,'the_mean_iters',k)}; %#ok<AGROW>
    end
end
local_write(C,'cost_wall_and_iters_family2', ...
    {'the_arm','the_algorithm_id','the_snr_dB','the_mean_wall_s','the_mean_iters'},rows);
f = figure('Position',[100 100 1350 620],'Color','w');
ax1 = subplot(1,2,1,'Parent',f); hold(ax1,'on');
ax2 = subplot(1,2,2,'Parent',f); hold(ax2,'on');
h1 = gobjects(numel(C.arm_names),1); h2 = gobjects(numel(C.arm_names),1);
for ia = 1:numel(C.arm_names)
    x = []; w = []; it = [];
    for j = 1:numel(rows)
        if strcmp(rows{j}{1},C.arm_names{ia})
            x(end+1) = rows{j}{3}; w(end+1) = rows{j}{4}; it(end+1) = rows{j}{5};
        end
    end
    h1(ia) = semilogy(ax1,x,w,'-','LineWidth',1.5,'Color',C.arm_color(ia,:), ...
        'Marker',C.arm_marker{ia},'MarkerSize',6,'MarkerFaceColor','none');
    h2(ia) = plot(ax2,x,it,'-','LineWidth',1.5,'Color',C.arm_color(ia,:), ...
        'Marker',C.arm_marker{ia},'MarkerSize',6,'MarkerFaceColor','none');
end
set(ax1,'YLim',[1e-3 1e2],'FontName',C.font,'FontSize',11,'LineWidth',1.0);
set(ax2,'YLim',[0 32],'FontName',C.font,'FontSize',11,'LineWidth',1.0);
grid(ax1,'on'); grid(ax2,'on'); ax1.GridAlpha=0.25; ax2.GridAlpha=0.25;
xlabel(ax1,'SNR (dB)','FontName',C.font,'FontSize',12);
xlabel(ax2,'SNR (dB)','FontName',C.font,'FontSize',12);
ylabel(ax1,'mean wall clock per slot (s)','FontName',C.font,'FontSize',12);
ylabel(ax2,'mean actual iterations','FontName',C.font,'FontSize',12);
title(ax1,'(a) the wall clock','FontName',C.font,'FontSize',12);
title(ax2,'(b) the actual iteration count','FontName',C.font,'FontSize',12);
lg = legend(ax1,h1(:),C.arm_display,'Location','northwest');
set(lg,'FontName',C.font,'FontSize',8);
local_export(C,f,'cost_wall_and_iters_family2');
end
% ------------------------------------------------------------------------
function local_export(C,f,name)
set(f,'PaperPositionMode','auto');
exportgraphics(f,fullfile(C.fig_dir,[name '.png']),'Resolution',C.dpi);
exportgraphics(f,fullfile(C.fig_dir,[name '.pdf']),'ContentType','vector');
savefig(f,fullfile(C.fig_dir,[name '.fig']));
close(f);
end
% ------------------------------------------------------------------------
function T = local_table(C,name)
fn = fullfile(C.res_dir,name);
assert(exist(fn,'file')==2,'SF:FIG:TAB','the table %s is missing',fn);
[h,r] = nt6_read_csv(fn);
T = struct('hdr',{h},'data',{r});
end
% ------------------------------------------------------------------------
function c = local_col(T,name)
c = find(strcmp(T.hdr,name),1);
assert(~isempty(c),'SF:FIG:COL','the column %s is missing',name);
end
% ------------------------------------------------------------------------
function v = local_num(T,name,k)
c = find(strcmp(T.hdr,name),1);
v = str2double(T.data{k,c});
end
% ------------------------------------------------------------------------
function k = local_find(T,col1,val1,col2,val2)
c1 = find(strcmp(T.hdr,col1),1); c2 = find(strcmp(T.hdr,col2),1);
k = [];
for i = 1:size(T.data,1)
    if strcmp(T.data{i,c1},val1) && str2double(T.data{i,c2})==val2, k = i; return; end
end
end
% ------------------------------------------------------------------------
function local_write(C,tag,hdr,rows)
nt6_write_table(fullfile(C.data_dir,[tag '_source.csv']),hdr,rows);
end
% ------------------------------------------------------------------------
function [x,y,lo,hi] = local_series(rows,armname)
x = []; y = []; lo = []; hi = [];
for j = 1:numel(rows)
    if strcmp(rows{j}{1},armname)
        x(end+1) = rows{j}{3}; y(end+1) = rows{j}{4};
        lo(end+1) = rows{j}{5}; hi(end+1) = rows{j}{6};
    end
end
[x,y,lo,hi] = local_sort4(x,y,lo,hi);
end
% ------------------------------------------------------------------------
function [x,y,lo,hi] = local_sort4(x,y,lo,hi)
[~,o] = sort(x); x = x(o); y = y(o); lo = lo(o); hi = hi(o);
end
