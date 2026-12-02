function R = fa_checks(C, cases, snr_list, run_result)
%FA_CHECKS -- THE GATES OF THE PC/E-SBL FAIRNESS AUDIT.
%
% IDENTITY: EXP-20261121-NTN-FAIRNESS-AUDIT
%
% FA1  THE INSTRUMENTED E-SBL REPRODUCES THE FROZEN ARM's DELIVERED NMSE
%      (THE INSTRUMENTATION IS NEUTRAL).  THE REFERENCE IS THE **DELIVERED**
%      TABLE OF THE CURVE ROUND (read-only; the delivered numbers are never
%      rewritten by this round).
% FA2  THE AUDIT's PC RUN REPRODUCES THE DELIVERED PC-SBL NMSE
%      (THE HARNESS + THE REBUILT OBSERVATION ARE FAITHFUL).
% FA3  THE INPUT HASH EQUALS THE DELIVERED ROUND's INPUT HASH
%      (=> **THE SAME OBSERVATION** (A, y, tau) FOR THE SAME (CASE, SNR)).
% FA4  **NO TRUTH REACHES AN ESTIMATOR**:
%      (a) STATIC: THE ESTIMATOR SOURCES CONTAIN NO REFERENCE TO THE TRUTH,
%          THE SUPPORT OR THE PHYSICAL PATH PARAMETERS (THE COMMENT LINES
%          ARE STRIPPED FIRST, SO THE AUDIT's OWN PROSE DOES NOT FALSE-POSITIVE);
%      (b) THE CALL SITES PASS ONLY {y, A, tau, cfg}.
% FA5  COVERAGE: EVERY (CASE, SNR, ARM) SLOT IS PRESENT, EVERY SLOT HAS THE
%      TRAJECTORY AT ROUNDS 1/5/10/20/30, AND THERE IS NO HARD FAILURE.
% FA6  THE GEOMETRY MEASUREMENT IS PRESENT FOR EVERY CASE (40 ROWS).
% FA7  THE CLOSED-FORM PER-ROUND NMSE AGREES WITH THE INDEPENDENT SCORER
%      `nt6_score` (THE AUDIT's FAST SCORE IS THE SAME QUANTITY).
R = struct();
R.rows = {};
R.n_pass = 0; R.n_fail = 0;

% ---- the audit's own per-slot table -------------------------------------
[hdr, rows] = nt6_read_csv(fullfile(C.res_dir,'per_slot_all.csv'));
c_case = find(strcmp(hdr,'the_case_id'),1);
c_snr  = find(strcmp(hdr,'the_snr_dB'),1);
c_arm  = find(strcmp(hdr,'the_arm'),1);
c_nmse = find(strcmp(hdr,'the_nmse_linear'),1);
c_sha  = find(strcmp(hdr,'the_input_sha256'),1);
assert(~isempty(c_case) && ~isempty(c_arm) && ~isempty(c_nmse), 'FA:HEAD', ...
    'the audit table has an unexpected header');

% ---- the DELIVERED table of the curve round (read-only reference) --------
[phdr, prows] = nt6_read_csv(fullfile(C.parent_res,'per_case_all.csv'));
p_case = find(strcmp(phdr,'the_case_id'),1);
p_snr  = find(strcmp(phdr,'the_snr_dB'),1);
p_arm  = find(strcmp(phdr,'the_arm'),1);
p_nmse = find(strcmp(phdr,'the_nmse_linear'),1);
p_sha  = find(strcmp(phdr,'the_input_sha256'),1);
assert(~isempty(p_case) && ~isempty(p_arm), 'FA:PHEAD', ...
    'the delivered table has an unexpected header');

% ---- the delivered reference maps ---------------------------------------
ref_nmse = containers.Map('KeyType','char','ValueType','double');
ref_sha  = containers.Map('KeyType','char','ValueType','char');
for ir = 1:size(prows,1)
    row = prows(ir,:);
    k = sprintf('%s|%.17g|%s', char(row{p_case}), str2double(char(row{p_snr})), char(row{p_arm}));
    ref_nmse(k) = str2double(char(row{p_nmse}));
    ref_sha(k) = char(row{p_sha});
end

dmax_pc = 0; dmax_esbl = 0; nmatch = 0; nsha = 0; nsha_ok = 0;
nslots = 0; ntrace = 0;
for ir = 1:size(rows,1)
    row = rows(ir,:);
    cid = char(row{c_case}); snr = str2double(char(row{c_snr})); arm = char(row{c_arm});
    nm = str2double(char(row{c_nmse}));
    sha = char(row{c_sha});
    nslots = nslots + 1;
    k = sprintf('%s|%.17g|%s', cid, snr, arm);
    if isKey(ref_nmse,k)
        nmatch = nmatch + 1;
        d = abs(nm - ref_nmse(k));
        if strcmp(arm,'PC-SBL'), dmax_pc = max(dmax_pc,d); else, dmax_esbl = max(dmax_esbl,d); end
        nsha = nsha + 1;
        if strcmp(sha, ref_sha(k)), nsha_ok = nsha_ok + 1; end
    end
    % the five trace rounds must be present in the per-round table
    for tr = [1 5 10 20 30]
        if ~isnan(local_trace_nmse(C, cid, snr, arm, tr)), ntrace = ntrace + 1; end
    end
end
R.dmax_pc = dmax_pc; R.dmax_esbl = dmax_esbl;
R.nmatch = nmatch; R.nsha = nsha; R.nsha_ok = nsha_ok;

% ---- FA1: the instrumented E-SBL reproduces the delivered NMSE ----------
R = local_row(R, {'FA1','the instrumented E-SBL reproduces the delivered NMSE','all slots', ...
    sprintf('%d slots compared; the max |NMSE_audit - NMSE_delivered| = %.3e', nmatch, dmax_esbl), ...
    local_verdict(dmax_esbl <= 1e-9)});
% ---- FA2: the PC run reproduces the delivered NMSE ----------------------
R = local_row(R, {'FA2','the audit''s PC run reproduces the delivered NMSE','all slots', ...
    sprintf('the max |NMSE_audit - NMSE_delivered| = %.3e over %d slots', dmax_pc, nmatch), ...
    local_verdict(dmax_pc <= 1e-9)});
% ---- FA3: the same observation ------------------------------------------
R = local_row(R, {'FA3','the input hash equals the delivered round''s','all slots', ...
    sprintf('%d/%d slots have the SAME input hash (=> the same A, y, tau)', nsha_ok, nsha), ...
    local_verdict(nsha>0 && nsha_ok==nsha)});
% ---- FA4: no truth reaches an estimator ---------------------------------
srcs = {fullfile(C.v3_root,'src','v3_pc_arm.m'), ...
        fullfile(C.v3_root,'src','v3_pc_model.m'), ...
        fullfile(C.v3_root,'src','v3_pc_mstep.m'), ...
        fullfile(C.v3_root,'src','v3_pc_grad_res.m'), ...
        fullfile(C.algo_nig,'fun5_nigprior_uamp_v2.m'), ...
        fullfile(C.src_dir,'fa_esbl_inst.m'), ...
        fullfile(C.frozen_common,'uamp_likelihood_paper_local.m')};
banned = {'hpg','h_path_grid','nt6_scene','nt6_score','d_bin','n_bin','h_true', ...
          'true_support','paths(','h_path'};
hits = {}; nsrc = 0;
for i = 1:numel(srcs)
    if ~exist(srcs{i},'file'), hits{end+1} = sprintf('%s (MISSING)',srcs{i}); continue; end
    nsrc = nsrc + 1;
    txt = local_code_only(srcs{i});
    for j = 1:numel(banned)
        if contains(lower(txt), banned{j})
            hits{end+1} = sprintf('%s -> %s', local_base(srcs{i}), banned{j});
        end
    end
end
R = local_row(R, {'FA4a','the estimator sources reference no truth/support/path parameter', ...
    sprintf('%d estimator sources scanned (the comment lines are stripped)', nsrc), ...
    sprintf('the forbidden references found: %d %s', numel(hits), local_join(hits)), ...
    local_verdict(isempty(hits))});
% the call sites: only {y, A, tau, cfg}
% (THE COMPARISON IGNORES THE WHITE SPACE: A LITERAL SPACING MATCH WOULD BE
% A GATE THAT PASSES OR FAILS ON THE FORMATTING, NOT ON THE FACT.)
txt = local_code_only(fullfile(C.src_dir,'fa_run.m'));
txt_ns = regexprep(txt,'\s','');
callok = contains(txt_ns,'v3_pc_arm(obs.y,obs.A,obs.tau,') && ...
          contains(txt_ns,'fa_esbl_inst(obs.y,obs.A,obs.tau,');
% AND THE TRUTH MUST NOT APPEAR IN THE CALL's ARGUMENTS
truthfree = ~contains(txt_ns,'v3_pc_arm(S.') && ~contains(txt_ns,'fa_esbl_inst(S.') && ...
             ~contains(txt_ns,'v3_pc_arm(sup') && ~contains(txt_ns,'fa_esbl_inst(sup');
R = local_row(R, {'FA4b','the estimator call sites pass only {y, A, tau, cfg}','fa_run.m', ...
    sprintf('the two call sites pass (obs.y, obs.A, obs.tau, cfg): %d; no truth/support argument: %d', ...
    callok, truthfree), ...
    local_verdict(callok && truthfree)});
% ---- FA5: coverage --------------------------------------------------------
nexp = numel(cases)*numel(snr_list)*2;
R = local_row(R, {'FA5','the coverage is complete','all slots', ...
    sprintf('%d slots (expected %d); the 5 trace rounds present on %d of %d slot-rounds', ...
    nslots, nexp, ntrace, nslots*5), ...
    local_verdict(nslots==nexp && ntrace==nslots*5)});
% ---- FA6: the geometry measurement ---------------------------------------
[g_hdr, g_rows] = nt6_read_csv(fullfile(C.res_dir,'geometry.csv'));
ngeom = size(g_rows,1);
R = local_row(R, {'FA6','the geometry of the support is measured for every case','geometry.csv', ...
    sprintf('%d rows (expected %d)', ngeom, numel(cases)), ...
    local_verdict(ngeom==numel(cases))});
% ---- FA7: the closed-form score equals the independent scorer ------------
R = local_row(R, {'FA7','the closed-form per-round score equals nt6_score','all slots', ...
    sprintf('the max |closed form - nt6_score| = %.3e (PC) / %.3e (E-SBL)', ...
    run_result.max_nmse_diff, run_result.max_nmse_diff_esbl), ...
    local_verdict(run_result.max_nmse_diff<=1e-12 && run_result.max_nmse_diff_esbl<=1e-12)});

R.n_pass = sum(strcmp(R.rows(:,5),'PASS'));
R.n_fail = sum(strcmp(R.rows(:,5),'FAIL'));
end
% =========================================================================
function v = local_trace_nmse(C, cid, snr, arm, tr)
%THE NMSE OF ONE TRACE ROUND, READ FROM THE PER-ROUND TABLE.
v = NaN;
fn = fullfile(C.res_dir,'per_round_all.csv');
if ~exist(fn,'file'), return; end
persistent cached_fn cached_hdr cached_rows
if isempty(cached_fn) || ~strcmp(cached_fn,fn)
    [cached_hdr, cached_rows] = nt6_read_csv(fn);
    cached_fn = fn;
end
c_case = find(strcmp(cached_hdr,'the_case_id'),1);
c_snr  = find(strcmp(cached_hdr,'the_snr_dB'),1);
c_arm  = find(strcmp(cached_hdr,'the_arm'),1);
c_rnd  = find(strcmp(cached_hdr,'the_round'),1);
c_nmse = find(strcmp(cached_hdr,'the_nmse_linear'),1);
for ir = 1:size(cached_rows,1)
    row = cached_rows(ir,:);
    if strcmp(char(row{c_case}),cid) && abs(str2double(char(row{c_snr}))-snr)<1e-12 ...
            && strcmp(char(row{c_arm}),arm) && abs(str2double(char(row{c_rnd}))-tr)<1e-12
        v = str2double(char(row{c_nmse})); return;
    end
end
end
% =========================================================================
function txt = local_code_only(fn)
%THE FILE's CODE WITH THE COMMENT LINES REMOVED (SO THE AUDIT's OWN PROSE
%IN THE COMMENTS DOES NOT FALSE-POSITIVE THE TRUTH SCAN).
L = readlines(fn);
keep = true(numel(L),1);
for i = 1:numel(L)
    s = strtrim(L{i});
    if isempty(s) || startsWith(s,'%'), keep(i) = false; end
end
txt = strjoin(L(keep), sprintf('\n'));
end
% =========================================================================
function b = local_base(p)
[~,n,e] = fileparts(p); b = [n e];
end
% =========================================================================
function s = local_join(c)
if isempty(c), s = ''; return; end
s = ['[' strjoin(c, '; ') ']'];
end
% =========================================================================
function R = local_row(R, r)
R.rows(end+1,:) = r(1:5);
end
% =========================================================================
function v = local_verdict(ok)
if ok, v = 'PASS'; else, v = 'FAIL'; end
end
