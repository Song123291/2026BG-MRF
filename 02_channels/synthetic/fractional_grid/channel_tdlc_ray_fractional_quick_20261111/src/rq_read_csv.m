function rows=rq_read_csv(f)
% RQ_READ_CSV -- read a CSV with a header into a 1x1 struct.
%
% A field is numeric when every non-empty cell of it parses as a number,
% and text otherwise.  A TEXT field is a CELL ARRAY OF CHARACTER VECTORS
% (one per row); a NUMERIC field is a numeric COLUMN.  An empty cell
% becomes NaN for a numeric field and '' for a text field.
%
% RFC 4180: a field may be written in double quotes, in which case it can
% carry commas and line breaks, and an inner quote is doubled.
%
% COPIED from the read-only waveform round
%   .../BGMRF_TDLC_OTFS_WAVEFORM_FRACTIONAL_V2_20261106/src/wv_read_csv.m
% (the version that was repaired there after the quoting defect was found)
assert(exist(f,'file')==2,'RQ:CSV','The file %s is missing.',f);
fid=fopen(f,'r');
assert(fid>0,'RQ:CSV','Cannot open %s',f);
lines=regexp(fileread(f),'\r\n|\n','split');
hdr=split_csv_line(lines{1});
n=numel(hdr);
cellmat={};
for k=2:numel(lines)
    if isempty(strtrim(lines{k})), continue; end
    p=split_csv_line(lines{k});
    p=p(1:n);
    while numel(p)<n, p{end+1}=''; end
    cellmat(end+1,:)=p; %#ok<AGROW>
end
fclose(fid);
% The fields are declared FIRST, so that assigning a multi-row column
% never expands the struct itself.
rows=struct();
for j=1:n
    rows.(hdr{j})={};
end
for j=1:n
    col=cellmat(:,j);
    txt=cellfun(@strtrim,col,'UniformOutput',false);
    v=zeros(numel(col),1);
    isnum=true;
    for t=1:numel(col)
        s=txt{t};
        if isempty(s)
            v(t)=NaN;
            continue;
        end
        x=str2double(s);
        if isnan(x) && ~strcmpi(s,'nan') && ~strcmpi(s,'inf') && ~strcmpi(s,'-inf')
            isnum=false;
            break;
        end
        v(t)=x;
    end
    if isnum
        rows.(hdr{j})=v;
    else
        rows.(hdr{j})=txt;
    end
end
end

% =====================================================================
function p=split_csv_line(line)
p={};
i=1;
n=numel(line);
while true
    if i<=n && line(i)=='"'
        i=i+1;
        buf='';
        while i<=n
            if line(i)=='"'
                if i<n && line(i+1)=='"'
                    buf(end+1)='"'; %#ok<AGROW>
                    i=i+2;
                    continue;
                end
                i=i+1;
                break;
            end
            buf(end+1)=line(i); %#ok<AGROW>
            i=i+1;
        end
        p{end+1}=buf; %#ok<AGROW>
        while i<=n && line(i)~=',', i=i+1; end
        if i<=n, i=i+1; end
    else
        j=find(line(i:end)==',',1);
        if isempty(j)
            p{end+1}=line(i:end);
            i=n+1;
        else
            p{end+1}=line(i:i+j-2);
            i=i+j;
        end
    end
    if i>n, break; end
end
end
