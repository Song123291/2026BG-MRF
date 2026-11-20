% PATH_CHECK — clean-session resolution audit for the package symbols.
% PASS rule: every which -all hit lies inside current_program_r2/ or is a MATLAB
% builtin. FAIL if any hit points to experiments/, _archive, docs/, tmp,
% results/, or the project root directory itself. Writes
% results/GMD_GAMP_UPGRADE/B_path_check_log.txt before any verdict assert
% (redirected from the v1 CODE_LAYOUT_R1 path on 2026-10-09 so the v1 evidence
% file is NOT overwritten).
%
% Run in a clean session:
%   matlab -batch "run('current_program_r2/tests/path_check.m')"

% --- clean baseline: default path only (drops any inherited user path) ---
restoredefaultpath;
tp = fileparts(mfilename('fullpath'));            % .../current_program/tests
sp = fileparts(tp);                               % .../current_program
rp = fileparts(sp);                               % <ROOT>

% setup adds package dirs only; never addpath project root.
% If setup's own self-check errors, continue auditing (its addpath loop has
% already completed) and record the failure in the log.
setup_err = '';
try
    run(fullfile(sp, 'setup_current_program.m'));
catch setup_err_obj
    setup_err = setup_err_obj.message;
end

key_syms = { ...
    'uamp5_config_v1', ...
    'arm_identity_v2r1', ...
    'case_builder_v1', ...
    'cand_grid_local', ...
    'uamp_likelihood_paper_local', ...
    'uamp_bgmrf_eq13_bg_ctrl567_local', ...
    'fun1_gmd_gamp_sbl_v2', ...
    'gmd_decomp_v5361', ...
    'gmd_two_module_v5361', ...
    'validate_inputs', ...
    'fun2_bgmrf_uamp_v2', ...
    'fun5_nigprior_uamp_v2'};

forbid = {'\experiments\', '\_archive', '\docs\', '\tmp', '\results\'};

logf = fullfile(rp, 'results', 'GMD_GAMP_UPGRADE', 'B_path_check_log.txt');
fid = fopen(logf, 'w');
assert(fid > 0, 'PCHK:LOG', 'cannot open log file: %s', logf);
fprintf(fid, 'B_path_check_log - clean session (restoredefaultpath + setup)\n');
fprintf(fid, 'project root: %s\n', rp);
fprintf(fid, 'package root: %s\n\n', sp);
if ~isempty(setup_err)
    fprintf(fid, 'SETUP ERROR: %s\n\n', setup_err);
end

nfail = 0;
if ~isempty(setup_err), nfail = nfail + 1; end
for k = 1:numel(key_syms)
    w = which(key_syms{k}, '-all');
    if ischar(w), w = {w}; end
    fprintf(fid, '%s: %d hit(s)\n', key_syms{k}, numel(w));
    symfail = isempty(w);                        % unresolved = FAIL
    for j = 1:numel(w)
        hit = w{j};
        fprintf(fid, '    %s\n', hit);
        if ~isempty(strfind(hit, 'built-in '))                       %#ok<STREMP>
            fprintf(fid, '        -> builtin OK\n');
            continue;
        end
        hp = char(java.io.File(hit).getCanonicalPath);
        inpkg = strncmpi(hp, [sp filesep], numel(sp) + 1);
        if inpkg
            fprintf(fid, '        -> in-package OK\n');
            continue;
        end
        symfail = true;
        hitforbidden = false;
        for f = 1:numel(forbid)
            if ~isempty(strfind(lower(hp), lower(forbid{f})))         %#ok<STREMP>
                fprintf(fid, '        -> FORBIDDEN pattern %s - FAIL\n', forbid{f});
                hitforbidden = true;
                break;
            end
        end
        if ~hitforbidden
            if strncmpi(hp, [rp filesep], numel(rp) + 1)
                fprintf(fid, '        -> inside project root but outside package - FAIL\n');
            else
                fprintf(fid, '        -> outside project root - FAIL\n');
            end
        end
    end
    if symfail
        nfail = nfail + 1;
        fprintf(fid, '    VERDICT: FAIL\n');
    else
        fprintf(fid, '    VERDICT: PASS\n');
    end
    fprintf(fid, '\n');
end

% path-level assertion: forbidden dirs / project root must NOT be on the path
p = lower(path);
for f = 1:numel(forbid)
    fpat = forbid{f};
    if ~isempty(strfind(p, [fpat pathsep])) || ...
            ~isempty(strfind(p, [fpat ';']))                          %#ok<STREMP>
        fprintf(fid, 'PATH contains forbidden entry pattern %s - FAIL\n', fpat);
        nfail = nfail + 1;
    end
end
if ~isempty(strfind(p, [lower(rp) pathsep])) || ...
        ~isempty(strfind(p, [lower(rp) ';']))                         %#ok<STREMP>
    fprintf(fid, 'PATH contains project root itself - FAIL\n');
    nfail = nfail + 1;
end

if nfail == 0
    fprintf(fid, '=== B_PATH_CHECK PASS: %d/%d symbols isolated ===\n', ...
        numel(key_syms), numel(key_syms));
    fprintf('=== B_PATH_CHECK PASS: %d/%d symbols isolated ===\n', ...
        numel(key_syms), numel(key_syms));
else
    fprintf(fid, '=== B_PATH_CHECK FAIL: %d failing condition(s) ===\n', nfail);
    fprintf('=== B_PATH_CHECK FAIL: %d failing condition(s) ===\n', nfail);
end
fclose(fid);
assert(nfail == 0, 'PCHK:ISOLATION', ...
    'path isolation FAILED (%d condition(s)); see B_path_check_log.txt', nfail);
