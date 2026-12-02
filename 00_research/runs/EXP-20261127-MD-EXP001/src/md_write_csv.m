function md_write_csv(fname, header, rows)
%MD_WRITE_CSV  Write a CSV with EVERY field asserted to be a scalar.
%
% WHY THIS EXISTS.  MATLAB's fprintf(fid, fmt, A1, ..., An) walks the arrays
% in COLUMN order and reuses the format string; a non-scalar field does NOT
% raise an error, it splits one record into several misaligned ones, and the
% file is still a legal CSV (this project has been bitten twice: a
% diagnostics.csv with 180452 rows and 3.5 million NUL bytes, and a
% one-dimensional logical field written as if it were a ratio).  So every
% field is asserted to be a scalar BEFORE the write.
%
% ARGUMENTS
%   fname  : the output path
%   header : a 1 x ncol cell array of column names
%   rows   : a 1 x nrow cell array; each element is a 1 x ncol cell array of
%            scalars (numbers, logicals or character strings)

assert(ischar(fname), 'MD_WRITE_CSV:FNAME', 'fname must be a string');
assert(iscell(header) && isvector(header), 'MD_WRITE_CSV:HEADER', ...
    'header must be a cell array of names');
ncol = numel(header);
assert(iscell(rows), 'MD_WRITE_CSV:ROWS', 'rows must be a cell array');
for i = 1:numel(rows)
    r = rows{i};
    assert(iscell(r) && numel(r) == ncol, 'MD_WRITE_CSV:ROWCOL', ...
        'row %d does not have %d fields', i, ncol);
    for j = 1:ncol
        v = r{j};
        ok = (isnumeric(v) && isscalar(v)) || islogical(v) && isscalar(v) ...
            || (ischar(v) && size(v, 1) == 1);
        assert(ok, 'MD_WRITE_CSV:FIELD', ...
            'row %d field %d is not a scalar', i, j);
        if ischar(v)
            % A STRING FIELD MUST NOT CONTAIN A COMMA: the file is a plain
            % comma-separated table and the reader splits on commas.  A comma
            % inside a field would silently shift every later field of that
            % row (the project has been bitten by a "legally formed CSV with
            % the wrong content" before).
            assert(~any(v == ','), 'MD_WRITE_CSV:COMMA', ...
                'row %d field %d contains a comma (the CSV reader would mis-split the row)', i, j);
        end
    end
end

% ---- the format string, decided by the FIRST row -------------------------
fmt = cell(1, ncol);
if ~isempty(rows)
    r1 = rows{1};
    for j = 1:ncol
        v = r1{j};
        if ischar(v)
            fmt{j} = '%s';
        elseif islogical(v)
            fmt{j} = '%d';
        else
            fmt{j} = '%.12g';
        end
    end
else
    for j = 1:ncol
        fmt{j} = '%.12g';
    end
end
fstr = [strjoin(fmt, ','), '\n'];

fid = fopen(fname, 'w');
assert(fid > 0, 'MD_WRITE_CSV:OPEN', 'cannot open %s', fname);
fprintf(fid, '%s\n', strjoin(header, ','));
for i = 1:numel(rows)
    r = rows{i};
    vals = cell(1, ncol);
    for j = 1:ncol
        v = r{j};
        if ischar(v)
            vals{j} = v;
        elseif islogical(v)
            vals{j} = double(v);
        else
            vals{j} = double(v);
        end
    end
    fprintf(fid, fstr, vals{:});
end
fclose(fid);
end
