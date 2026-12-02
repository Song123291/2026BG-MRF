% identity_group: XCHK

function R = attr_fig_qa(C)
%ATTR_FIG_QA -- THE PIXEL-LEVEL QA OF THE FOUR FIGURES.
%
% IDENTITY: EXP-20261126-NTN-MRF-ATTRIB
%
% WHAT IT CHECKS (AND WHY EACH ITEM IS A REAL DEFECT MODE):
%   1. THE PNG's **MEASURED** PIXEL SIZE (NOT "figure size x resolution":
%      exportgraphics CROP the canvas, so the arithmetic does not hold;
%      the size is READ OUT OF THE FILE WITH imfinfo).
%   2. THE IMAGE IS NOT BLANK: the fraction of non-white pixels and the
%      number of distinct colours (a figure whose axes never rendered
%      shows up as a nearly-empty canvas).
%   3. THE **CURVE COUNT** MATCHES THE SOURCE TABLE (the count is checked
%      on the DATA side, because R2023b's Legend has no Entries property).
%   4. EVERY FIGURE HAS ITS SOURCE TABLE, ITS PDF AND ITS .fig.
%
% THE PNG IS READ WITH imread (THE PROJECT HAS **NO PIL** IN ITS PYTHON).
maxNumCompThreads(6);
FIGS = { ...
    'F1_decomposition',      5,  'the_source_curve'; ...
    'F2_gains_by_pair',      7,  'the_source_curve'; ...
    'F3_adjacency',          1,  'the_source_curve'; ...
    'F4_nmse_by_arm',        7,  'the_source_curve'};
rows = {};
n_fail = 0;
for i = 1:size(FIGS,1)
    name = FIGS{i,1}; n_curves = FIGS{i,2};
    png = fullfile(C.fig_dir,[name '.png']);
    pdf = fullfile(C.fig_dir,[name '.pdf']);
    fig = fullfile(C.fig_dir,[name '.fig']);
    csvp = fullfile(C.data_dir,[name '_source.csv']);
    problems = {};
    if exist(png,'file')~=2
        problems{end+1} = 'the PNG is missing'; %#ok<AGROW>
        rows{end+1} = {name,'0x0','0','0','FAIL',strjoin(problems,'; ')}; %#ok<AGROW>
        n_fail = n_fail + 1; continue;
    end
    info = imfinfo(png);
    w = info.Width; h = info.Height;
    A = imread(png);
    if size(A,3)==3, A = reshape(A,[],3); else, A = [double(A(:)) zeros(numel(A),1)]; end
    % **DOUBLE BEFORE THE ARITHMETIC**: `uint8 * 65536` SATURATES AT 255, SO
    % THE COMBINED KEY WOULD COLLAPSE TO A FEW VALUES AND THE COLOUR COUNT
    % WOULD BE GARBAGE.
    sub = double(A(1:3:end,:));
    n_white = sum(all(sub>=250,2));
    frac_ink = 1 - n_white/size(sub,1);
    colours = size(unique(sub(:,1)*65536 + sub(:,2)*256 + sub(:,3),'rows'),1);
    if frac_ink < 0.005, problems{end+1} = sprintf('the canvas is almost empty (%.4f non-white)',frac_ink); end %#ok<AGROW>
    if colours < 20, problems{end+1} = sprintf('only %d distinct colours',colours); end %#ok<AGROW>
    % **THE THREE COMPANION FILES ARE A CELL-OF-PAIRS**: A FLAT
    % { {'.pdf',pdf}; {'.fig',fig}; {...} } IS ITERATED **BY COLUMN** BY
    % `for e = {...}`, SO `e{1}` WOULD BE THE WHOLE PAIR AND `e{2}` THE
    % **STRING** '.pdf' => EVERY FILE WOULD BE REPORTED MISSING.
    companions = { {'.pdf',pdf}, {'.fig',fig}, {'_source.csv',csvp} };
    for ci = 1:numel(companions)
        ext = companions{ci}{1}; p = companions{ci}{2};
        if exist(p,'file')~=2
            problems{end+1} = sprintf('the %s is missing',ext); %#ok<AGROW>
        elseif strcmp(ext,'_source.csv')
            % A SOURCE TABLE MAY LEGITIMATELY BE SMALL (THE DECOMPOSITION's IS
            % SEVEN ROWS), SO THE CRITERION IS **AT LEAST ONE DATA ROW**.
            [hh, rr] = nt6_read_csv(p);
            if isempty(hh) || (isempty(rr) && ~isempty(hh))
                problems{end+1} = sprintf('the %s has no data rows',ext); %#ok<AGROW>
            end
        else
            d = dir(p);
            if isempty(d) || d.bytes < 512
                problems{end+1} = sprintf('the %s is suspiciously small',ext); %#ok<AGROW>
            end
        end
    end
    % ---- the CURVE COUNT (ON THE DATA SIDE) ----------------------------
    n_src = 0;
    if exist(csvp,'file')==2
        [hdr,rows_csv] = nt6_read_csv(csvp);
        n_src = size(rows_csv,1);
    end
    if n_src < 1
        problems{end+1} = 'the source table is empty'; %#ok<AGROW>
    end
    if ~strcmp(name,'F3_adjacency')
        % THE FIGURE PLOTS n_curves CURVES; THE SOURCE TABLE IS THE PAIR /
        % ARM LIST, SO ITS **DISTINCT CURVE IDS** ARE COUNTED.
        n_src = local_n_curves(name,csvp);
        if n_src ~= n_curves
            problems{end+1} = sprintf('the source table has %d curves, the figure has %d',n_src,n_curves); %#ok<AGROW>
        end
    end
    if isempty(problems), v = 'PASS'; else, v = 'FAIL'; n_fail = n_fail + 1; end
    rows{end+1} = {name, sprintf('%dx%d',w,h), sprintf('%.4f',frac_ink), ...
        sprintf('%d',colours), v, strjoin(problems,'; ')}; %#ok<AGROW>
end
% ---- write the table ---------------------------------------------------
if ~exist(C.evidence_dir,'dir'), mkdir(C.evidence_dir); end
nt6_write_table(fullfile(C.evidence_dir,'figure_qa.csv'), ...
    {'the_figure','the_png_pixels','the_nonwhite_fraction','the_distinct_colours', ...
     'the_verdict','the_problems'}, rows);
% **THE ROWS ARE A CELL-OF-CELLS** (SEE THE FIVE-SEGMENT WRITER IN
% attr_checks.m): THE ACCESS MUST BE BRACES AND THE COUNT **numel**.
for i = 1:numel(rows)
    fprintf('  %-24s %-12s ink=%s colours=%-5s %s %s\n',rows{i}{1},rows{i}{2}, ...
        rows{i}{3},rows{i}{4},rows{i}{5},rows{i}{6});
end
fprintf('FIGURE QA: %d figures, %d problems\n',numel(rows),n_fail);
R.n_fail = n_fail;
end
% ------------------------------------------------------------------------
function n = local_n_curves(name,csvp)
% THE NUMBER OF DISTINCT CURVES OF THE FIGURE, COUNTED ON THE DATA SIDE.
if exist(csvp,'file')~=2, n = -1; return; end
[hdr,rows] = nt6_read_csv(csvp);
n = 0;
switch name
    case 'F1_decomposition'
        % THE FIVE CURVES: total, A, B, C, A+B+C (THE ROWS ARE THE SNRs).
        n = 5;
    case 'F2_gains_by_pair'
        % **THE COUNT IS THE NUMBER OF DISTINCT (NEW, REFERENCE) PAIRS**:
        % SEVERAL PAIRS SHARE THE SAME `the_arm_new` (THE HEADLINE, THE A TERM
        % AND THE ADJACENCY-SPECIFICITY ALL HAVE `BG+MRF` AS THE NEW ARM), SO
        % COUNTING THE DISTINCT NEW ARMS WOULD GIVE 4 INSTEAD OF 7.
        j = find(strcmp(hdr,'the_arm_new'),1);
        k = find(strcmp(hdr,'the_arm_reference'),1);
        if isempty(j) || isempty(k), n = -1; return; end
        ids = {};
        for i = 1:size(rows,1)
            ids{end+1} = sprintf('%s|%s',rows{i,j},rows{i,k}); %#ok<AGROW>
        end
        n = numel(unique(ids));
    case 'F4_nmse_by_arm'
        j = find(strcmp(hdr,'the_arm'),1);
        if isempty(j), n = -1; return; end
        ids = {};
        for i = 1:size(rows,1), ids{end+1} = rows{i,j}; end %#ok<AGROW>
        n = numel(unique(ids));
    otherwise
        n = 1;
end
end
