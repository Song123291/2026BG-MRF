function R = prc_checks(C, case_list, snr_list)
%PRC_CHECKS -- THE MAIN GATES (CARD Sec.10) AND THE VERDICT FILE.
%
% IDENTITY: EXP-20261122-NTN-PCREL
%
% THE VERDICT FILE (checks.txt) IS THE ROUND's INDEPENDENT JUDGEMENT: IT
% IS WRITTEN FROM THE DELIVERED TABLES, NOT FROM ANY LIVE STATE.
%
% THE GATES THAT ARE **NEW** IN THIS ROUND (THE PARENT ROUND's GAP):
%   M10  THE **ARM IMPLEMENTATION FILES** THEMSELVES ARE FROZEN AND
%        VERIFIED ON DISK. (The parent rounds froze the IDENTITY TABLE but
%        NOT the arm implementations, so the code that produced the
%        numbers was not pinned byte by byte -- see OI-010 / R15.)
%   M11  THE SIX REUSED ROWS ARE **BYTE-IDENTICAL** TO THE PARENT
%        ROUND's PER-SLOT FILES (NOTHING WAS RE-FITTED, NOTHING WAS
%        EDITED).
%   M12  EVERY FITTED ROW **DECLARES ITS OWN CONFIGURATION** (b AND
%        b_rel), SO THE DELIVERED TABLE IS SELF-DOCUMENTING.
%   M13  THE TWO M-STEP BUILDS (THE IDENTITY-REGISTERED v3_pc_mstep AND
%        THE paper_rel BUILD's tsr_pc_mstep_repair) AGREE AT beta = 0.5.
R = struct();
R.rows = {};
rows = nt6_read_all(C);
D = rows.data;
hdr = rows.header;
c_case = rows.idx('the_case_id'); c_snr = rows.idx('the_snr_dB');
c_arm = rows.idx('the_arm'); c_st = rows.idx('the_status');
c_nm = rows.idx('the_nmse_linear'); c_db = rows.idx('the_nmse_dB');
c_sha = rows.idx('the_input_sha256'); c_it = rows.idx('the_iters_actual');
c_reason = rows.idx('the_failure_reason');
c_eng = rows.idx('the_engine_version');
c_id = rows.idx('the_algorithm_id');

n_expected = numel(case_list)*numel(snr_list)*numel(C.arm_ids);
n_fitted = numel(case_list)*numel(snr_list);
% ---- M1: THE ROW COUNT ------------------------------------------------
R = local_row(R,{'M1','every slot is present in the delivered table', ...
    sprintf('%d rows, expected %d (40 x 7 SNR x 7 arms)',size(D,1),n_expected), ...
    local_verdict(size(D,1)==n_expected)});
% ---- M2: EVERY (case, SNR, arm) APPEARS EXACTLY ONCE ------------------
miss = 0;
for ic = 1:numel(case_list)
    for is = 1:numel(snr_list)
        for ia = 1:numel(C.arm_names)
            n = 0;
            for i = 1:size(D,1)
                if strcmp(D{i,c_case},case_list{ic}) && ...
                   str2double(D{i,c_snr})==snr_list(is) && ...
                   strcmp(D{i,c_arm},C.arm_names{ia})
                    n = n + 1;
                end
            end
            if n~=1, miss = miss + 1; end
        end
    end
end
R = local_row(R,{'M2','every (case, SNR, arm) appears exactly once', ...
    sprintf('%d missing or duplicated',miss), local_verdict(miss==0)});
% ---- M3: THE NON-FINITE COUNT IS ZERO ---------------------------------
n_nf = 0;
for i = 1:size(D,1)
    v = str2double(D{i,c_nm});
    if ~isnan(v) && ~isfinite(v), n_nf = n_nf + 1; end
end
R = local_row(R,{'M3','the non-finite estimates are zero', ...
    sprintf('%d non-finite NMSE values',n_nf), local_verdict(n_nf==0)});
% ---- M4: THE HARD FAILURES ARE ZERO, AND EVERY NON-CONVERGENCE IS
%      REGISTERED WITH A REASON -----------------------------------------
n_hard = 0; n_nc = 0; n_noreason = 0; detail = {};
for i = 1:size(D,1)
    st = D{i,c_st};
    if strcmp(st,'ok'), continue; end
    if strcmp(st,'failed')
        n_hard = n_hard + 1;
        detail{end+1} = sprintf('%s/%s/%s:FAILED',D{i,c_case},D{i,c_snr},D{i,c_arm}); %#ok<AGROW>
    else
        n_nc = n_nc + 1;
        rs = D{i,c_reason};
        if isempty(rs), n_noreason = n_noreason + 1; end
        detail{end+1} = sprintf('%s/%s/%s:%s',D{i,c_case},D{i,c_snr},D{i,c_arm},st); %#ok<AGROW>
    end
end
R = local_row(R,{'M4a','the HARD failures are zero', ...
    sprintf('%d failed slots (an exception, a non-finite estimate, a wrong length)',n_hard), ...
    local_verdict(n_hard==0)});
R = local_row(R,{'M4b','every non-convergence is registered WITH a reason', ...
    sprintf('%d non-convergent rows, %d without a reason%s',n_nc,n_noreason, ...
    local_list(detail(1:min(numel(detail),12)))), ...
    local_verdict(n_noreason==0)});
% ---- M5: THE SEVEN ARMS OF A SLOT SEE THE SAME OBSERVATION -------------
n_inh = 0;
for ic = 1:numel(case_list)
    for is = 1:numel(snr_list)
        h = {};
        for i = 1:size(D,1)
            if strcmp(D{i,c_case},case_list{ic}) && str2double(D{i,c_snr})==snr_list(is)
                h{end+1} = D{i,c_sha}; %#ok<AGROW>
            end
        end
        if isempty(h), continue; end
        if numel(unique(h))~=1, n_inh = n_inh + 1; end
    end
end
R = local_row(R,{'M5','the seven arms of a slot see the SAME observation', ...
    sprintf('%d slots with more than one input hash',n_inh), local_verdict(n_inh==0)});
% ---- M6: THE ITERATION BUDGET -----------------------------------------
n_it = 0;
for i = 1:size(D,1)
    v = str2double(D{i,c_it});
    if ~isnan(v) && v>C.T_budget, n_it = n_it + 1; end
end
R = local_row(R,{'M6','no arm exceeded the outer budget', ...
    sprintf('%d rows above the budget',n_it), local_verdict(n_it==0)});
% ---- M7: THE LEDGER CLOSES BY ID ---------------------------------------
n_case = 0;
for ic = 1:numel(case_list)
    for is = 1:numel(snr_list)
        n = 0;
        for i = 1:size(D,1)
            if strcmp(D{i,c_case},case_list{ic}) && str2double(D{i,c_snr})==snr_list(is)
                n = n + 1;
            end
        end
        n_case = n_case + n;
    end
end
R = local_row(R,{'M7','the ledger closes BY ID (not by total)', ...
    sprintf('%d rows accounted for, expected %d',n_case,n_expected), ...
    local_verdict(n_case==n_expected)});
% ---- M8: THE RESULT TABLES EXIST --------------------------------------
ok8 = 1; d8 = {};
for f = {'summary_by_snr.csv','gains_by_snr.csv','cost_by_snr.csv','per_case_all.csv'}
    fn = fullfile(C.res_dir,f{1});
    if exist(fn,'file')~=2, ok8 = false; d8{end+1} = sprintf('%s MISSING',f{1}); end %#ok<AGROW>
end
R = local_row(R,{'M8','the result tables exist', ...
    local_list(d8), local_verdict(ok8)});
% ---- M9: THE PREMISES ARE DECLARED WHEREVER THEY MUST BE ---------------
ok9 = true; d9 = {};
txt = fileread(fullfile(C.root,'card.md'));
for s = {'TIV-006','TIV-007','OI-008'}
    if ~contains(txt,s{1}), ok9 = false; d9{end+1} = sprintf('the card does not mention %s',s{1}); end %#ok<AGROW>
end
R = local_row(R,{'M9','the card declares the premises (TIV-006, TIV-007, OI-008)', ...
    local_list(d9), local_verdict(ok9)});
% ---- M10: THE FROZEN SOURCE HASHES ARE ON DISK AND MATCH ----------------
csvf = fullfile(C.root,'source_sha256.csv');
ok10 = exist(csvf,'file')==2; d10 = {};
n_arm_impl = 0;
if ok10
    [h,r] = nt6_read_csv(csvf);
    pcol = find(strcmp(h,'path'),1); scol = find(strcmp(h,'sha256'),1);
    for i = 1:size(r,1)
        p = r{i,pcol};
        % THE FROZEN PATHS ARE RELATIVE TO THE **PROJECT ROOT** (THE FREEZE
        % WAS RUN THERE), SO THEY ARE RESOLVED AGAINST IT.
        if ~isfile(p) && isfile(fullfile(C.project,p)), p = fullfile(C.project,p); end
        if exist(p,'file')~=2, ok10 = false; d10{end+1} = sprintf('%s MISSING',r{i,pcol}); continue; end %#ok<AGROW>
        if ~strcmpi(nt6_local_sha(p),r{i,scol})
            ok10 = false; d10{end+1} = sprintf('%s HASH MISMATCH',r{i,pcol});
        end
        if contains(r{i,pcol},'tsr_pc_arm_repair') || contains(r{i,pcol},'tsr_pc_mstep_repair')
            n_arm_impl = n_arm_impl + 1;
        end
    end
else
    d10{end+1} = 'source_sha256.csv MISSING';
end
R = local_row(R,{'M10','the frozen source hashes are on disk and match', ...
    local_list(d10), local_verdict(ok10)});
% ---- M10b: **THE ARM IMPLEMENTATION FILES ARE FROZEN** (THE GAP) ------
ok10b = (n_arm_impl>=2);
R = local_row(R,{'M10b','the ARM IMPLEMENTATION files are frozen (the parent round''s gap)', ...
    sprintf('%d arm implementation files in the freeze list (>= 2 required)',n_arm_impl), ...
    local_verdict(ok10b)});
% ---- M11: THE SIX REUSED ROWS ARE VERBATIM THE PARENT ROUND's ---------
n_reuse_bad = 0; n_reuse_ok = 0; d11 = {};
for ic = 1:numel(case_list)
    for is = 1:numel(snr_list)
        key = sprintf('%s_S%02d',case_list{ic},snr_list(is));
        pf = fullfile(C.curve_case,[key '.csv']);
        mf = fullfile(C.res_dir,'case',[key '.csv']);
        if exist(pf,'file')~=2 || exist(mf,'file')~=2
            n_reuse_bad = n_reuse_bad + 1; continue;
        end
        [ph,pr] = nt6_read_csv(pf);
        [mh,mr] = nt6_read_csv(mf);
        if ~isequal(ph,mh), n_reuse_bad = n_reuse_bad + 1; continue; end
        % THE SIX PARENT ROWS MUST APPEAR IN MY FILE, FIELD BY FIELD
        for i = 1:size(pr,1)
            found = false;
            for j = 1:size(mr,1)
                if strcmp(mr{j,find(strcmp(mh,'the_algorithm_id'),1)}, ...
                          pr{i,find(strcmp(ph,'the_algorithm_id'),1)})
                    same = true;
                    for k = 1:size(pr,2)
                        if ~strcmp(mr{j,k},pr{i,k}), same = false; break; end
                    end
                    if same, found = true; break; end
                end
            end
            if found, n_reuse_ok = n_reuse_ok + 1; else, n_reuse_bad = n_reuse_bad + 1; end
        end
    end
end
R = local_row(R,{'M11','the reused rows are VERBATIM the parent round''s rows', ...
    sprintf('%d parent rows matched field by field, %d mismatched%s', ...
        n_reuse_ok,n_reuse_bad,local_list(d11)), ...
    local_verdict(n_reuse_bad==0 && n_reuse_ok==numel(case_list)*numel(snr_list)*6)});
% ---- M12: EVERY FITTED ROW DECLARES ITS OWN CONFIGURATION --------------
n_decl = 0; n_fitted_rows = 0;
for i = 1:size(D,1)
    if ~strcmp(D{i,c_id},C.arm_fitted), continue; end
    n_fitted_rows = n_fitted_rows + 1;
    e = D{i,c_eng};
    if contains(e,'b=0.0001') && contains(e,'b_rel=1') && contains(e,'uamp+exact')
        n_decl = n_decl + 1;
    end
end
R = local_row(R,{'M12','every fitted row declares b = 1e-4 and b_rel = 1', ...
    sprintf('%d of %d fitted rows carry the configuration in the_engine_version', ...
        n_decl,n_fitted_rows), ...
    local_verdict(n_decl==n_fitted_rows && n_fitted_rows==n_fitted)});
% ---- M13: THE TWO M-STEP BUILDS AGREE AT beta = 0.5 -------------------
ev = fullfile(C.evidence_dir,'mstep_equivalence.csv');
ok13 = exist(ev,'file')==2; d13 = {};
if ok13
    [h13,r13] = nt6_read_csv(ev);
    vcol = find(strcmp(h13,'the_verdict'),1);
    for i = 1:size(r13,1)
        if ~strcmp(r13{i,vcol},'PASS')
            ok13 = false; d13{end+1} = sprintf('%s: %s',r13{i,1},r13{i,2}); %#ok<AGROW>
        end
    end
else
    d13{end+1} = 'mstep_equivalence.csv MISSING';
end
R = local_row(R,{'M13','the identity-registered and the paper_rel M-step builds agree', ...
    local_list(d13), local_verdict(ok13)});
% ---- M14: THE RECOVERED IDENTITY FILE HASHES TO THE REGISTERED VALUE --
ev2 = fullfile(C.evidence_dir,'identity_recovery.csv');
ok14 = exist(ev2,'file')==2; d14 = {};
if ok14
    [h14,r14] = nt6_read_csv(ev2);
    vcol = find(strcmp(h14,'the_verdict'),1);
    for i = 1:size(r14,1)
        if ~strcmp(r14{i,vcol},'PASS')
            ok14 = false; d14{end+1} = sprintf('%s: %s',r14{i,1},r14{i,2}); %#ok<AGROW>
        end
    end
else
    d14{end+1} = 'identity_recovery.csv MISSING';
end
R = local_row(R,{'M14','the recovered identity file hashes to the withdrawn row''s registered value', ...
    local_list(d14), local_verdict(ok14)});

R.n_pass = sum(strcmp(R.rows(:,4),'PASS'));
R.n_fail = sum(strcmp(R.rows(:,4),'FAIL'));
% ---- the verdict file -------------------------------------------------
fn = fullfile(C.root,'checks.txt');
fid = fopen(fn,'w','n','UTF-8');
assert(fid>0,'PRC:WRITE','cannot write %s',fn);
cleanup = onCleanup(@() fclose(fid));
fprintf(fid,'# EXP-20261122-NTN-PCREL -- THE MAIN GATES (CARD Sec.10)\n');
fprintf(fid,'# the identity = %s\n',C.identity);
fprintf(fid,'# the_written_at = %s\n',datestr(now,'yyyy-mm-dd HH:MM:SS'));
fprintf(fid,'# the_rows_of_the_delivered_table = %d\n',size(D,1));
fprintf(fid,'# the_verdict = %d PASS / %d FAIL\n',R.n_pass,R.n_fail);
for i = 1:size(R.rows,1)
    fprintf(fid,'%-4s %-56s | %-44s | %s\n',R.rows{i,1},R.rows{i,2},R.rows{i,3},R.rows{i,4});
end
fprintf('  CHECKS: %s (%d PASS, %d FAIL)\n',fn,R.n_pass,R.n_fail);
end
% ------------------------------------------------------------------------
function R = local_row(R, r)
R.rows(end+1,:) = r(1:4);
end
% ------------------------------------------------------------------------
function v = local_verdict(ok)
if ok, v = 'PASS'; else, v = 'FAIL'; end
end
% ------------------------------------------------------------------------
function s = local_list(c)
if isempty(c), s = '-'; else, s = strjoin(c,'; '); if numel(s)>160, s = [s(1:160) '...']; end, end
end
