function R = nt6_checks(C, case_list, snr_list)
%NT6_CHECKS -- THE MAIN GATES (CARD Sec.10) AND THE VERDICT FILE.
%
% THE VERDICT FILE (checks.txt) IS THE ROUND's INDEPENDENT JUDGEMENT: IT
% IS WRITTEN FROM THE DELIVERED TABLES, NOT FROM ANY LIVE STATE.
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

n_expected = numel(case_list)*numel(snr_list)*numel(C.arm_ids);
% ---- M1: THE SLOT COUNT ------------------------------------------------
R = local_row(R,{'M1','every slot is present', ...
    sprintf('%d slots, expected %d',size(D,1),n_expected), ...
    local_verdict(size(D,1)==n_expected)});
% ---- M2: THE SIX ARMS OF EVERY SLOT ARE THERE --------------------------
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
%      REGISTERED WITH A REASON (CARD Sec.10: THE COUNTS ARE WRITTEN DOWN
%      AND MUST BE 0; IF THEY ARE NOT, EVERY ONE OF THEM IS EXPLAINED).
%      A 'failed' ROW IS A HARD FAILURE (AN EXCEPTION, A NON-FINITE
%      ESTIMATE, A WRONG LENGTH): THE SLOT PRODUCED NOTHING.
%      A 'short_budget' OR A 'degraded' ROW IS THE ARM's OWN NATIVE
%      NON-CONVERGENCE (IT USED THE WHOLE BUDGET): ITS ESTIMATE IS STILL A
%      BUDGET-LIMITED ESTIMATE, AND IT IS **COUNTED AND EXCLUDED FROM THE
%      COMMON VALID SET** FOR THAT CONDITION.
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
% ---- M5: THE SIX ARMS OF A SLOT SEE THE SAME OBSERVATION ----------------
n_inh = 0;
for ic = 1:numel(case_list)
    for is = 1:numel(snr_list)
        h = {};
        for i = 1:size(D,1)
            if strcmp(D{i,c_case},case_list{ic}) && str2double(D{i,c_snr})==snr_list(is)
                h{end+1} = D{i,c_sha}; %#ok<AGROW>
            end
        end
        % A SLOT WITH NO ROWS IS NOT A HASH PROBLEM: IT IS A MISSING SLOT,
        % AND M1/M2 ARE THE CHECKS FOR THAT. ONLY THE SLOTS THAT EXIST ARE
        % CHECKED HERE.
        if isempty(h), continue; end
        if numel(unique(h))~=1, n_inh = n_inh + 1; end
    end
end
R = local_row(R,{'M5','the six arms of a slot see the SAME observation', ...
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
% ---- M8: THE THREE TABLES EXIST AND COVER THE CONDITIONS ---------------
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
for s = {'TIV-006','TIV-007'}
    if ~contains(txt,s{1}), ok9 = false; d9{end+1} = sprintf('the card does not mention %s',s{1}); end %#ok<AGROW>
end
R = local_row(R,{'M9','the card declares the two premises (TIV-006, TIV-007)', ...
    local_list(d9), local_verdict(ok9)});
% ---- M10: THE SOURCE HASHES ARE ON DISK AND MATCH ----------------------
csvf = fullfile(C.root,'source_sha256.csv');
ok10 = exist(csvf,'file')==2; d10 = {};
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
    end
else
    d10{end+1} = 'source_sha256.csv MISSING';
end
R = local_row(R,{'M10','the frozen source hashes are on disk and match', ...
    local_list(d10), local_verdict(ok10)});

R.n_pass = sum(strcmp(R.rows(:,4),'PASS'));
R.n_fail = sum(strcmp(R.rows(:,4),'FAIL'));
% ---- the verdict file -------------------------------------------------
fn = fullfile(C.root,'checks.txt');
fid = fopen(fn,'w','n','UTF-8');
assert(fid>0,'NT6:WRITE','cannot write %s',fn);
cleanup = onCleanup(@() fclose(fid));
fprintf(fid,'# EXP-20261120-NTN-SIX-ARM -- THE MAIN GATES (CARD Sec.10)\n');
fprintf(fid,'# the identity = %s\n',C.identity);
fprintf(fid,'# the_written_at = %s\n',datestr(now,'yyyy-mm-dd HH:MM:SS'));
fprintf(fid,'# the_rows_of_the_delivered_table = %d\n',size(D,1));
fprintf(fid,'# the_verdict = %d PASS / %d FAIL\n',R.n_pass,R.n_fail);
for i = 1:size(R.rows,1)
    fprintf(fid,'%-4s %-52s | %-34s | %s\n',R.rows{i,1},R.rows{i,2},R.rows{i,3},R.rows{i,4});
end
fprintf('  CHECKS: %s (%d PASS, %d FAIL)\n',fn,R.n_pass,R.n_fail);
end
% ------------------------------------------------------------------------
function R = local_row(R, r)
R.rows(end+1,:) = r(1:4);
end
function v = local_verdict(ok)
if ok, v = 'PASS'; else, v = 'FAIL'; end
end
function s = local_list(c)
if isempty(c), s = '-'; else, s = strjoin(c,'; '); if numel(s)>160, s = [s(1:160) '...']; end, end
end
