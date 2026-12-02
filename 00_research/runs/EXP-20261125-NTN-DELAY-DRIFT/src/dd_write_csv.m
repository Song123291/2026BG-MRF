% identity_group: STAT

function dd_write_csv(filename, header, rows)
%DD_WRITE_CSV  Write a CSV file with RFC 4180 quoting.
%   dd_write_csv(filename, header, rows)
%
%   header : 1-by-n cell array of column names
%   rows   : m-by-n cell array of values (char, numeric or logical)
%
%   Every field is written as a quoted string when it contains a comma, a
%   double quote or a line break; embedded double quotes are doubled.
%   Non-finite numbers are written as the literal tokens NaN, Inf and -Inf
%   so that a reader can tell them apart from a missing value.
%
%   The header always carries the FULL column set, and the number of data
%   rows written is exactly size(rows,1): a wrong loop bound here would
%   silently write one row and still print "N rows".

if nargin < 3 || isempty(rows)
    rows = cell(0, numel(header));
end
if size(rows,2) ~= numel(header)
    error('DD:CSV:SIZE', 'rows has %d columns but the header has %d.', ...
        size(rows,2), numel(header));
end

fid = fopen(filename, 'w');
if fid < 0
    error('DD:CSV:OPEN', 'Cannot open %s for writing.', filename);
end
cleaner = onCleanup(@() fclose(fid));

fprintf(fid, '%s\n', strjoin(cellfun(@(x) dd_quote(x), header, 'UniformOutput', false), ','));
for i = 1:size(rows,1)
    cells = cell(1, size(rows,2));
    for j = 1:size(rows,2)
        cells{j} = dd_quote(rows{i,j});
    end
    fprintf(fid, '%s\n', strjoin(cells, ','));
end
end

% =======================================================================
function s = dd_quote(v)
if ischar(v)
    s = v;
elseif islogical(v)
    if v, s = '1'; else, s = '0'; end
elseif isnumeric(v)
    if numel(v) ~= 1
        s = mat2str(v);
    elseif isnan(v)
        s = 'NaN';
    elseif isinf(v)
        if v > 0, s = 'Inf'; else, s = '-Inf'; end
    else
        s = sprintf('%.12g', v);
    end
elseif iscell(v)
    s = mat2str(v);
else
    s = '<unsupported>';
end
needs = ~isempty(strfind(s, ',')) || ~isempty(strfind(s, '"')) || ...
        ~isempty(strfind(s, sprintf('\n'))) || ~isempty(strfind(s, sprintf('\r')));
if needs
    s = ['"', strrep(s, '"', '""'), '"'];
end
end
