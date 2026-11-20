function info = r2_preflight(opts)
% R2_PREFLIGHT — CODE_RUNTIME_R2 entry gate: checks P0..P7 (plus P1b, P2-coverage,
% P3b), ALL before any data generation. This file contains NO
% rng/randn/rand/randperm/RandStream call (grep-proved by negative tests):
% every rejection happens before any random draw.
%
% GAMP revision 2026-10-09: adds P1b (arm-1 engine must be GAMP, no UAMP-chain
% reference in the wrapper), P2 SHA coverage completeness + the mandatory L2
% contract appendage, and P3b (arm identity registration).
%
% Failure policy: any check fails -> error with explicit U5R2:* identifier
% (three-argument asserts only; MATLAB error IDs contain no hyphen) + log/stack,
% never silent degradation. No check rule is relaxed anywhere.
%
% opts (optional struct; INJECT fields are negative-test hooks only):
%   pkg_root      package root to gate        (default: parent of guards/)
%   run_id        run id to validate          (default: required from caller)
%   contract_csv  frozen base contract path   (default <ROOT>/results/CODE_RUNTIME_R2/runtime_contract.csv)
%   r2sha_csv     ERRATUM appendage path      (default <ROOT>/results/CODE_RUNTIME_R2/runtime_contract_r2sha.csv)
%   gmdgamp_csv   GAMP-revision appendage     (default <ROOT>/results/CODE_RUNTIME_R2/runtime_contract_gmdgamp_v1.csv)
%   seeds         INJECT channel seeds        (default pr.chan_seeds)
%   noise_base    INJECT noise base           (default pr.noise_base)
%   nS_override   INJECT SNR count            (default numel(pr.model.snrs))
%   cfg_delta     INJECT fields added on top of runtime cfg (forces P3 mismatch)
%   boot_seed     INJECT bootstrap seed       (default pr.bootstrap.seed)
%   boot_B        INJECT bootstrap B          (default pr.bootstrap.B)
%
% Returns info struct (out path, seeds, nS, verdict) on full PASS.
if nargin < 1 || isempty(opts), opts = struct(); end

% ---- P0: locations + frozen contract presence --------------------------------
pk = local_get(opts, 'pkg_root', '');
if isempty(pk), pk = fileparts(fileparts(mfilename('fullpath'))); end  % guards -> pkg
assert(exist(pk, 'dir') == 7, 'U5R2:P0_PKG', 'package root missing: %s', pk);
root = fileparts(pk);
contract_csv = local_get(opts, 'contract_csv', ...
    fullfile(root, 'results', 'CODE_RUNTIME_R2', 'runtime_contract.csv'));
r2sha_csv = local_get(opts, 'r2sha_csv', ...
    fullfile(root, 'results', 'CODE_RUNTIME_R2', 'runtime_contract_r2sha.csv'));
assert(exist(contract_csv, 'file') == 2, 'U5R2:CONTRACT_MISSING', ...
    'frozen contract csv missing: %s', contract_csv);
assert(exist(r2sha_csv, 'file') == 2, 'U5R2:CONTRACT_MISSING', ...
    'r2 SHA appendage (ERRATUM) missing: %s', r2sha_csv);
C = local_read_csv(contract_csv);   % Nx6 cell
R = local_read_csv(r2sha_csv);      % Nx6 cell
run_id = local_get(opts, 'run_id', '');
assert(ischar(run_id) && ~isempty(run_id), 'U5R2:P4_RUNID', ...
    'run_id missing at preflight');
fprintf('R2_PREFLIGHT P0 contract present (%d base rows, %d r2 rows)\n', ...
    size(C, 1), size(R, 1));

% ---- P1: real resolution gate (which -all) + path list gate -------------------
fprintf('R2_PREFLIGHT P1 resolution and path gate\n');
syms11 = {'fun1_gmd_gamp_sbl_v2', 'fun2_bgmrf_uamp_v2', 'fun3_pcprior_uamp_v2', ...
    'fun4_hbprior_uamp_v2', 'fun5_nigprior_uamp_v2', 'case_builder_v1', ...
    'cand_grid_local', 'uamp_likelihood_paper_local', 'uamp5_config_v1', ...
    'arm_identity_v2r1', 'gmd_decomp_v5361', 'gmd_two_module_v5361', ...
    'validate_inputs', 'uamp_bgmrf_eq13_bg_ctrl567_local', 'main_v599_uamp5_v2', ...
    'fun1_gmdprior_uamp_v2'};   % last one: RETAINED, no longer on the main chain
syms_r2 = {'r2_entry', 'r2_preflight', 'r2_replay_guard'};
pkc = local_canon(pk); rc = local_canon(root);
bad_path = {};
p = strsplit(path, pathsep);
for i = 1:numel(p)
    if isempty(p{i}), continue; end
    ec = local_canon(p{i});
    if local_under(rc, ec) && ~local_under(pkc, ec)
        bad_path{end+1} = p{i}; %#ok<AGROW>
    end
end
assert(isempty(bad_path), 'U5R2:P1_PATHLIST', ...
    'path entries under project root but outside package: %s', ...
    strjoin(bad_path, '; '));
bad_hits = {};
all_syms = [syms11, syms_r2];
for i = 1:numel(all_syms)
    w = which(all_syms{i}, '-all');
    if ischar(w), w = {w}; end
    if isempty(w)
        bad_hits{end+1} = sprintf('%s=<unresolved>', all_syms{i}); %#ok<AGROW>
        continue;
    end
    for j = 1:numel(w)
        hc = local_canon(w{j});
        if ~local_under(pkc, hc)
            bad_hits{end+1} = sprintf('%s -> %s', all_syms{i}, w{j}); %#ok<AGROW>
        end
    end
end
assert(isempty(bad_hits), 'U5R2:P1_RESOLVE', ...
    'symbol resolution outside current_program_r2: %s', strjoin(bad_hits, ' | '));
fprintf('R2_PREFLIGHT P1 PASS (%d symbols in-package, %d root-level path entries=0)\n', ...
    numel(all_syms), numel(bad_path));

% ---- P1b: GMD arm engine gate (arm 1 must NOT route through the UAMP chain) --
% Static scan of the wrapper source with comments stripped: the GAMP wrapper
% must contain no reference to the shared UAMP likelihood module nor to the
% retired UAMP-GammaSBL wrapper, and MUST reference the three GAMP modules.
% This is a hard gate, not a report: it fails the run before any data.
fprintf('R2_PREFLIGHT P1b GMD arm engine gate\n');
gmd_wrapper = fullfile(pk, 'algorithms', 'gmd_gamp_sbl', 'fun1_gmd_gamp_sbl_v2.m');
assert(exist(gmd_wrapper, 'file') == 2, 'U5R2:P1_GMD_ENGINE', ...
    'GMD-GAMP-SBL wrapper missing: %s', gmd_wrapper);
wcode = local_strip_comments(fileread(gmd_wrapper));
forbidden_syms = {'uamp_likelihood_paper_local', 'fun1_gmdprior_uamp_v2'};
hitf = {};
for i = 1:numel(forbidden_syms)
    if local_has_symbol(wcode, forbidden_syms{i})
        hitf{end+1} = forbidden_syms{i}; %#ok<AGROW>
    end
end
assert(isempty(hitf), 'U5R2:P1_GMD_ENGINE', ...
    'GMD arm wrapper references forbidden UAMP-chain symbol(s): %s', strjoin(hitf, ', '));
required_syms = {'gmd_decomp_v5361', 'gmd_two_module_v5361'};
missr = {};
for i = 1:numel(required_syms)
    if ~local_has_symbol(wcode, required_syms{i})
        missr{end+1} = required_syms{i}; %#ok<AGROW>
    end
end
assert(isempty(missr), 'U5R2:P1_GMD_ENGINE', ...
    'GMD arm wrapper does not call required GAMP module(s): %s', strjoin(missr, ', '));
% validate_inputs is reached indirectly (called inside the shared solver); the
% dependency is still enforced statically, on the solver's own source.
solver_code = local_strip_comments(fileread( ...
    fullfile(pk, 'algorithms', 'gmd_gamp_sbl', 'gmd_two_module_v5361.m')));
assert(local_has_symbol(solver_code, 'validate_inputs'), 'U5R2:P1_GMD_ENGINE', ...
    'gmd_two_module_v5361 no longer calls the shared validate_inputs contract');
eng = arm_identity_v2r1('engines');
assert(strcmp(eng{1}, 'GAMP') && all(strcmp(eng(2:5), 'UAMP')), 'U5R2:P1_GMD_ENGINE', ...
    'registered engines must be GAMP for arm 1 and UAMP for arms 2-5');
fprintf(['R2_PREFLIGHT P1b PASS (arm 1 engine=GAMP, 0 UAMP-chain references, ' ...
    '2 direct + 1 indirect GAMP module references)\n']);

% ---- P2: full SHA-256 of active sources + config + fixed assets vs contract ----
% Contract layers, applied IN ORDER (later layers override earlier ones for the
% same package-relative path):
%   L0  runtime_contract.csv          frozen v1 base (SHA256_PKG = byte-identical copies)
%   L1  runtime_contract_r2sha.csv    r2 entry-layer appendage (SHA256_R2 / SHA256_NEW)
%   L2  runtime_contract_gmdgamp_v1.csv  GAMP-revision appendage (SHA256_R3 / SHA256_NEW_R3)
% The L2 appendage is MANDATORY for this program version: deleting it must fail
% the gate rather than silently downgrade the contract. Any path whose expected
% SHA comes from an appendage (i.e. differs from the L0 base or is new) must be
% in the registered edit registry below; unregistered edits are rejected.
fprintf('R2_PREFLIGHT P2 SHA gate\n');
gmd_csv = local_get(opts, 'gmdgamp_csv', ...
    fullfile(root, 'results', 'CODE_RUNTIME_R2', 'runtime_contract_gmdgamp_v1.csv'));
assert(exist(gmd_csv, 'file') == 2, 'U5R2:CONTRACT_MISSING', ...
    'GAMP-revision contract appendage missing: %s', gmd_csv);
G = local_read_csv(gmd_csv);   % Nx6 cell (L2)
allowed_edits = { ...  % registered edits (contract sec6 + GAMP revision)
    'main/main_v599_uamp5_v2.m', 'common/stats_v2r1.m', ...
    'common/figs_fixednames_r1.m', 'main/r2_entry.m', 'guards/r2_preflight.m', ...
    'guards/r2_replay_guard.m', ...
    'config/uamp5_config_v1.m', 'config/arm_identity_v2r1.m', ...
    'algorithms/gmd_gamp_sbl/fun1_gmd_gamp_sbl_v2.m', ...
    'algorithms/gmd_gamp_sbl/gmd_decomp_v5361.m', ...
    'algorithms/gmd_gamp_sbl/gmd_two_module_v5361.m', ...
    'algorithms/gmd_gamp_sbl/validate_inputs.m', ...
    'common/stats_full_compare_r3.m', 'common/figs_full_compare_r3.m', ...
    'README_R2.md', 'README_GMDGAMP_R3.md', 'README_CURRENT.md', ...
    'docs/DOC_POINTERS.md', 'docs/KNOWN_ISSUES.md', ...
    'setup_current_program.m', 'tests/path_check.m', 'tests/smoke_deterministic.m'};
edit_map = containers.Map('KeyType', 'char', 'ValueType', 'char');
new_files = {};
appendage_sections = {'SHA256_R2', 'SHA256_NEW', 'SHA256_R3', 'SHA256_NEW_R3'};
% Metadata sections carried by the appendage: declared here so that an
% UNEXPECTED section still fails closed instead of being ignored.
meta_sections = {'CONFIG_GMD', 'ARMPOLICY', 'BUDGET_GMD', 'ENGINE', 'OUTPUTS3', ...
    'TIMING3'};
appendage_data = {R, G};
for L = 1:numel(appendage_data)
    Dc = appendage_data{L};
    for i = 1:size(Dc, 1)
        sec = Dc{i, 1};
        if ~any(strcmp(sec, appendage_sections)) && ~any(strcmp(sec, meta_sections))
            error('U5R2:CONTRACT_MISSING', 'unexpected section in appendage csv: %s', sec);
        end
        if ~any(strcmp(sec, appendage_sections)), continue; end
        rel = Dc{i, 2};
        assert(~isempty(rel), 'U5R2:CONTRACT_MISSING', ...
            'appendage row without a package-relative key (section %s)', sec);
        edit_map(rel) = Dc{i, 4};          % later layer wins
        if strcmp(sec, 'SHA256_NEW') || strcmp(sec, 'SHA256_NEW_R3')
            new_files{end+1} = rel; %#ok<AGROW>
        end
    end
end
ek = keys(edit_map);
for i = 1:numel(ek)
    inlist = false;
    for j = 1:numel(allowed_edits)
        if strcmp(ek{i}, allowed_edits{j}), inlist = true; end
    end
    assert(inlist, 'U5R2:P2_SHA', ...
        'contract appendage overrides/adds a file outside the registered edit registry: %s', ek{i});
end
base_map = containers.Map('KeyType', 'char', 'ValueType', 'char');
sha_checked = 0;
for i = 1:size(C, 1)
    if ~strcmp(C{i, 1}, 'SHA256_PKG'), continue; end
    rel = C{i, 2};
    base_map(rel) = C{i, 4};
    if isKey(edit_map, rel)
        expected = edit_map(rel);           % registered appendage SHA (latest layer)
    else
        expected = C{i, 4};                 % frozen v1 SHA (byte-identical copy)
    end
    fp = fullfile(pk, rel);
    assert(exist(fp, 'file') == 2, 'U5R2:P2_SHA', 'contract file missing: %s', rel);
    got = local_sha256(fp);
    assert(strcmpi(got, expected), 'U5R2:P2_SHA', ...
        'SHA mismatch %s expected %s got %s', rel, expected, got);
    sha_checked = sha_checked + 1;
end
new_files = unique(new_files);
for i = 1:numel(new_files)
    rel = new_files{i};
    fp = fullfile(pk, rel);
    assert(exist(fp, 'file') == 2, 'U5R2:P2_SHA', 'contract new file missing: %s', rel);
    got = local_sha256(fp);
    assert(strcmpi(got, edit_map(rel)), 'U5R2:P2_SHA', ...
        'SHA mismatch (new file) %s expected %s got %s', rel, edit_map(rel), got);
    sha_checked = sha_checked + 1;
end
% Coverage completeness: EVERY file physically in the package must be SHA-
% covered by the merged contract (base + appendages). Unregistered files are
% rejected. Scope is ALL files, not only .m (widened after finding F-02: the
% .m-only scope left README_CURRENT.md and docs/*.md -- two of which this
% revision edits -- invisible to the gate).
pkg_files = local_list_files(pk);
covered = false(size(pkg_files));
kb = base_map.keys();  kb = reshape(kb, [], 1);
ke = edit_map.keys();  ke = reshape(ke, [], 1);
allrel = [kb; ke];
for i = 1:numel(pkg_files)
    rel = strrep(pkg_files{i}, filesep, '/');
    covered(i) = any(strcmp(rel, allrel));
end
assert(all(covered), 'U5R2:P2_COVERAGE', ...
    'package file(s) not covered by any contract layer: %s', ...
    strjoin(pkg_files(~covered), ', '));
fprintf('R2_PREFLIGHT P2 PASS (%d files SHA-verified, %d package files all covered)\n', ...
    sha_checked, numel(pkg_files));

% ---- load protocol once (read-only) ------------------------------------------
pf = fullfile(pk, 'assets', 'protocol_v2.mat');
assert(exist(pf, 'file') == 2, 'U5R2:CONTRACT_MISSING', 'protocol missing');
pr = load(pf);
assert(isfield(pr, 'status') && strcmp(pr.status, 'FROZEN') && ...
    isfield(pr, 'cfg') && isfield(pr, 'model') && isfield(pr, 'bootstrap'), ...
    'U5R2:PROTOCOL_SHAPE', 'frozen protocol fields missing');

% ---- P3: config vs protocol pr.cfg vs source literals (three-way) -------------
fprintf('R2_PREFLIGHT P3 config/protocol/source-literal gate\n');
cfg = uamp5_config_v1();                 % runtime values (resolved in P1)
if isfield(opts, 'cfg_delta') && ~isempty(opts.cfg_delta)   % INJECT
    d = fieldnames(opts.cfg_delta);
    for i = 1:numel(d), cfg.(d{i}) = opts.cfg_delta.(d{i}); end
end
flds = fieldnames(cfg);
assert(~isempty(flds), 'U5R2:P3_CFG', 'runtime config empty');
cfg_txt = fileread(fullfile(pk, 'config', 'uamp5_config_v1.m'));
% Field partition: protocol-anchored fields (present in pr.cfg) vs GAMP-revision
% fields (anchored in the new L2 contract CSV instead, because pr.cfg is a
% read-only frozen asset). The two sets must partition cfg EXACTLY -- no field
% may silently escape both anchors.
in_prot = false(size(flds));
for i = 1:numel(flds)
    in_prot(i) = isfield(pr.cfg, flds{i});
end
n_prot = sum(in_prot); n_gmd = sum(~in_prot);
for i = 1:numel(flds)
    f = flds{i};
    assert(isfield(pr.cfg, f) == in_prot(i), 'U5R2:P3_CFG', 'field partition broken on %s', f);
    tok = regexp(cfg_txt, ['cfg\.' f '\s*=\s*([0-9.eE+\-]+);'], 'tokens', 'once');
    assert(~isempty(tok), 'U5R2:P3_SOURCE', ...
        'source literal not found for config field %s', f);
    lit = str2double(tok{1});
    assert(isfinite(lit) && lit == cfg.(f), 'U5R2:P3_SOURCE', ...
        'source literal vs runtime mismatch on %s: literal=%s runtime=%g', ...
        f, tok{1}, cfg.(f));
    if in_prot(i)
        assert(isequal(cfg.(f), pr.cfg.(f)), 'U5R2:P3_CFG', ...
            'config vs protocol mismatch on %s: runtime=%g protocol=%g', ...
            f, cfg.(f), pr.cfg.(f));
    end
end
% GAMP-revision fields: three-way against the L2 contract CSV CONFIG_GMD rows.
gmd_map = containers.Map('KeyType', 'char', 'ValueType', 'char');
for i = 1:size(G, 1)
    if strcmp(G{i, 1}, 'CONFIG_GMD')
        gmd_map(G{i, 2}) = G{i, 3};
    end
end
gmd_fields = flds(~in_prot);
for i = 1:numel(gmd_fields)
    f = gmd_fields{i};
    assert(isKey(gmd_map, f), 'U5R2:P3_CFG', ...
        'non-protocol config field %s has no CONFIG_GMD row in %s', f, gmd_csv);
    assert(cfg.(f) == str2double(gmd_map(f)), 'U5R2:P3_CFG', ...
        'config vs GAMP contract mismatch on %s: runtime=%g contract=%s', ...
        f, cfg.(f), gmd_map(f));
    assert(~isfield(pr.cfg, f), 'U5R2:P3_CFG', ...
        'field %s must NOT be in the read-only frozen protocol cfg', f);
end
gmd_keys = keys(gmd_map);
for i = 1:numel(gmd_keys)
    assert(any(strcmp(gmd_fields, gmd_keys{i})), 'U5R2:P3_CFG', ...
        'CONFIG_GMD row %s does not correspond to any config field', gmd_keys{i});
end
assert(cfg.gmd_Tmax == cfg.Tmax_outer, 'U5R2:P3_CFG', ...
    'GMD outer budget gmd_Tmax (%g) must equal unified Tmax_outer (%g)', ...
    cfg.gmd_Tmax, cfg.Tmax_outer);
assert(cfg.Tmax_outer == 30, 'U5R2:P3_CFG', 'unified outer budget must remain 30');
% fun2 literal bp trio (dual source of bp_*) vs config
f2_txt = fileread(fullfile(pk, 'algorithms', 'bgmrf', 'fun2_bgmrf_uamp_v2.m'));
f2_names = {'bp_maxit', 'bp_tol', 'bp_damping'};
f2_cfgf = {'bp_maxit', 'bp_tol', 'bp_damping'};
for i = 1:numel(f2_names)
    tok = regexp(f2_txt, ['''' f2_names{i} '''\s*,\s*([0-9.eE+\-]+)'], 'tokens', 'once');
    assert(~isempty(tok), 'U5R2:P3_SOURCE', 'fun2 literal %s not found', f2_names{i});
    lit = str2double(tok{1});
    assert(lit == cfg.(f2_cfgf{i}), 'U5R2:P3_SOURCE', ...
        'fun2 literal %s=%g vs config %g', f2_names{i}, lit, cfg.(f2_cfgf{i}));
end
% main literals: snrs grid + Tmax assert + output root line
m_txt = fileread(fullfile(pk, 'main', 'main_v599_uamp5_v2.m'));
tok = regexp(m_txt, 'snrs\s*=\s*(\d+):(\d+):(\d+)', 'tokens', 'once');
assert(~isempty(tok), 'U5R2:P3_SOURCE', 'main snrs literal not found');
snrs_lit = str2double(tok{1}):str2double(tok{2}):str2double(tok{3});
assert(isequal(snrs_lit(:), pr.model.snrs(:)), 'U5R2:P3_SOURCE', ...
    'main snrs literal vs protocol model.snrs mismatch');
tok = regexp(m_txt, 'cfg\.Tmax_outer\s*==\s*(\d+)', 'tokens', 'once');
assert(~isempty(tok), 'U5R2:P3_SOURCE', 'main Tmax assert literal not found');
assert(str2double(tok{1}) == cfg.Tmax_outer, 'U5R2:P3_SOURCE', ...
    'main Tmax assert literal vs config mismatch');
fprintf('R2_PREFLIGHT P3 PASS (%d protocol-anchored + %d GAMP-anchored config fields, fun2 bp trio, main literals)\n', ...
    n_prot, n_gmd);

% ---- P3b: arm identity registration (protocol keys <-> current keys/engines) --
% The frozen protocol lists arm 1 as UAMP_GMDPRIOR; this program version runs
% the GAMP engine and MUST emit GMD_GAMP_SBL. Both facts are registered here so
% a silent identity drift (in either direction) fails before any data.
fprintf('R2_PREFLIGHT P3b arm identity gate\n');
id_proto = arm_identity_v2r1('protocol_keys');
id_cur = arm_identity_v2r1('current_keys');
assert(isequal(id_proto(:), cellstr(string(pr.arms(:)))), 'U5R2:P3_ARMID', ...
    'arm_identity protocol_keys do not match the frozen protocol pr.arms');
assert(numel(id_cur) == 5 && numel(unique(id_cur)) == 5, 'U5R2:P3_ARMID', ...
    'current arm key table must hold 5 unique entries');
chg = arm_identity_v2r1('changed_from_protocol');
assert(sum(chg) == 1 && chg(1), 'U5R2:P3_ARMID', ...
    'exactly one arm key may differ from the protocol (expected: arm 1 only)');
% main must consume the identity table, not a hardcoded key list
assert(~isempty(strfind(m_txt, 'arm_identity_v2r1')) && ...
    isempty(strfind(m_txt, '''UAMP_GMDPRIOR''')), 'U5R2:P3_ARMID', ...
    'main must take its arm keys from arm_identity_v2r1 (no hardcoded protocol key)');
fprintf('R2_PREFLIGHT P3b PASS (arm 1 %s -> %s, engine GAMP; arms 2-5 unchanged)\n', ...
    id_proto{1}, id_cur{1});

% ---- P4: runID validity + final output path assertion -------------------------
fprintf('R2_PREFLIGHT P4 runID and output path gate\n');
assert(~isempty(regexp(run_id, '^[A-Za-z0-9][A-Za-z0-9_\-]{0,63}$', 'once')), ...
    'U5R2:P4_RUNID', 'illegal run_id (chars/range): %s', run_id);
out_root = fullfile(root, 'results', 'CURRENT_PROGRAM_R2');
outp = fullfile(out_root, run_id);
oc = local_canon(outp); orc = local_canon(out_root);
assert(local_under(orc, oc) && ~strcmpi(oc, orc), 'U5R2:P4_PATH', ...
    'output path escapes allowed root: %s', outp);
assert(exist(outp, 'dir') ~= 7 && exist(outp, 'file') == 0, 'U5R2:P4_EXISTS', ...
    'output directory already exists (refuse overwrite): %s', outp);
tok = regexp(m_txt, ...
    'out\s*=\s*fullfile\(\s*root\s*,\s*''results''\s*,\s*''CURRENT_PROGRAM_R2''\s*,\s*run_id\s*\)', ...
    'once');
assert(~isempty(tok), 'U5R2:P4_PATH', ...
    'main output root line does not target results/CURRENT_PROGRAM_R2');
fprintf('R2_PREFLIGHT P4 PASS (run_id=%s, out under CURRENT_PROGRAM_R2, not existing)\n', run_id);

% ---- P5: channel seeds + full noise derivation map vs replay policy -----------
fprintf('R2_PREFLIGHT P5 seed and noise map gate\n');
g = r2_replay_guard();
if isfield(opts, 'seeds') && ~isempty(opts.seeds), seeds = opts.seeds(:);   % INJECT
else, seeds = pr.chan_seeds(:); end
assert(all(isfinite(seeds)) && all(seeds == fix(seeds)) && ...
    all(seeds >= 0) && all(seeds <= 2^32-1), 'U5R2:P5_SEGMENT', ...
    'seeds not finite non-negative integers in twister range');
assert(~any(seeds >= g.forbidden_segment(1) & seeds <= g.forbidden_segment(2)), ...
    'U5R2:P5_SEGMENT', 'CONFIRM segment seed present (forbidden this round)');
assert(all(seeds >= g.chan_segment(1) & seeds <= g.chan_segment(2)), ...
    'U5R2:P5_SEGMENT', 'seed outside authorized replay segment 993001:993300');
assert(numel(unique(seeds)) == numel(seeds), 'U5R2:P5_UNIQUE', ...
    'channel seeds not unique');
if isfield(opts, 'noise_base') && ~isempty(opts.noise_base)                 % INJECT
    noise_base = opts.noise_base;
else
    noise_base = pr.noise_base;
end
assert(isequal(noise_base, g.noise_base), 'U5R2:P5_NOISEBASE', ...
    'noise_base %g not the authorized replay value 4290000000', noise_base);
nS0 = numel(pr.model.snrs);
if isfield(opts, 'nS_override') && ~isempty(opts.nS_override), nS = opts.nS_override;   % INJECT
else, nS = nS0; end
assert(nS == g.nS && nS == nS0, 'U5R2:P5_NS', ...
    'nS=%d violates registered nS=7 (noise map step 49=7*7)', nS);
nC = numel(seeds);
sd = noise_base + (0:nC-1).' * 49 + (0:nS-1) * 7;    % case_builder L74 formula, every cell
assert(numel(unique(sd(:))) == nC * nS, 'U5R2:P5_UNIQUE', ...
    'noise derivation collision across (c,s) cells');
assert(max(sd(:)) <= 2^32-1, 'U5R2:P5_MAP', 'noise seed exceeds twister range');
if nC == 300 && nS == 7
    assert(max(sd(:)) == g.noise_last_seed, 'U5R2:P5_MAP', ...
        'noise last stream != flag-registered 4290014693');
end
flag_txt = fileread(fullfile(pk, 'guards', 'PREREG_FROZEN.flag'));
assert(~isempty(strfind(flag_txt, 'chan_seeds=993001:993300')) && ...
    ~isempty(strfind(flag_txt, 'noise_base=4290000000')) && ...
    ~isempty(strfind(flag_txt, 'bootstrap_seed=982001 B=5000')), ...
    'U5R2:P5_FLAG', 'flag content does not carry registered replay resources'); %#ok<STREMP>
fprintf('R2_PREFLIGHT P5 PASS (%d seeds in segment, nS=7, %d noise streams unique, last=%g)\n', ...
    nC, nC * nS, max(sd(:)));

% ---- P6: bootstrap statistical resources (before any rng) ---------------------
fprintf('R2_PREFLIGHT P6 bootstrap resource gate\n');
if isfield(opts, 'boot_seed') && ~isempty(opts.boot_seed), bs = opts.boot_seed;   % INJECT
else, bs = pr.bootstrap.seed; end
if isfield(opts, 'boot_B') && ~isempty(opts.boot_B), bB = opts.boot_B;            % INJECT
else, bB = pr.bootstrap.B; end
assert(isequal(bs, g.bootstrap_seed), 'U5R2:P6_BOOT', ...
    'bootstrap seed %g not registered replay value 982001', bs);
assert(isequal(bB, g.bootstrap_B), 'U5R2:P6_BOOT', ...
    'bootstrap B=%g not registered value 5000', bB);
assert(local_under(orc, oc), 'U5R2:P6_OUTROOT', ...
    'output dir does not belong to this round: %s', outp);
fprintf('R2_PREFLIGHT P6 PASS (seed=982001, B=5000, output under CURRENT_PROGRAM_R2)\n');

% ---- P7: complete grid index checks (pure computation + E4 asset) -------------
fprintf('R2_PREFLIGHT P7 grid index gate\n');
m = pr.model;
assert(m.Q == 102 && m.P == 102 && m.kv == 8 && m.ltau == 5 && ...
    m.N == 64 && m.M == 128 && m.L == 64 && ...
    m.Q == (2 * m.kv + 1) * (m.ltau + 1), 'U5R2:P7_GRID', ...
    'model grid dims inconsistent (Q/P/kv/ltau/N/M/L)');
assert(isequal(pr.model.snrs(:), (0:5:30)'), 'U5R2:P7_GRID', ...
    'snrs grid not 0:5:30 (7 points)');
q = (1:m.Q).';
kq = floor((q - 1) / (m.ltau + 1)) - m.kv;
lq = mod(q - 1, m.ltau + 1);
pairs = [kq, lq];
assert(size(unique(pairs, 'rows'), 1) == m.Q, 'U5R2:P7_GRID', ...
    'window (k,l) mapping not injective');
assert(all(kq >= -m.kv & kq <= m.kv) && all(lq >= 0 & lq <= m.ltau), ...
    'U5R2:P7_GRID', 'window indices outside [-kv,kv]x[0,ltau]');
assert(all(mod(kq, m.N) + 1 >= 1 & mod(kq, m.N) + 1 <= m.N) && ...
    all(lq + 1 >= 1 & lq + 1 <= m.M), 'U5R2:P7_GRID', ...
    'window indices outside background grid 64x128');
assert(all(kq >= -m.N / 2 & kq <= m.N / 2 - 1) && ...
    all(lq >= 0 & lq <= m.M - 1), 'U5R2:P7_GRID', ...
    'window not subset of background grid domain');
E4 = load(fullfile(pk, 'assets', 'fig2_v5492_strict_config.mat')).E4;
assert(isnumeric(E4) && isequal(size(E4), [181, 2]), 'U5R2:P7_E4', ...
    'E4 not 181x2');
assert(all(E4(:) == fix(E4(:))) && all(E4(:) >= 1 & E4(:) <= 102), ...
    'U5R2:P7_E4', 'E4 node numbers outside integer 1..102');
assert(~any(E4(:, 1) == E4(:, 2)), 'U5R2:P7_E4', 'E4 self-loop present');
er = sort(E4, 2);
assert(size(unique(er, 'rows'), 1) == 181, 'U5R2:P7_E4', 'E4 duplicate edge');
kk = floor((E4(:, 1) - 1) / 6); ll = mod(E4(:, 1) - 1, 6);
mk = floor((E4(:, 2) - 1) / 6); ml = mod(E4(:, 2) - 1, 6);
dk = abs(kk - mk); dl = abs(ll - ml);
assert(all((dk + dl) == 1), 'U5R2:P7_E4', 'E4 not true 4-neighborhood');
assert(sum(dk == 0) == 85 && sum(dl == 0) == 96, 'U5R2:P7_E4', ...
    'E4 adjacency split not 85 delay / 96 doppler');
assert(numel(unique(E4(:))) == 102, 'U5R2:P7_E4', 'E4 does not cover 102 nodes');
fprintf(['R2_PREFLIGHT P7 PASS (Q=102=17x6 window bijective in 64x128, ' ...
    'E4 181 edges 4-neighbor, 102 nodes)\n']);

info = struct('pkg', pk, 'root', root, 'out', outp, 'run_id', run_id, ...
    'nC', nC, 'nS', nS, 'verdict', 'P1_TO_P7_PASS');
fprintf('R2_PREFLIGHT ALL PASS\n');
end

% ============================ local helpers ==================================
function v = local_get(s, f, d)
if isfield(s, f) && ~isempty(s.(f)), v = s.(f); else, v = d; end
end

function C = local_read_csv(fp)
fid = fopen(fp, 'r');
assert(fid > 0, 'U5R2:CONTRACT_MISSING', 'cannot open %s', fp);
clean = onCleanup(@() fclose(fid));
line = fgetl(fid);
assert(ischar(line), 'U5R2:CONTRACT_MISSING', 'empty csv %s', fp);
C = {};
while ischar(line)
    line = strrep(line, sprintf('\r'), '');
    if ~isempty(line)
        parts = strsplit(line, ',', 'CollapseDelimiters', false);
        assert(numel(parts) == 6, 'U5R2:CONTRACT_MISSING', ...
            'csv row must have 6 fields: %s', line);
        C(end+1, :) = parts; %#ok<AGROW>
    end
    line = fgetl(fid);
end
assert(size(C, 1) >= 2, 'U5R2:CONTRACT_MISSING', 'csv too short: %s', fp);
C = C(2:end, :);   % drop header
end

function h = local_sha256(fp)
fid = fopen(fp, 'r');
assert(fid > 0, 'U5R2:P2_SHA', 'cannot open %s', fp);
bytes = fread(fid, Inf, '*uint8');
fclose(fid);
md = java.security.MessageDigest.getInstance('SHA-256');
md.update(typecast(bytes(:).', 'int8'));
h = lower(reshape(sprintf('%02x', typecast(md.digest(), 'uint8')), 1, []));
end

function c = local_canon(p)
c = char(java.io.File(p).getCanonicalPath());
end

function tf = local_under(prefix, p)
% true if p equals prefix or lies below it (case-insensitive, Windows)
np = numel(prefix);
tf = numel(p) >= np && strncmpi(p, prefix, np) && ...
    (numel(p) == np || p(np + 1) == '\' || p(np + 1) == '/');
end

function code = local_strip_comments(txt)
% Remove MATLAB comments so a static symbol scan sees CODE ONLY.
%
% QUOTE-AWARE (fix for finding F-01, independent verification 2026-10-09).
% The first version truncated each line at the first '%' and documented the
% precondition "package sources contain no '%' inside string literals". That
% precondition is FALSE: 14 of 24 package .m files contain one, including the
% GAMP wrapper itself. A one-line construct such as
%     _D = '50%'; _D = uamp_likelihood_paper_local;
% therefore hid a live reference from the P1b engine gate (demonstrated: the
% gate reported "0 UAMP-chain references" and P0..P7 ALL PASS). This version
% tracks single-quoted strings (with '' escaping), the transpose operator, and
% %{ %}% block comments, so a '%' inside a string never starts a comment.
%
% String state is carried ACROSS lines (MATLAB allows a quoted string to span
% lines inside [...] / cell literals).
lines = strsplit(txt, sprintf('\n'));
out = cell(size(lines));
inblock = false;
ins = false;
for i = 1:numel(lines)
    L = lines{i};
    if inblock
        j = strfind(L, '%}');
        if isempty(j)
            out{i} = '';  continue;
        end
        L = L(j(1) + 2:end);  inblock = false;
    end
    buf = ''; k = 1; n = numel(L);
    while k <= n
        ch = L(k);
        if ins                                  % ---- inside a string literal ----
            if ch == ''''
                if k < n && L(k + 1) == ''''
                    buf(end+1) = '''';  k = k + 2;  continue;   %#ok<AGROW>
                end
                buf(end+1) = '''';  ins = false;  k = k + 1;  continue;  %#ok<AGROW>
            end
            buf(end+1) = ch;  k = k + 1;                            %#ok<AGROW>
            continue;
        end
        % ---- outside a string literal ----
        if ch == '%'
            nx = '';
            if k < n, nx = L(k + 1); end
            if nx == '{'
                inblock = true; k = n + 1; break;   % block comment opens
            elseif nx == '}'
                k = k + 2;  continue;               % stray closer: drop
            else
                break;                               % line comment: stop
            end
        elseif ch == ''''
            prev = local_prevchar(buf);   % BEFORE appending the quote itself
            buf(end+1) = '''';                                          %#ok<AGROW>
            if ~local_can_end_expr(prev)
                ins = true;   % previous token cannot end an expression
            end            % -> this quote opens a string literal
            k = k + 1;  continue;
        else
            buf(end+1) = ch;  k = k + 1;                               %#ok<AGROW>
        end
    end
    out{i} = buf;
end
code = strjoin(out, sprintf('\n'));
end

function c = local_prevchar(buf)
s = strtrim(buf);
if isempty(s), c = ' '; else, c = s(end); end
end

function tf = local_can_end_expr(c)
% A quote directly after a value token is MATLAB's transpose operator, not the
% start of a string. Conservative: treat alphanumerics, '_', ')', ']', '}', '.'
% and a closing quote as "can end an expression".
tf = any(c == ['a':'z' 'A':'Z' '0':'9' '_' ')' ']' '}' '.' '''']);
end

function tf = local_has_symbol(code, sym)
% Whole-identifier match: `sym` must not be part of a longer identifier.
% Cheap defence-in-depth on top of the quote-aware strip (F-01 fix).
pat = ['(?<![A-Za-z0-9_])' sym '(?![A-Za-z0-9_])'];
tf = ~isempty(regexp(code, pat, 'once'));
end

function F = local_list_files(pkgdir)
% Recursively list ALL package files (not only .m) as package-relative paths
% with forward slashes. Coverage scope widened after finding F-02.
% Paths are canonicalised on BOTH sides before stripping: a caller may pass
% pkg_root with forward slashes (e.g. injected from a shell), and a naive
% strrep on the raw prefix would then fail to strip and make every file look
% uncovered. (That was a real defect, caught by the F-01 regression probe.)
d = dir(fullfile(pkgdir, '**', '*'));
d = d(~[d.isdir]);
pc = char(java.io.File(pkgdir).getCanonicalPath());
np = numel(pc);
F = cell(numel(d), 1);
for i = 1:numel(d)
    p = char(java.io.File(fullfile(d(i).folder, d(i).name)).getCanonicalPath());
    if numel(p) > np && strncmpi(p, pc, np)
        r = p(min(np + 2, numel(p) + 1):end);   % skip the separator
    else
        r = d(i).name;                          % not under pkgdir: keep name
    end
    F{i} = strrep(r, filesep, '/');
end
F = F(:);
end
