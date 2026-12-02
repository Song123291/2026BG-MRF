function nt6_write_table(fn, hdr, rows)
%NT6_WRITE_TABLE -- WRITE A TABLE (QUOTE-AWARE CSV).
%
% THE FIELDS THAT CONTAIN A COMMA OR A QUOTE ARE QUOTED, SO THE COLUMNS
% NEVER SHIFT SILENTLY.
fid = fopen(fn,'w','n','UTF-8');
assert(fid>0,'NT6:WRITE','cannot write %s',fn);
cleanup = onCleanup(@() fclose(fid));
fprintf(fid,'%s\n',strjoin(hdr,','));
for i = 1:numel(rows)
    cells = cell(1,numel(rows{i}));
    for j = 1:numel(rows{i})
        cells{j} = local_str(rows{i}{j});
    end
    fprintf(fid,'%s\n',strjoin(cells,','));
end
fprintf('  TABLE: %s (%d rows)\n',fn,numel(rows));
end
% ------------------------------------------------------------------------
function s = local_str(v)
if ischar(v)
    s = v;
elseif isnumeric(v) && isscalar(v)
    if isnan(v)
        s = 'NaN';
    else
        s = num2str(v,'%.17g');
    end
else
    s = '';
end
s = strrep(s,'"','""');
if contains(s,',') || contains(s,'"') || contains(s,sprintf('\n'))
    s = ['"' s '"'];
end
end
