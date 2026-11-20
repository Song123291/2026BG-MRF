function hm_write_csv(f,rows,fields)
% HM_WRITE_CSV -- write a struct array as an RFC 4180 CSV with an explicit
% header.
%
% The header is written from the EXPLICIT field list, so the column order
% is fixed.  A field that carries a comma, a quote or a line break is
% written in double quotes and an inner quote is doubled; without this a
% note with a comma silently shifts every column after it.
%
% (This is the writer of the source waveform round, wv_write_csv.m, which
% was repaired there after the quoting defect was found.)
if nargin<3 || isempty(fields)
    fields=fieldnames(rows);
end
fid=fopen(f,'w');
assert(fid>0,'HM:CSV','Cannot open %s',f);
fprintf(fid,'%s\n',strjoin(fields,','));
n=0;
for k=1:numel(rows)
    n=n+1;
    cells=cell(1,numel(fields));
    for j=1:numel(fields)
        cells{j}=hm_csv_value(rows(k).(fields{j}));
    end
    fprintf(fid,'%s\n',strjoin(cells,','));
end
fclose(fid);
assert(n==numel(rows),'HM:CSV','Row count mismatch while writing %s',f);
end

function s=hm_csv_value(v)
if ischar(v)
    s=v;
elseif islogical(v)
    if v, s='1'; else, s='0'; end
elseif isnumeric(v)
    if isscalar(v)
        if isnan(v), s='NaN'; else, s=sprintf('%.10g',v); end
    else
        s=strjoin(arrayfun(@(x) sprintf('%.10g',x),v(:).','UniformOutput',false),' ');
    end
elseif iscell(v)
    if isempty(v), s=''; else, s=strjoin(cellfun(@num2str,v(:).','UniformOutput',false),' '); end
else
    s=mat2str(v);
end
s=hm_csv_quote(s);
end

function s=hm_csv_quote(s)
if isempty(s), return; end
need = contains(s,',') || contains(s,'"') || contains(s,char(10)) || ...
       contains(s,char(13)) || ~strcmp(s,strtrim(s));
if need
    s=['"' strrep(s,'"','""') '"'];
end
end
