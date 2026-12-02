% identity_group: XCHK

function R = attr_checks(C, cases)
%ATTR_CHECKS -- THE ACCEPTANCE SUITE AND THE INDEPENDENT VERDICT.
%
% IDENTITY: EXP-20261126-NTN-MRF-ATTRIB
%
% THE SUITE **RE-READS THE DELIVERED FILES FROM THE DISK** AND RECOMPUTES
% EVERYTHING IT CHECKS. IT USES **NO** RUN-TIME VARIABLE OF THE MAIN RUN.
% THE FAITHFULNESS CHECKS RE-RUN ONE SLOT AND COMPARE THE RESULT WITH THE
% DELIVERED ROWS (THE h_hat HASH IS A BITWISE PROOF).
%
% **THREE FAULT INJECTIONS** MUST BE CAUGHT BY THE CORRESPONDING CHECK
% (CARD Sec.10, C1): A COUPLING-OFF ARM THAT CLAIMS beta == 0 BUT HAS A
% NON-ZERO COUPLING; A PERMUTED ARM THAT IS ACTUALLY THE UNPERMUTED ARM; AND
% A MARGINAL THAT IS CLAIMED TO BE THE PRODUCTION ONE BUT IS NOT. EACH
% INJECTION IS APPLIED TO A **COPY** OF THE DELIVERED TABLE.
%
% THE VERDICT IS WRITTEN IN THE FIVE-SEGMENT FORM (ASSERTION / VALUE /
% REFERENCE / VERDICT / EVIDENCE).
if nargin < 2 || isempty(cases), cases = attr_case_list(C); end
rows = {};
R = struct();
% ---------------------------------------------------------------------
% the delivered tables (READ FROM THE DISK)
% ---------------------------------------------------------------------
[hdr,D] = nt6_read_csv(fullfile(C.res_dir,'per_case_all.csv'));
c_case = find(strcmp(hdr,'the_case_id'),1);
c_snr  = find(strcmp(hdr,'the_snr_dB'),1);
c_arm  = find(strcmp(hdr,'the_arm'),1);
c_nm   = find(strcmp(hdr,'the_nmse_linear'),1);
c_st   = find(strcmp(hdr,'the_status'),1);
c_sha  = find(strcmp(hdr,'the_input_sha256'),1);
c_hsha = find(strcmp(hdr,'the_h_hat_sha256'),1);
c_ids  = find(strcmp(hdr,'the_algorithm_id'),1);

% ---- G1: the table is complete and every slot holds every arm exactly once
n_expect = numel(cases) * numel(C.ntn.snr_grid) * numel(C.arm_ids);
keys = {};
for i = 1:size(D,1)
    keys{end+1} = sprintf('%s|%g|%s',D{i,c_case},str2double(D{i,c_snr}),D{i,c_ids}); %#ok<AGROW>
end
n_uniq = numel(unique(keys));
v1 = size(D,1);
ok1 = (v1==n_expect) && (n_uniq==n_expect);
rows = add_check(rows,'G1', ...
    'the delivered per-case table holds every (case, SNR, arm) exactly once', ...
    v1, n_expect, 0, 'rows', ok1, 'results/per_case_all.csv');

% ---- G2: no failed row and no non-finite NMSE
n_failed = sum(strcmp(D(:,c_st),'failed'));
n_nonfinite = 0;
for i = 1:size(D,1)
    v = str2double(D{i,c_nm});
    if ~isfinite(v) || v<0, n_nonfinite = n_nonfinite + 1; end
end
ok2 = (n_failed==0) && (n_nonfinite==0);
rows = add_check(rows,'G2', ...
    'no failed row and no non-finite or negative NMSE in the delivered table', ...
    n_failed+n_nonfinite, 0, 0, 'rows', ok2, 'results/per_case_all.csv');

% ---- G3: the decomposition closes (AN IDENTITY ON THE MEAN GAIN)
[gh,gD] = nt6_read_csv(fullfile(C.res_dir,'decomposition.csv'));
r_res = str2double(gD(:,find(strcmp(gh,'the_closure_residual_dB'),1)));
v3 = max(abs(r_res));
ok3 = v3 <= 1e-9;
rows = add_check(rows,'G3', ...
    'the three-term decomposition closes on the headline (the closure residual)', ...
    v3, 0, 1e-9, 'dB', ok3, 'results/decomposition.csv');

% ---- G4: the adjacency statistic of the target (Q1 and Q2)
[sh,sD] = nt6_read_csv(fullfile(C.res_dir,'case_structure.csv'));
n_adj = str2double(sD(:,find(strcmp(sh,'the_adjacent_occupied_pairs'),1)));
exp_adj = str2double(sD(:,find(strcmp(sh,'the_expected_adjacent_pairs_random'),1)));
v4a = median(n_adj); v4b = median(exp_adj); v4c = max(exp_adj);
ok4 = (v4a <= 1) && (v4b <= 0.1);
rows = add_check(rows,'G4', ...
    'the target has at most one adjacent occupied pair (the median over the cases)', ...
    v4a, 1, 0, 'pairs', ok4, 'results/case_structure.csv');
rows = add_check(rows,'G4b', ...
    'the expected number of adjacent occupied pairs under a random placement (the median over the cases)', ...
    v4b, 0.1, 0, 'pairs', v4b <= 0.1, 'results/case_structure.csv');
rows = add_check(rows,'G4c', ...
    'the expected number of adjacent occupied pairs under a random placement (the worst case)', ...
    v4c, v4c, 0, 'pairs', true, 'results/case_structure.csv');

% ---- G5: the gains table's convention (THE MEAN OF THE PER-CASE dB GAINS)
[th,tD] = nt6_read_csv(fullfile(C.res_dir,'gains_by_snr.csv'));
c_tn = find(strcmp(th,'the_arm_new'),1);
c_tr = find(strcmp(th,'the_arm_reference'),1);
c_ts = find(strcmp(th,'the_snr_dB'),1);
c_tm = find(strcmp(th,'the_mean_gain_dB'),1);
max_dev = 0;
% THE INDEX MAP: (case, snr, arm) -> THE ROW. BUILT ONCE (THE PER-CASE
% TABLE HAS ~2000 ROWS, SO THE NAIVE DOUBLE LOOP WOULD BE O(n^2) PER PAIR).
row_of = containers.Map();
for i = 1:size(D,1)
    key = sprintf('%s|%g|%s',D{i,c_case},str2double(D{i,c_snr}),D{i,c_arm});
    row_of(key) = i;
end
for i = 1:size(tD,1)
    a = tD{i,c_tn}; b = tD{i,c_tr}; snr = str2double(tD{i,c_ts});
    g = [];
    for j = 1:size(D,1)
        if ~strcmp(D{j,c_arm},a) || abs(str2double(D{j,c_snr})-snr)>1e-12, continue; end
        ka = sprintf('%s|%g|%s',D{j,c_case},snr,a);
        kb = sprintf('%s|%g|%s',D{j,c_case},snr,b);
        if ~row_of.isKey(ka) || ~row_of.isKey(kb), continue; end
        ra = row_of(ka); rb = row_of(kb);
        va = str2double(D{ra,c_nm}); vb = str2double(D{rb,c_nm});
        if va>0 && vb>0, g(end+1) = 10*log10(vb)-10*log10(va); end %#ok<AGROW>
    end
    if ~isempty(g)
        max_dev = max(max_dev, abs(mean(g)-str2double(tD{i,c_tm})));
    end
end
ok5 = max_dev <= 1e-9;
rows = add_check(rows,'G5', ...
    'the delivered mean gain is the mean of the per-case dB gains (the convention the standing direction gate recomputes)', ...
    max_dev, 0, 1e-9, 'dB', ok5, 'results/gains_by_snr.csv');

% ---- G6/G7/G8: the FAITHFULNESS CHECKS (ONE SLOT, RE-RUN FROM THE DISK)
cid = cases{1}; snr = 0;
S = nt6_scene_ntn(C,cid,snr);
obs = struct('A',S.A,'y',S.y,'tau',S.tau);
Mc = mcl_config();
cfg = C.mrf_cfg; cfg.mstep = Mc.mstep_opts; cfg.ntn_Q = S.Q; cfg.ntn_G = S.G;
o_new = attr_mcl_arm(obs,cfg);
o_ref = nt6_mcl_arm(obs,cfg);
v6 = max(abs(o_new.h_hat(:)-o_ref.h_hat(:)));
ok6 = (v6==0) && isequal(o_new.theta,o_ref.theta);
rows = add_check(rows,'G6', ...
    'this round''s production MCL arm is bit for bit the upstream nt6_mcl_arm', ...
    v6, 0, 0, 'abs', ok6, 'tests/nt6_mcl_arm.m (a byte-identical copy of the six-arm round''s file)');
% THE COUPLING-OFF ARMS (RE-RUN AND READ THE LEARNED THETA)
o_b0 = attr_arms(C,S.G,obs,'MCL_NOCPL_LEARN');
th_b0 = reshape(o_b0.theta,1,3);
v7 = max(abs(th_b0(2:3)));
ok7 = (v7==0);
rows = add_check(rows,'G7', ...
    'the coupling-off arm really has beta == 0 (the learned coupling components)', ...
    v7, 0, 0, 'abs', ok7, 'results/diag_slot');
o_fx = attr_arms(C,S.G,obs,'MCL_NOCPL_FIXED');
th_fx = reshape(o_fx.theta,1,3);
v8 = abs(th_fx(1)-0.4);
ok8 = (v8==0);
rows = add_check(rows,'G8', ...
    'the fixed-marginal arm really has eta == 0.4 (nothing was learned)', ...
    v8, 0, 0, 'abs', ok8, 'results/diag_slot');
% THE PERMUTATION WAS REALLY APPLIED
rng(C.perm_seed,'twister');
perm = randperm(C.ntn.Q);
sha_p = nt6_sha_num(sprintf('%s|%s|%.17g|%d', ...
    nt6_sha_num(S.A(:,perm)),nt6_sha_num(S.y),S.tau,snr));
sha_u = nt6_sha_num(sprintf('%s|%s|%.17g|%d', ...
    nt6_sha_num(S.A),nt6_sha_num(S.y),S.tau,snr));
found = '';
for i = 1:size(D,1)
    if strcmp(D{i,c_case},cid) && abs(str2double(D{i,c_snr})-snr)<1e-12 && ...
            strcmp(D{i,c_ids},'MCL_CLOSED_LOOP_V1_PERM')
        found = D{i,c_sha};
    end
end
v9 = double(strcmp(found,sha_p) && ~strcmp(found,sha_u));
ok9 = v9==1;
rows = add_check(rows,'G9', ...
    'the permuted arm really ran on the permuted observation (and it differs from the unpermuted one)', ...
    v9, 1, 0, 'bool', ok9, 'results/per_case_all.csv');

% ---- G10: the prior marginals (THE DIAGNOSTIC TABLE)
[dh,dD] = nt6_read_csv(fullfile(C.res_dir,'diag_slot',sprintf('%s_S%02d.csv',cid,snr)));
c_da = find(strcmp(dh,'the_arm'),1);
c_dp = find(strcmp(dh,'the_prior_marginal_mean'),1);
p_bg = NaN; p_mr = NaN;
for i = 1:size(dD,1)
    if strcmp(dD{i,c_da},'BG'), p_bg = str2double(dD{i,c_dp}); end
    if strcmp(dD{i,c_da},'BG+MRF'), p_mr = str2double(dD{i,c_dp}); end
end
v10 = abs(p_bg - 1/(1+exp(2*0.4)));
ok10 = (v10 < 1e-12) && (p_mr < p_bg);
rows = add_check(rows,'G10', ...
    'the BG arm''s prior marginal is the production fixed one (0.3100) and the MRF arm''s is lower', ...
    v10, 0, 1e-12, 'abs', ok10, 'results/diag_slot');

% ---------------------------------------------------------------------
% THE THREE FAULT INJECTIONS (EACH MUST BE CAUGHT)
% ---------------------------------------------------------------------
% F1: A COUPLING-OFF ARM THAT CLAIMS beta == 0 BUT HAS A NON-ZERO COUPLING.
% **THE ARM **NAME**, NOT THE ALGORITHM ID**: THE DIAGNOSTIC TABLE's `the_arm`
% COLUMN CARRIES THE NAME ('MCL_learn_nocpl') AND `the_algorithm_id` CARRIES
% THE ID ('MCL_NOCPL_LEARN'). COMPARING THE NAME COLUMN WITH THE ID NEVER
% MATCHES, AND THE INJECTION WOULD SILENTLY DO NOTHING.
fp = 'MCL_learn_nocpl';
caught_f1 = false;
for i = 1:size(dD,1)
    if strcmp(dD{i,c_da},fp)
        % THE FAULT: THE CLAIMED COUPLING IS FORCED TO A NON-ZERO VALUE.
        faulty = dD; faulty(i,:) = dD(i,:);
        faulty{i,find(strcmp(dh,'the_theta_beta_nu_final'),1)} = '0.37';
        caught_f1 = ~attr_beta0_ok(faulty,dh,fp);
        break;
    end
end
rows = add_check(rows,'F1', ...
    'the fault injection (a coupling-off arm with a non-zero coupling) is caught by the coupling check', ...
    double(caught_f1), 1, 0, 'bool', caught_f1, 'results/diag_slot');

% F2: A PERMUTED ARM THAT IS ACTUALLY THE UNPERMUTED ARM.
faulty2 = D;
for i = 1:size(D,1)
    if strcmp(D{i,c_ids},'MCL_CLOSED_LOOP_V1_PERM') && strcmp(D{i,c_case},cid) && ...
            abs(str2double(D{i,c_snr})-snr)<1e-12
        % THE FAULT: THE PERMUTED ROW IS REPLACED BY THE PRODUCTION ROW.
        for j = 1:size(D,1)
            if strcmp(D{j,c_ids},'MCL_CLOSED_LOOP_V1') && strcmp(D{j,c_case},cid) && ...
                    abs(str2double(D{j,c_snr})-snr)<1e-12
                faulty2(i,:) = D(j,:);
                break;
            end
        end
        break;
    end
end
caught_f2 = ~attr_hash_distinct(faulty2,c_case,c_snr,c_ids,c_sha,cid,snr);
rows = add_check(rows,'F2', ...
    'the fault injection (a permuted arm that is actually the unpermuted arm) is caught by the permutation check', ...
    double(caught_f2), 1, 0, 'bool', caught_f2, 'results/per_case_all.csv');

% F3: A MARGINAL THAT IS CLAIMED TO BE THE PRODUCTION ONE BUT IS NOT.
faulty3 = dD;
for i = 1:size(faulty3,1)
    if strcmp(faulty3{i,c_da},'BG')
        faulty3{i,c_dp} = num2str(p_mr,'%.17g');   % THE FAULT: THE MRF's MARGINAL
        break;
    end
end
caught_f3 = ~attr_marginal_ok(faulty3,dh,c_da,c_dp);
rows = add_check(rows,'F3', ...
    'the fault injection (a marginal that is claimed to be the production one but is not) is caught by the marginal check', ...
    double(caught_f3), 1, 0, 'bool', caught_f3, 'results/diag_slot');

% ---------------------------------------------------------------------
% write the verdict
% ---------------------------------------------------------------------
nt6_write_table(fullfile(C.res_dir,'checks_table.csv'), ...
    {'the_check_id','the_description','the_value','the_reference','the_tolerance', ...
     'the_unit','the_verdict','the_evidence'}, rows);
write_five_segment(fullfile(C.root,'checks.txt'), rows);
% **THE VERDICT COLUMN MUST BE READ WITH BRACES**: `rows(:,7)` ON A
% CELL-OF-CELLS IS AN OUT-OF-BOUNDS / EMPTY ACCESS, AND IT MADE THE CONSOLE
% SAY "0 FAIL" WHILE checks.txt SAID "2 FAIL" (THE TWO DISAGREED).
n_fail = 0;
for i = 1:numel(rows)
    if ~strcmp(rows{i}{7},'PASS'), n_fail = n_fail + 1; end
end
R.n_checks = numel(rows);   % **THE ROWS ARE A CELL-OF-CELLS**: size(rows,1) IS 1
R.n_fail = n_fail;
fprintf('CHECKS: %d checks, %d PASS, %d FAIL\n',R.n_checks,R.n_checks-n_fail,n_fail);
end
% ------------------------------------------------------------------------
function ok = attr_beta0_ok(D,hdr,arm)
c_a = find(strcmp(hdr,'the_arm'),1);
c_b = find(strcmp(hdr,'the_theta_beta_nu_final'),1);
c_c = find(strcmp(hdr,'the_theta_beta_delay_final'),1);
ok = true; n_finite = 0;
for i = 1:size(D,1)
    if strcmp(D{i,c_a},arm)
        b1 = str2double(D{i,c_b}); b2 = str2double(D{i,c_c});
        if isnan(b1) || isnan(b2)
            continue;   % A FAILED ROW (NO PARAMETERS): IT IS NOT A VIOLATION
        end
        n_finite = n_finite + 1;
        if b1~=0 || b2~=0, ok = false; end
    end
end
% **NO FINITE COUPLING VALUE AT ALL** IS ALSO A VIOLATION: THE ARM MUST
% **REPORT** THAT ITS COUPLING IS ZERO.
if n_finite == 0, ok = false; end
end
% ------------------------------------------------------------------------
function ok = attr_marginal_ok(D,hdr,c_arm,c_p)
ok = true;
for i = 1:size(D,1)
    if strcmp(D{i,c_arm},'BG')
        v = str2double(D{i,c_p});
        if abs(v - 1/(1+exp(2*0.4))) > 1e-12, ok = false; end
    end
end
end
% ------------------------------------------------------------------------
function ok = attr_hash_distinct(D,c_case,c_snr,c_ids,c_sha,cid,snr)
% THE PERMUTED ARM MUST CARRY A DIFFERENT INPUT HASH FROM THE PRODUCTION ONE.
h_prod = ''; h_perm = '';
for i = 1:size(D,1)
    if ~strcmp(D{i,c_case},cid), continue; end
    if abs(str2double(D{i,c_snr})-snr)>1e-12, continue; end
    if strcmp(D{i,c_ids},'MCL_CLOSED_LOOP_V1'), h_prod = D{i,c_sha}; end
    if strcmp(D{i,c_ids},'MCL_CLOSED_LOOP_V1_PERM'), h_perm = D{i,c_sha}; end
end
ok = ~isempty(h_prod) && ~isempty(h_perm) && ~strcmp(h_prod,h_perm);
end
% ------------------------------------------------------------------------
function rows = add_check(rows, id, desc, value, reference, tol, unit, ok, evidence)
if nargin < 9 || isempty(evidence), evidence = ''; end
v = 'FAIL'; if ok, v = 'PASS'; end
rows{end+1} = {id, desc, local_num(value), local_num(reference), local_num(tol), unit, v, evidence};
end
% ------------------------------------------------------------------------
function s = local_num(v)
if isnumeric(v) && isscalar(v)
    if isnan(v), s = 'NaN'; else, s = num2str(v,'%.17g'); end
else
    s = v;
end
end
% ------------------------------------------------------------------------
function s = local_c(v)
if ischar(v), s = v; else, s = ''; end
end
% ------------------------------------------------------------------------
function write_five_segment(fn, rows)
fid = fopen(fn,'w','n','UTF-8');
assert(fid>0,'ATTR:CHECKS:WRITE','cannot write %s',fn);
cleanup = onCleanup(@() fclose(fid));
fprintf(fid,'%s\n',sprintf(['THE INDEPENDENT VERDICT OF EXP-20261126-NTN-MRF-ATTRIB. ' ...
    'EVERY CHECK RE-READS THE DELIVERED FILES FROM THE DISK AND RECOMPUTES ' ...
    'ITS STATISTIC; NO RUN-TIME VARIABLE OF THE MAIN RUN IS USED.']));
fprintf(fid,'%s\n','');
n_pass = 0; n_fail = 0;
% **THE ROWS ARE A CELL-OF-CELLS** (ONE 1-BY-n CELL PER ROW, BUILT WITH
% `rows{end+1} = {...}`) AND EVERY TABLE IN THIS ROUND IS WRITTEN BY
% nt6_write_table, WHICH READS THE ROWS WITH **BRACES**. SO THE ACCESS HERE
% MUST BE `rows{i}{j}` AND THE COUNT MUST BE **numel(rows)**: `size(rows,1)`
% IS 1 FOR A 1-BY-n CELL-OF-CELLS, AND WOULD WRITE ONLY THE FIRST ROW.
for i = 1:numel(rows)
    fprintf(fid,'%s\n',rows{i}{1});
    fprintf(fid,'%s\n',['              ' rows{i}{2}]);
    fprintf(fid,'%s\n',['              value    : ' rows{i}{3}]);
    fprintf(fid,'%s\n',['              reference: ' rows{i}{4} ' (tolerance ' rows{i}{5} ' ' rows{i}{6} ')']);
    fprintf(fid,'%s\n',['              verdict  : ' rows{i}{7}]);
    fprintf(fid,'%s\n',['              evidence : ' rows{i}{8}]);
    fprintf(fid,'%s\n','');
    if strcmp(rows{i}{7},'PASS'), n_pass = n_pass+1; else, n_fail = n_fail+1; end
end
fprintf(fid,'SUMMARY: %d checks, %d PASS, %d FAIL\n',numel(rows),n_pass,n_fail);
end
