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

% ---- the format string, decided PER COLUMN, over ALL the rows ------------
% REPAIR ROUND (2026-11-28): THE FORMAT IS DECIDED BY SCANNING **EVERY**
% ROW, NOT BY THE FIRST ONE.  THE LEGACY DECIDED IT FROM THE FIRST ROW
% ONLY, WHICH IS WRONG FOR A TABLE WHOSE COLUMNS ARE **MIXED-TYPE** (A
% COLUMN THAT HOLDS A STRING IN ONE ROW AND A NUMBER IN ANOTHER).  IN THAT
% CASE THE WHOLE COLUMN WAS WRITTEN WITH '%s', AND MATLAB'S
% fprintf('%s', <number>) WRITES THE NUMBER'S **RAW BYTES** -- SO THE
% CELL CAME OUT AS A NUL BYTE (AN "EMPTY" FIELD).  THAT IS EXACTLY THE
% "LEGALLY FORMED CSV WITH THE WRONG CONTENT" TRAP THIS FUNCTION'S HEADER
% WARNS ABOUT, AND IT IS THE SAME FAMILY AS THE 3.5 MILLION NUL BYTES
% INCIDENT RECORDED IN THE PROJECT'S HISTORY.
%
% THE RULE NOW: a column whose values include a character string is written
% with '%s' AND EVERY VALUE IN IT IS CONVERTED TO TEXT; otherwise it is
% written with '%.17g'.
fmt = cell(1, ncol);
for j = 1:ncol
    has_char = false;
    for i = 1:numel(rows)
        v = rows{i}{j};
        if ischar(v), has_char = true; break; end
    end
    if has_char
        fmt{j} = '%s';
    else
        fmt{j} = '%.17g';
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
        % A COLUMN WRITTEN WITH '%s' MUST HOLD TEXT, NOT A NUMBER.
        if strcmp(fmt{j}, '%s') && ~ischar(vals{j})
            if isinteger(vals{j})
                vals{j} = sprintf('%d', vals{j});
            else
                vals{j} = sprintf('%.17g', vals{j});
            end
        end
    end
    fprintf(fid, fstr, vals{:});
end
fclose(fid);
end
