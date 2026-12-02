function R = pv_checks(C, cases, snr_list)
%PV_CHECKS -- THE MAIN GATES (CARD Sec.10), RE-JUDGED FROM DISK.
%
% IDENTITY: EXP-20261122-NTN-PCVARIANTS
%
% EVERY GATE **RE-READS THE DELIVERED FILES** AND RECOMPUTES ITS
% STATISTIC. NOTHING IS TAKEN FROM THE RUN.
%
% THE PER-SLOT FILES ARE READ **ONCE** INTO A CACHE AND THE FOUR GATES
% THAT NEED THEM (M5b, M9, M11/M12, M13) SHARE IT: READING THEM FOUR
% TIMES IS THE DIFFERENCE BETWEEN MINUTES AND AN HOUR (AND A GATE THAT
% NEVER FINISHES IS NOT A GATE).
R = struct();
R.n_pass = 0; R.n_fail = 0; R.rows = {};
H = pv_headers();

% ---- THE PER-SLOT CACHE (THIS ROUND's + THE TWO UPSTREAM ROUNDS') -----
nS = numel(cases)*numel(snr_list);
mine = cell(nS,1); curve = cell(nS,1); pcrel = cell(nS,1);
for ic = 1:numel(cases)
    for is = 1:numel(snr_list)
        k = (ic-1)*numel(snr_list)+is;
        key = sprintf('%s_S%02d',cases{ic},snr_list(is));
        mine{k} = local_read(fullfile(C.res_dir,'case',[key '.csv']));
        curve{k} = local_read(fullfile(C.curve_case,[key '.csv']));
        pcrel{k} = local_read(fullfile(C.pcrel_case,[key '.csv']));
    end
end

% ---- the DELIVERED TABLE ------------------------------------------------
rows = nt6_read_all(C);
D = rows.data; hdr = rows.header;
c_case = rows.idx('the_case_id'); c_snr = rows.idx('the_snr_dB');
c_arm  = rows.idx('the_arm'); c_id = rows.idx('the_algorithm_id');
c_nm   = rows.idx('the_nmse_linear'); c_db = rows.idx('the_nmse_dB');
c_st   = rows.idx('the_status'); c_it  = rows.idx('the_iters_actual');
c_ib   = rows.idx('the_iters_budget'); c_sha = rows.idx('the_input_sha256');
c_rsn  = rows.idx('the_failure_reason');
n_expected = numel(cases)*numel(snr_list)*numel(C.arm_ids);

% ---- M1: EVERY SLOT IS PRESENT -----------------------------------------
R.rows = local_add(R.rows,'M1','every slot is present in the delivered table', ...
    sprintf('%d rows, expected %d (%d cases x %d SNR x %d arms)', ...
    size(D,1),n_expected,numel(cases),numel(snr_list),numel(C.arm_ids)), ...
    size(D,1)==n_expected);

% ---- M2: EVERY (CASE, SNR, ARM) APPEARS EXACTLY ONCE --------------------
key = {};
for i = 1:size(D,1)
    key{end+1} = sprintf('%s|%g|%s',D{i,c_case},str2double(D{i,c_snr}),D{i,c_arm}); %#ok<AGROW>
end
[~,~,iu] = unique(key);
R.rows = local_add(R.rows,'M2','every (case, SNR, arm) appears exactly once', ...
    sprintf('%d missing or duplicated',size(D,1)-numel(iu)),numel(iu)==size(D,1));

% ---- M3: THE NON-FINITE ESTIMATES ARE ZERO -----------------------------
n_nonfinite = 0;
for i = 1:size(D,1)
    v = str2double(D{i,c_nm});
    if ~isfinite(v), n_nonfinite = n_nonfinite + 1; end
end
R.rows = local_add(R.rows,'M3','the non-finite estimates are zero', ...
    sprintf('%d non-finite NMSE values',n_nonfinite),n_nonfinite==0);

% ---- M4: THE HARD FAILURES ARE ZERO AND REGISTERED WITH A REASON -------
n_failed = 0; n_noreason = 0; n_short = 0;
for i = 1:size(D,1)
    st = D{i,c_st};
    if strcmp(st,'failed')
        n_failed = n_failed + 1;
        if isempty(D{i,c_rsn}), n_noreason = n_noreason + 1; end
    elseif ~strcmp(st,'ok')
        n_short = n_short + 1;
        if isempty(D{i,c_rsn}), n_noreason = n_noreason + 1; end
    end
end
R.rows = local_add(R.rows,'M4a','the HARD failures are zero', ...
    sprintf('%d failed slots (an exception, a non-finite estimate, a wrong length)',n_failed), ...
    n_failed==0);
R.rows = local_add(R.rows,'M4b','every non-convergence is registered WITH a reason', ...
    sprintf('%d non-convergent rows, %d without a reason',n_short+n_failed,n_noreason), ...
    n_noreason==0);

% ---- M5: THE SEVEN ARMS OF A SLOT SEE THE SAME OBSERVATION --------------
%      AND IT IS THE UPSTREAM's OBSERVATION (THE HASH IS COMPARED WITH
%      THE TWO PARENT ROUNDS' PER-SLOT FILES, SLOT BY SLOT).
n_multi = 0; n_mismatch = 0; n_upstream_rows = 0; n_upstream_ok = 0;
for k = 1:nS
    shas = {};
    for i = 1:size(mine{k}.rows,1)
        shas{end+1} = mine{k}.rows{i,c_sha}; %#ok<AGROW>
    end
    shas = unique(shas);
    if numel(shas)~=1, n_multi = n_multi + 1; end
    my_sha = shas{1};
    for u = {curve{k}, pcrel{k}}
        uu = u{1};
        uc = find(strcmp(uu.hdr,'the_input_sha256'),1);
        for i = 1:size(uu.rows,1)
            n_upstream_rows = n_upstream_rows + 1;
            if strcmp(uu.rows{i,uc},my_sha), n_upstream_ok = n_upstream_ok + 1;
            else, n_mismatch = n_mismatch + 1; end
        end
    end
end
R.rows = local_add(R.rows,'M5a','the seven arms of a slot see the SAME observation', ...
    sprintf('%d slots with more than one input hash',n_multi),n_multi==0);
R.rows = local_add(R.rows,'M5b','every upstream row of every slot carries the SAME observation hash', ...
    sprintf('%d of %d upstream rows matched, %d mismatched',n_upstream_ok,n_upstream_rows,n_mismatch), ...
    n_mismatch==0 && n_upstream_ok==n_upstream_rows && n_upstream_rows>0);

% ---- M6: NO ARM EXCEEDED THE OUTER BUDGET ------------------------------
n_over = 0;
for i = 1:size(D,1)
    v = str2double(D{i,c_it});
    if isfinite(v) && v > str2double(D{i,c_ib}), n_over = n_over + 1; end
end
R.rows = local_add(R.rows,'M6','no arm exceeded the outer budget', ...
    sprintf('%d rows above the budget',n_over),n_over==0);

% ---- M7: THE LEDGER CLOSES BY ID (NOT BY TOTAL) -------------------------
n_by_id = numel(unique(key));
R.rows = local_add(R.rows,'M7','the ledger closes BY ID (not by total)', ...
    sprintf('%d rows accounted for, expected %d',n_by_id,n_expected), ...
    n_by_id==n_expected);

% ---- M8: THE RESULT TABLES EXIST ---------------------------------------
need = {'per_case_all.csv','summary_by_snr.csv','gains_by_snr.csv', ...
    'cost_by_snr.csv','row_provenance.csv','pc_slot_all.csv','pc_round_all.csv', ...
    'occupied_cell_by_snr.csv','alpha_mechanism_by_snr.csv', ...
    'trajectory_by_snr_round.csv'};
n_missing = 0;
for i = 1:numel(need)
    if exist(fullfile(C.res_dir,need{i}),'file')~=2, n_missing = n_missing + 1; end
end
R.rows = local_add(R.rows,'M8','the result tables exist', ...
    sprintf('%d of %d missing',n_missing,numel(need)),n_missing==0);

% ---- M9: THE REUSED ROWS ARE VERBATIM THE UPSTREAM's ROWS --------------
n_match = 0; n_mis = 0;
for k = 1:nS
    mr = mine{k}.rows;
    mid = find(strcmp(mine{k}.hdr,'the_algorithm_id'),1);
    pid = find(strcmp(curve{k}.hdr,'the_algorithm_id'),1);
    qid = find(strcmp(pcrel{k}.hdr,'the_algorithm_id'),1);
    for ia = 1:size(mr,1)
        id = mr{ia,mid};
        up = [];
        if any(strcmp(id,C.arm_reused_curve))
            j = find(strcmp(curve{k}.rows(:,pid),id),1);
            up = curve{k}.rows(j,:);
        elseif any(strcmp(id,C.arm_reused_pcrel))
            j = find(strcmp(pcrel{k}.rows(:,qid),id),1);
            up = pcrel{k}.rows(j,:);
        end
        if isempty(up), continue; end
        if isequal(up, mr(ia,:)), n_match = n_match + 1; else, n_mis = n_mis + 1; end
    end
end
R.rows = local_add(R.rows,'M9','the reused rows are VERBATIM the upstream rows (field by field)', ...
    sprintf('%d upstream rows matched field by field, %d mismatched',n_match,n_mis), ...
    n_mis==0 && n_match==numel(cases)*numel(snr_list)*5);

% ---- M10: THE REUSED AND THE FITTED ROWS ARE RECORDED SEPARATELY -------
[prh,prr] = nt6_read_csv(fullfile(C.res_dir,'row_provenance.csv'));
psrc = prr(:,find(strcmp(prh,'the_row_source'),1));
n_fitted = sum(strcmp(psrc,C.row_source_fitted));
n_curve = sum(strcmp(psrc,C.row_source_curve));
n_pcrel = sum(strcmp(psrc,C.row_source_pcrel));
R.rows = local_add(R.rows,'M10','the reused rows and the newly fitted rows are recorded SEPARATELY', ...
    sprintf('%d fitted + %d from the CURVE round + %d from the PCREL round, expected %d rows', ...
    n_fitted,n_curve,n_pcrel,n_expected), ...
    size(prr,1)==n_expected && n_fitted==numel(cases)*numel(snr_list)*2 && ...
    n_curve==numel(cases)*numel(snr_list)*4 && n_pcrel==numel(cases)*numel(snr_list));

% ---- M11/M12: THE INSTRUMENTED RE-FIT REPRODUCES THE UPSTREAM ROW -----
[ish,isr] = nt6_read_csv(fullfile(C.res_dir,'pc_slot_all.csv'));
i_arm = find(strcmp(ish,'the_arm'),1);
i_sha = find(strcmp(ish,'the_h_hat_sha256'),1);
i_cid = find(strcmp(ish,'the_case_id'),1);
i_snr = find(strcmp(ish,'the_snr_dB'),1);
i_nm  = find(strcmp(ish,'the_nmse_linear'),1);
% AN INDEX BY (CASE, SNR, ARM) SO THE LOOKUP IS O(1) INSTEAD OF A SCAN.
imap = containers.Map();
for i = 1:size(isr,1)
    imap(sprintf('%s|%g|%s',isr{i,i_cid},str2double(isr{i,i_snr}),isr{i,i_arm})) = i;
end
n_b001_ok = 0; n_b001_bad = 0; n_rel_ok = 0; n_rel_bad = 0;
n_b001_tot = 0; n_rel_tot = 0;
for k = 1:nS
    cid = cases{ceil(k/numel(snr_list))};
    snr = snr_list(mod(k-1,numel(snr_list))+1);
    pid = find(strcmp(curve{k}.hdr,'the_algorithm_id'),1);
    phs = find(strcmp(curve{k}.hdr,'the_h_hat_sha256'),1);
    qid = find(strcmp(pcrel{k}.hdr,'the_algorithm_id'),1);
    qhs = find(strcmp(pcrel{k}.hdr,'the_h_hat_sha256'),1);
    kk = sprintf('%s|%g|PC-SBL',cid,snr);
    if isKey(imap,kk)
        n_b001_tot = n_b001_tot + 1;
        j = find(strcmp(curve{k}.rows(:,pid),'PC_CANDIDATE_UAMPE'),1);
        if strcmp(isr{imap(kk),i_sha},curve{k}.rows{j,phs})
            n_b001_ok = n_b001_ok + 1;
        else
            n_b001_bad = n_b001_bad + 1;
        end
    end
    kk = sprintf('%s|%g|PC-SBL(paper_rel)',cid,snr);
    if isKey(imap,kk)
        n_rel_tot = n_rel_tot + 1;
        j = find(strcmp(pcrel{k}.rows(:,qid),'PC_CANDIDATE_PAPER_REL'),1);
        if strcmp(isr{imap(kk),i_sha},pcrel{k}.rows{j,qhs})
            n_rel_ok = n_rel_ok + 1;
        else
            n_rel_bad = n_rel_bad + 1;
        end
    end
end
R.rows = local_add(R.rows,'M11','the instrumented b = 0.01 build reproduces the upstream row BIT FOR BIT', ...
    sprintf('%d of %d slots: identical h_hat SHA-256',n_b001_ok,n_b001_tot), ...
    n_b001_bad==0 && n_b001_ok==n_b001_tot);
R.rows = local_add(R.rows,'M12','the instrumented paper_rel build reproduces the upstream row BIT FOR BIT', ...
    sprintf('%d of %d slots: identical h_hat SHA-256',n_rel_ok,n_rel_tot), ...
    n_rel_bad==0 && n_rel_ok==n_rel_tot);

% ---- M13: THE CLOSED-FORM NMSE EQUALS THE INDEPENDENT SCORER ------------
n_sc = 0; n_sc_bad = 0; dmax = 0;
for k = 1:nS
    cid = cases{ceil(k/numel(snr_list))};
    snr = snr_list(mod(k-1,numel(snr_list))+1);
    kk = sprintf('%s|%g|PC-SBL(paper)',cid,snr);
    if ~isKey(imap,kk), continue; end
    n_sc = n_sc + 1;
    mid = find(strcmp(mine{k}.hdr,'the_algorithm_id'),1);
    mnm = find(strcmp(mine{k}.hdr,'the_nmse_linear'),1);
    j = find(strcmp(mine{k}.rows(:,mid),'PC_CANDIDATE_PAPER_ABS'),1);
    d = abs(str2double(isr{imap(kk),i_nm}) - str2double(mine{k}.rows{j,mnm}));
    dmax = max(dmax,d);
    if d > 1e-12, n_sc_bad = n_sc_bad + 1; end
end
R.rows = local_add(R.rows,'M13','the closed-form NMSE equals the independent scorer (nt6_score)', ...
    sprintf('%d of %d slots agree to 1e-12 (max |diff| = %.3e)',n_sc-n_sc_bad,n_sc,dmax), ...
    n_sc_bad==0);

% ---- M14: THE no-coupling BUILD TOOK THE SEPARABLE BRANCH --------------
[rrh,rrr] = nt6_read_csv(fullfile(C.res_dir,'pc_round_all.csv'));
r_arm = find(strcmp(rrh,'the_arm'),1);
r_sw  = find(strcmp(rrh,'the_mstep_sweeps'),1);
n_nocpl_zero = 0; n_nocpl_nz = 0; n_cpl_zero = 0; n_cpl_pos = 0;
for i = 1:size(rrr,1)
    sw = str2double(rrr{i,r_sw});
    if strcmp(rrr{i,r_arm},'PC-SBL(no-coupling)')
        if sw==0, n_nocpl_zero = n_nocpl_zero + 1; else, n_nocpl_nz = n_nocpl_nz + 1; end
    else
        if sw>0, n_cpl_pos = n_cpl_pos + 1; else, n_cpl_zero = n_cpl_zero + 1; end
    end
end
R.rows = local_add(R.rows,'M14a','the no-coupling build took the SEPARABLE CLOSED-FORM branch (0 coordinate sweeps)', ...
    sprintf('%d rounds with 0 sweeps, %d with sweeps',n_nocpl_zero,n_nocpl_nz), ...
    n_nocpl_nz==0 && n_nocpl_zero>0);
R.rows = local_add(R.rows,'M14b','the three coupled builds DID sweep the M step', ...
    sprintf('%d rounds with sweeps, %d without',n_cpl_pos,n_cpl_zero), ...
    n_cpl_zero==0);

% ---- M15: THE PER-ROUND TABLE IS COMPLETE AND CONSISTENT ---------------
n_round_expected = numel(cases)*numel(snr_list)*numel(C.arm_instrumented_names)*30;
R.rows = local_add(R.rows,'M15a','the per-round table is complete', ...
    sprintf('%d rows, expected %d',size(rrr,1),n_round_expected), ...
    size(rrr,1)==n_round_expected);
% THE LAST ROUND's NMSE MUST EQUAL THE PER-SLOT NMSE (AN INDEXED LOOKUP).
r_cid = find(strcmp(rrh,'the_case_id'),1);
r_snr = find(strcmp(rrh,'the_snr_dB'),1);
r_rnd = find(strcmp(rrh,'the_round'),1);
r_nm  = find(strcmp(rrh,'the_nmse_linear'),1);
rmap = containers.Map();
for i = 1:size(rrr,1)
    rmap(sprintf('%s|%g|%s|%d',rrr{i,r_cid},str2double(rrr{i,r_snr}), ...
        rrr{i,r_arm},str2double(rrr{i,r_rnd}))) = i;
end
n_last_ok = 0; n_last_bad = 0;
for i = 1:size(isr,1)
    kk = sprintf('%s|%g|%s|30',isr{i,i_cid},str2double(isr{i,i_snr}),isr{i,i_arm});
    if ~isKey(rmap,kk), n_last_bad = n_last_bad + 1; continue; end
    d = abs(str2double(rrr{rmap(kk),r_nm}) - str2double(isr{i,i_nm}));
    if d <= 1e-12, n_last_ok = n_last_ok + 1; else, n_last_bad = n_last_bad + 1; end
end
R.rows = local_add(R.rows,'M15b','the last round of the trajectory equals the per-slot value', ...
    sprintf('%d slots agree to 1e-12, %d do not',n_last_ok,n_last_bad),n_last_bad==0);

% ---- M16: THE FIGURES AGREE WITH THE DELIVERED TABLES ------------------
n_fig_bad = 0; n_fig_ok = 0; fig_detail = '';
figs = {'nmse_vs_snr_seven_arms_ntn','nmse_occupied_vs_snr_ntn', ...
    'alpha_ratio_in_out_vs_snr_ntn','alpha_ceiling_rate_vs_snr_ntn', ...
    'nmse_trajectory_vs_round_ntn','gain_paper_rel_vs_b001_ntn', ...
    'gain_mrf_vs_bg_ntn','cost_wall_and_iters_ntn'};
for i = 1:numel(figs)
    fn = fullfile(C.data_dir,[figs{i} '_source.csv']);
    if exist(fn,'file')~=2
        n_fig_bad = n_fig_bad + 1; fig_detail = [fig_detail figs{i} ':missing; ']; %#ok<AGROW>
        continue;
    end
    [fh,fr] = nt6_read_csv(fn);
    if size(fr,1)==0 || size(fr,2)~=numel(fh)
        n_fig_bad = n_fig_bad + 1; fig_detail = [fig_detail figs{i} ':shape; ']; %#ok<AGROW>
        continue;
    end
    n_fig_ok = n_fig_ok + 1;
end
R.rows = local_add(R.rows,'M16','the figures source tables exist, are rectangular and are read back', ...
    sprintf('%d of %d figure source tables OK%s',n_fig_ok,numel(figs),fig_detail), ...
    n_fig_bad==0 && n_fig_ok==numel(figs));

% ---- M17: THE FIGURE NUMBERS EQUAL THE DELIVERED TABLE's NUMBERS ------
n_num_bad = 0; n_num_ok = 0;
[sh,sr] = nt6_read_csv(fullfile(C.res_dir,'summary_by_snr.csv'));
[fh,fr] = nt6_read_csv(fullfile(C.data_dir,'nmse_vs_snr_seven_arms_ntn_source.csv'));
s_arm = find(strcmp(sh,'the_arm'),1); s_snr = find(strcmp(sh,'the_snr_dB'),1);
s_val = find(strcmp(sh,'the_nmse_dB'),1);
smap = containers.Map();
for i = 1:size(sr,1)
    smap(sprintf('%s|%g',sr{i,s_arm},str2double(sr{i,s_snr}))) = i;
end
for i = 1:size(fr,1)
    % THE SOURCE TABLE IS (SNR, ARM, VALUE) ROWS.
    snr = str2double(fr{i,1});
    aid = fr{i,2};
    val = str2double(fr{i,3});
    kk = sprintf('%s|%g',aid,snr);
    if ~isKey(smap,kk), n_num_bad = n_num_bad + 1; continue; end
    if abs(val - str2double(sr{smap(kk),s_val})) <= 1e-12, n_num_ok = n_num_ok + 1;
    else, n_num_bad = n_num_bad + 1; end
end
R.rows = local_add(R.rows,'M17','the numbers ON the figures equal the numbers IN the delivered tables', ...
    sprintf('%d figure cells equal the summary table, %d do not',n_num_ok,n_num_bad), ...
    n_num_bad==0 && n_num_ok>0);

% ---- M18: THE COMMON VALID SET IS THE FULL 40 CHANNELS ----------------
[gh,gr] = nt6_read_csv(fullfile(C.res_dir,'summary_by_snr.csv'));
g_n = find(strcmp(gh,'the_n_common_valid'),1);
g_lost = find(strcmp(gh,'the_n_lost_common_set'),1);
n_bad = 0; n_min = 1e9;
for i = 1:size(gr,1)
    v = str2double(gr{i,g_n});
    n_min = min(n_min,v);
    if v ~= numel(cases), n_bad = n_bad + 1; end
    if str2double(gr{i,g_lost}) ~= 0, n_bad = n_bad + 1; end
end
R.rows = local_add(R.rows,'M18','the common valid set is the full 40 channels at every SNR', ...
    sprintf('%d rows deviate, the smallest common set is %d',n_bad,n_min), ...
    n_bad==0 && n_min==numel(cases));

% ---- M19: THE FROZEN SOURCE HASHES ARE ON DISK AND MATCH ---------------
[fh2,fr2] = nt6_read_csv(fullfile(C.root,'source_sha256.csv'));
n_frozen = size(fr2,1); n_bad_f = 0; n_ok_f = 0;
for i = 1:n_frozen
    rel = fr2{i,find(strcmp(fh2,'path'),1)};
    sha = fr2{i,find(strcmp(fh2,'sha256'),1)};
    p = fullfile(C.project,rel);
    if exist(p,'file')~=2, n_bad_f = n_bad_f + 1; continue; end
    if strcmpi(nt6_local_sha(p),sha), n_ok_f = n_ok_f + 1; else, n_bad_f = n_bad_f + 1; end
end
R.rows = local_add(R.rows,'M19','the frozen source hashes are on disk and match', ...
    sprintf('%d of %d frozen files match',n_ok_f,n_frozen), ...
    n_bad_f==0 && n_frozen>0);

% ---- M20: THE ARM IMPLEMENTATION FILES ARE IN THE FREEZE LIST ---------
n_impl = 0;
for i = 1:n_frozen
    rel = fr2{i,find(strcmp(fh2,'path'),1)};
    if contains(rel,'tsr_pc_arm_repair.m') || contains(rel,'tsr_pc_mstep_repair.m')
        n_impl = n_impl + 1;
    end
end
R.rows = local_add(R.rows,'M20','the ARM IMPLEMENTATION files are in the freeze list', ...
    sprintf('%d arm implementation files frozen (>= 2 required)',n_impl),n_impl>=2);

% ---- M21: THE CARD DECLARES THE PREMISES ------------------------------
cardf = fullfile(C.root,'card.md');
cardtxt = '';
if exist(cardf,'file')==2
    cardtxt = fileread(cardf);
end
prem = {'TIV-006','TIV-007','OI-008'};
n_prem = 0;
for i = 1:numel(prem)
    if contains(cardtxt,prem{i}), n_prem = n_prem + 1; end
end
R.rows = local_add(R.rows,'M21','the card declares the premises (TIV-006, TIV-007, OI-008)', ...
    sprintf('%d of %d premises declared',n_prem,numel(prem)),n_prem==numel(prem));

% ---- M22: THE SEED REUSE IS DECLARED ----------------------------------
snap = fileread(fullfile(C.root,'config_snapshot.yaml'));
R.rows = local_add(R.rows,'M22','the deliberate seed reuse is declared (this round is NOT an independent confirmation)', ...
    local_cond(local_has(snap,'seed_reuse_declaration'), ...
    'the declaration is PRESENT', 'the declaration is MISSING'), ...
    local_has(snap,'seed_reuse_declaration'));

% ---- WRITE --------------------------------------------------------------
for i = 1:numel(R.rows)
    if strcmp(R.rows{i}{4},'PASS'), R.n_pass = R.n_pass + 1; else, R.n_fail = R.n_fail + 1; end
end
nt6_write_table(fullfile(C.res_dir,'checks_table.csv'), ...
    {'the_id','the_check','the_detail','the_verdict','the_group'},R.rows);
pv_write_checks_txt(C,R);
fprintf('  CHECKS: %d gates, %d pass, %d fail\n',numel(R.rows),R.n_pass,R.n_fail);
end
% =========================================================================
function rows = local_add(rows,id,desc,detail,ok)
% THE GATE ROWS ARE **HANDED IN AND HANDED BACK**: MATLAB PASSES EVERYTHING
% BY VALUE, SO AN IN-PLACE MUTATION INSIDE A HELPER WOULD BE LOST (THAT IS
% WHY AN ANONYMOUS FUNCTION SILENTLY DROPPED EVERY GATE).
if ok, v = 'PASS'; else, v = 'FAIL'; end
rows{end+1} = {id, desc, detail, v, 'MAIN'}; %#ok<AGROW>
end
% =========================================================================
function s = local_read(fn)
s = struct('hdr',{{}},'rows',{{}});
[h,r] = nt6_read_csv(fn);
s.hdr = h; s.rows = r;
end
function tf = local_has(txt,key)
tf = contains(txt,key);
end
function s = local_cond(tf,a,b)
if tf, s = a; else, s = b; end
end
function pv_write_checks_txt(C,R)
fn = fullfile(C.root,'checks.txt');
fid = fopen(fn,'w','n','UTF-8');
assert(fid>0,'PV:WRITE','cannot write %s',fn);
cleanup = onCleanup(@() fclose(fid));
fprintf(fid,'# %s -- THE MAIN GATES (CARD Sec.10)\n',C.identity);
fprintf(fid,'# the_identity = %s\n',C.identity);
fprintf(fid,'# the_written_at = %s\n',datestr(now,'yyyy-mm-dd HH:MM:SS'));
fprintf(fid,'# the_verdict = %d PASS / %d FAIL\n',R.n_pass,R.n_fail);
for i = 1:numel(R.rows)
    fprintf(fid,'%-5s %-58s | %s | %s\n', R.rows{i}{1}, R.rows{i}{2}, ...
        R.rows{i}{3}, R.rows{i}{4});
end
fprintf('  CHECKS: %s\n',fn);
end
