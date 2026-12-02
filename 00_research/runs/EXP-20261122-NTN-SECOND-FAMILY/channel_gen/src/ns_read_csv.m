function T = ns_read_csv(path)
%NS_READ_CSV  Read a CSV table written by ns_write_csv.
%   T = ns_read_csv(path)
%
%   Columns that are entirely numeric become numeric arrays; the others
%   become cell arrays of char. Quoted fields are unquoted. This reader
%   is deliberately independent of the writer so that a defect in the
%   writer cannot hide in the reader.

fid = fopen(path,'r');
if fid < 0
    error('NS:CSV:OPEN', 'Cannot open %s', path);
end
cleaner = onCleanup(@() fclose(fid));
hdr = fgetl(fid);
names = strsplit(hdr, ',');
raw = {};
while true
    ln = fgetl(fid);
    if ~ischar(ln), break; end
    raw{end+1} = ns_split_line(ln); %#ok<AGROW>
end

T = struct();
for j = 1:numel(names)
    vals = cell(numel(raw),1);
    for i = 1:numel(raw)
        s = raw{i}{j};
        v = str2double(s);
        if isnan(v), vals{i} = s; else, vals{i} = v; end
    end
    if all(cellfun(@isnumeric, vals))
        T.(names{j}) = cell2mat(vals);
    else
        T.(names{j}) = vals;
    end
end
end

% =======================================================================
function parts = ns_split_line(ln)
%NS_SPLIT_LINE  Split one CSV line, honouring double-quoted fields.
parts = {};
cur = '';
inq = false;
i = 1;
n = numel(ln);
while i <= n
    c = ln(i);
    if inq
        if c == '"'
            if i < n && ln(i+1) == '"'
                cur = [cur '"']; %#ok<AGROW>
                i = i + 2;
                continue;
            end
            inq = false;
        else
            cur = [cur c]; %#ok<AGROW>
        end
    else
        if c == '"'
            inq = true;
        elseif c == ','
            parts{end+1} = cur; %#ok<AGROW>
            cur = '';
        else
            cur = [cur c]; %#ok<AGROW>
        end
    end
    i = i + 1;
end
parts{end+1} = cur;
end
