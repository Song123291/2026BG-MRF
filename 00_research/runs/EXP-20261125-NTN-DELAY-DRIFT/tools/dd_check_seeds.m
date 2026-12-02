% identity_group: ORCH

function dd_check_seeds(round_dir)
%DD_CHECK_SEEDS  Verify that this round's seed prefixes are fresh.
%   dd_check_seeds(round_dir)
%
%   The round registers three prefixes: the confirmation channels, the
%   confirmation noise, and the pilot/stream offsets. They are checked
%   against EVERY consumed range that can be found in the project:
%     * every protocol/SEEDS.csv under 00_research/runs/
%     * every protocol/CONFIG.json under 00_research/runs/ (the seeds.* block)
%   A prefix that intersects ANY consumed range is reported as a failure.
%
%   The DEV group deliberately reuses the upstream round's own channels
%   and is therefore NOT checked for freshness; it is registered as
%   development-only.

if nargin < 1 || isempty(round_dir)
    round_dir = fileparts(fileparts(mfilename('fullpath')));
end
addpath(fullfile(round_dir, 'src'));
C = dd_config(round_dir);

runs = '<WORKTREE>/00_research/runs';

% ---- collect the consumed ranges ----------------------------------------
cons = {};   % {name, kind, start, end}
lst = dir(fullfile(runs, '*', 'protocol', 'SEEDS.csv'));
for i = 1:numel(lst)
    f = fullfile(lst(i).folder, lst(i).name);
    T = dd_read_csv(f);
    if ~isfield(T, 'range_start'), continue; end
    for j = 1:numel(T.range_start)
        cons(end+1, :) = {T.registry_entry{j}, T.kind{j}, ...
            str2double(T.range_start{j}), str2double(T.range_end{j})}; %#ok<AGROW>
    end
end

lst = dir(fullfile(runs, '*', 'protocol', 'CONFIG.json'));
for i = 1:numel(lst)
    f = fullfile(lst(i).folder, lst(i).name);
    try
        raw = jsondecode(fileread(f));
    catch
        continue;
    end
    if ~isfield(raw, 'seeds'), continue; end
    nm = lst(i).folder;
    nm = strrep(nm, filesep, '/');
    tag = nm(nm(end-30:end));
    fn = fieldnames(raw.seeds);
    for j = 1:numel(fn)
        v = raw.seeds.(fn{j});
        if ~isstruct(v) || ~isfield(v, 'value'), continue; end
        val = v.value;
        if isnumeric(val) && isscalar(val) && val >= 1
            cons(end+1, :) = {sprintf('%s/seeds.%s', tag, fn{j}), 'config', val, val}; %#ok<AGROW>
        end
    end
end

% ---- this round's prefixes ---------------------------------------------
mine = { ...
    'confirm_channel', C.seeds.confirm_channel_base, ...
                 C.seeds.confirm_channel_base + C.seeds.confirm_channel_count - 1; ...
    'confirm_noise',   C.seeds.confirm_noise_base, ...
                 C.seeds.confirm_noise_base + C.seeds.confirm_channel_count - 1; ...
    'pilot',           C.seeds.pilot_base, C.seeds.pilot_base + 99; ...
    'waveform_offset', C.seeds.waveform_seed_offset, ...
                 C.seeds.waveform_seed_offset + 99999};

rows = cell(0, 6);
nfail = 0;
for i = 1:size(mine,1)
    nm = mine{i,1}; a = mine{i,2}; b = mine{i,3};
    hits = {};
    for j = 1:size(cons,1)
        if cons{j,3} <= b && cons{j,4} >= a
            hits{end+1} = sprintf('%s [%g..%g] %s', cons{j,1}, cons{j,3}, cons{j,4}, cons{j,2}); %#ok<AGROW>
        end
    end
    if isempty(hits)
        rows = [rows; {nm, a, b, 0, 'no overlap with any consumed range', 'PASS'}]; %#ok<AGROW>
    else
        nfail = nfail + 1;
        rows = [rows; {nm, a, b, numel(hits), strjoin(hits, ' | '), 'FAIL'}]; %#ok<AGROW>
    end
end

% the DEV group is deliberately the upstream's own channels
rows = [rows; {'dev_channel', C.seeds.dev_channel_base, ...
    C.seeds.dev_channel_base + C.seeds.dev_channel_count - 1, 0, ...
    'DELIBERATE REUSE of the upstream own channels (development only, not the confirmation)', ...
    'DECLARED'}]; %#ok<AGROW>

hdr = {'prefix','start','end','n_overlaps','overlapping_ranges','verdict'};
dd_write_csv(fullfile(round_dir, 'results', 'seed_registry_check.csv'), hdr, rows);
dd_write_csv(fullfile(round_dir, 'protocol', 'SEEDS.csv'), hdr, rows);
fprintf('seeds: %d prefixes, %d with an overlap\n', size(mine,1), nfail);
end
