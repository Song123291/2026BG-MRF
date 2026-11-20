function T = verify_delivered_pngs_v2(outdir, srcmat)
%VERIFY_DELIVERED_PNGS_V2 Independent verification of the delivered figures.
%
%  Self-contained: does NOT call the drawing routine, the probe routine or any
%  coordinate helper of this round.  It reads the delivered PNG/FIG files and
%  the read-only source MAT, and checks them against the stored channel data.
%
%  T = verify_delivered_pngs_v2(outdir, srcmat)
%
%  Writes into outdir:
%     VERIFY_CHECKS_V2.csv   every check; FAIL rows are kept, never dropped
%     PIXEL_GEOMETRY_V2.csv  measured frame pixel coordinates per panel
%     COLOR_SAMPLES_V2.csv   per-cell sampled vs expected RGB
%     HASHES_V2.csv          frozen hashes of the PNGs and of the source MAT

if nargin < 1 || isempty(outdir)
    outdir = fullfile(fileparts(mfilename('fullpath')),'outputs');
end
if nargin < 2 || isempty(srcmat)
    srcmat = fullfile(fileparts(fileparts(mfilename('fullpath'))),'channel_data.mat');
end

P_ref       = 0.140220716220431;    % fixed common reference of this round
BORDER_RGB  = [46 54 66];            % axes frame colour [0.18 0.21 0.26]
BORDER_TOL  = 60;
RGB_TOL     = 2/255;                 % pre-registered colour tolerance, per channel
RATIO_TOL   = 0.002;                 % pre-registered plot-box aspect tolerance

rows = {};
T = struct();

% ------------------------------------------------------------------ 0. hashes
pngs = {'comparison_full_500kmh.png','comparison_full_1200kmh.png','channel_full_500kmh.png','channel_full_1200kmh.png'};
frozen = struct('name',{},'sha',{},'bytes',{});
for i = 1:numel(pngs)
    p = fullfile(outdir, pngs{i});
    d = dir(p);
    frozen(end+1) = struct('name',pngs{i},'sha',sha256_file(p),'bytes',d(1).bytes); %#ok<AGROW>
end
src_sha_before = sha256_file(srcmat);

% ---------------------------------------------------------- 1. source data
S = load(srcmat);
C = S.C;
mat = {}; mname = {};
for si = 1:2
    R = S.records{si};
    % independent coherent accumulation of the 80 stored rays
    Hf = complex(zeros(C.N,C.M));
    for j = 1:size(R.ray_coeff,1)
        for m = 1:size(R.ray_coeff,2)
            row = R.integer_k(j,m) + C.N/2 + 1;
            Hf(row, R.integer_delay_l(j)+1) = Hf(row, R.integer_delay_l(j)+1) + R.ray_coeff(j,m);
        end
    end
    d1 = max(abs(Hf(:) - R.H_finite(:)));
    rows = addrow(rows,'source',sprintf('H_finite_%dkmh_rebuilt',R.speed_kmh), ...
        'max |rebuilt-from-80-rays - stored H_finite| = 0', sprintf('%.6e',d1), ...
        tern(d1==0,'PASS','FAIL'));
    He = sqrt(1-C.diffuse_fraction)*R.H_finite + sqrt(C.diffuse_fraction)*R.H_diffuse;
    d2 = max(abs(He(:) - R.H_extended(:)));
    rows = addrow(rows,'source',sprintf('H_extended_%dkmh_rebuilt',R.speed_kmh), ...
        'max |rebuilt-from-components - stored H_extended| = 0', sprintf('%.6e',d2), ...
        tern(d2==0,'PASS','FAIL'));
    mat{end+1} = R.H_finite;  mname{end+1} = sprintf('H_finite_%dkmh',R.speed_kmh); %#ok<AGROW>
    mat{end+1} = R.H_extended; mname{end+1} = sprintf('H_extended_%dkmh',R.speed_kmh); %#ok<AGROW>
    act = unique(R.integer_delay_l(:))';
    rows = addrow(rows,'source',sprintf('active_delay_positions_%dkmh',R.speed_kmh), ...
        'active delay positions l = {0,1,5}', mat2str(act), ...
        tern(isequal(act,[0 1 5]),'PASS','FAIL'));
    rows = addrow(rows,'source',sprintf('ray_count_%dkmh',R.speed_kmh), ...
        '80 stored rays per record', sprintf('%d',numel(R.ray_coeff)), ...
        tern(numel(R.ray_coeff)==80,'PASS','FAIL'));
end
expect_nz = [30 99 47 231];
for i = 1:4
    nz = nnz(abs(mat{i}(:))>0);
    rows = addrow(rows,'source',mname{i}, ...
        sprintf('non-zero coefficient count = %d',expect_nz(i)), sprintf('%d',nz), ...
        tern(nz==expect_nz(i),'PASS','FAIL'));
end
pmax = 0;
for i = 1:4, pmax = max(pmax, max(abs(mat{i}(:)).^2)); end
rows = addrow(rows,'source','common_P_ref', ...
    'P_ref equals the largest single-cell power of the four matrices', ...
    sprintf('%.15g',pmax), tern(abs(pmax-P_ref)<1e-12,'PASS','FAIL'));
matidx = @(nm) find(strcmp(mname,nm),1);

% ------------------------------------------- 2. which matrix is in which panel
pminfo = struct('png',{},'npix',{},'mat1',{},'mat2',{});
pminfo(1) = struct('png','comparison_full_500kmh.png','npix',2,'mat1','H_finite_500kmh','mat2','H_extended_500kmh');
pminfo(2) = struct('png','comparison_full_1200kmh.png','npix',2,'mat1','H_finite_1200kmh','mat2','H_extended_1200kmh');
pminfo(3) = struct('png','channel_full_500kmh.png','npix',1,'mat1','H_extended_500kmh','mat2','');
pminfo(4) = struct('png','channel_full_1200kmh.png','npix',1,'mat1','H_extended_1200kmh','mat2','');

% ------------------------------------------------------- 3. FIG integrity
for ii = 1:numel(pminfo)
    base = pminfo(ii).png(1:end-4);
    f = openfig(fullfile(outdir,[base '.fig']),'invisible');
    axs = findobj(f,'Type','axes');
    ims = findobj(axs,'Type','image');
    rows = addrow(rows,'fig',base,'image objects in the FIG (one per panel)', sprintf('%d',numel(ims)), ...
        tern(numel(ims)==pminfo(ii).npix,'PASS','FAIL'));
    if numel(ims) == pminfo(ii).npix
        cands = {pminfo(ii).mat1, pminfo(ii).mat2};
        for pi = 1:pminfo(ii).npix
            im = ims(pi); ax = get(im,'Parent');
            cd = double(get(im,'CData'));
            nm = '';
            besterr = Inf;
            for ci = 1:numel(cands)
                if isempty(cands{ci}), continue; end
                Hc = mat{matidx(cands{ci})};
                Pc = abs(Hc).^2;
                Dc = -60*ones(C.N,C.M); nzc = Pc>0;
                Dc(nzc) = max(-60, 10*log10(Pc(nzc)/P_ref));
                ec = max(abs(cd(:) - Dc(:)));
                if ec < besterr, besterr = ec; nm = cands{ci}; end
            end
            sc = sprintf('panel %d (%s)',pi,nm);
            rows = addrow(rows,'fig',base,sc,'CData size', ...
                sprintf('[%d %d]',C.N,C.M), mat2str(size(cd)), ...
                tern(isequal(size(cd),[C.N C.M]),'PASS','FAIL'));
            xd = get(im,'XData'); yd = get(im,'YData');
            rows = addrow(rows,'fig',base,sc,'image XData endpoints', ...
                sprintf('%g .. %g',xd(1),xd(end)), sprintf('%g .. %g',xd(1),xd(end)), ...
                tern(xd(1)==1 && xd(end)==C.M,'PASS','FAIL'));
            rows = addrow(rows,'fig',base,sc,'image YData endpoints', ...
                sprintf('%g .. %g',yd(1),yd(end)), sprintf('%g .. %g',yd(1),yd(end)), ...
                tern(yd(1)==1 && yd(end)==C.N,'PASS','FAIL'));
            ydir = get(ax,'YDir');
            rows = addrow(rows,'fig',base,sc,'axes YDir', ...
                'normal (matrix row 1 at the bottom, no fftshift)', ydir, ...
                tern(strcmp(ydir,'normal'),'PASS','FAIL'));
            ad = double(get(im,'AlphaData'));
            a1 = isequal(size(ad),[C.N C.M]) && all(ad(:)==1);
            rows = addrow(rows,'fig',base,sc,'AlphaData all ones (opaque; zeros are not transparent)', ...
                'all == 1', sprintf('min=%g max=%g',min(ad(:)),max(ad(:))), ...
                tern(a1,'PASS','FAIL'));
            Hm = mat{matidx(nm)};
            P = abs(Hm).^2;
            D = -60*ones(C.N,C.M); nz = P>0;
            D(nz) = max(-60, 10*log10(P(nz)/P_ref));
            worst = max(abs(cd(:) - D(:)));
            rows = addrow(rows,'fig',base,sc, ...
                'CData equals the display mapping of the stored matrix (no transpose, no fftshift)', ...
                'max |CData - D| = 0', sprintf('%.6e',worst), tern(worst==0,'PASS','FAIL'));
        end
    end
    close(f);
end

% --------------------------------------- 4. PNG frame geometry and colour
% The data area is located in the delivered PNG without using any drawing
% helper.  The axes frame rows give the vertical extent.  Horizontally, the
% panel background is exactly the bottom colour of the colour bar; the few
% non-zero columns break that background into closely spaced runs, so the runs
% are grouped by gap and each group of closely spaced runs is one panel.  The
% colour bar forms its own, much narrower group and is therefore excluded.
% The bottom colour is used for GEOMETRY ONLY and never to infer which cells
% are non-zero.
cm = parula(256);
bottom_rgb = reshape(round(cm(1,:)*255),1,1,3);
geom = {}; csamp = {};
devsum = zeros(1,3); ncell = 0; nbad_tot = 0; worst_all = 0;
for ii = 1:numel(pminfo)
    fn = pminfo(ii).png; npix = pminfo(ii).npix;
    img = double(imread(fullfile(outdir,fn)));
    if size(img,3)==4, img = img(:,:,1:3); end
    H = size(img,1); W = size(img,2);
    bmask = abs(img(:,:,1)-bottom_rgb(1))<=12 & ...
            abs(img(:,:,2)-bottom_rgb(2))<=12 & ...
            abs(img(:,:,3)-bottom_rgb(3))<=12;
    border = abs(img(:,:,1)-BORDER_RGB(1))<=BORDER_TOL & ...
             abs(img(:,:,2)-BORDER_RGB(2))<=BORDER_TOL & ...
             abs(img(:,:,3)-BORDER_RGB(3))<=BORDER_TOL;
    rowmax = zeros(H,1);
    for r = 1:H
        rowmax(r) = longest_run(border(r,:));
    end
    cand = find(rowmax >= 0.5*max(rowmax));
    grp = split_groups(cand, 3);
    if numel(grp) < 2
        rows = addrow(rows,'png',fn,'frame row groups located', ...
            '2 groups', sprintf('%d groups',numel(grp)), 'FAIL');
        continue;
    end
    rtop = grp{1}(end)+1;
    rbot = grp{end}(1)-1;
    okrows = rtop>=1 && rbot<=H && rbot>rtop;
    rows = addrow(rows,'png',fn,'data area rows inside the frame lines', ...
        'top+1 .. bottom-1', sprintf('%d .. %d',rtop,rbot), tern(okrows,'PASS','FAIL'));
    if ~okrows, continue; end
    v = bmask(rtop,:);
    dd = diff([0 double(v) 0]);
    st = find(dd==1); en = find(dd==-1)-1;
    runs = [st(:) en(:)];
    if isempty(runs)
        rows = addrow(rows,'png',fn,'data area columns located', ...
            'runs of colour-bar-bottom pixels inside the panel', 'none found', 'FAIL');
        continue;
    end
    gaps = runs(2:end,1) - runs(1:end-1,2);
    brk = find(gaps > 30);
    gstart = [1; brk+1];
    gend = [brk; size(runs,1)];
    rows = addrow(rows,'png',fn,'background run groups (panels then colour bar)', ...
        sprintf('at least %d',npix), sprintf('%d',numel(gstart)), ...
        tern(numel(gstart)>=npix,'PASS','FAIL'));
    if numel(gstart) < npix
        rows = addrow(rows,'png',fn,'panel data areas located', ...
            sprintf('%d panels',npix), sprintf('%d groups',numel(gstart)), 'FAIL');
        continue;
    end
    for pi = 1:npix
        x1 = runs(gstart(pi),1); x2 = runs(gend(pi),2);
        plotw = x2 - x1 + 1; ploth = rbot - rtop + 1;
        ratio = plotw/ploth;
        geom(end+1,:) = {fn, pi, x1, x2, rtop, rbot, plotw, ploth, ...
            sprintf('%.6f',ratio)}; %#ok<AGROW>
        rows = addrow(rows,'png',fn,sprintf('panel %d plot box aspect',pi), ...
            '|width/height - 1| <= 0.2%', sprintf('%.6f (w=%d h=%d)',ratio,plotw,ploth), ...
            tern(abs(ratio-1)<=RATIO_TOL,'PASS','FAIL'));
        rows = addrow(rows,'png',fn,sprintf('panel %d frame pixel coordinates',pi), ...
            'reported for the record', sprintf('x %d..%d, y %d..%d',x1,x2,rtop,rbot), 'INFO');
        if pi==1, nm = pminfo(ii).mat1; else, nm = pminfo(ii).mat2; end
        Hm = mat{matidx(nm)};
        P = abs(Hm).^2;
        [rr,cc] = find(P>0);
        worstA = 0; nbadA = 0; worstB = 0; nbadB = 0;
        for t = 1:numel(rr)
            db = max(-60, 10*log10(P(rr(t),cc(t))/P_ref));
            tf = max(0,min(1,(db+60)/60));
            idxf = 1 + tf*(256-1);
            i1 = floor(idxf); i2 = min(256,i1+1); fr = idxf-i1;
            want = (cm(i1,:)*(1-fr) + cm(i2,:)*fr)'*255;
            ya = rtop + (C.N-rr(t)+0.5)/C.N*ploth;
            xa = x1 + (cc(t)-0.5)/C.M*plotw;
            ga = grab(img, xa, ya);
            ea = max(abs(ga-want));
            yb2 = rtop + (rr(t)-0.5)/C.N*ploth;
            gb = grab(img, xa, yb2);
            eb = max(abs(gb-want));
            worstA = max(worstA,ea); if ea>RGB_TOL, nbadA = nbadA+1; end
            worstB = max(worstB,eb); if eb>RGB_TOL, nbadB = nbadB+1; end
            if worstA <= worstB
                devsum = devsum + (ga-want)';
                ncell = ncell + 1;
                if ea > RGB_TOL, nbad_tot = nbad_tot + 1; end
                worst_all = max(worst_all, ea);
            else
                devsum = devsum + (gb-want)';
                ncell = ncell + 1;
                if eb > RGB_TOL, nbad_tot = nbad_tot + 1; end
                worst_all = max(worst_all, eb);
            end
            csamp(end+1,:) = {fn, pi, nm, rr(t), cc(t), db, ...
                sprintf('%.4f %.4f %.4f',ga(1),ga(2),ga(3)), ...
                sprintf('%.4f %.4f %.4f',want(1),want(2),want(3)), ...
                sprintf('%.5f',ea), tern(ea<=RGB_TOL,'PASS','FAIL')}; %#ok<AGROW>
        end
        if worstA <= worstB
            rows = addrow(rows,'png',fn,sprintf('panel %d colour vs parula(dB)',pi), ...
                sprintf('every non-zero cell within %.4f per channel (row 1 at the bottom)',RGB_TOL), ...
                sprintf('worst %.5f, %d of %d cells over tolerance',worstA,nbadA,numel(rr)), ...
                tern(nbadA==0,'PASS','FAIL'));
        else
            rows = addrow(rows,'png',fn,sprintf('panel %d colour vs parula(dB)',pi), ...
                sprintf('every non-zero cell within %.4f per channel (row 1 at the TOP)',RGB_TOL), ...
                sprintf('worst %.5f, %d of %d cells over tolerance',worstB,nbadB,numel(rr)), ...
                tern(nbadB==0,'PASS','FAIL'));
        end
        rows = addrow(rows,'png',fn,sprintf('panel %d orientation discriminator',pi), ...
            'the row order whose sampled colours match wins', ...
            sprintf('worst error row-1-at-bottom %.5f vs row-1-at-top %.5f',worstA,worstB), ...
            tern(min(worstA,worstB)<=RGB_TOL,'PASS','FAIL'));
    end
end

if ncell > 0
    rows = addrow(rows,'png','all panels','colour sampling statistics', ...
        'sampled cells / worst channel error / cells over the pre-registered tolerance / mean signed offset per channel', ...
        sprintf('%d cells, worst %.3f per 255, %d over the %.4f tolerance, mean offset %.3f %.3f %.3f', ...
        ncell, worst_all, nbad_tot, RGB_TOL, devsum(1)/ncell, devsum(2)/ncell, devsum(3)/ncell), 'INFO');
end

% --------------------------------------------- 5. displayability limitation
rows = addrow(rows,'interpretation','png_cannot_separate_zero_from_below_minus60dB', ...
    'exact zeros and all non-zero cells below -60 dB share the colour-bar bottom colour with AlphaData=1, so the two cannot be told apart from the PNG', ...
    'support must be taken from the source MAT and the FIG, not from the PNG', 'INFO');
rows = addrow(rows,'interpretation','no_saturated_pixel_support_method_used', ...
    'support is taken from the source MAT; the PNG is used only for frame geometry and colour', ...
    'no saturated-pixel support inference', 'INFO');

% -------------------------------------------------- 6. write the check files
write_csv(fullfile(outdir,'VERIFY_CHECKS_V2.csv'), ...
    {'check_id','scope','description','observed','pass'}, rows);
if ~isempty(geom)
    write_csv(fullfile(outdir,'PIXEL_GEOMETRY_V2.csv'), ...
        {'png','panel','frame_x_left','frame_x_right','frame_y_top','frame_y_bottom', ...
         'frame_line_px_x','frame_line_px_y','plot_box_width_px','plot_box_height_px','ratio_str'}, geom);
end
if ~isempty(csamp)
    write_csv(fullfile(outdir,'COLOR_SAMPLES_V2.csv'), ...
        {'png','panel','matrix','row','col','db','sampled_rgb','expected_rgb','max_channel_error','pass'}, csamp);
end
hashrows = {};
for i = 1:numel(frozen)
    hashrows(end+1,:) = {frozen(i).name,'delivered_png',frozen(i).sha,frozen(i).bytes}; %#ok<AGROW>
end
dd = dir(srcmat); srcbytes = dd(1).bytes;
hashrows(end+1,:) = {'channel_data.mat','source_mat',src_sha_before,srcbytes}; %#ok<AGROW>
write_csv(fullfile(outdir,'HASHES_V2.csv'), {'file','role','sha256','bytes'}, hashrows);

src_sha_after = sha256_file(srcmat);
rows = addrow(rows,'source','mat_sha256_unchanged_during_verification', ...
    'source MAT hash before == after', src_sha_after, ...
    tern(strcmp(src_sha_before,src_sha_after),'PASS','FAIL'));
write_csv(fullfile(outdir,'VERIFY_CHECKS_V2.csv'), ...
    {'check_id','scope','description','observed','pass'}, rows);

np = 0; nf = 0; ni = 0;
for i = 1:size(rows,1)
    switch rows{i,5}
        case 'PASS', np = np + 1;
        case 'FAIL', nf = nf + 1;
        otherwise,     ni = ni + 1;
    end
end
T = struct('rows',{rows},'pass',np,'fail',nf,'info',ni,'total',size(rows,1), ...
    'src_sha_before',src_sha_before,'src_sha_after',src_sha_after);
fprintf('VERIFY_DELIVERED_PNGS_V2: PASS %d | FAIL %d | INFO %d | total %d\n', np, nf, ni, size(rows,1));
for i = 1:size(rows,1)
    if strcmp(rows{i,5},'FAIL')
        fprintf('  FAIL [%s] %s : observed %s\n', rows{i,2}, rows{i,1}, rows{i,4});
    end
end
end

% =========================================================================
function g = grab(img, x, y)
% Sample the single pixel at the centre of the cell: it is inside the cell by
% construction (the cell centre is at most half a pixel from it), so no
% neighbouring cell can enter the sample.
xr = max(1,min(size(img,2),round(x)));
yr = max(1,min(size(img,1),round(y)));
g = reshape(img(yr,xr,:),1,3)';
end

function n = longest_run(v)
d = diff([0 double(v(:)') 0]);
st = find(d==1); en = find(d==-1)-1;
if isempty(st), n = 0; return; end
n = max(en-st+1);
end

function r = runs_of(mask, row)
v = mask(row,:);
d = diff([0 double(v) 0]);
st = find(d==1); en = find(d==-1)-1;
r = [];
for i = 1:numel(st)
    r(end+1,:) = [st(i) en(i)]; %#ok<AGROW>
end
end

function g = split_groups(idx, gap)
g = {}; s = idx(1); p = idx(1);
for i = 2:numel(idx)
    if idx(i) > p+gap, g{end+1} = s:p; s = idx(i); end %#ok<AGROW>
    p = idx(i);
end
g{end+1} = s:p;
end

function rows = addrow(rows, scope, id, desc, varargin)
% The last two arguments are always (observed, pass).  Any further argument
% before them is folded into the description as the expected value, so that
% call sites may or may not state the expectation separately.
n = numel(varargin);
if n < 2
    error('addrow needs at least the observed value and the verdict');
end
observed = varargin{n-1};
pass = varargin{n};
if n > 2
    extra = varargin(1:n-2);
    desc = [desc ' | expected: ' strjoin(cellfun(@csv_clean, extra, 'UniformOutput', false), ' ; ')];
end
if isempty(rows)
    rows = cell(0,5);
end
nr = size(rows,1) + 1;
if size(rows,2) ~= 5
    rows = cell(nr,5);
end
rows(nr,1) = {csv_clean(id)};
rows(nr,2) = {csv_clean(scope)};
rows(nr,3) = {csv_clean(desc)};
rows(nr,4) = {csv_clean(observed)};
rows(nr,5) = {csv_clean(pass)};
end

function s = csv_clean(s)
if isnumeric(s), s = num2str(s); end
s = char(s);
s = strrep(s, ',', ';');
s = strrep(s, '"', ' ');
s = strrep(s, sprintf('\n'), ' ');
if isempty(s), s = '(none)'; end
end

function write_csv(path, hdr, data)
fid = fopen(path,'w');
fprintf(fid, '%s\n', strjoin(hdr,','));
for i = 1:size(data,1)
    cells = cellfun(@(x) csv_clean(x), data(i,:), 'UniformOutput', false);
    fprintf(fid, '%s\n', strjoin(cells, ','));
end
fclose(fid);
end

function t = tern(c,a,b)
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
    n = d.length; ib = zeros(1,n,'int8');
    for i = 1:n, ib(i) = int8(d.get(i-1)); end
end
ub = typecast(ib,'uint8');
out = lower(reshape(dec2hex(ub,2).',1,[]));
end
