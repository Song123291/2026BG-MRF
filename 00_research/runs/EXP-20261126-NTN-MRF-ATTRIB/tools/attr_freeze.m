function T = attr_freeze(round_dir)
%ATTR_FREEZE -- THE FROZEN MANIFEST, THE IDENTITY AND THE SEALED SNAPSHOT.
%
% IDENTITY: EXP-20261126-NTN-MRF-ATTRIB
%
% THE MANIFEST CARRIES THE THREE COLUMNS THE ROUND PROTOCOL DEMANDS:
%   identity_group / affects_per_case_results / rule
% AND THE GROUP OF EVERY FILE COMES FROM **THE FILE ITSELF** (THE
% `identity_group` HEADER LINE) OR FROM THE DOCUMENTED DEFAULT (EST FOR
% src/ AND tests/, ORCH FOR tools/), SO THERE IS EXACTLY ONE PLACE THAT
% DECIDES WHICH GROUP A MODULE BELONGS TO.
%
% **DO NOT WRITE THE HEADER PATTERN IN THIS FILE**: THE SCANNER TAKES THE
% **FIRST** COMMENT LINE THAT CONTAINS THE TAG AND READS THE GROUP NAME FROM
% IT, SO AN EXAMPLE WITH ITS OWN VALUE IN HERE PUTS **THIS** FILE INTO THAT
% GROUP (IT LANDED IN A GROUP NAMED `X` ONCE).
%
% THE READ-ONLY UPSTREAM FILES ARE LISTED WITH THE GROUP `UPSTREAM` AND
% `affects_per_case_results = yes`: THE ARM'S NUMERICS COME FROM THEM.
%
% THE CONFIG HASH IS **NOT** SEALED HERE: THE PROJECT's CANONICAL DEFINITION IS
% `ralib.snapshot_config_hash` (THE HASH OF THE **PARSED** SNAPSHOT, THE
% `config_hash` FIELD EXCLUDED) AND THE PROJECT's AUDITOR RECOMPUTES EXACTLY
% THAT. THIS FREEZER USED TO STAMP A **DIFFERENT** SEAL (THE SHA-256 OF THE
% SNAPSHOT **TEXT** WITH THE `config_hash:` LINE BLANKED) AND THE AUDIT FAILED
% WITH "recorded ... != recomputed ...". THE SNAPSHOT IS NOW SEALED BY
% `tools/attr_seal_config_hash.py` (THE CANONICAL VALUE, IDEMPOTENT).
if nargin < 1 || isempty(round_dir)
    round_dir = fileparts(fileparts(mfilename('fullpath')));
end
addpath(fullfile(round_dir,'src'));
C = attr_config();
T = attr_identity(round_dir,{'src','tests','tools'});

rows = {};
for i = 1:numel(T.files)
    g = T.files(i).group;
    rows{end+1} = {g, local_affects(g), local_rule(g), T.files(i).path, ...
        T.files(i).sha256, ''}; %#ok<AGROW>
end
% ---- the READ-ONLY UPSTREAM INPUTS -------------------------------------
up = local_upstream(C);
for i = 1:numel(up)
    full = up{i};
    assert(exist(full,'file')==2,'ATTR:FRZ:UP','the upstream file is missing: %s',full);
    rel = ['UPSTREAM/' local_rel(C,full)];
    rows{end+1} = {'UPSTREAM', 'yes', ...
        'a READ-ONLY upstream input: the arms'' numerics and this round''s faithfulness check come from it, so a change changes the per-case results', ...
        rel, attr_sha256_file(full), ''}; %#ok<AGROW>
end
% ---- write the manifest -------------------------------------------------
fhdr = {'identity_group','affects_per_case_results','rule','path','sha256','identity'};
for i = 1:numel(rows), rows{i}{6} = T.identity; end
if ~exist(C.protocol_dir,'dir'), mkdir(C.protocol_dir); end
nt6_write_table(fullfile(C.protocol_dir,'FROZEN_SHA256.csv'), fhdr, rows);
% ---- the group identities ----------------------------------------------
grows = {};
for g = 1:numel(T.groups)
    grows{end+1} = {T.groups{g}, T.group_identity.(T.groups{g}), ...
        sum(strcmp({T.files.group},T.groups{g}))}; %#ok<AGROW>
end
nt6_write_table(fullfile(C.protocol_dir,'GROUP_IDENTITIES.csv'), ...
    {'identity_group','group_identity','n_files_in_group'}, grows);
% ---- the config hash is NOT sealed here (see the header) -----------------
% THE CANONICAL SEAL IS STAMPED BY tools/attr_seal_config_hash.py, WHICH USES
% THE SKILL's OWN `ralib.snapshot_config_hash` -- THE SAME FUNCTION THE
% PROJECT's AUDITOR (`audit_parameters.py`) RECOMPUTES WITH.
% ---- the upstream diff (THE EVIDENCE OF THE MCL COPY's FIDELITY) -------
local_write_diffs(C);
fprintf('freeze: %d files, identity %s\n',numel(rows),T.identity);
T.n_files = size(rows,1);
end
% ------------------------------------------------------------------------
function a = local_affects(g)
if any(strcmp(g,{'EST','UPSTREAM'})), a = 'yes'; else, a = 'no'; end
end
% ------------------------------------------------------------------------
function r = local_rule(g)
switch g
    case 'EST'
        r = 'the numerical core: changing it invalidates every per-case result';
    case 'STAT'
        r = 'aggregation and statistics: the per-case results stay valid';
    case 'XCHK'
        r = 'the acceptance code: the per-case results stay valid, the verdict is invalidated';
    case 'PRES'
        r = 'figures and presentation: the per-case results stay valid';
    otherwise
        r = 'orchestration and entry points: the per-case results stay valid';
end
end
% ------------------------------------------------------------------------
function up = local_upstream(C)
up = {};
mcl = fullfile(C.mcl_root,'src');
fa  = fullfile(C.fa_root,'src');
tud = fullfile(C.tud_root,'src');
v3  = fullfile(C.v3_root,'src');
six = fullfile(C.research,'runs','EXP-20261120-NTN-SIX-ARM','src');
for n = {'mcl_run.m','mcl_step.m','mcl_mstep.m','mcl_config.m'}
    up{end+1} = fullfile(mcl,n{1}); %#ok<AGROW>
end
up{end+1} = fullfile(fa,'fa_config.m');
for n = {'tud_config.m','tud_solve.m','tud_bp.m','tud_emv.m', ...
         'tud_transform.m','tud_uamp_linear.m','tud_prior_marginal.m'}
    up{end+1} = fullfile(tud,n{1}); %#ok<AGROW>
end
for n = {'v3_mrf_bp.m','v3_mrf_objective.m'}
    up{end+1} = fullfile(v3,n{1}); %#ok<AGROW>
end
up{end+1} = fullfile(six,'nt6_mcl_arm.m');       % THE FAITHFULNESS REFERENCE
end
% ------------------------------------------------------------------------
function r = local_rel(C,full)
% THE PATH RELATIVE TO THE PROJECT ROOT (SO THE MANIFEST IS READABLE).
p = full;
if startsWith(p, [C.project filesep]), p = p(numel(C.project)+2:end); end
r = strrep(p, filesep, '/');
end
% ------------------------------------------------------------------------
function local_write_diffs(C)
% THE DIFF OF THIS ROUND's MCL COPIES AGAINST THE UPSTREAM ORIGINALS.
%
% **A NAIVE LINE-BY-LINE COMPARISON IS USELESS HERE**: THE TWO NEW POLICIES
% ARE AN **INSERTED BLOCK**, SO EVERY LINE AFTER IT IS SHIFTED AND THE
% COMPARISON REPORTS HUNDREDS OF "DIFFERENCES" THAT ARE NOT DIFFERENCES.
%
% THE COMPARISON USED HERE:
%   1. **NORMALISE THE RENAMES**: THE COPIES ARE THE UPSTREAM FILES WITH
%      `attr_mcl_run` -> `mcl_run` AND `attr_mcl_step` -> `mcl_step`
%      (THE FUNCTION NAMES AND THE TWO CALL SITES). AFTER THE NORMALISATION
%      `mcl_run.m` MUST BE **IDENTICAL** TO THE UPSTREAM (PROVED, NOT ASSERTED).
%   2. FOR `mcl_step.m` THE REMAINING DIFFERENCE IS **ONE INSERTED BLOCK**:
%      THE COMMON PREFIX AND THE COMMON SUFFIX ARE FOUND AND THE BLOCK
%      BETWEEN THEM IS REPORTED **AS A HUNK** (WITH THE LINE NUMBERS).
%
% THE EVIDENCE IS THEREFORE A **DECLARED-CHANGE LIST**, NOT A NOISE DUMP.
d = fullfile(C.evidence_dir);
if ~exist(d,'dir'), mkdir(d); end
plist = { ...
    {'mcl_run.m','attr_mcl_run.m'}, ...
    {'mcl_step.m','attr_mcl_step.m'}};
rows = {};
for i = 1:numel(plist)
    up = fullfile(C.mcl_root,'src',plist{i}{1});
    mine = fullfile(C.src_dir,plist{i}{2});
    a = attr_read_lines(up);
    b = attr_read_lines(mine);
    % ---- 1. THE NORMALISATION ----------------------------------------
    for k = 1:numel(b)
        b{k} = strrep(b{k},'attr_mcl_step','mcl_step');
        b{k} = strrep(b{k},'attr_mcl_run','mcl_run');
    end
    if isequal(a,b)
        % THE COPIES DIFFER **ONLY** BY THE RENAMED SYMBOLS.
        for k = 1:numel(b)
            if ~strcmp(a{k},b{k})
                rows{end+1} = {plist{i}{1}, k, 'THE MECHANICAL RENAME', ...
                    strrep(b{k},'attr_mcl','mcl')}; %#ok<AGROW>
            end
        end
        fprintf('  DIFF: %s differs from the upstream ONLY by the renamed symbol(s)\n',plist{i}{1});
        continue;
    end
    % ---- 2. THE COMMON PREFIX AND SUFFIX (THE CHANGED HUNK) ----------
    n = min(numel(a),numel(b));
    kp = 0;
    while kp < n && strcmp(a{kp+1},b{kp+1}), kp = kp+1; end
    ks = 0;
    while ks < n-kp && strcmp(a{end-ks},b{end-ks}), ks = ks+1; end
    fprintf('  DIFF: %s: the common prefix is %d lines, the common suffix is %d lines\n', ...
        plist{i}{1},kp,ks);
    for k = kp+1:numel(a)-ks
        rows{end+1} = {plist{i}{1}, k, 'UPSTREAM', a{k}}; %#ok<AGROW>
    end
    for k = kp+1:numel(b)-ks
        rows{end+1} = {plist{i}{1}, k, 'THIS ROUND', b{k}}; %#ok<AGROW>
    end
end
nt6_write_table(fullfile(d,'mcl_copy_diff.csv'), ...
    {'the_upstream_file','the_line','the_side','the_text'}, rows);
fprintf('  DIFF: %d lines of evidence about the two local MCL copies\n',numel(rows));
end
% ------------------------------------------------------------------------
function L = attr_read_lines(fn)
fid = fopen(fn,'r');
assert(fid>0,'ATTR:DIFF','cannot open %s',fn);
cleanup = onCleanup(@() fclose(fid));
L = {};
while true
    ln = fgetl(fid);
    if ~ischar(ln), break; end
    L{end+1} = ln; %#ok<AGROW>
end
end
