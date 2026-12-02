function T = md_read_csv(fname)
%MD_READ_CSV  Read a CSV with a header row into a struct of columns.
%
% NUMERIC COLUMNS BECOME DOUBLE COLUMN VECTORS; EVERYTHING ELSE BECOMES A
% CELLSTR COLUMN VECTOR.  The reader is deliberately simple (no quoting
% support beyond stripping double quotes) and it ASSERTS that every row has
% the same number of fields as the header -- a ragged CSV is an error, not a
% silent truncation.
%
% WHY NOT readtable: this project's readtable path has already produced
% "1x1 cell wrapping a string" shapes and silently mis-typed columns; the
% acceptance code needs a reader whose behaviour it can state exactly.

assert(exist(fname, 'file') == 2, 'MD_READ:OPEN', 'cannot open %s', fname);
fid = fopen(fname, 'r');
cleaner = onCleanup(@() fclose(fid));

hdr_line = fgetl(fid);
assert(ischar(hdr_line) && ~isempty(hdr_line), 'MD_READ:EMPTY', '%s is empty', fname);
hdr = strsplit(hdr_line, ',');
ncol = numel(hdr);
for j = 1:ncol
    hdr{j} = strtrim(hdr{j});
end

rows = {};
nrow = 0;
while true
    ln = fgetl(fid);
    if ~ischar(ln), break; end
    if isempty(strtrim(ln)), continue; end
    parts = strsplit(ln, ',');
    assert(numel(parts) == ncol, 'MD_READ:RAGGED', ...
        '%s: row %d has %d fields, the header has %d', fname, nrow + 2, numel(parts), ncol);
    nrow = nrow + 1;
    rows{nrow} = parts; %#ok<AGROW>
end

T = struct();
T.nrow = nrow;
T.header = hdr;
for j = 1:ncol
    vals = cell(nrow, 1);
    for i = 1:nrow
        v = strtrim(rows{i}{j});
        if numel(v) >= 2 && v(1) == '"' && v(end) == '"'
            v = v(2:end - 1);
        end
        vals{i} = v;
    end
    num = true;
    for i = 1:nrow
        v = vals{i};
        if isempty(v)
            num = false;
            break;
        end
        x = str2double(v);
        if isnan(x) && ~any(strcmpi(v, 'nan'))
            num = false;
            break;
        end
    end
    if num && nrow > 0
        col = zeros(nrow, 1);
        for i = 1:nrow
            col(i) = str2double(vals{i});
        end
        T.(matlab.lang.makeValidName(hdr{j})) = col;
    else
        T.(matlab.lang.makeValidName(hdr{j})) = vals;
    end
end
end
