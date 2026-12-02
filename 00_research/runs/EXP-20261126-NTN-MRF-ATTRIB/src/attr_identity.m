% identity_group: ORCH

function T = attr_identity(round_dir, subdirs)
%DD_IDENTITY  Identity (SHA-256) of the round's source, grouped by role.
%   T = attr_identity(round_dir, subdirs)
%
%   Every MATLAB file under the given sub-directories carries a header
%   line of the form
%       % <identity_group>: EST
%   The group is read FROM THE FILE ITSELF, so that there is exactly one
%   place that decides which group a module belongs to.
%
%   **THE DEFAULT OF AN UNTAGGED FILE**: A FILE UNDER src/ OR tests/ THAT
%   CARRIES NO HEADER IS **EST** (THE SAFE DEFAULT: A NUMERICAL FILE THAT
%   IS NOT CLASSIFIED IS ASSUMED TO CHANGE THE PER-CASE RESULTS); A FILE
%   UNDER tools/ IS **ORCH**. THE COPIES OF THE READ-ONLY UPSTREAM HELPERS
%   (nt6_*.m) CARRY NO HEADER AND ARE THEREFORE EST WITHOUT BEING EDITED
%   (THEY STAY BYTE-IDENTICAL TO THEIR ORIGINALS).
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
%   T.identity : SHA-256 over the sorted per-file digests of every file.
%
%   THE RECIPE (FOR THE SHELL SELF-CHECK):
%       THE BLOB IS THE CONCATENATION OF "path sha256\n" OVER THE FILES
%       **SORTED BY PATH**, AND THE IDENTITY IS ITS SHA-256.

if nargin < 1 || isempty(round_dir)
    round_dir = fileparts(fileparts(mfilename('fullpath')));
end
if nargin < 2 || isempty(subdirs)
    subdirs = {'src', 'tests', 'tools'};
end

rows = {};
for d = 1:numel(subdirs)
    ddir = fullfile(round_dir, subdirs{d});
    if exist(ddir, 'dir') <= 0
        continue;
    end
    if any(strcmp(subdirs{d},{'src','tests'}))
        dflt = 'EST';
    else
        dflt = 'ORCH';
    end
    lst = dir(fullfile(ddir, '*.m'));
    for i = 1:numel(lst)
        full = fullfile(ddir, lst(i).name);
        rel  = sprintf('%s/%s', subdirs{d}, lst(i).name);
        sha  = attr_sha256_file(full);
        grp  = attr_identity_group(full, dflt);
        rows(end+1, :) = {rel, sha, grp}; %#ok<AGROW>
    end
end

keys = cell(size(rows,1), 1);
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

blob = '';
for i = 1:numel(T.files)
    blob = [blob, T.files(i).path, ' ', T.files(i).sha256, sprintf('\n')]; %#ok<AGROW>
end
T.identity = attr_sha256_text(blob);

groups = unique({T.files.group});
T.group_identity = struct();
for g = 1:numel(groups)
    b = '';
    for i = 1:numel(T.files)
        if strcmp(T.files(i).group, groups{g})
            b = [b, T.files(i).path, ' ', T.files(i).sha256, sprintf('\n')]; %#ok<AGROW>
        end
    end
    T.group_identity.(groups{g}) = attr_sha256_text(b);
end
T.groups = groups;
T.n_files = numel(T.files);
end

% =======================================================================
function g = attr_identity_group(fullpath, dflt)
if nargin < 2 || isempty(dflt), dflt = 'ORCH'; end
g = dflt;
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

function h = attr_sha256_text(s)
b = unicode2native(s, 'UTF-8');
md = java.security.MessageDigest.getInstance('SHA-256');
md.update(uint8(b));
d = md.digest();
h = lower(reshape(dec2hex(typecast(d,'uint8'), 2).', 1, []));
end
