function OUT = md_identity(write_manifest)
%MD_IDENTITY  The identity hash of EXP-20261127-MD-EXP001.
%
% THE IDENTITY IS THE PER-FILE SHA-256 MANIFEST OF src/ AND tests/, SORTED
% AND CONCATENATED (WITHOUT A TRAILING NEWLINE) AND HASHED AGAIN.  Changing
% ONE BYTE OF ONE FILE CHANGES THE IDENTITY, AND THEREFORE INVALIDATES THE
% ACCEPTANCE VERDICT AND THE DELIVERED RESULTS (round-protocol, discipline
% one).
%
% THE GROUP CLASSIFICATION LIVES HERE AND ONLY HERE (discipline two: "the
% classification may only come from the identity module itself").  The same
% map is written into protocol/GROUP_IDENTITIES.csv and into the rule column
% of protocol/FROZEN_SHA256.csv, so the two can never drift.
%
%   EST  : the numerical core.  Changing it invalidates every per-case
%          result.
%   STAT : the aggregation and the delivery format.  The per-case results
%          stay valid.
%   XCHK : the acceptance code and the unit tests.  The per-case results
%          stay valid; the verdict is invalidated.
%   PRES : the figures and the presentation.
%   ORCH : the orchestration and the entry points.
%
% ARGUMENT
%   write_manifest : optional, default true.  When true the two protocol
%                    files are (re)written.

if nargin < 1, write_manifest = true; end

[groups_of_file, group_names, rules] = md_identity_groups();

P = md_paths();
files = {};
for d = {P.src, P.tests}
    dd = d{1};
    if ~exist(dd, 'dir'), continue; end
    L = dir(fullfile(dd, '*.m'));
    for i = 1:numel(L)
        files{end + 1} = fullfile(dd, L(i).name); %#ok<AGROW>
    end
end
assert(~isempty(files), 'MD_IDENTITY:NOFILES', 'no .m files found in src/ or tests/');

% ---- the per-file hashes --------------------------------------------------
n = numel(files);
sha = cell(1, n);
relpath = cell(1, n);
grp = cell(1, n);
for i = 1:n
    sha{i} = md_sha256_file(files{i});
    % the manifest path is relative to the round root, with forward slashes
    rel = strrep(files{i}, [P.root filesep], '');
    relpath{i} = strrep(rel, filesep, '/');
    base = L_fname(files{i});
    assert(isfield(groups_of_file, base), 'MD_IDENTITY:NOGROUP', ...
        'the file %s has no identity group; add it to md_identity_groups', base);
    grp{i} = groups_of_file.(base);
end

% ---- the group identities and the round identity -------------------------
group_ids = struct();
for g = 1:numel(group_names)
    gn = group_names{g};
    idx = find(strcmp(grp, gn));
    lines = {};
    for j = 1:numel(idx)
        lines{end + 1} = sprintf('%s:%s', relpath{idx(j)}, sha{idx(j)}); %#ok<AGROW>
    end
    if isempty(lines)
        group_ids.(gn) = '';
        continue;
    end
    [~, ord] = sort(lines);
    lines = lines(ord);
    group_ids.(gn) = md_sha256_text(strjoin(lines, sprintf('\n')));
end

% the round identity: all the files, sorted by path, concatenated
alllines = {};
for i = 1:n
    alllines{end + 1} = sprintf('%s:%s', relpath{i}, sha{i}); %#ok<AGROW>
end
[~, ord] = sort(alllines);
alllines = alllines(ord);
identity = md_sha256_text(strjoin(alllines, sprintf('\n')));

OUT = struct();
OUT.identity = identity;
OUT.files = relpath;
OUT.sha = sha;
OUT.groups = grp;
OUT.group_names = group_names;
OUT.group_ids = group_ids;
OUT.rules = rules;
OUT.n_files = n;

% ---- write the manifests --------------------------------------------------
if write_manifest
    rows = {};
    for i = 1:n
        g = grp{i};
        rows{end + 1} = {g, rules.(g).affects, rules.(g).rule, relpath{i}, sha{i}, identity}; %#ok<AGROW>
    end
    md_write_csv(fullfile(P.protocol, 'FROZEN_SHA256.csv'), ...
        {'identity_group', 'affects_per_case_results', 'rule', 'path', 'sha256', 'identity'}, rows);
    grows = {};
    for g = 1:numel(group_names)
        gn = group_names{g};
        idx = find(strcmp(grp, gn));
        grows{end + 1} = {gn, group_ids.(gn), numel(idx)}; %#ok<AGROW>
    end
    md_write_csv(fullfile(P.protocol, 'GROUP_IDENTITIES.csv'), ...
        {'identity_group', 'group_identity', 'n_files_in_group'}, grows);
end
end

% =========================================================================
function [groups_of_file, group_names, rules] = md_identity_groups()
% THE SINGLE SOURCE OF THE CLASSIFICATION.  Every file in src/ and tests/
% MUST appear here exactly once.
group_names = {'EST', 'STAT', 'XCHK', 'PRES', 'ORCH'};
rules = struct();
rules.EST = struct('affects', 'yes', ...
    'rule', 'the numerical core: changing it invalidates every per-case result');
rules.STAT = struct('affects', 'no', ...
    'rule', 'aggregation and delivery format: the per-case results stay valid');
rules.XCHK = struct('affects', 'no', ...
    'rule', 'the acceptance code and the unit tests: the per-case results stay valid but the verdict is invalidated');
rules.PRES = struct('affects', 'no', ...
    'rule', 'figures and presentation: the per-case results stay valid');
rules.ORCH = struct('affects', 'no', ...
    'rule', 'orchestration and entry points: the per-case results stay valid');

est = {'md_grid', 'md_grid_check', 'md_states', 'md_prior', 'md_moments', ...
    'md_stripe', 'md_match', 'md_solve', 'md_grad', 'md_grad_fd', 'md_q', ...
    'md_sample_exact', 'md_mle', 'md_exact_ref', 'md_bp_ref', 'md_config'};
stat = {'md_write_csv'};
xchk = {'md_checks', 'md_ref_enum', 'md_read_csv', ...
    't_conv_factor', 't_enum_vs_stripe', 't_edge_direction', 't_mle_small', 't_negctl'};
pres = {'md_figures'};
orch = {'md_run_all', 'md_e1', 'md_e2', 'md_e3', 'md_e4', 'md_paths', ...
    'md_identity', 'md_sha256_file', 'md_sha256_text'};

groups_of_file = struct();
for i = 1:numel(est), groups_of_file.(est{i}) = 'EST'; end
for i = 1:numel(stat), groups_of_file.(stat{i}) = 'STAT'; end
for i = 1:numel(xchk), groups_of_file.(xchk{i}) = 'XCHK'; end
for i = 1:numel(pres), groups_of_file.(pres{i}) = 'PRES'; end
for i = 1:numel(orch), groups_of_file.(orch{i}) = 'ORCH'; end
end

% =========================================================================
function b = L_fname(p)
% THE BASE NAME WITHOUT THE EXTENSION (it is a struct field name and must
% be a valid MATLAB identifier).
[~, n, ~] = fileparts(p);
b = n;
end
