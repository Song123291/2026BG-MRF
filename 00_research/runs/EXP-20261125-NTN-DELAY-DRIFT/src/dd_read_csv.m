% identity_group: STAT

function T = dd_read_csv(filename)
%DD_READ_CSV  Read a CSV file written by dd_write_csv (RFC 4180).
%   T = dd_read_csv(filename)
%
%   T is a struct with one field per column; every field is a COLUMN
%   VECTOR (a cell array of strings for text columns).
%
%   The reader understands quoted fields, doubled quotes inside a quoted
%   field, and commas and line breaks inside quoted fields. A field that
%   was never quoted is still split on commas, so a file that was written
%   without quoting is read correctly.
%
%   NOTE ON SHAPE: every column is returned as a COLUMN vector. Use
%   size(T.field,1) for row counts; numel() would give the total number
%   of elements and would silently mis-size a loop.

fid = fopen(filename, 'r');
if fid < 0
    error('DD:CSV:OPEN', 'Cannot open %s for reading.', filename);
end
cleaner = onCleanup(@() fclose(fid));

txt = fread(fid, Inf, 'char=>char').';
if isempty(txt)
    T = struct();
    return;
end

[hdr, rest] = dd_split_line(txt, 1);
if isempty(hdr)
    T = struct();
    return;
end

rows = {};
while ~isempty(rest)
    [row, rest] = dd_split_line(rest, 1);
    if isempty(row) && isempty(rest)
        break;
    end
    if numel(row) ~= numel(hdr)
        error('DD:CSV:RAGGED', ...
            'Row with %d fields but the header has %d.', numel(row), numel(hdr));
    end
    rows(end+1, :) = row; %#ok<AGROW>
end

T = struct();
for j = 1:numel(hdr)
    name = matlab.lang.makeValidName(hdr{j});
    if size(rows,1) == 0
        T.(name) = cell(0, 1);
    else
        col = cell(size(rows,1), 1);
        for i = 1:size(rows,1)      % size(), NOT numel(): numel of a 2-D
            col{i} = rows{i,j};      % cell is the ELEMENT count, not the row count
        end
        T.(name) = col;
    end
end
end

% =======================================================================
function [fields, rest] = dd_split_line(txt, startIdx)
%DD_SPLIT_LINE  Split one RFC 4180 record starting at txt(startIdx).
fields = {};
i = startIdx;
n = numel(txt);
cur = '';
inquote = false;
started = false;
while i <= n
    ch = txt(i);
    if inquote
        if ch == '"'
            if i < n && txt(i+1) == '"'
                cur = [cur '"'];
                i = i + 2;
                continue;
            end
            inquote = false;
            i = i + 1;
            continue;
        end
        cur = [cur ch];
        i = i + 1;
        continue;
    end
    if ch == '"' && ~started
        inquote = true;
        started = true;
        i = i + 1;
        continue;
    end
    if ch == ','
        fields{end+1} = cur; %#ok<AGROW>
        cur = '';
        started = false;
        i = i + 1;
        continue;
    end
    if ch == sprintf('\n')
        fields{end+1} = cur; %#ok<AGROW>
        rest = txt(i+1:end);
        return;
    end
    if ch == sprintf('\r')
        if i < n && txt(i+1) == sprintf('\n')
            i = i + 1;
        end
        fields{end+1} = cur; %#ok<AGROW>
        rest = txt(i+1:end);
        return;
    end
    cur = [cur ch];
    started = true;
    i = i + 1;
end
fields{end+1} = cur;
rest = '';
end
