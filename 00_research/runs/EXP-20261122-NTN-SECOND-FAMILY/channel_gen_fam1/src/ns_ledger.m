% identity_group: ORCH

function ns_ledger(round_dir, kind, detail, ok, extra)
%NS_LEDGER  Append one row to the round's call ledger.
%   ns_ledger(round_dir, kind, detail, ok, extra)
%
%   kind   : the category of the work item, one of
%              CASE          a physical condition case
%              WAVEFORM      a waveform propagation / demodulation call
%              RECON         an independent reconstruction
%              SHORT         a short-record statistic
%              PROBE         an analytic or fault probe
%              RETRY         a retry of an earlier item
%   detail : a short description
%   ok     : 1/0 success flag
%   extra  : optional cell array of name/value pairs appended as columns
%
%   The ledger distinguishes the categories so that the number of
%   PHYSICAL CONDITIONS is never confused with the number of underlying
%   calls.

if nargin < 5
    extra = {};
end
path = fullfile(round_dir, 'logs', 'LEDGER.csv');
newfile = (exist(path,'file') ~= 2);

extra_names = {};
extra_vals  = {};
for i = 1:2:numel(extra)
    extra_names{end+1} = extra{i}; %#ok<AGROW>
    v = extra{i+1};
    if ischar(v)
        extra_vals{end+1} = v;
    elseif isnumeric(v) && isscalar(v)
        extra_vals{end+1} = sprintf('%.12g', v);
    else
        extra_vals{end+1} = mat2str(v);
    end
end

if newfile
    hdr = [{'kind','detail','ok','time_local'}, extra_names];
    ns_write_csv(path, hdr, {});
end

% read the existing header so the columns line up
fid = fopen(path,'r');
h = fgetl(fid);
fclose(fid);
existing = strsplit(h, ',');

row = cell(1, numel(existing));
for i = 1:numel(existing)
    switch existing{i}
        case 'kind'
            row{i} = kind;
        case 'detail'
            row{i} = detail;
        case 'ok'
            row{i} = sprintf('%d', double(logical(ok)));
        case 'time_local'
            row{i} = datestr(now, 'yyyy-mm-ddTHH:MM:SS');
        otherwise
            j = find(strcmp(existing{i}, extra_names), 1);
            if isempty(j)
                row{i} = '';
            else
                row{i} = extra_vals{j};
            end
    end
end

fid = fopen(path,'a');
if fid < 0
    error('NS:LEDGER:OPEN', 'Cannot open the ledger for appending.');
end
cleaner = onCleanup(@() fclose(fid));
for i = 1:numel(row)
    fprintf(fid, '%s', ns_quote_pub(row{i}));
    if i < numel(row)
        fprintf(fid, ',');
    end
end
fprintf(fid, '\n');
end

% =======================================================================
function s = ns_quote_pub(v)
s = v;
if ~ischar(s)
    s = mat2str(s);
end
if ~isempty(strfind(s, ',')) || ~isempty(strfind(s, '"')) || ...
        ~isempty(strfind(s, sprintf('\n')))
    s = ['"', strrep(s, '"', '""'), '"'];
end
end
