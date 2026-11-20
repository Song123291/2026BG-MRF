function outdir = run_figure_repair_v2()
%RUN_FIGURE_REPAIR_V2 Redraw the integer-Doppler review figures (v2).
%
%  Pure redraw: the four complex matrices are read from the read-only
%  channel_data.mat.  No ray is re-sampled, no diffuse component is added,
%  no coefficient is modified.
%
%  Changes relative to the previous delivery:
%    * the plot box is square in pixels.  The axes use Units='pixels' and
%      PositionConstraint='innerposition', so Position IS the inner plot box
%      and is set to a square 600x600 (single figures) / 560x560 (comparison
%      figures) pixels.  Position and OuterPosition are different things:
%      OuterPosition additionally covers the title and the labels.
%    * the canvas is a fixed size that fits an ordinary window.
%    * the colour mapping is the relative power 10*log10(abs(H).^2/P_ref) with
%      a common fixed P_ref for all four matrices, displayed over [-60,0] dB.
%    * exact zeros and every non-zero cell below -60 dB are drawn in the same
%      colour as the bottom of the colour bar, with AlphaData = 1.
%    * axis names are matrix indices; the figure caption carries l=c-1 and
%      k=r-129.
%
%  The entry point also runs the independent verifier and writes the final
%  output directory into the log.

here = fileparts(mfilename('fullpath'));
src  = fullfile(here,'..','channel_data.mat');
assert(exist(src,'file')==2,'source channel_data.mat not found next to figure_repair_v2');

sha_in = sha256_file(src);
S = load(src);
C = S.C;
P_ref = 0.140220716220431;

base = fullfile(here,'outputs');
if exist(base,'dir') ~= 7, mkdir(base); end
run_id = ['run_' datestr(now,'yyyymmdd_HHMMSS')];
outdir = fullfile(base,run_id);
kk = 1;
while exist(outdir,'dir') == 7
    kk = kk + 1;
    outdir = fullfile(base, sprintf('%s_%d', run_id, kk));
end
mkdir(outdir);

diary(fullfile(outdir,'run_figure_repair_v2.log'));
fprintf('=== run_figure_repair_v2 ===\n');
fprintf('TIMESTAMP      %s\n', datestr(now,'yyyy-mm-dd HH:MM:SS'));
fprintf('RUN_ID         %s\n', run_id);
fprintf('OUTPUT_DIR     %s\n', outdir);
fprintf('SOURCE_MAT     %s\n', src);
fprintf('SHA256_IN      %s\n', sha_in);
fprintf('SCOPE          redraw only: no channel regeneration, no estimator calls\n');
fprintf('P_REF          %.15g  (common fixed reference for all four matrices)\n', P_ref);

set(groot,'defaultAxesFontName','Arial','defaultTextFontName','Arial');

% --------------------------------------------------------- single figures
SINGLE_FIG = [1100 850];
SINGLE_BOX = [150 165 600 600];
SINGLE_CB  = [800 165 26 600];
for si = 1:numel(S.records)
    R = S.records{si};
    f = sprintf('channel_full_%dkmh', R.speed_kmh);
    P = SINGLE_BOX;
    for it = 1:6
        fig = figure('Visible','off','Color','w','Units','pixels', ...
            'Position',[50 50 SINGLE_FIG(1) SINGLE_FIG(2)]);
        ax = make_axes(fig, P);
        im = draw_matrix(ax, R.H_extended, P_ref, C, true, R.k(1)-1, R.l(1)-1);
        cb = place_colorbar(ax, SINGLE_CB);
        title(ax, {'Integer model + 1% mean diffuse (research extension)', ...
            sprintf('%d km/h  |  %d x %d index grid', R.speed_kmh, C.M, C.N)}, ...
            'FontSize',15,'FontWeight','normal');
        drawnow;
        confirm_axes(ax, P);
        export_all(fig, fullfile(outdir,f));
        close(fig);
        b = measure_boxes(fullfile(outdir,[f '.png']), 1);
        rat = b(1).w/b(1).h;
        fprintf('  %s iteration %d: delivered data box %d x %d px, ratio %.5f\n', ...
            f, it, b(1).w, b(1).h, rat);
        if abs(rat-1) <= 0.001, break; end
        oldw = P(3); P(3) = oldw/rat; P(1) = P(1) + (oldw-P(3))/2;
    end
end

% ------------------------------------------------------ comparison figures
CMP_FIG = [1560 850];
CMP_L   = [140 165 560 560];
CMP_R   = [840 165 560 560];
CMP_CB  = [1450 165 26 560];
for si = 1:numel(S.records)
    R = S.records{si};
    f = sprintf('comparison_full_%dkmh', R.speed_kmh);
    PL = CMP_L; PR = CMP_R;
    for it = 1:6
        fig = figure('Visible','off','Color','w','Units','pixels', ...
            'Position',[50 50 CMP_FIG(1) CMP_FIG(2)]);
        ax1 = make_axes(fig, PL);
        im1 = draw_matrix(ax1, R.H_finite, P_ref, C, true, R.k(1)-1, R.l(1)-1);
        title(ax1, '(a) Finite-ray integer model', 'FontSize',15,'FontWeight','normal');
        ax2 = make_axes(fig, PR);
        im2 = draw_matrix(ax2, R.H_extended, P_ref, C, false, R.k(1)-1, R.l(1)-1);
        title(ax2, '(b) Integer model + 1% mean diffuse', 'FontSize',15,'FontWeight','normal');
        cb = place_colorbar(ax2, CMP_CB);
        ann(fig, [0.075 0.930 0.83 0.050], sprintf( ...
            'UE speed %d km/h  |  %d x %d index grid', R.speed_kmh, C.M, C.N), 16, 'bold');
        drawnow;
        confirm_axes(ax1, PL);
        confirm_axes(ax2, PR);
        export_all(fig, fullfile(outdir,f));
        close(fig);
        b = measure_boxes(fullfile(outdir,[f '.png']), 2);
        r1 = b(1).w/b(1).h; r2 = b(2).w/b(2).h;
        fprintf('  %s iteration %d: delivered data boxes %d x %d and %d x %d px, ratios %.5f / %.5f\n', ...
            f, it, b(1).w, b(1).h, b(2).w, b(2).h, r1, r2);
        if max(abs(r1-1),abs(r2-1)) <= 0.001, break; end
        kk = 2/(r1+r2);
        ol = PL(3); PL(3) = ol*kk; PL(1) = PL(1) + (ol-PL(3))/2;
        orr = PR(3); PR(3) = orr*kk; PR(1) = PR(1) + (orr-PR(3))/2;
    end
end

% ------------------------------------------------------------- verification
fprintf('\n--- independent verification ---\n');
T = verify_delivered_pngs_v2(outdir, src);
fprintf('VERIFICATION_SUMMARY PASS %d | FAIL %d | INFO %d | total %d\n', ...
    T.pass, T.fail, T.info, T.total);
fprintf('SOURCE_MAT_SHA256_AFTER %s\n', T.src_sha_after);
fprintf('OUTPUT_DIR %s\n', outdir);
fprintf('RUN_FIGURE_REPAIR_V2_DONE\n');
diary off
end

% =========================================================================
function ax = make_axes(fig, pos)
ax = axes('Parent',fig,'Units','pixels','Position',pos);
set(ax,'PositionConstraint','innerposition');
end

function im = draw_matrix(ax, H, P_ref, C, show_ylabel, koff, loff)
P = abs(H).^2;
D = -60*ones(C.N,C.M);
nz = P > 0;
D(nz) = max(-60, 10*log10(P(nz)/P_ref));

im = imagesc(ax,1:C.M,1:C.N,D);
im.AlphaData = ones(C.N,C.M);      % opaque everywhere: no transparent zeros
im.Interpolation = 'nearest';

set(ax,'YDir','normal');
xlim(ax,[0.5 C.M+0.5]);
ylim(ax,[0.5 C.N+0.5]);
clim(ax,[-60 0]);
colormap(ax, parula(256));
set(ax,'Color','w','FontSize',15,'TickDir','out','Box','on','LineWidth',1, ...
    'Layer','top','XColor',[.18 .21 .26],'YColor',[.18 .21 .26]);
xticks(ax,[1 64 128 192 256]);
yticks(ax,[1 64 128 192 256]);
xlabel(ax,sprintf('Matrix column index (1 to %d)',C.M),'FontSize',16);
if show_ylabel
    ylabel(ax,sprintf('Matrix row index (1 to %d)',C.N),'FontSize',16);
end
% The index transform l=c-1 and k=r-129 is documented in the caption file,
% not inside the plot: a note box inside the axes would cover the panel.
end

function cb = place_colorbar(ax, cbpos)
cb = colorbar(ax);
cb.Units = 'pixels';
cb.Position = cbpos;
cb.Ticks = -60:10:0;
cb.TickLabels = {'\leq-60','-50','-40','-30','-20','-10','0'};
cb.Label.String = 'Relative power (dB)';
cb.FontSize = 12;
end

function confirm_axes(ax, want)
drawnow;
p = get(ax,'Position');
c = get(ax,'PositionConstraint');
fprintf('  axes position [%.1f %.1f %.1f %.1f] constraint %s', p(1),p(2),p(3),p(4), c);
if abs(p(3)-want(3))>0.5 || abs(p(4)-want(4))>0.5
    set(ax,'Position',want);
    drawnow;
    fprintf('  -> restored to [%.1f %.1f %.1f %.1f]', want(1),want(2),want(3),want(4));
end
fprintf('\n');
end

function export_all(fig, basep)
exportgraphics(fig,[basep '.png'],'Resolution',300);
exportgraphics(fig,[basep '.pdf'],'ContentType','vector');
savefig(fig,[basep '.fig']);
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
    n = d.length; ib = zeros(1,n,'int8');
    for i = 1:n, ib(i) = int8(d.get(i-1)); end
end
ub = typecast(ib,'uint8');
out = lower(reshape(dec2hex(ub,2).',1,[]));
end


function boxes = measure_boxes(pngpath, npix)
% Measure the data area of a delivered PNG.  The axes frame rows give the
% vertical extent.  Horizontally, the panel background is exactly the bottom
% colour of the colour bar, and the few non-zero columns break that
% background into closely spaced runs, so the runs are grouped by gap: each
% group of closely spaced runs is one panel.  The colour bar is its own, much
% narrower group.  This closes the loop on the delivered file itself.
img = double(imread(pngpath));
if size(img,3)==4, img = img(:,:,1:3); end
H = size(img,1);
cm = parula(256);
bot = reshape(round(cm(1,:)*255),1,1,3);
bmask = abs(img(:,:,1)-bot(1))<=12 & abs(img(:,:,2)-bot(2))<=12 & abs(img(:,:,3)-bot(3))<=12;
BR = [46 54 66];
border = abs(img(:,:,1)-BR(1))<=60 & abs(img(:,:,2)-BR(2))<=60 & abs(img(:,:,3)-BR(3))<=60;
rowmax = zeros(H,1);
for r = 1:H
    rowmax(r) = longest_run(border(r,:));
end
cand = find(rowmax >= 0.5*max(rowmax));
grp = split_groups(cand,3);
rtop = grp{1}(end)+1;
rbot = grp{end}(1)-1;
v = bmask(rtop,:);
dd = diff([0 double(v) 0]);
st = find(dd==1); en = find(dd==-1)-1;
runs = [st(:) en(:)];
if isempty(runs)
    error('no bottom-colour run found in the delivered PNG');
end
gaps = runs(2:end,1) - runs(1:end-1,2);
brk = find(gaps > 30);
gstart = [1; brk+1];
gend = [brk; size(runs,1)];
boxes = struct('w',{},'h',{},'x1',{},'x2',{},'rtop',{},'rbot',{});
for k = 1:npix
    boxes(k) = struct('w',runs(gend(k),2)-runs(gstart(k),1)+1, 'h',rbot-rtop+1, ...
        'x1',runs(gstart(k),1),'x2',runs(gend(k),2),'rtop',rtop,'rbot',rbot);
end
end

function n = longest_run(v)
dd = diff([0 double(v(:)') 0]);
st = find(dd==1); en = find(dd==-1)-1;
if isempty(st), n = 0; return; end
n = max(en-st+1);
end

function g = split_groups(idx, gap)
g = {}; s = idx(1); p = idx(1);
for i = 2:numel(idx)
    if idx(i) > p+gap, g{end+1} = s:p; s = idx(i); end %#ok<AGROW>
    p = idx(i);
end
g{end+1} = s:p;
end

function ann(fig, pos, str, fs, weight)
annotation(fig,'textbox',pos,'String',str,'EdgeColor','none','FontSize',fs, ...
    'FontWeight',weight,'Color',[.12 .14 .18],'HorizontalAlignment','center', ...
    'VerticalAlignment','middle','FitBoxToText','off');
end
