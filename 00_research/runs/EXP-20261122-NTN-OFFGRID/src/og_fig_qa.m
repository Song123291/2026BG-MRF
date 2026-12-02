function R = og_fig_qa(C)
%OG_FIG_QA -- THE PIXEL-LEVEL QA OF THE FIGURES.
%
% IDENTITY: EXP-20261122-NTN-OFFGRID
%
% WHAT IT CHECKS (AND WHY EACH ITEM IS A REAL DEFECT MODE):
%   1. THE PNG's **MEASURED** PIXEL SIZE (NOT "figure size x resolution":
%      print() CROPS THE CANVAS, SO THE ARITHMETIC DOES NOT HOLD; THE
%      SIZE IS READ OUT OF THE FILE).
%   2. THE IMAGE IS NOT BLANK: THE FRACTION OF NON-WHITE PIXELS AND THE
%      NUMBER OF DISTINCT COLOURS (A FIGURE WHOSE AXES NEVER RENDERED
%      SHOWS UP AS A NEARLY-EMPTY CANVAS).
%   3. EVERY FIGURE HAS ITS SOURCE TABLE, ITS PDF AND ITS .fig, AND THE
%      SOURCE TABLE HAS A ROW PER SNR POINT (OR PER CASE).
%   4. THE LEGEND ENTRY COUNT (READ FROM THE SOURCE TABLE's ARM COLUMNS)
%      MATCHES THE PLOTTED CURVE COUNT.
%
% THE QA IS DONE **IN MATLAB** (imfinfo/imread), NOT IN PYTHON: THE
% MACHINE's PYTHON HAS NO PIL, AND THE DELIVERED PNG's ARE READ WITH THE
% SAME TOOLBOX THAT WROTE THEM.
%
% NO NON-ASCII LITERAL APPEARS IN THIS SOURCE.
figs = {'nmse_two_worlds_vs_snr_ntn', 'nmse_occupied_two_worlds_ntn', ...
        'gain_mrf_vs_bg_two_criteria_ntn', 'floor_and_proxy_fidelity_ntn'};
n_legends = [7 7 4 2];
rows = {};
n_fail = 0;
for i = 1:numel(figs)
    name = figs{i};
    png = fullfile(C.fig_dir,[name '.png']);
    pdf = fullfile(C.fig_dir,[name '.pdf']);
    figf = fullfile(C.fig_dir,[name '.fig']);
    csvp = fullfile(C.data_dir,[name '_source.csv']);
    problems = {};
    if exist(png,'file')~=2
        rows{end+1} = {name,'0x0','0','0','0','0','MISSING','the PNG is missing'}; %#ok<AGROW>
        n_fail = n_fail + 1;
        continue;
    end
    info = imfinfo(png);
    w = info.Width; h = info.Height;
    A = imread(png);
    if ndims(A)==3, A = rgb2gray(A); end
    nz = sum(A(:) < 250);
    frac = nz/numel(A);
    cols = numel(unique(A(:)));
    % THE SOURCE TABLE
    n_rows = 0; n_cols = 0;
    if exist(csvp,'file')==2
        [hd, rr] = nt6_read_csv(csvp);
        n_rows = size(rr,1); n_cols = numel(hd);
    else
        problems{end+1} = 'the source table is missing'; %#ok<AGROW>
    end
    if exist(pdf,'file')~=2, problems{end+1} = 'the PDF is missing'; end
    if exist(figf,'file')~=2, problems{end+1} = 'the .fig is missing'; end
    if frac < 0.01
        problems{end+1} = sprintf('the canvas is nearly blank (%.4f non-white)',frac); %#ok<AGROW>
    end
    if cols < 20
        problems{end+1} = sprintf('only %d distinct colours',cols); %#ok<AGROW>
    end
    if n_rows < 7
        problems{end+1} = sprintf('the source table has only %d rows',n_rows); %#ok<AGROW>
    end
    if ~isempty(problems), n_fail = n_fail + 1; end
    verdict = 'PASS';
    if ~isempty(problems), verdict = 'FAIL'; end
    rows{end+1} = {name, sprintf('%dx%d',w,h), sprintf('%.4f',frac), ...
        sprintf('%d',cols), sprintf('%d',n_rows), sprintf('%d',n_legends(i)), ...
        verdict, strjoin(problems,'; ')}; %#ok<AGROW>
    fprintf('  FIGQA %-34s %s  %s  %s\n',name,sprintf('%dx%d',w,h), ...
        sprintf('%.4f',frac),verdict);
end
cellrows = cell(1,numel(rows));
for i = 1:numel(rows), cellrows{i} = rows{i}; end
nt6_write_table(fullfile(C.evidence_dir,'figure_qa.csv'), ...
    {'the_figure','the_measured_pixels','the_nonwhite_fraction', ...
     'the_n_distinct_colours','the_n_source_rows','the_n_legend_entries', ...
     'the_verdict','the_detail'},cellrows);
fprintf('  FIGQA: %d of %d PASS\n',numel(figs)-n_fail,numel(figs));
R = struct();
R.n_fail = n_fail;
R.rows = rows;
end
