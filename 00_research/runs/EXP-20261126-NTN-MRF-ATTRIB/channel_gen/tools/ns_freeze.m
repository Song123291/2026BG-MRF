function ns_freeze(round_dir)
%NS_FREEZE  Write the frozen manifest, the environment record and the seed
%   registry check.
%   ns_freeze(round_dir)
%
%   identity_group: ORCH

if nargin < 1 || isempty(round_dir)
    round_dir = fileparts(fileparts(mfilename('fullpath')));
end
addpath(fullfile(round_dir,'src'));

C = ns_config(round_dir);
T = ns_identity(round_dir);

% ---- the frozen manifest -------------------------------------------------
rows = cell(0,5);
for i = 1:numel(T.files)
    rows(end+1,:) = {T.files(i).path, T.files(i).sha256, T.files(i).group, ...
        T.files(i).affects_per_case, 'EST: a change invalidates every per-case result; STAT/XCHK/PRES/ORCH: the per-case results stay valid (a change of XCHK invalidates the acceptance verdict)'}; %#ok<AGROW>
end
ns_write_csv(fullfile(round_dir,'protocol','FROZEN_SHA256.csv'), ...
    {'path','sha256','identity_group','affects_per_case_results','rule'}, rows);

% ---- the group identities ------------------------------------------------
grows = cell(0,3);
for g = 1:numel(T.groups)
    grows(end+1,:) = {T.groups{g}, T.group_identity.(T.groups{g}), ...
        numel(T.files) - sum(~strcmp({T.files.group}, T.groups{g}))}; %#ok<AGROW>
end
ns_write_csv(fullfile(round_dir,'protocol','GROUP_IDENTITIES.csv'), ...
    {'identity_group','group_identity','n_files_in_group'}, grows);

% ---- the seed registry check ---------------------------------------------
reg = read_csv(fullfile(round_dir,'protocol','SEEDS.csv'));
% THE ROUND'S OWN SEED RANGES. **THIS LIST IS ROUND-SPECIFIC BY DESIGN**:
% THE FAMILY-2 COPY (EXP-20261122-NTN-SECOND-FAMILY/channel_gen) STILL CARRIES
% THE FAMILY-1 LIST (612012xxx/612013xxx/612014xxx), SO ITS OVERLAP CHECK WAS
% VACUOUS FOR THE FAMILY-2 PREFIXES. **THIS COPY CHECKS ITS OWN PREFIXES**:
%   612026001..612026016  the 16 main conditions
%   612526001..612526064  the derived per-case noise stream (main_base+500000+ic)
%   612028001..612028512  the 512 short records
%   612029001..612029004  the 4 noise bases
mine = [612026001:612026016, 612526001:612526064, ...
        612028001:612028512, 612029001:612029004];
srows = cell(0,7);
nhit = 0;
for i = 1:numel(reg.registry_entry)
    if strcmp(reg.kind{i},'this_round')
        srows(end+1,:) = {reg.registry_entry{i}, reg.kind{i}, reg.range_start(i), reg.range_end(i), 0, 'no', 'this round''s own range'}; %#ok<AGROW>
        continue;
    end
    s = reg.range_start(i); e = reg.range_end(i);
    inter = intersect(mine, s:e);
    if isempty(inter)
        srows(end+1,:) = {reg.registry_entry{i}, reg.kind{i}, s, e, 0, 'no', 'no overlap'}; %#ok<AGROW>
    else
        nhit = nhit + 1;
        srows(end+1,:) = {reg.registry_entry{i}, reg.kind{i}, s, e, numel(inter), 'YES', ...
            sprintf('%d overlapping seeds', numel(inter))}; %#ok<AGROW>
    end
end
ns_write_csv(fullfile(round_dir,'protocol','SEED_REGISTRY_CHECK.csv'), ...
    {'registry_entry','kind','range_start','range_end','n_overlap','overlaps_this_round','note'}, srows);

% ---- the environment record ----------------------------------------------
v = ver;
tb = {};
for i = 1:numel(v)
    tb{end+1} = sprintf('%s %s', v(i).Name, v(i).Version); %#ok<AGROW>
end
env = struct();
env.round = C.raw.round.name;
env.created = datestr(now, 'yyyy-mm-dd');
env.matlab_version = version;
env.matlab_release = version('-release');
env.platform = computer('arch');
env.toolboxes = {tb};
env.identity = T.identity;
env.group_identities = T.group_identity;
env.n_identity_files = numel(T.files);
env.primary_standard = C.raw.round.primary_standard;
env.secondary_standard = C.raw.round.secondary_standard;
env.seed_overlaps = nhit;
env.identity_note = ['The identity covers src/, tests/ and tools/. The fault fixtures in ' ...
    'faultfixtures/ are deliberately EXCLUDED so that a broken fixture can never ' ...
    'invalidate a formal result.'];
fid = fopen(fullfile(round_dir,'protocol','ENVIRONMENT.json'),'w');
fwrite(fid, jsonencode(env), 'char');
fclose(fid);

fprintf('frozen: %d files, identity %s, seed overlaps %d\n', ...
    numel(T.files), T.identity, nhit);
end

% =======================================================================
function T = read_csv(path)
fid = fopen(path,'r');
hdr = fgetl(fid);
names = strsplit(hdr, ',');
raw = {};
while true
    ln = fgetl(fid);
    if ~ischar(ln), break; end
    raw{end+1} = strsplit(ln, ','); %#ok<AGROW>
end
fclose(fid);
T = struct();
for j = 1:numel(names)
    vals = cell(numel(raw),1);
    for i = 1:numel(raw)
        s = raw{i}{j};
        if numel(s)>=2 && s(1)=='"' && s(end)=='"'
            s = s(2:end-1);
        end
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
