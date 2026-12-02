% identity_group: ORCH

function T = ns_identity(round_dir, subdirs)
%NS_IDENTITY  Identity (SHA-256) of the round's source, grouped by role.
%   T = ns_identity(round_dir, subdirs)
%
%   Every MATLAB file under the given sub-directories carries a header
%   line of the form
%       % <identity_group>: EST
%   The group is read FROM THE FILE ITSELF, so there is exactly one
%   place that decides which group a module belongs to; a separate list
%   could drift away from the code.
%
%   Groups and their effect on the per-case results:
%       EST  : the numerical core -- changing it invalidates every
%              per-case result.
%       STAT : aggregation and statistics -- per-case results stay valid.
%       XCHK : the independent recomputation / acceptance code -- per-case
%              results stay valid, but the acceptance verdict is
%              invalidated.
%       PRES : figures and presentation -- per-case results stay valid.
%       ORCH : orchestration and entry points -- per-case results stay
%              valid.
%
%   T.files  : struct array with path, sha256, group, affects_per_case
%   T.identity : SHA-256 over the sorted per-file digests of every file
%   T.group_identity : the same, per group

if nargin < 1 || isempty(round_dir)
    round_dir = fileparts(fileparts(mfilename('fullpath')));
end
if nargin < 2 || isempty(subdirs)
    subdirs = {'src','tests','tools'};
end

rows = {};
for d = 1:numel(subdirs)
    ddir = fullfile(round_dir, subdirs{d});
    if exist(ddir,'dir') <= 0
        continue;
    end
    lst = dir(fullfile(ddir, '*.m'));
    for i = 1:numel(lst)
        full = fullfile(ddir, lst(i).name);
        rel  = sprintf('%s/%s', subdirs{d}, lst(i).name);
        sha  = ns_sha256_file(full);
        grp  = ns_identity_group(full);
        rows(end+1, :) = {rel, sha, grp}; %#ok<AGROW>
    end
end

% sort by path so the identity does not depend on the directory order
keys = cell(size(rows,1),1);
for i = 1:size(rows,1)
    keys{i} = rows{i,1};
end
[~, ord] = sort(keys);
rows = rows(ord, :);

T = struct();
T.files = struct('path',{},'sha256',{},'group',{},'affects_per_case',{});
for i = 1:size(rows,1)
    T.files(i).path = rows{i,1};
    T.files(i).sha256 = rows{i,2};
    T.files(i).group = rows{i,3};
    T.files(i).affects_per_case = strcmp(rows{i,3},'EST');
end

% overall identity: the SHA-256 of the sorted "<path>\n<sha>\n" list
blob = '';
for i = 1:numel(T.files)
    blob = [blob, T.files(i).path, ' ', T.files(i).sha256, sprintf('\n')]; %#ok<AGROW>
end
T.identity = ns_sha256_text(blob);

% per-group identities
groups = unique({T.files.group});
T.group_identity = struct();
for g = 1:numel(groups)
    b = '';
    for i = 1:numel(T.files)
        if strcmp(T.files(i).group, groups{g})
            b = [b, T.files(i).path, ' ', T.files(i).sha256, sprintf('\n')]; %#ok<AGROW>
        end
    end
    T.group_identity.(groups{g}) = ns_sha256_text(b);
end
T.groups = groups;
end

% =======================================================================
function g = ns_identity_group(fullpath)
%NS_IDENTITY_GROUP  Read the identity group from the file's own header.
g = 'ORCH';
fid = fopen(fullpath, 'r');
if fid < 0
    return;
end
cleaner = onCleanup(@() fclose(fid));
tag = 'identity_group:';
for i = 1:60
    ln = fgetl(fid);
    if ~ischar(ln)
        break;
    end
    st = strtrim(ln);
    if isempty(st) || st(1) ~= '%'
        continue;
    end
    p = strfind(st, tag);
    if ~isempty(p)
        rest = strtrim(st(p(1)+numel(tag):end));
        k = 1;
        while k <= numel(rest) && rest(k) >= 'A' && rest(k) <= 'Z'
            k = k + 1;
        end
        if k > 1
            g = rest(1:k-1);
        end
        break;
    end
end
end

function h = ns_sha256_text(s)
%NS_SHA256_TEXT  SHA-256 of a text string (UTF-8 bytes).
b = unicode2native(s, 'UTF-8');
md = java.security.MessageDigest.getInstance('SHA-256');
md.update(uint8(b));
d = md.digest();
h = lower(reshape(dec2hex(typecast(d,'uint8'), 2).', 1, []));
end
