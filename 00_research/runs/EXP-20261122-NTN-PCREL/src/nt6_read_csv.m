function [hdr, rows] = nt6_read_csv(fn)
%NT6_READ_CSV -- A QUOTE-AWARE CSV READER (NO TOOLBOX, NO LOCALE TRAP).
%
% THE DELIVERED RESULT TABLES CONTAIN QUOTED FIELDS WITH COMMAS INSIDE
% (E.G. THE FAILURE REASONS). A NAIVE strsplit(',') WOULD SHIFT THE
% COLUMNS SILENTLY, SO THE FIELDS ARE PARSED WITH AN EXPLICIT STATE
% MACHINE.
%
% THE SHAPE, AS MEASURED (DO NOT ASSUME, LOOK):
%   hdr  IS A 1-BY-N CELL OF THE HEADER NAMES;
%   rows IS AN M-BY-N CELL **WHOSE ELEMENTS ARE 1-BY-1 CELLS** WRAPPING
%   THE FIELD STRINGS. THE CHAINED FORM rows{i}{j} RETURNS THE STRING;
%   THE COMMA FORM rows(i,j) RETURNS THE 1-BY-1 CELL. (THE TWO ARE **NOT**
%   INTERCHANGEABLE, AND MATLAB'S PARSER REJECTS A CHAINED FORM WHOSE
%   FIRST INDEX IS A LITERAL, e.g. rows{1}{2} -- USE A VARIABLE.)
assert(exist(fn,'file')==2,'NT6:CSV','the file %s is missing',fn);
txt = fileread(fn);
txt = strrep(txt,sprintf('\r\n'),sprintf('\n'));
txt = strrep(txt,sprintf('\r'),sprintf('\n'));
lines = strsplit(txt,sprintf('\n'));
keep = false(1,numel(lines));
for i = 1:numel(lines)
    keep(i) = ~isempty(strtrim(lines{i}));
end
lines = lines(keep);
assert(~isempty(lines),'NT6:CSV','the file %s is empty',fn);
hdr = nt6_parse_line(lines{1});
ncol = numel(hdr);
rows = cell(numel(lines)-1,ncol);
for i = 2:numel(lines)
    f = nt6_parse_line(lines{i});
    n = min(numel(f),ncol);
    for j = 1:n
        rows{i-1,j} = f{j};
    end
end
end
% ------------------------------------------------------------------------
function f = nt6_parse_line(line)
% THE FIELDS OF ONE LINE: A 1-BY-N CELL OF STRINGS.
f = cell(1,0);
cur = '';
inq = false;
i = 1;
n = numel(line);
while i <= n
    ch = line(i);
    if inq
        if ch=='"'
            if i<n && line(i+1)=='"'
                cur = [cur '"']; %#ok<AGROW>
                i = i+1;
            else
                inq = false;
            end
        else
            cur = [cur ch]; %#ok<AGROW>
        end
    else
        if ch=='"'
            inq = true;
        elseif ch==','
            f{end+1} = cur; cur = '';
        else
            cur = [cur ch]; %#ok<AGROW>
        end
    end
    i = i+1;
end
f{end+1} = cur;
end
