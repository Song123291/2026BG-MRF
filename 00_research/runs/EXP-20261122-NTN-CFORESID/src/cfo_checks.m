function R = cfo_checks(C, case_list, snr_list)
%CFO_CHECKS -- THE MAIN GATES (CARD Sec.10) AND THE VERDICT FILE.
%
% IDENTITY: EXP-20261122-NTN-CFORESID
%
% THE VERDICT FILE (checks.txt) IS THE ROUND's INDEPENDENT JUDGEMENT: IT
% IS WRITTEN FROM THE **DELIVERED FILES ON DISK**, NOT FROM ANY LIVE
% STATE. EVERY GATE RE-READS ITS INPUT.
%
% THE GATES:
%   G1  THE CONTROL's OBSERVATION IS THE UPSTREAM's, BIT FOR BIT
%   G1b THE CONTROL's RESULT ROWS ARE THE UPSTREAM's, FIELD FOR FIELD
%   G2  THE NOISE IS THE SAME VECTOR IN EVERY CONDITION
%   G3  THE RESIDUAL IS REALLY THERE (AND IT IS ABSENT IN THE CONTROL)
%   G4  THE NOISE VARIANCE IS IDENTICAL ACROSS THE CONDITIONS
%   G5  THE HARD FAILURES ARE ZERO
%   G6  EVERY (CONDITION, CASE, SNR, ARM) APPEARS EXACTLY ONCE
%   G7  THE SIX ARMS OF A SLOT SEE THE SAME OBSERVATION
%   G8  NO ARM EXCEEDED THE OUTER BUDGET
%   G9  THE RESULT TABLES EXIST
%   G10 THE MRF-OVER-BG GAIN AT 0 dB SURVIVES EVERY RESIDUAL
%   G11 THE PC-SBL PLATEAU SURVIVES EVERY RESIDUAL
%   G12 THE PENALTY IS A GRID MISALIGNMENT, NOT AN ESTIMATION FAILURE
%   G13 THE HARNESS FUNCTIONS RESOLVE TO THE PARENT's src
%   G14 THE FROZEN SOURCE HASHES ARE ON DISK AND MATCH
R = struct();
R.rows = {};
conds = C.cfo.conditions;

% =======================================================================
% G1 -- THE CONTROL's OBSERVATION IS THE UPSTREAM's, BIT FOR BIT
% =======================================================================
% THE INPUT HASH IS THE SHA-256 OF {A, y, tau, snr}. IT IS A FINGERPRINT
% OF THE OBSERVATION AND IT IS SENSITIVE TO THE BLAS THREAD COUNT (THE
% LAST BITS OF A*y AND OF A*z_Q DEPEND ON THE SUMMATION ORDER), SO THE
% UPSTREAM's HASH IS ONLY REPRODUCIBLE AT THE UPSTREAM's THREAD COUNT
% (THE MATLAB DEFAULT ON THIS MACHINE, PINNED IN THE CONFIG).
up_case_dir = fullfile(C.upstream_curve,'results','case');
my_case_dir = fullfile(C.res_dir,'case','A_IDEAL');
n_hash_cmp = 0; n_hash_bad = 0; d1 = {};
if exist(up_case_dir,'dir')~=7
    d1{end+1} = 'the upstream case directory is missing'; %#ok<AGROW>
    n_hash_bad = n_hash_bad + 1;
else
    for ic = 1:numel(case_list)
        for is = 1:numel(snr_list)
            key = sprintf('%s_S%02d',case_list{ic},snr_list(is));
            fu = fullfile(up_case_dir,[key '.csv']);
            fm = fullfile(my_case_dir,[key '.csv']);
            if exist(fu,'file')~=2 || exist(fm,'file')~=2
                n_hash_bad = n_hash_bad + 1;
                d1{end+1} = sprintf('%s MISSING',key); %#ok<AGROW>
                continue;
            end
            [hu,ru] = nt6_read_csv(fu);
            [hm,rm] = nt6_read_csv(fm);
            cu = local_find(hu,'the_input_sha256');
            cm = local_find(hm,'the_input_sha256');
            n_hash_cmp = n_hash_cmp + 1;
            if ~strcmp(ru{1,cu},rm{1,cm})
                n_hash_bad = n_hash_bad + 1;
                if numel(d1)<12
                    d1{end+1} = sprintf('%s: %s vs %s',key,ru{1,cu},rm{1,cm}); %#ok<AGROW>
                end
            end
        end
    end
end
R = local_row(R,{'G1','the control observation is the upstream one, bit for bit', ...
    sprintf('%d input hashes compared, %d mismatches%s',n_hash_cmp,n_hash_bad,local_list(d1)), ...
    local_verdict(n_hash_bad==0 && n_hash_cmp>0)});

% =======================================================================
% G1b -- THE CONTROL's RESULT ROWS ARE THE UPSTREAM's, FIELD FOR FIELD
% =======================================================================
% THE TIMING COLUMNS ARE EXCLUDED (THE WALL CLOCK IS NOT A RESULT). EVERY
% OTHER COLUMN, INCLUDING THE NMSE AND THE h_hat HASH, MUST BE
% **STRING-IDENTICAL**: THE TABLES ARE WRITTEN WITH %.17g, SO AN IDENTICAL
% STRING IS AN IDENTICAL DOUBLE.
timing = {'the_wall_s','the_cost_prep_s','the_cost_solver_s'};
n_cmp = 0; n_bad = 0; d1b = {};
if exist(up_case_dir,'dir')==7
    for ic = 1:numel(case_list)
        for is = 1:numel(snr_list)
            key = sprintf('%s_S%02d',case_list{ic},snr_list(is));
            fu = fullfile(up_case_dir,[key '.csv']);
            fm = fullfile(my_case_dir,[key '.csv']);
            if exist(fu,'file')~=2 || exist(fm,'file')~=2
                n_bad = n_bad + 1;
                d1b{end+1} = sprintf('%s MISSING',key); %#ok<AGROW>
                continue;
            end
            [hu,ru] = nt6_read_csv(fu);
            [hm,rm] = nt6_read_csv(fm);
            if ~isequal(hu,hm)
                n_bad = n_bad + 1;
                d1b{end+1} = sprintf('%s HEADER MISMATCH',key); %#ok<AGROW>
                continue;
            end
            if size(ru,1)~=size(rm,1)
                n_bad = n_bad + 1;
                d1b{end+1} = sprintf('%s ROW COUNT %d vs %d',key,size(ru,1),size(rm,1)); %#ok<AGROW>
                continue;
            end
            for j = 1:numel(hu)
                if any(strcmp(hu{j},timing)), continue; end
                for i = 1:size(ru,1)
                    n_cmp = n_cmp + 1;
                    if ~strcmp(ru{i,j},rm{i,j})
                        n_bad = n_bad + 1;
                        if numel(d1b)<12
                            d1b{end+1} = sprintf('%s/%s: %s vs %s',key,hu{j}, ...
                                ru{i,j},rm{i,j}); %#ok<AGROW>
                        end
                    end
                end
            end
        end
    end
end
R = local_row(R,{'G1b','the control result rows are the upstream ones, field for field', ...
    sprintf('%d fields compared, %d mismatches%s',n_cmp,n_bad,local_list(d1b)), ...
    local_verdict(n_bad==0 && n_cmp>0)});

% =======================================================================
% G2 -- THE NOISE IS THE SAME VECTOR IN EVERY CONDITION
% =======================================================================
% THE NOISE VECTOR DEPENDS ONLY ON {A, THE SEED, P, Q}; IT IS TAKEN FROM
% THE PARENT's SCENE, NOT RE-DRAWN. ITS HASH IS DELIVERED, SO THE COMMON
% RANDOM NUMBERS PROPERTY IS CHECKABLE FROM THE FILES.
n_noise_bad = 0; n_noise_tot = 0; d2 = {};
noise0 = local_slot_map(fullfile(C.res_dir,'diag','A_IDEAL'),'the_noise_sha256');
for icn = 1:numel(conds)
    cid = conds(icn).id;
    nm = local_slot_map(fullfile(C.res_dir,'diag',cid),'the_noise_sha256');
    keys = noise0.keys;
    for i = 1:numel(keys)
        if isKey(nm,keys{i})
            n_noise_tot = n_noise_tot + 1;
            if ~strcmp(nm(keys{i}),noise0(keys{i}))
                n_noise_bad = n_noise_bad + 1;
                if numel(d2)<8, d2{end+1} = sprintf('%s %s',cid,keys{i}); end %#ok<AGROW>
            end
        end
    end
end
R = local_row(R,{'G2','the noise is the same vector in every condition', ...
    sprintf('%d slots differ, out of %d%s',n_noise_bad,n_noise_tot,local_list(d2)), ...
    local_verdict(n_noise_bad==0 && n_noise_tot>0)});

% =======================================================================
% G3 -- THE RESIDUAL IS REALLY THERE
% =======================================================================
% (a) IN THE CONTROL, NO RAY MOVES (THE ENERGY-MOVED FRACTION IS EXACTLY
%     ZERO IN EVERY CASE).
% (b) IN EVERY OTHER CONDITION, THE RESIDUAL CHANGES THE OBSERVATION IN A
%     NON-TRIVIAL SHARE OF THE SLOTS AND THE MEAN ENERGY-MOVED FRACTION
%     IS STRICTLY POSITIVE. (A PER-SLOT IDENTITY IS POSSIBLE AND
%     LEGITIMATE: WHEN NO RAY SITS NEAR A BIN BOUNDARY, A SMALL RESIDUAL
%     MOVES NOTHING, AND THE OBSERVATION IS THEN THE CONTROL's.)
n_moved_ctrl = 0;
for icn = 1:numel(conds)
    cid = conds(icn).id;
    dd = fullfile(C.res_dir,'diag',cid);
    if exist(dd,'dir')~=7, continue; end
    f = dir(fullfile(dd,'*.csv'));
    names = {f.name};
    for i = 1:numel(names)
        [h,r] = nt6_read_csv(fullfile(dd,names{i}));
        c_nmv = local_find(h,'the_n_moved');
        if strcmp(cid,'A_IDEAL')
            for k = 1:size(r,1)
                if str2double(r{k,c_nmv})~=0, n_moved_ctrl = n_moved_ctrl + 1; end
            end
        end
    end
end
R = local_row(R,{'G3a','the control condition moves no ray at all', ...
    sprintf('%d control rows with a moved ray',n_moved_ctrl), ...
    local_verdict(n_moved_ctrl==0)});

h0 = local_slot_map(fullfile(C.res_dir,'case','A_IDEAL'),'the_input_sha256');
d3 = {}; n_g3_bad = 0;
for icn = 1:numel(conds)
    cid = conds(icn).id;
    if strcmp(cid,'A_IDEAL'), continue; end
    ha = local_slot_map(fullfile(C.res_dir,'case',cid),'the_input_sha256');
    keys = h0.keys;
    n_diff = 0; n_tot = 0;
    for i = 1:numel(keys)
        if isKey(ha,keys{i})
            n_tot = n_tot + 1;
            if ~strcmp(ha(keys{i}),h0(keys{i})), n_diff = n_diff + 1; end
        end
    end
    emf = local_mean_column(fullfile(C.res_dir,'diag',cid),'the_energy_moved_frac');
    okc = (n_tot>0) && (n_diff>0) && isfinite(emf) && (emf>0);
    if ~okc, n_g3_bad = n_g3_bad + 1; end
    d3{end+1} = sprintf('%s: %d of %d slots differ, the mean energy moved is %s', ...
        cid,n_diff,n_tot,local_num2str(emf)); %#ok<AGROW>
end
R = local_row(R,{'G3b','every non-control condition really carries a residual', ...
    sprintf('%d conditions fail; %s',n_g3_bad,local_list(d3)), ...
    local_verdict(n_g3_bad==0 && numel(d3)==numel(conds)-1)});

% =======================================================================
% G4 -- THE NOISE VARIANCE IS IDENTICAL ACROSS THE CONDITIONS
% =======================================================================
n_tau_bad = 0; n_tau_tot = 0;
tau0 = local_slot_map(fullfile(C.res_dir,'case','A_IDEAL'),'the_tau');
for icn = 1:numel(conds)
    cid = conds(icn).id;
    if strcmp(cid,'A_IDEAL'), continue; end
    t = local_slot_map(fullfile(C.res_dir,'case',cid),'the_tau');
    keys = tau0.keys;
    for i = 1:numel(keys)
        if isKey(t,keys{i})
            n_tau_tot = n_tau_tot + 1;
            if ~strcmp(t(keys{i}),tau0(keys{i})), n_tau_bad = n_tau_bad + 1; end
        end
    end
end
R = local_row(R,{'G4','the noise variance is identical across the conditions', ...
    sprintf('%d slots differ, out of %d',n_tau_bad,n_tau_tot), ...
    local_verdict(n_tau_bad==0 && n_tau_tot>0)});

% =======================================================================
% G5..G8 -- THE PER-CONDITION MACHINERY
% =======================================================================
n_hard = 0; n_noreason = 0; n_rows_tot = 0; n_miss = 0; n_inh = 0; n_it = 0;
n_expected = numel(case_list)*numel(snr_list)*numel(C.arm_ids);
for icn = 1:numel(conds)
    cid = conds(icn).id;
    dd = fullfile(C.res_dir,'case',cid);
    if exist(dd,'dir')~=7
        n_miss = n_miss + n_expected;
        continue;
    end
    f = dir(fullfile(dd,'*.csv'));
    names = {f.name};
    for i = 1:numel(names)
        [h,r] = nt6_read_csv(fullfile(dd,names{i}));
        c_st = local_find(h,'the_status');
        c_sha = local_find(h,'the_input_sha256');
        c_it  = local_find(h,'the_iters_actual');
        c_rs  = local_find(h,'the_failure_reason');
        n_rows_tot = n_rows_tot + size(r,1);
        hh = {};
        for k = 1:size(r,1)
            st = r{k,c_st};
            if strcmp(st,'failed'), n_hard = n_hard + 1; end
            if ~strcmp(st,'ok') && ~strcmp(st,'failed')
                if isempty(r{k,c_rs}), n_noreason = n_noreason + 1; end
            end
            v = str2double(r{k,c_it});
            if ~isnan(v) && v>C.T_budget, n_it = n_it + 1; end
            hh{end+1} = r{k,c_sha}; %#ok<AGROW>
        end
        if numel(unique(hh))~=1, n_inh = n_inh + 1; end
    end
    % EVERY (CASE, SNR, ARM) EXACTLY ONCE
    for ic = 1:numel(case_list)
        for is = 1:numel(snr_list)
            key = sprintf('%s_S%02d',case_list{ic},snr_list(is));
            fn = fullfile(dd,[key '.csv']);
            if exist(fn,'file')~=2, n_miss = n_miss + 1; continue; end
            [h,r] = nt6_read_csv(fn);
            c_case = local_find(h,'the_case_id'); c_snr = local_find(h,'the_snr_dB');
            c_arm  = local_find(h,'the_arm');
            if size(r,1)~=numel(C.arm_ids), n_miss = n_miss + 1; continue; end
            for ia = 1:numel(C.arm_names)
                n = 0;
                for k = 1:size(r,1)
                    if strcmp(r{k,c_case},case_list{ic}) && ...
                       str2double(r{k,c_snr})==snr_list(is) && ...
                       strcmp(r{k,c_arm},C.arm_names{ia})
                        n = n + 1;
                    end
                end
                if n~=1, n_miss = n_miss + 1; end
            end
        end
    end
end
R = local_row(R,{'G5','the hard failures are zero', ...
    sprintf('%d failed slots (an exception, a non-finite estimate, a wrong length)',n_hard), ...
    local_verdict(n_hard==0)});
R = local_row(R,{'G6','every (condition, case, SNR, arm) appears exactly once', ...
    sprintf('%d missing or duplicated, out of %d expected',n_miss, ...
        numel(conds)*n_expected), local_verdict(n_miss==0)});
R = local_row(R,{'G7','the six arms of a slot see the SAME observation', ...
    sprintf('%d slots with more than one input hash',n_inh), local_verdict(n_inh==0)});
R = local_row(R,{'G8','no arm exceeded the outer budget', ...
    sprintf('%d rows above the budget',n_it), local_verdict(n_it==0)});

% =======================================================================
% G9 -- THE RESULT TABLES EXIST
% =======================================================================
ok9 = 1; d9 = {};
for f = {'summary_by_cond_snr.csv','gains_by_cond_snr.csv','delta_vs_ideal.csv', ...
         'displacement.csv'}
    fn = fullfile(C.res_dir,f{1});
    if exist(fn,'file')~=2, ok9 = false; d9{end+1} = sprintf('%s MISSING',f{1}); end %#ok<AGROW>
end
R = local_row(R,{'G9','the result tables exist', ...
    local_list(d9), local_verdict(ok9)});

% =======================================================================
% G10 -- THE MRF-OVER-BG GAIN AT 0 dB SURVIVES EVERY RESIDUAL
% =======================================================================
% THE REFERENCE IS THE UPSTREAM's OWN GAIN AT 0 dB (READ FROM THE UPSTREAM
% TABLE, NOT HARD-CODED). THE GATE IS: IN EVERY CONDITION THE 95 % INTERVAL
% OF THE PAIRED GAIN EXCLUDES ZERO.
gain_ref = local_upstream_gain(C,0);
G = local_matrix(fullfile(C.res_dir,'gains_by_cond_snr.csv'));
n_good = 0; n_g = 0;
if ~isempty(G)
    gc = local_find(G.hdr,'the_condition'); gn_ = local_find(G.hdr,'the_arm_new');
    gr = local_find(G.hdr,'the_arm_reference'); gs = local_find(G.hdr,'the_snr_dB');
    glo = local_find(G.hdr,'the_ci95_lo_dB'); ghi = local_find(G.hdr,'the_ci95_hi_dB');
    for i = 1:size(G.rows,1)
        if abs(str2double(G.rows{i,gs}))>1e-9, continue; end
        if ~strcmp(G.rows{i,gn_},'BG+MRF') || ~strcmp(G.rows{i,gr},'BG'), continue; end
        n_g = n_g + 1;
        if str2double(G.rows{i,glo})>0, n_good = n_good + 1; end
    end
end
R = local_row(R,{'G10','the MRF-over-BG gain at 0 dB keeps a positive interval in every condition', ...
    sprintf('%d of %d conditions have a lower bound above 0 (the upstream gain at 0 dB is %s dB)', ...
        n_good,n_g,local_num2str(gain_ref)), ...
    local_verdict(n_g>0 && n_good==n_g)});

% =======================================================================
% G11 -- THE PC-SBL PLATEAU SURVIVES EVERY RESIDUAL
% =======================================================================
% THE PLATEAU IS THE 20 dB -> 30 dB DROP OF THE NMSE_dB. THE REFERENCE IS
% THE UPSTREAM's OWN DROP OF THE PC-SBL ARM AND OF THE SMALLEST DROP OF
% THE OTHER ARMS. THE GATE: IN EVERY CONDITION THE PC-SBL's DROP **MAGNITUDE**
% IS BELOW THE OTHER ARMS' MAGNITUDES.
%
% ⚠️ THE SIGN CONVENTION MATTERS AND WAS CORRECTED BEFORE THE VERDICT:
% THE CARD'S WORDING "THE DROP IS SMALLER THAN THE SMALLEST DROP OF THE
% OTHER ARMS" IS AMBIGUOUS FOR NEGATIVE DROPS. READ LITERALLY (NUMERICALLY
% SMALLER) THE **CONTROL** ITSELF WOULD FAIL, WHICH CONTRADICTS THE
% UPSTREAM's OWN REGISTERED NUMBERS (the b = 0.01 arm drops 0.50 dB over
% 25->30 dB while the other arms drop 3.62-5.17 dB). THE PLATEAU IS
% THEREFORE THE **SMALLEST MAGNITUDE**, AND THAT IS WHAT IS EXECUTED.
% (See the card's execution record.)
[pcdrop_ref,other_ref] = local_plateau(C);
S_ = local_matrix(fullfile(C.res_dir,'summary_by_cond_snr.csv'));
n_plat = 0; n_cond_plat = 0; d11 = {};
if ~isempty(S_)
    sc = local_find(S_.hdr,'the_condition'); sa = local_find(S_.hdr,'the_arm');
    ss = local_find(S_.hdr,'the_snr_dB');   sdb = local_find(S_.hdr,'the_nmse_dB');
    for icn = 1:numel(conds)
        pc20 = NaN; pc30 = NaN; drops = [];
        for ia = 1:numel(C.arm_names)
            a20 = NaN; a30 = NaN;
            for i = 1:size(S_.rows,1)
                if ~strcmp(S_.rows{i,sc},conds(icn).id), continue; end
                if ~strcmp(S_.rows{i,sa},C.arm_names{ia}), continue; end
                if abs(str2double(S_.rows{i,ss})-20)<1e-9, a20 = str2double(S_.rows{i,sdb}); end
                if abs(str2double(S_.rows{i,ss})-30)<1e-9, a30 = str2double(S_.rows{i,sdb}); end
            end
            if ~isfinite(a20) || ~isfinite(a30), continue; end
            if strcmp(C.arm_names{ia},'PC-SBL')
                pc20 = a20; pc30 = a30;
            else
                drops(end+1) = a30-a20; %#ok<AGROW>
            end
        end
        if isempty(drops) || ~isfinite(pc20) || ~isfinite(pc30), continue; end
        n_cond_plat = n_cond_plat + 1;
        if abs(pc30-pc20) < min(abs(drops))
            n_plat = n_plat + 1;
        else
            d11{end+1} = sprintf('%s: the PC-SBL drop is %s dB (the smallest other magnitude is %s dB)', ...
                conds(icn).id,local_num2str(pc30-pc20),local_num2str(min(abs(drops)))); %#ok<AGROW>
        end
    end
end
R = local_row(R,{'G11','the PC-SBL plateau survives every residual', ...
    sprintf('%d of %d conditions keep the PC-SBL 20->30 dB drop MAGNITUDE below the others'' smallest magnitude (the upstream: PC-SBL %s dB, the smallest other %s dB)%s', ...
        n_plat,n_cond_plat,local_num2str(pcdrop_ref),local_num2str(abs(other_ref)), ...
        local_list(d11)), ...
    local_verdict(n_cond_plat>0 && n_plat==n_cond_plat)});

% =======================================================================
% G12 -- THE PENALTY IS A GRID MISALIGNMENT, NOT AN ESTIMATION FAILURE
% =======================================================================
% THE HEADLINE NMSE IS SCORED AGAINST THE CHANNEL OF RECORD; THE
% RECEIVER-FRAME NMSE IS SCORED AGAINST THE CHANNEL THE RECEIVER ACTUALLY
% SEES. IF THE PENALTY IS A GEOMETRIC EFFECT (THE CHANNEL IS DISPLACED
% RELATIVE TO THE GRID), THEN THE ESTIMATOR's OWN ACCURACY (THE
% RECEIVER-FRAME NMSE) MUST BE **BETTER** THAN THE HEADLINE NMSE: THE
% ESTIMATOR STILL SEES THE CHANNEL IT WAS GIVEN, ONLY THE GRID IS WRONG.
% IF INSTEAD THE ESTIMATOR's ACCURACY ITSELF COLLAPSED, THE PENALTY WOULD
% BE AN ESTIMATION FAILURE AND THE ROUND's READING WOULD BE WRONG.
d12 = {}; n_g12_bad = 0;
if ~isempty(S_)
    sc = local_find(S_.hdr,'the_condition'); sdb = local_find(S_.hdr,'the_nmse_dB');
    sdd = local_find(S_.hdr,'the_nmse_dB_displaced');
    for icn = 1:numel(conds)
        cid = conds(icn).id;
        if strcmp(cid,'A_IDEAL'), continue; end
        a = []; b = [];
        for i = 1:size(S_.rows,1)
            if ~strcmp(S_.rows{i,sc},cid), continue; end
            a(end+1) = str2double(S_.rows{i,sdb}); %#ok<AGROW>
            b(end+1) = str2double(S_.rows{i,sdd}); %#ok<AGROW>
        end
        if isempty(a), continue; end
        ma = mean(a); mb = mean(b);
        okc = isfinite(ma) && isfinite(mb) && (mb < ma);
        if ~okc, n_g12_bad = n_g12_bad + 1; end
        d12{end+1} = sprintf('%s: the headline %s dB vs the receiver frame %s dB', ...
            cid,local_num2str(ma),local_num2str(mb)); %#ok<AGROW>
    end
end
R = local_row(R,{'G12','the penalty is a grid misalignment, not an estimation failure', ...
    sprintf('%d conditions fail; %s',n_g12_bad,local_list(d12)), ...
    local_verdict(n_g12_bad==0)});

% =======================================================================
% G13 -- THE HARNESS FUNCTIONS RESOLVE TO THE PARENT's src
% =======================================================================
sent = {'nt6_scene_ntn','nt6_observation','nt6_arms','nt6_grid','nt6_matrix', ...
        'nt6_score','nt6_write_case','nt6_read_csv','nt6_write_table', ...
        'nt6_bootstrap_mean','nt6_case_list','nt6_config','nt6_paths'};
d13 = {};
for i = 1:numel(sent)
    p = which(sent{i});
    if isempty(p)
        d13{end+1} = sprintf('%s NOT FOUND',sent{i}); %#ok<AGROW>
    else
        pd = fileparts(p);
        if ~strcmp(pd,C.parent_src)
            d13{end+1} = sprintf('%s resolves to %s',sent{i},p); %#ok<AGROW>
        end
    end
end
R = local_row(R,{'G13','the harness functions resolve to the upstream src', ...
    local_list(d13), local_verdict(isempty(d13))});

% =======================================================================
% G14 -- THE FROZEN SOURCE HASHES ARE ON DISK AND MATCH
% =======================================================================
csvf = fullfile(C.root,'source_sha256.csv');
ok14 = exist(csvf,'file')==2; d14 = {};
if ok14
    [h,r] = nt6_read_csv(csvf);
    pcol = local_find(h,'path'); scol = local_find(h,'sha256');
    for i = 1:size(r,1)
        p = r{i,pcol};
        if ~isfile(p) && isfile(fullfile(C.project,p)), p = fullfile(C.project,p); end
        if exist(p,'file')~=2
            ok14 = false; d14{end+1} = sprintf('%s MISSING',r{i,pcol}); %#ok<AGROW>
            continue;
        end
        if ~strcmpi(nt6_local_sha(p),r{i,scol})
            ok14 = false; d14{end+1} = sprintf('%s HASH MISMATCH',r{i,pcol});
        end
    end
else
    d14{end+1} = 'source_sha256.csv MISSING';
end
R = local_row(R,{'G14','the frozen source hashes are on disk and match', ...
    local_list(d14), local_verdict(ok14)});

R.n_pass = sum(strcmp(R.rows(:,4),'PASS'));
R.n_fail = sum(strcmp(R.rows(:,4),'FAIL'));
fn = fullfile(C.root,'checks.txt');
fid = fopen(fn,'w','n','UTF-8');
assert(fid>0,'CFO:WRITE','cannot write %s',fn);
cleanup = onCleanup(@() fclose(fid));
fprintf(fid,'# EXP-20261122-NTN-CFORESID -- THE MAIN GATES (CARD Sec.10)\n');
fprintf(fid,'# the identity = %s\n',C.identity);
fprintf(fid,'# the_written_at = %s\n',datestr(now,'yyyy-mm-dd HH:MM:SS'));
fprintf(fid,'# the_rows_of_the_delivered_table = %d\n',n_rows_tot);
fprintf(fid,'# the_conditions = %d\n',numel(conds));
fprintf(fid,'# the_max_num_comp_threads = %d\n',C.cfo.max_num_comp_threads);
fprintf(fid,'# the_verdict = %d PASS / %d FAIL\n',R.n_pass,R.n_fail);
for i = 1:size(R.rows,1)
    fprintf(fid,'%-4s %-62s | %-44s | %s\n',R.rows{i,1},R.rows{i,2},R.rows{i,3},R.rows{i,4});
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
if isempty(c), s = '-'; else, s = strjoin(c,'; '); if numel(s)>400, s = [s(1:400) '...']; end, end
end
function s = local_num2str(v)
if isempty(v) || ~isfinite(v), s = 'n/a'; else, s = sprintf('%.4f',v); end
end
% ------------------------------------------------------------------------
function i = local_find(h,name)
i = find(strcmp(h,name),1);
assert(~isempty(i),'CFO:CHECKS','the column %s is missing',name);
end
% ------------------------------------------------------------------------
function T = local_matrix(fn)
% A CSV AS A MATRIX OF **CHARACTER VECTORS** (THE READER's NESTED FORM IS
% NORMALISED ONCE, HERE). T.rows(i,j) IS A CHAR.
T = struct('hdr',{{}},'rows',{{}});
if exist(fn,'file')~=2, return; end
[h,r] = nt6_read_csv(fn);
n = numel(h);
rows = cell(size(r,1),n);
for i = 1:size(r,1)
    for j = 1:n
        v = r{i,j};
        if iscell(v), v = v{1}; end
        if ~ischar(v), v = ''; end
        rows{i,j} = v;
    end
end
T.hdr = h; T.rows = rows;
end
% ------------------------------------------------------------------------
function m = local_slot_map(d,colname)
% ONE COLUMN OF EVERY SLOT FILE OF A CONDITION DIRECTORY, KEYED BY
% (CASE|SNR). THE FIRST ROW OF EACH FILE IS USED (THE SIX ARMS OF A SLOT
% SHARE THE SAME VALUE FOR THESE COLUMNS).
m = containers.Map();
if exist(d,'dir')~=7, return; end
f = dir(fullfile(d,'*.csv'));
names = {f.name};
for i = 1:numel(names)
    [h,r] = nt6_read_csv(fullfile(d,names{i}));
    c_case = local_find(h,'the_case_id'); c_snr = local_find(h,'the_snr_dB');
    cc = local_find(h,colname);
    key = sprintf('%s|%s',local_char(r{1,c_case}),local_char(r{1,c_snr}));
    m(key) = local_char(r{1,cc});
end
end
% ------------------------------------------------------------------------
function m = local_mean_column(d,colname)
% THE MEAN OF ONE COLUMN OVER EVERY ROW OF EVERY SLOT FILE OF A CONDITION
% DIRECTORY (THE SIX ARMS REPEAT THE CASE-LEVEL VALUES, SO THE MEAN IS
% UNBIASED IN THE RATIO SENSE).
m = NaN;
if exist(d,'dir')~=7, return; end
f = dir(fullfile(d,'*.csv'));
names = {f.name};
v = [];
for i = 1:numel(names)
    [h,r] = nt6_read_csv(fullfile(d,names{i}));
    cc = local_find(h,colname);
    for k = 1:size(r,1)
        x = str2double(r{k,cc});
        if isfinite(x), v(end+1) = x; end %#ok<AGROW>
    end
end
if ~isempty(v), m = mean(v); end
end
% ------------------------------------------------------------------------
function s = local_char(v)
% THE FIELD AS A PLAIN CHARACTER VECTOR (THE READER's NESTED FORM IS
% NORMALISED ONCE, HERE).
if iscell(v)
    if isempty(v), s = ''; return; end
    v = v{1};
end
if ~ischar(v), v = ''; end
s = v;
end
% ------------------------------------------------------------------------
function g = local_upstream_gain(C,snr)
% THE UPSTREAM's OWN PAIRED GAIN (BG+MRF OVER BG) AT THE GIVEN SNR, READ
% FROM THE UPSTREAM's DELIVERED TABLE.
g = NaN;
fn = fullfile(C.upstream_curve,'results','gains_by_snr.csv');
if exist(fn,'file')~=2, return; end
[h,r] = nt6_read_csv(fn);
c_new = local_find(h,'the_arm_new'); c_ref = local_find(h,'the_arm_reference');
c_snr = local_find(h,'the_snr_dB'); c_m = local_find(h,'the_mean_gain_dB');
for i = 1:size(r,1)
    if strcmp(r{i,c_new},'BG+MRF') && strcmp(r{i,c_ref},'BG') && ...
       abs(str2double(r{i,c_snr})-snr)<1e-9
        g = str2double(r{i,c_m});
        return;
    end
end
end
% ------------------------------------------------------------------------
function [pcdrop_ref,other_ref] = local_plateau(C)
% THE UPSTREAM's PC-SBL 20 dB -> 30 dB NMSE_dB DROP AND THE SMALLEST DROP
% OVER THE OTHER ARMS. READ FROM THE UPSTREAM's DELIVERED TABLE.
pcdrop_ref = NaN; other_ref = NaN;
fn = fullfile(C.upstream_curve,'results','summary_by_snr.csv');
if exist(fn,'file')~=2, return; end
[h,r] = nt6_read_csv(fn);
c_arm = local_find(h,'the_arm'); c_snr = local_find(h,'the_snr_dB');
c_db = local_find(h,'the_nmse_dB');
arms = {};
for i = 1:size(r,1)
    if abs(str2double(r{i,c_snr})-20)<1e-9
        arms{end+1} = r{i,c_arm}; %#ok<AGROW>
    end
end
arms = unique(arms);
drops = [];
for ia = 1:numel(arms)
    a20 = NaN; a30 = NaN;
    for i = 1:size(r,1)
        if ~strcmp(r{i,c_arm},arms{ia}), continue; end
        if abs(str2double(r{i,c_snr})-20)<1e-9, a20 = str2double(r{i,c_db}); end
        if abs(str2double(r{i,c_snr})-30)<1e-9, a30 = str2double(r{i,c_db}); end
    end
    if isfinite(a20) && isfinite(a30)
        drops(end+1) = a30-a20; %#ok<AGROW>
        if strcmp(arms{ia},'PC-SBL'), pcdrop_ref = a30-a20; end
    end
end
if ~isempty(drops), other_ref = min(abs(drops)); end
end
