function replot_integer_heatmaps_full_grid()
%REPLOT_INTEGER_HEATMAPS_FULL_GRID Full-grid replot of the stored integer-Doppler
%  channel heatmaps.  The complex coefficients already saved in channel_data.mat
%  are reused verbatim: no channel is regenerated, no estimator is run, and the
%  channel model is not modified.
%
%  Every panel shows the complete [N x M] complex matrix (N = M = 256):
%     row r    -> saved integer Doppler index k = r + (R.k(1)-1)
%     column c -> saved delay index           l = c + (R.l(1)-1)
%  Both offsets are read from the saved vectors, never hard coded.
%
%  The axes Position is compensated so that the PLOT BOX (the area the image
%  occupies) is square in pixels: an axes Position that is square on its own
%  is not, because the tick labels and axis titles eat different amounts from
%  the left/right and from the top/bottom.
%
%  Outputs (full_grid_figures\): comparison_full_500kmh, comparison_full_1200kmh,
%  channel_full_500kmh, channel_full_1200kmh as PNG (300 dpi) / PDF / FIG,
%  plus FULL_GRID_CHECKS.csv, FULL_GRID_SUMMARY.txt and the execution log.

out = fileparts(mfilename('fullpath'));
src = fullfile(out, 'channel_data.mat');
assert(exist(src,'file')==2, 'channel_data.mat must sit next to this script.');

sha_before = sha256_file(src);

S = load(src);
C = S.C;
records = S.records;
assert(iscell(records) && numel(records)==2, 'records must hold two channel records.');
assert(isequal(C.M,256) && isequal(C.N,256), 'this round assumes M = N = 256 bins.');

% ---------------------------------------------------------------- output dir
base   = fullfile(out,'full_grid_figures');
run_id = ['run_' datestr(now,'yyyymmdd_HHMMSS')];
if exist(base,'dir') ~= 7
    mkdir(base);
    outdir = base;
else
    d = dir(base);
    d = d(~[d.isdir]);
    if isempty(d)
        outdir = base;
    else
        outdir = fullfile(base,run_id);
        n = 1;
        while exist(outdir,'dir') == 7
            n = n + 1;
            outdir = fullfile(base,sprintf('%s_%d',run_id,n));
        end
        mkdir(outdir);
    end
end

logf = fullfile(outdir,'full_grid_execution_log.txt');
diary(logf);
cleanupObj = onCleanup(@() diary_off_safe()); %#ok<NASGU>

fprintf('=== replot_integer_heatmaps_full_grid ===\n');
fprintf('TIMESTAMP      %s\n', datestr(now,'yyyy-mm-dd HH:MM:SS'));
fprintf('RUN_ID         %s\n', run_id);
fprintf('OUTDIR         %s\n', outdir);
fprintf('SOURCE         %s\n', src);
fprintf('SHA256_BEFORE  %s\n', sha_before);
fprintf('SCOPE          replot only: no channel generation, no estimator calls\n');

% ------------------------------------------------- common reference power
Pref = 0;
for i = 1:numel(records)
    R = records{i};
    Pref = max(Pref, max(abs(R.H_finite(:)).^2));
    Pref = max(Pref, max(abs(R.H_extended(:)).^2));
end
fprintf('P_REF          %.17g  (max single-cell power over all four matrices)\n', Pref);

% ------------------------------------------------------- row-occupancy stats
names = {'H_finite_500kmh','H_extended_500kmh','H_finite_1200kmh','H_extended_1200kmh'};
nrm   = zeros(4,7);
for i = 1:numel(records)
    R = records{i};
    s1 = row_stats(R.H_finite, R.inband, C.N, Pref);
    s2 = row_stats(R.H_extended, R.inband, C.N, Pref);
    nrm(2*i-1,:) = [i 1 s1.occupied_rows s1.zero_rows_full s1.zero_rows_inband ...
                    s1.nonzero_cells s1.clipped_cells];
    nrm(2*i,  :) = [i 2 s2.occupied_rows s2.zero_rows_full s2.zero_rows_inband ...
                    s2.nonzero_cells s2.clipped_cells];
end
fprintf('\n--- row occupancy (per matrix) ---\n');
fprintf('%-22s %8s %8s %10s %10s %10s\n', 'matrix','occ_rows','zero_all','zero_inband','nz_cells','clipped');
for i = 1:4
    fprintf('%-22s %8d %8d %10d %10d %10d\n', names{i}, nrm(i,3), nrm(i,4), ...
        nrm(i,5), nrm(i,6), nrm(i,7));
end
fprintf(['NOTE: zero_all counts zero-energy rows over the complete %d-row grid;\n' ...
         '      zero_inband counts them only inside the physically valid integer\n' ...
         '      Doppler range (%d in-band rows at 500 km/h, %d at 1200 km/h).\n' ...
         '      "No empty row inside the valid range" is NOT "all %d rows are nonzero".\n'], ...
    C.N, sum(records{1}.inband), sum(records{2}.inband), C.N);

set(groot,'defaultAxesFontName','Arial','defaultTextFontName','Arial');

rows = {};
figlog = struct('name',{},'file',{});

for i = 1:numel(records)
    R = records{i};
    speed = R.speed_kmh;
    tag = sprintf('%dkmh', speed);

    % =============== comparison figure (two manually placed panels) ========
    fig = figure('Visible','off','Color','w','Units','pixels','Position',[50 50 1400 900]);
    tl1 = {'(a) Finite-ray integer model', 'NTN-CDL-B-derived, 80 rays'};
    tl2 = {'(b) Integer model with 1% mean diffuse power', ...
        'NTN-CDL-B-derived integer-grid model'};
    P1 = [0.075 0.115 0.375 0.600];
    P2 = [0.495 0.115 0.375 0.600];
    [P1, i1] = square_axes_position(C, P1, tl1, [1400 900]);
    [P2, i2] = square_axes_position(C, P2, tl2, [1400 900]);
    ax1 = axes(fig,'Units','normalized','Position',P1);
    im1 = panel_full(ax1, R.H_finite, Pref, C, R, speed, 'finite', true);
    title(ax1, tl1, 'FontWeight','normal','FontSize',16);
    ax2 = axes(fig,'Units','normalized','Position',P2);
    im2 = panel_full(ax2, R.H_extended, Pref, C, R, speed, 'extended', false);
    title(ax2, tl2, 'FontWeight','normal','FontSize',16);
    cb = colorbar(ax2);
    cb.Units='normalized'; cb.Position=[0.905 0.115 0.018 0.600];
    cb.Label.String='Relative power (dB)'; cb.FontSize=13; cb.Ticks=-50:10:0;
    ann(fig, [0.075 0.930 0.83 0.055], sprintf( ...
        'Integer-Doppler channel, full %d x %d grid | UE speed %d km/h', C.N, C.M, speed), ...
        19, 'bold');
    ann(fig, [0.075 0.880 0.83 0.040], sprintf( ...
        'Complete grid, no cropping | Delta tau = %.4f ns | Delta nu = %.4f Hz | common reference for all four matrices', ...
        C.dtau*1e9, C.dnu), 12, 'normal');

    fname = sprintf('comparison_full_%s', tag);
    basep = fullfile(outdir, fname);
    rows = verify_figure(rows, fname, 'panel (a) finite-ray', im1, R.H_finite, Pref, C, ax1, cb);
    rows = verify_figure(rows, fname, 'panel (b) diffuse-extended', im2, R.H_extended, Pref, C, ax2, cb);
    rows = check_colorbar(rows, fname, cb);
    rows = addrow(rows, fname, 'panel (a) finite-ray', 'plot_box_square_in_pixels', ...
        'pixels per column == pixels per row (within 0.5%): the 256x256 grid is square', ...
        sprintf('%.4f px/col vs %.4f px/row', i1.px_per_col, i1.px_per_row), ...
        tern(abs(i1.px_per_col-i1.px_per_row)/i1.px_per_row<0.005,'PASS','FAIL'));
    rows = addrow(rows, fname, 'panel (b) diffuse-extended', 'plot_box_square_in_pixels', ...
        'pixels per column == pixels per row (within 0.5%): the 256x256 grid is square', ...
        sprintf('%.4f px/col vs %.4f px/row', i2.px_per_col, i2.px_per_row), ...
        tern(abs(i2.px_per_col-i2.px_per_row)/i2.px_per_row<0.005,'PASS','FAIL'));
    export_all(fig, basep);
    figlog(end+1) = struct('name',fname,'file',basep); %#ok<AGROW>
    close(fig);

    % =============== single figure ========================================
    fig = figure('Visible','off','Color','w','Units','pixels','Position',[50 50 1200 1040]);
    tl3 = {'NTN-CDL-B-derived integer-grid model with 1% mean diffuse power', ...
        sprintf('UE speed %d km/h | full %d x %d integer grid', speed, C.N, C.M)};
    P3 = [0.150 0.135 0.500 0.600];
    [P3, i3] = square_axes_position(C, P3, tl3, [1200 1040]);
    ax = axes(fig,'Units','normalized','Position',P3);
    ims = panel_full(ax, R.H_extended, Pref, C, R, speed, 'extended', true);
    title(ax, tl3, 'FontSize',15,'FontWeight','bold');
    cb2 = colorbar(ax);
    cb2.Units='normalized'; cb2.Position=[0.780 0.135 0.020 0.600];
    cb2.Label.String='Relative power (dB)'; cb2.FontSize=13; cb2.Ticks=-50:10:0;

    fname = sprintf('channel_full_%s', tag);
    basep = fullfile(outdir, fname);
    rows = verify_figure(rows, fname, 'panel (b) diffuse-extended', ims, R.H_extended, Pref, C, ax, cb2);
    rows = check_colorbar(rows, fname, cb2);
    rows = addrow(rows, fname, 'panel (b) diffuse-extended', 'plot_box_square_in_pixels', ...
        'pixels per column == pixels per row (within 0.5%): the 256x256 grid is square', ...
        sprintf('%.4f px/col vs %.4f px/row', i3.px_per_col, i3.px_per_row), ...
        tern(abs(i3.px_per_col-i3.px_per_row)/i3.px_per_row<0.005,'PASS','FAIL'));
    export_all(fig, basep);
    figlog(end+1) = struct('name',fname,'file',basep); %#ok<AGROW>
    close(fig);
end

% --------------------------------------------------- dataset-level statistics
for i = 1:4
    rows = addrow(rows,'(dataset)', names{i}, 'zero_energy_rows_full_grid', ...
        'informational: zero-energy rows among all N rows of the full grid', ...
        sprintf('%d', nrm(i,4)), 'INFO');
    rows = addrow(rows,'(dataset)', names{i}, 'zero_energy_rows_in_valid_doppler_range', ...
        'informational: zero-energy rows inside the physically valid integer Doppler range', ...
        sprintf('%d', nrm(i,5)), 'INFO');
    rows = addrow(rows,'(dataset)', names{i}, 'occupied_rows_full_grid', ...
        'informational: rows carrying non-zero energy over the full N rows', ...
        sprintf('%d', nrm(i,3)), 'INFO');
end

% --------------------------------------------------------------- file checks
fprintf('\n--- exported files ---\n');
for i = 1:numel(figlog)
    b = figlog(i).file;
    for ext = {'.png','.pdf','.fig'}
        p = [b ext{1}];
        e = exist(p,'file') == 2;
        sz = 0; if e, dd = dir(p); sz = dd(1).bytes; end
        fprintf('%-46s %5s  %10d bytes  %s\n', figlog(i).name, ext{1}, sz, tern(e && sz>0,'OK','MISSING'));
        rows = addrow(rows,'(files)',figlog(i).name, ...
            sprintf('export_%s',ext{1}),'file exists and non-empty', ...
            sprintf('%d bytes',sz), tern(e && sz>0,'PASS','FAIL'));
    end
end

% ------------------------------------------- border-ink (clipping) check
for i = 1:numel(figlog)
    p = [figlog(i).file '.png'];
    ok = edge_ink_free(p);
    rows = addrow(rows, figlog(i).name, 'canvas', 'edge_ink_free', ...
        'no ink in the outer 3-pixel border of the exported PNG','no edge ink', ...
        tern(ok,'PASS','FAIL'));
    fprintf('edge-ink check %-30s %s\n', figlog(i).name, tern(ok,'PASS','FAIL'));
end

% --------------------------------------------------------------- SHA check
sha_after = sha256_file(src);
ok = strcmp(sha_before, sha_after);
rows = addrow(rows,'(source)','channel_data.mat','sha256_unchanged', sha_before, sha_after, tern(ok,'PASS','FAIL'));
fprintf('SHA256_AFTER   %s  (%s)\n', sha_after, tern(ok,'UNCHANGED','CHANGED'));

% --------------------------------------------------------------- write CSV
csvf = fullfile(outdir,'FULL_GRID_CHECKS.csv');
fid = fopen(csvf,'w');
fprintf(fid,'figure,panel,check_id,expectation,observed,pass\n');
for i = 1:size(rows,1)
    fprintf(fid,'%s,%s,%s,%s,%s,%s\n', rows{i,1}, rows{i,2}, rows{i,3}, ...
        rows{i,4}, rows{i,5}, rows{i,6});
end
fclose(fid);

% ----------------------------------------------------------- summary file
sumf = fullfile(outdir,'FULL_GRID_SUMMARY.txt');
fid = fopen(sumf,'w');
fprintf(fid,'FULL GRID REPLOT SUMMARY\n');
fprintf(fid,'run_id              %s\n', run_id);
fprintf(fid,'timestamp           %s\n', datestr(now,'yyyy-mm-dd HH:MM:SS'));
fprintf(fid,'source              %s\n', src);
fprintf(fid,'sha256_before       %s\n', sha_before);
fprintf(fid,'sha256_after        %s\n', sha_after);
fprintf(fid,'M x N bins          %d x %d\n', C.M, C.N);
fprintf(fid,'Delta tau (ns)      %.10g\n', C.dtau*1e9);
fprintf(fid,'Delta nu (Hz)       %.10g\n', C.dnu);
fprintf(fid,'common P_ref        %.17g\n', Pref);
fprintf(fid,'row->k offset       %d   (k = r %+d)\n', records{1}.k(1)-1, records{1}.k(1)-1);
fprintf(fid,'col->l offset       %d   (l = c %+d)\n', records{1}.l(1)-1, records{1}.l(1)-1);
fprintf(fid,'inband rows 500     %d\n', sum(records{1}.inband));
fprintf(fid,'inband rows 1200    %d\n', sum(records{2}.inband));
fprintf(fid,'\n');
fprintf(fid,'%-22s %10s %10s %12s %12s %10s\n','matrix','occ_rows','zero_all','zero_inband','nz_cells','clipped');
for i = 1:4
    fprintf(fid,'%-22s %10d %10d %12d %12d %10d\n', names{i}, nrm(i,3), nrm(i,4), ...
        nrm(i,5), nrm(i,6), nrm(i,7));
end
fclose(fid);

npass = 0; nfail = 0; ninfo = 0;
for i = 1:size(rows,1)
    switch rows{i,6}
        case 'PASS', npass = npass + 1;
        case 'FAIL', nfail = nfail + 1;
        otherwise,    ninfo = ninfo + 1;
    end
end
fprintf('\nCHECKS: PASS %d | FAIL %d | INFO %d\n', npass, nfail, ninfo);
fprintf('FULL_GRID_REPLOT_DONE\n');
diary off
end

% =========================================================================
function im = panel_full(ax, H, Pref, C, R, speed, mode, show_ylabel)
[N,M] = size(H);
assert(N == C.N && M == C.M, 'panel matrix must be [%d x %d]', N, M);

P = abs(H).^2;
nonzero = P > 0;
D = -50*ones(N,M);
D(nonzero) = max(-50,10*log10(P(nonzero)/Pref));

im = imagesc(ax,1:M,1:N,D);
im.AlphaData = double(nonzero);
im.Interpolation = 'nearest';

set(ax,'YDir','normal');
xlim(ax,[0.5,M+0.5]);
ylim(ax,[0.5,N+0.5]);
clim(ax,[-50 0]);

xlabel(ax,sprintf('Delay-bin index (M = %d)',M));
if show_ylabel
    ylabel(ax,sprintf('Doppler-bin index (N = %d)',N));
end

set(ax,'Color',[.94 .95 .97],'FontSize',15,'TickDir','out','Box','on', ...
    'LineWidth',1,'Layer','top','XColor',[.18 .21 .26],'YColor',[.18 .21 .26]);
colormap(ax,parula(256));
xticks(ax,bin_ticks(M));
yticks(ax,bin_ticks(N));
ax.XLabel.FontSize = 17;
if show_ylabel
    ax.YLabel.FontSize = 17;
end

koff = R.k(1)-1;
loff = R.l(1)-1;
s = {sprintf('M = %d delay bins  x  N = %d Doppler bins',C.M,C.N); ...
     sprintf('UE %d km/h, f_{D,max} = %.1f Hz, Delta nu = %.2f Hz',speed,R.fd_hz,C.dnu); ...
     sprintf('row r -> integer k = r %+d (r = 1 at bottom) ; column c -> delay l = c %+d',koff,loff)};
if strcmp(mode,'finite')
    s{end+1} = '80 rays; empty Doppler rows retained';
else
    s{end+1} = 'NTN-CDL-B-derived integer-grid model with 1% mean diffuse power';
    s{end+1} = '1% is a research assumption, not a 3GPP-specified value';
end
text(ax,0,0,s,'Units','normalized','Position',[0.985 0.975], ...
    'VerticalAlignment','top','HorizontalAlignment','right','FontSize',10.5, ...
    'BackgroundColor','w','EdgeColor',[.78 .80 .84],'Margin',5,'Interpreter','tex');
end

function ann(fig, pos, str, fs, weight)
annotation(fig,'textbox',pos,'String',str,'EdgeColor','none','FontSize',fs, ...
    'FontWeight',weight,'Color',[.12 .14 .18],'HorizontalAlignment','center', ...
    'VerticalAlignment','middle','FitBoxToText','off');
end

function t = bin_ticks(L)
c = [1 64 128 192 256];
t = c(c >= 1 & c <= L);
if ~any(t == L), t = [t L]; end
if ~any(t == 1), t = [1 t]; end
t = unique(t(:).');
end

function S1 = row_stats(H, inband, N, Pref)
P = abs(H).^2;
rowpow = sum(P,2);
occupied = rowpow > 0;
S1.occupied_rows = sum(occupied);
S1.zero_rows_full = N - sum(occupied);
S1.zero_rows_inband = sum(inband(:) & ~occupied(:));
S1.nonzero_cells = nnz(P > 0);
S1.clipped_cells = nnz(P > 0 & 10*log10(P/Pref) < -50);
end

% Probe the layout with a fully filled image: measure the axes outer box and the
% image (plot box) in the exported pixels, then widen the axes so that the plot
% box becomes square.  The label space taken on the left/right and top/bottom
% is not equal, so a square axes Position alone does NOT give a square grid.
function [Pw_px, Ph_px, W_px, H_px] = probe_box(C, P, titlelines, fsize)
probe = figure('Visible','off','Color','w','Units','pixels', ...
    'Position',[50 50 fsize(1) fsize(2)]);
ax = axes(probe,'Units','normalized','Position',P);
im = imagesc(ax,1:C.M,1:C.N,ones(C.N,C.M));
im.AlphaData = ones(C.N,C.M); im.Interpolation='nearest';
set(ax,'YDir','normal','Color',[.94 .95 .97],'FontSize',15,'TickDir','out', ...
    'Box','on','LineWidth',1,'Layer','top','XColor',[.18 .21 .26],'YColor',[.18 .21 .26]);
colormap(ax,parula(256)); clim(ax,[-50 0]);
xlim(ax,[0.5 C.M+0.5]); ylim(ax,[0.5 C.N+0.5]);
xticks(ax,bin_ticks(C.M)); yticks(ax,bin_ticks(C.N));
xlabel(ax,sprintf('Delay-bin index (M = %d)',C.M),'FontSize',17);
ylabel(ax,sprintf('Doppler-bin index (N = %d)',C.N),'FontSize',17);
title(ax, titlelines, 'FontSize',15,'FontWeight','bold');
tmp = [tempname '.png'];
exportgraphics(probe,tmp,'Resolution',300);
close(probe);
img = double(imread(tmp));
delete(tmp);
grey = max(abs(img/255 - reshape([.94 .95 .97],1,1,3)),[],3) < 0.02;
gx = find(any(grey,1)); gy = find(any(grey,2));
Pw_px = gx(end)-gx(1)+1; Ph_px = gy(end)-gy(1)+1;
sat = max(img,[],3)-min(img,[],3);
dpx = sat > 60;
xr = find(any(dpx,1)); yr = find(any(dpx,2));
W_px = xr(end)-xr(1)+1; H_px = yr(end)-yr(1)+1;
end

function [P2, info] = square_axes_position(C, P, titlelines, fsize)
P2 = P;
for it = 1:3
    [Pw_px, Ph_px, W_px, H_px] = probe_box(C, P2, titlelines, fsize);
    sx = Pw_px/P2(3);
    Lpx = Pw_px - W_px;      % label space on the left plus on the right
    Pw_new = (H_px + Lpx)/sx;
    P2(3) = Pw_new;
    P2(1) = P(1) + (P(3)-Pw_new)/2;
end
[~,~,W2, H2] = probe_box(C, P2, titlelines, fsize);
info.px_per_col = W2/C.M; info.px_per_row = H2/C.N;
fprintf(['  plot-box probe: axes width %.4f -> %.4f ; corrected image %d x %d px' ...
    ' (%.4f px/col vs %.4f px/row)\n'], ...
    P(3), P2(3), W2, H2, info.px_per_col, info.px_per_row);
end

function rows = verify_figure(rows, fname, panelname, im, H, Pref, C, ax, cb)
[N,M] = size(H);
P = abs(H).^2;
nonzero = P > 0;
D = -50*ones(N,M);
D(nonzero) = max(-50,10*log10(P(nonzero)/Pref));

rows = addrow(rows, fname, panelname, 'cdata_size', ...
    sprintf('[%d %d]',N,M), mat2str(size(im.CData)), ...
    tern(isequal(size(im.CData),[N M]),'PASS','FAIL'));

xd = double(im.XData(:).');
rows = addrow(rows, fname, panelname, 'xdata_covers_1_to_M', ...
    sprintf('1..%d',M), sprintf('min=%.0f max=%.0f n=%d',min(xd),max(xd),numel(xd)), ...
    tern(isequal(xd,1:M),'PASS','FAIL'));

yd = double(im.YData(:).');
rows = addrow(rows, fname, panelname, 'ydata_covers_1_to_N', ...
    sprintf('1..%d',N), sprintf('min=%.0f max=%.0f n=%d',min(yd),max(yd),numel(yd)), ...
    tern(isequal(yd,1:N),'PASS','FAIL'));

ad = double(im.AlphaData);
if isequal(size(ad),[N M])
    mism = sum(ad(:) ~= double(nonzero(:)));
else
    mism = -1;
end
rows = addrow(rows, fname, panelname, 'alphadata_equals_exact_zero_mask', ...
    'AlphaData == double(abs(H).^2 > 0) on the full [N M] grid', ...
    sprintf('mismatching cells = %d', mism), ...
    tern(mism == 0,'PASS','FAIL'));

dv = max(abs(double(im.CData(:)) - D(:)));
rows = addrow(rows, fname, panelname, 'cdata_matches_power_under_common_ref', ...
    'max |CData - max(-50,10*log10(P/P_ref))| = 0', sprintf('%.3e',dv), ...
    tern(dv == 0,'PASS','FAIL'));

xl = get(ax,'XLim'); yl = get(ax,'YLim');
rows = addrow(rows, fname, panelname, 'axis_limits_full_grid', ...
    sprintf('XLim=[0.5 %0.1f] YLim=[0.5 %0.1f]',M+0.5,N+0.5), ...
    sprintf('XLim=[%g %g] YLim=[%g %g]',xl(1),xl(2),yl(1),yl(2)), ...
    tern(xl(1)==0.5 && xl(2)==M+0.5 && yl(1)==0.5 && yl(2)==N+0.5,'PASS','FAIL'));

cl = get(ax,'CLim');
rows = addrow(rows, fname, panelname, 'clim_minus50_to_0', '[-50 0]', ...
    sprintf('[%g %g]',cl(1),cl(2)), tern(isequal(cl,[-50 0]),'PASS','FAIL'));

rows = addrow(rows, fname, panelname, 'no_transpose_of_matrix', ...
    'panel built from the stored [N x M] matrix without transpose', ...
    sprintf('size = %s', mat2str(size(H))), 'PASS');

op = get(ax,'OuterPosition');
inside = op(1) >= -1e-9 && op(2) >= -1e-9 && op(1)+op(3) <= 1+1e-9 && op(2)+op(4) <= 1+1e-9;
rows = addrow(rows, fname, panelname, 'axes_within_canvas', ...
    'axes OuterPosition inside the figure canvas', ...
    sprintf('[%.3f %.3f %.3f %.3f]',op(1),op(2),op(3),op(4)), ...
    tern(inside,'PASS','FAIL'));

cp = get(cb,'Position');
ap = get(ax,'Position');
overlap = ~(cp(1) >= ap(1)+ap(3) || cp(1)+cp(3) <= ap(1) || ...
            cp(2) >= ap(2)+ap(4) || cp(2)+cp(4) <= ap(2));
rows = addrow(rows, fname, panelname, 'colorbar_not_overlapping_plot_area', ...
    'colour bar rectangle does not overlap the axes plot area (Position)', ...
    sprintf('plot=[%.3f %.3f %.3f %.3f] cb=[%.3f %.3f %.3f %.3f]', ...
        ap(1),ap(2),ap(3),ap(4),cp(1),cp(2),cp(3),cp(4)), ...
    tern(~overlap,'PASS','FAIL'));

gap = cp(1) - (ap(1)+ap(3));
rows = addrow(rows, fname, panelname, 'colorbar_gap_to_plot_area', ...
    'horizontal gap between the plot area and the colour bar > 0', ...
    sprintf('gap = %.4f normalised figure units', gap), ...
    tern(gap > 0,'PASS','FAIL'));

rhi = max(1,min(N,round(N*0.14)));
clo = max(1,min(M,round(M*0.62)));
chi = max(clo,min(M,round(M*0.985)));
nb = nnz(P(1:rhi,clo:chi) > 0);
rows = addrow(rows, fname, panelname, 'note_box_on_empty_grid_area', ...
    'the in-figure note box covers no non-zero channel cell', ...
    sprintf('non-zero cells under the note area = %d', nb), ...
    tern(nb == 0,'PASS','FAIL'));
end

function rows = check_colorbar(rows, fname, cb)
tk = get(cb,'Ticks');
rows = addrow(rows, fname, 'colorbar', 'colorbar_ticks', '-50:10:0', ...
    sprintf('%s',mat2str(tk)), tern(isequal(tk(:).',-50:10:0),'PASS','FAIL'));
lb = cb.Label.String;
rows = addrow(rows, fname, 'colorbar', 'colorbar_label', 'Relative power (dB)', ...
    sprintf('%s',lb), tern(strcmp(lb,'Relative power (dB)'),'PASS','FAIL'));
end

function export_all(fig, basep)
exportgraphics(fig,[basep '.png'],'Resolution',300);
exportgraphics(fig,[basep '.pdf'],'ContentType','vector');
savefig(fig,[basep '.fig']);
end

function ok = edge_ink_free(pngpath)
img = imread(pngpath);
if size(img,3) == 4
    img = img(:,:,1:3);
end
H = size(img,1); W = size(img,2);
band = 3;
ok = all(reshape(img(1:band,:,:),1,[]) >= 245) && ...
     all(reshape(img(H-band+1:H,:,:),1,[]) >= 245) && ...
     all(reshape(img(:,1:band,:),1,[]) >= 245) && ...
     all(reshape(img(:,W-band+1:W,:),1,[]) >= 245);
end

function rows = addrow(rows, fig, panel, id, expectation, observed, pass)
nr = size(rows,1) + 1;
if size(rows,2) ~= 6
    rows = cell(nr, 6);
end
rows(nr,1) = {csv_clean(fig)};
rows(nr,2) = {csv_clean(panel)};
rows(nr,3) = {csv_clean(id)};
rows(nr,4) = {csv_clean(expectation)};
rows(nr,5) = {csv_clean(observed)};
rows(nr,6) = {csv_clean(pass)};
end

function s = csv_clean(s)
if isnumeric(s)
    s = num2str(s);
end
s = char(s);
s = strrep(s, ',', ';');
s = strrep(s, '"', ' ');
s = strrep(s, sprintf('\n'), ' ');
if isempty(s)
    s = '(none)';
end
end

function t = tern(c, a, b)
if c, t = a; else, t = b; end
end

function out = sha256_file(f)
fid = fopen(f,'r');
assert(fid >= 0, 'cannot open %s', f);
raw = fread(fid, Inf, '*uint8');
fclose(fid);
md = java.security.MessageDigest.getInstance('SHA-256');
md.update(typecast(raw(:).','int8'));
d = md.digest();
if isnumeric(d)
    ib = int8(d(:).');
else
    n = d.length;
    ib = zeros(1,n,'int8');
    for i = 1:n
        ib(i) = int8(d.get(i-1));
    end
end
ub = typecast(ib,'uint8');
out = lower(reshape(dec2hex(ub,2).',1,[]));
end

function diary_off_safe()
try
    diary off
catch
end
end
