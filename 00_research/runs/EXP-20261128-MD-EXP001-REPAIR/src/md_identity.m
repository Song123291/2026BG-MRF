function OUT = md_identity(write_manifest)
%MD_IDENTITY  The identity hash of EXP-20261128-MD-EXP001-REPAIR.
%
% THE RECIPE (the round-protocol recipe, CALIBRATED AGAINST A KNOWN ANSWER):
%   the identity files are hashed one by one; each becomes the line
%   "<relative path>:<sha256>"; the lines are SORTED; they are joined with
%   a single newline (NO trailing newline); the result is hashed again.
%   THE RECIPE WAS CALIBRATED: applied to the LEGACY round's 35 files it
%   reproduces the legacy's recorded identity
%   044f312c8aad26708dcf721741911b9ebb8ed26892b8470a02b5d70debadde46.
%
% WHAT THE IDENTITY COVERS (the repair plan, R1):
%   src/*.m, tests/*.m, THE CONFIGURATION (config_snapshot.yaml), THE
%   PARAMETER TABLE (parameters.csv), THE ACCEPTANCE PROTOCOL, THE SEED
%   LIST, THE PROVENANCE MANIFESTS, AND EVERY TOOL THAT ACTUALLY
%   PARTICIPATES IN THE EXECUTION OR IN THE VERDICTION -- INCLUDING THE
%   PYTHON AND POWERSHELL SCRIPTS.  The legacy round froze only the .m
%   files, so a changed verification script did not invalidate its verdict.
%
% THE GROUP CLASSIFICATION LIVES HERE AND ONLY HERE (round-protocol,
% discipline two).  The SAME map is written into
% protocol/GROUP_IDENTITIES.csv and into the rule column of
% protocol/FROZEN_SHA256.csv, so the two can never drift.
%
%   EST  : the numerical core AND THE DRIVERS.  Changing it invalidates
%          every per-case result.
%   STAT : the aggregation and the delivery format.
%   XCHK : the acceptance code, the unit tests and the VERIFICATION TOOLS.
%          The per-case results stay valid; the verdict is invalidated.
%   PRES : the figures and the presentation.
%   ORCH : the orchestration, the entry points and the PROTOCOL TOOLS.
%   EVID : the evidence manifests (the provenance of the vendored sources
%          and of the upstream files).  The per-case results stay valid.
%
% THE CORRECTION OF THE LEGACY GROUPING (report/PROTOCOL_DEVIATIONS.md,
% D-07): the legacy round put md_e1, md_e2, md_e3, md_e4 AND md_run_all
% into ORCH with affects_per_case_results = 'no'.  THAT WAS WRONG: the
% four drivers contain the q construction, the exact sampling, the
% sufficient statistics and the fit calls, so changing them DOES change
% every per-case result.  HERE THE FOUR DRIVERS ARE EST AND ONLY
% md_run_all STAYS ORCH.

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
% THE PROTOCOL FILES AND THE PARTICIPATING TOOLS (explicit, so that a file
% that is added later cannot silently fall out of the identity).
%
% THE LOOP MUST INDEX THE CELL ARRAY: `for rel = <cell array>` iterates over
% the CELLS, not over their contents, and strrep/fullfile then return a CELL
% (which they both accept), so `exist` would be handed a cell instead of a
% path and would fail with a misleading message.  (This is the round's own
% version of the project's cell-convention traps.)
rels = md_identity_extra_files();
for k = 1:numel(rels)
    rel = rels{k};
    p = fullfile(P.root, strrep(rel, '/', filesep));
    assert(ischar(p) && ~isempty(p), 'MD_IDENTITY:RELPATH', ...
        'the identity file %s does not resolve to a path', rel);
    if exist(p, 'file')
        files{end + 1} = p; %#ok<AGROW>
    else
        fprintf('WARNING: the identity file %s is ABSENT and is NOT in the identity\n', rel);
    end
end
assert(~isempty(files), 'MD_IDENTITY:NOFILES', 'no identity files found');

% ---- the per-file hashes --------------------------------------------------
n = numel(files);
sha = cell(1, n);
relpath = cell(1, n);
grp = cell(1, n);
for i = 1:n
    sha{i} = md_sha256_file(files{i});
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

% the round identity: all the files, sorted, concatenated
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
% THE SINGLE SOURCE OF THE CLASSIFICATION.  Every identity file MUST appear
% here exactly once.
group_names = {'EST', 'STAT', 'XCHK', 'PRES', 'ORCH', 'EVID'};
rules = struct();
% THE RULE TEXT IS WRITTEN INTO EVERY ROW OF THE MANIFEST, AND THE CSV
% WRITER REFUSES A COMMA IN A STRING FIELD (a comma would silently split
% the row).  SO THE RULES CARRY NO COMMA.
rules.EST = struct('affects', 'yes', ...
    'rule', 'the numerical core AND the experiment drivers: changing it invalidates every per-case result');
rules.STAT = struct('affects', 'no', ...
    'rule', 'aggregation and delivery format: the per-case results stay valid');
rules.XCHK = struct('affects', 'no', ...
    'rule', 'the acceptance code + the unit tests + the verification tools: the per-case results stay valid but the verdict is invalidated');
rules.PRES = struct('affects', 'no', ...
    'rule', 'figures and presentation: the per-case results stay valid');
rules.ORCH = struct('affects', 'no', ...
    'rule', 'orchestration + entry points + the protocol tools: the per-case results stay valid');
rules.EVID = struct('affects', 'no', ...
    'rule', 'the provenance manifests of the vendored and the upstream sources: the per-case results stay valid');

% ---- EST: the numerical core and the FOUR DRIVERS -------------------------
est = {'md_grid', 'md_grid_check', 'md_states', 'md_prior', 'md_moments', ...
    'md_stripe', 'md_match', 'md_solve', 'md_grad', 'md_grad_fd', 'md_q', ...
    'md_sample_exact', 'md_mle', 'md_exact_ref', 'md_bp_ref', 'md_config', ...
    'md_e1', 'md_e2', 'md_e3', 'md_e4', 'md_e2_bijection'};
% ---- STAT -----------------------------------------------------------------
stat = {'md_write_csv', 'md_read_csv'};
% ---- XCHK: the acceptance code, the unit tests, the VERIFICATION TOOLS ----
xchk = {'md_checks', 'md_ref_enum', ...
    't_conv_factor', 't_enum_vs_stripe', 't_edge_direction', 't_mle_small', 't_negctl', ...
    'md_matlab_preflight', 'md_matlab_syntax_check', ...
    'md_probe_e4g1_blindspot', 'md_probe_v4_bp_gap', 'md_v2_learned_prior', ...
    'r1_checks_python', 'r0_strict_verdict', 'r4_mutation_test', 'r4_mem_summary'};
% ---- PRES -----------------------------------------------------------------
pres = {'md_figures'};
% ---- ORCH: the entry points and the PROTOCOL TOOLS -----------------------
orch = {'md_run_all', 'md_paths', 'md_identity', 'md_sha256_file', 'md_sha256_text', ...
    'md_mem_monitor', 'md_seal_config_hash', 'r1_acceptance_original', ...
    'r1_config_snapshot', 'r1_vendor', 'r0_upstream_hash', 'r0_fit_inventory', ...
    'r1_freeze_identity'};
% ---- EVID: the provenance manifests ---------------------------------------
evid = {'VENDOR_SOURCES', 'UPSTREAM_SHA256'};

% THE PROTOCOL FILES (they live OUTSIDE src/ and tests/, so they are keyed by
% their base name here and named by their path in md_identity_extra_files).
%   config_snapshot  EST: it carries the frozen parameters, so a change to it
%                    invalidates every per-case result.
%   parameters       STAT: it restates the values; the numbers live in
%                    md_config.m (EST).
%   SEEDS            EST: the seeds decide the samples, so a change to them
%                    invalidates every per-case result.
%   the acceptance documents  XCHK: they are verdict inputs.
% (THE KEYS ARE THE BASE NAMES WITHOUT THE EXTENSION, AS L_fname RETURNS
% THEM: "ACCEPTANCE_PROPOSED_v1.md" -> "ACCEPTANCE_PROPOSED_v1".)
protocol_est = {'config_snapshot', 'SEEDS'};
protocol_stat = {'parameters'};
protocol_xchk = {'ACCEPTANCE_ORIGINAL', 'ACCEPTANCE_PROPOSED_v1'};

groups_of_file = struct();
for i = 1:numel(est), groups_of_file.(est{i}) = 'EST'; end
for i = 1:numel(protocol_est), groups_of_file.(protocol_est{i}) = 'EST'; end
for i = 1:numel(stat), groups_of_file.(stat{i}) = 'STAT'; end
for i = 1:numel(protocol_stat), groups_of_file.(protocol_stat{i}) = 'STAT'; end
for i = 1:numel(xchk), groups_of_file.(xchk{i}) = 'XCHK'; end
for i = 1:numel(protocol_xchk), groups_of_file.(protocol_xchk{i}) = 'XCHK'; end
for i = 1:numel(pres), groups_of_file.(pres{i}) = 'PRES'; end
for i = 1:numel(orch), groups_of_file.(orch{i}) = 'ORCH'; end
for i = 1:numel(evid), groups_of_file.(evid{i}) = 'EVID'; end
end

% =========================================================================
function rels = md_identity_extra_files()
% THE IDENTITY FILES OUTSIDE src/ AND tests/.
%
% THEY ARE NAMED BY THEIR PATH (NOT BY THEIR BASE NAME), because two of
% them live in protocol/ and their base names would collide with the .m
% files.  md_identity_groups() keys on the BASE NAME, so the protocol files
% are given their base names here and the lookup uses the same key.
rels = { ...
    'config_snapshot.yaml', ...
    'parameters.csv', ...
    'protocol/ACCEPTANCE_ORIGINAL.md', ...
    'protocol/ACCEPTANCE_PROPOSED_v1.md', ...
    'protocol/SEEDS.csv', ...
    'protocol/VENDOR_SOURCES.csv', ...
    'protocol/UPSTREAM_SHA256.csv', ...
    'tools/md_matlab_preflight.m', ...
    'tools/md_matlab_syntax_check.py', ...
    'tools/md_mem_monitor.ps1', ...
    'tools/md_probe_e4g1_blindspot.m', ...
    'tools/md_probe_v4_bp_gap.m', ...
    'tools/md_seal_config_hash.py', ...
    'tools/md_v2_learned_prior.m', ...
    'tools/r0_fit_inventory.py', ...
    'tools/r0_strict_verdict.py', ...
    'tools/r0_upstream_hash.py', ...
    'tools/r1_acceptance_original.py', ...
    'tools/r1_checks_python.py', ...
    'tools/r1_config_snapshot.py', ...
    'tools/r1_freeze_identity.py', ...
    'tools/r1_vendor.py', ...
    'tools/r4_mutation_test.py', ...
    'tools/r4_mem_summary.py'};
end

% =========================================================================
function b = L_fname(p)
% THE BASE NAME WITHOUT THE DIRECTORY (it is a struct field name and must
% be a valid MATLAB identifier).
[~, n, ~] = fileparts(p);
b = n;
end
