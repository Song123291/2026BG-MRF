function R = cfo_stats(C)
%CFO_STATS -- THE SUMMARY, THE GAINS, THE INCREMENTS AND THE DISPLACEMENT.
%
% IDENTITY: EXP-20261122-NTN-CFORESID
%
% THE AGGREGATE RULE IS **THE PARENT's, VERBATIM** (nt6_stats.m):
% THE **LINEAR** NMSE IS AVERAGED OVER THE CHANNELS OF A CONDITION **FIRST**
% AND 10log10 IS TAKEN AFTERWARDS. THE INDEPENDENT UNIT IS THE **CHANNEL**.
% THE COMMON VALID SET: THE CHANNELS WHERE **ALL SIX ARMS** ARE VALID.
% THE BOOTSTRAP: THE CHANNEL IS THE RESAMPLING UNIT, 9999 REPLICATES, THE
% PROJECT's REGISTERED SEED (3910280281*0+391028001). THE INTERVAL IS
% **POINTWISE**. THE GAINS AND THE INCREMENTS ARE **PAIRED**: THE SAME
% CHANNEL, THE SAME SNR, THE SAME CONDITION PAIR.
%
% FOUR TABLES ARE WRITTEN:
%   summary_by_cond_snr.csv  PER (CONDITION, ARM, SNR): THE HEADLINE NMSE
%                             (AGAINST THE CHANNEL OF RECORD) AND THE
%                             DIAGNOSTIC NMSE (AGAINST THE RECEIVER-FRAME
%                             CHANNEL).
%   gains_by_cond_snr.csv    PER (CONDITION, ARM PAIR, SNR): THE PAIRED GAIN.
%   delta_vs_ideal.csv       PER (CONDITION, ARM, SNR): THE PAIRED CHANGE OF
%                             THE HEADLINE NMSE_dB AGAINST CONDITION A.
%   displacement.csv         PER (CONDITION, CASE): THE DISPLACEMENT
%                             DIAGNOSTICS (THE RESIDUAL DOES NOT DEPEND ON
%                             THE SNR, SO THE TABLE IS PER CASE).
%
% THE TABLE IS READ THROUGH local_read_dir, WHICH NORMALISES THE PARENT's
% NESTED READER FORM ONCE: EVERY COLUMN IS A CELL ARRAY OF **CHARACTER
% VECTORS**, SO NO DOWNSTREAM CODE EVER MEETS A CELL WHERE IT EXPECTS A
% STRING.
conds = C.cfo.conditions;

% ---- PASS 1: READ EVERY CONDITION -------------------------------------
T = struct('id',{},'tab',{},'dtab',{});
for icn = 1:numel(conds)
    cond = conds(icn);
    tab  = local_read_dir(fullfile(C.res_dir,'case',cond.id));
    dtab = local_read_dir(fullfile(C.res_dir,'diag',cond.id));
    T(end+1) = struct('id',cond.id,'tab',tab,'dtab',dtab); %#ok<AGROW>
    fprintf('  STATS: the condition %s has %d result rows and %d diagnostic rows\n', ...
        cond.id,tab.n,dtab.n);
end

% THE CONDITION A TABLE (THE REFERENCE OF THE INCREMENTS)
iA = local_find_cond(T,'A_IDEAL');
assert(~isempty(iA),'CFO:STATS','the control condition A_IDEAL is missing');
A = T(iA).tab;

summary = {}; gains = {}; deltas = {}; displ = {};
R.n_rows = 0;
R.per_condition = struct('id',{},'n_rows',{},'n_slots',{},'n_cases',{});

% ---- PASS 2: THE AGGREGATION -------------------------------------------
for icn = 1:numel(T)
    cond_id = T(icn).id;
    D = T(icn).tab;
    if D.n == 0, continue; end
    R.n_rows = R.n_rows + D.n;
    DD = T(icn).dtab;

    c_case = local_col(D,'the_case_id'); c_snr = local_col(D,'the_snr_dB');
    c_arm  = local_col(D,'the_arm');     c_id  = local_col(D,'the_algorithm_id');
    c_nm   = local_col(D,'the_nmse_linear'); c_db = local_col(D,'the_nmse_dB');
    c_st   = local_col(D,'the_status');   c_wall = local_col(D,'the_wall_s');

    % the diagnostic lookup: (case, snr, arm) -> the row
    if DD.n == 0
        d_case = {}; d_snr = {}; d_arm = {}; d_nmd = {}; d_pid = {};
        dmap = containers.Map();
    else
        d_case = local_col(DD,'the_case_id'); d_snr = local_col(DD,'the_snr_dB');
        d_arm  = local_col(DD,'the_arm');     d_nmd = local_col(DD,'the_nmse_linear_displaced');
        d_pid  = local_col(DD,'the_predicted_increment_dB');
        dmap = containers.Map();
        for i = 1:DD.n
            dmap(sprintf('%s|%s|%s',d_case{i},d_snr{i},d_arm{i})) = i;
        end
    end

    snrs = unique(local_num(c_snr));
    arms = C.arm_names;

    for is = 1:numel(snrs)
        snr = snrs(is);
        sel_snr = (local_num(c_snr)==snr);
        cases = unique(c_case(sel_snr));
        % THE COMMON VALID SET: THE CHANNELS WHERE ALL SIX ARMS ARE VALID
        valid = true(numel(cases),1);
        for ia = 1:numel(arms)
            for ic = 1:numel(cases)
                r = local_find(c_case,c_arm,c_st,sel_snr,cases{ic},arms{ia},c_nm);
                if ~local_valid(c_st,c_nm,r), valid(ic) = false; end
            end
        end
        common = cases(valid);
        for ia = 1:numel(arms)
            v = []; vd = [];
            for ic = 1:numel(common)
                r = local_find(c_case,c_arm,c_st,sel_snr,common{ic},arms{ia},c_nm);
                if isempty(r), continue; end
                v(end+1) = str2double(c_nm{r}); %#ok<AGROW>
                k = local_diag(dmap,DD,d_case,d_snr,d_arm,d_nmd,common{ic}, ...
                    sprintf('%g',snr),arms{ia});
                if ~isempty(k), vd(end+1) = str2double(d_nmd{k}); %#ok<AGROW>
                end
            end
            if isempty(v), continue; end
            m = mean(v);
            db = 10*log10(max(m,realmin));
            [lo,hi] = nt6_bootstrap_mean(C,v,'linear_to_db');
            if isempty(vd)
                md = NaN; dbd = NaN; lod = NaN; hid = NaN;
            else
                md = mean(vd);
                dbd = 10*log10(max(md,realmin));
                [lod,hid] = nt6_bootstrap_mean(C,vd,'linear_to_db');
            end
            summary{end+1} = {cond_id, arms{ia}, C.arm_ids{ia}, snr, numel(cases), ...
                numel(cases)-numel(common), numel(common), numel(v), m, db, lo, hi, ...
                md, dbd, lod, hid, C.bootstrap_B, ...
                local_arm_sum(c_wall,sel_snr,arms{ia},c_arm)}; %#ok<AGROW>
        end
        % ---- THE PAIRED GAINS (BG+MRF AGAINST EVERY OTHER ARM) --------
        for ia = 2:numel(arms)
            g = []; better = 0;
            for ic = 1:numel(common)
                r1 = local_find(c_case,c_arm,c_st,sel_snr,common{ic},arms{1},c_nm);
                r2 = local_find(c_case,c_arm,c_st,sel_snr,common{ic},arms{ia},c_nm);
                if isempty(r1) || isempty(r2), continue; end
                d = str2double(c_db{r2}) - str2double(c_db{r1});
                g(end+1) = d;
                if d > 0, better = better + 1; end
            end
            if isempty(g), continue; end
            [lo,hi] = nt6_bootstrap_mean(C,g,'mean');
            gains{end+1} = {cond_id, arms{1}, arms{ia}, snr, numel(g), mean(g), ...
                median(g), lo, hi, better, ...
                local_arm_mean(c_wall,sel_snr,arms{ia},c_arm), ...
                local_arm_mean(c_wall,sel_snr,arms{1},c_arm)}; %#ok<AGROW>
        end
    end

    % ---- THE INCREMENT AGAINST CONDITION A ----------------------------
    if ~strcmp(cond_id,'A_IDEAL')
        a_case = local_col(A,'the_case_id'); a_snr = local_col(A,'the_snr_dB');
        a_arm  = local_col(A,'the_arm');     a_db = local_col(A,'the_nmse_dB');
        a_st   = local_col(A,'the_status');  a_nm = local_col(A,'the_nmse_linear');
        a_snr_n = local_num(a_snr); c_snr_n = local_num(c_snr);
        for ia = 1:numel(arms)
            for is = 1:numel(snrs)
                snr = snrs(is);
                cases = unique(c_case(c_snr_n==snr));
                g = []; pid = []; worse = 0;
                for ic = 1:numel(cases)
                    r1 = local_find(a_case,a_arm,a_st,(a_snr_n==snr), ...
                        cases{ic},arms{ia},a_nm);
                    r2 = local_find(c_case,c_arm,c_st,(c_snr_n==snr), ...
                        cases{ic},arms{ia},c_nm);
                    if isempty(r1) || isempty(r2), continue; end
                    g(end+1) = str2double(c_db{r2}) - str2double(a_db{r1}); %#ok<AGROW>
                    k = local_diag(dmap,DD,d_case,d_snr,d_arm,d_pid,cases{ic}, ...
                        sprintf('%g',snr),arms{ia});
                    if ~isempty(k), pid(end+1) = str2double(d_pid{k}); %#ok<AGROW>
                    end
                    if g(end) > 0, worse = worse + 1; end
                end
                if isempty(g), continue; end
                [lo,hi] = nt6_bootstrap_mean(C,g,'mean');
                deltas{end+1} = {cond_id, arms{ia}, C.arm_ids{ia}, snr, numel(g), ...
                    mean(g), median(g), lo, hi, worse, ...
                    local_mean_num(pid), numel(pid)}; %#ok<AGROW>
            end
        end
    end

    % ---- THE DISPLACEMENT TABLE (PER CASE) ----------------------------
    if DD.n > 0
        d_cond = local_col(DD,'the_condition'); d_df = local_col(DD,'the_df_hz');
        d_ray  = local_col(DD,'the_n_ray');    d_nmv = local_col(DD,'the_n_moved');
        d_emf  = local_col(DD,'the_energy_moved_frac');
        d_fi   = local_col(DD,'the_floor_ideal_linear');
        d_fd   = local_col(DD,'the_floor_displaced_linear');
        seen = {};
        for i = 1:DD.n
            cid = d_case{i};
            if any(strcmp(seen,cid)), continue; end
            seen{end+1} = cid; %#ok<AGROW>
            displ{end+1} = {d_cond{i}, cid, str2double(d_df{i}), ...
                str2double(d_ray{i}), str2double(d_nmv{i}), str2double(d_emf{i}), ...
                str2double(d_fi{i}), str2double(d_fd{i}), str2double(d_pid{i})}; %#ok<AGROW>
        end
    end

    R.per_condition(end+1) = struct('id',cond_id,'n_rows',D.n, ...
        'n_slots',D.n/numel(C.arm_ids),'n_cases',numel(unique(c_case))); %#ok<AGROW>
end

% ---- THE FOUR TABLES ---------------------------------------------------
nt6_write_table(fullfile(C.res_dir,'summary_by_cond_snr.csv'), ...
    {'the_condition','the_arm','the_algorithm_id','the_snr_dB','the_n_cases', ...
     'the_n_lost_common_set','the_n_common_valid','the_n_valid_this_arm', ...
     'the_mean_nmse_linear','the_nmse_dB','the_ci95_lo_dB','the_ci95_hi_dB', ...
     'the_mean_nmse_linear_displaced','the_nmse_dB_displaced', ...
     'the_ci95_lo_dB_displaced','the_ci95_hi_dB_displaced', ...
     'the_n_bootstrap_replicates','the_total_wall_s'},summary);
nt6_write_table(fullfile(C.res_dir,'gains_by_cond_snr.csv'), ...
    {'the_condition','the_arm_new','the_arm_reference','the_snr_dB', ...
     'the_n_channels_paired','the_mean_gain_dB','the_median_gain_dB', ...
     'the_ci95_lo_dB','the_ci95_hi_dB','the_n_channels_new_better', ...
     'the_mean_wall_s_reference','the_mean_wall_s_new'},gains);
nt6_write_table(fullfile(C.res_dir,'delta_vs_ideal.csv'), ...
    {'the_condition','the_arm','the_algorithm_id','the_snr_dB', ...
     'the_n_channels_paired','the_mean_delta_nmse_dB','the_median_delta_nmse_dB', ...
     'the_ci95_lo_dB','the_ci95_hi_dB','the_n_channels_worse', ...
     'the_predicted_floor_increment_dB_mean','the_n_with_prediction'},deltas);
nt6_write_table(fullfile(C.res_dir,'displacement.csv'), ...
    {'the_condition','the_case_id','the_df_hz','the_n_ray','the_n_moved', ...
     'the_energy_moved_frac','the_floor_ideal_linear','the_floor_displaced_linear', ...
     'the_predicted_increment_dB'},displ);

% ---- THE CONSOLIDATED PER-CASE TABLE ----------------------------------
% ONE ROW PER (CONDITION, CASE, SNR, ARM) -- THE ANALOGUE OF THE UPSTREAM
% ROUNDS' per_case_all.csv. IT IS THE SINGLE FILE THAT CARRIES THE WHOLE
% PER-SLOT DELIVERY (THE PER-CONDITION DIRECTORIES HOLD THE SAME ROWS
% SPLIT PER SLOT).
allrows = {}; allhdr = {};
for icn = 1:numel(T)
    D = T(icn).tab;
    if D.n == 0, continue; end
    if isempty(allhdr), allhdr = [{'the_condition'}, D.header]; end
    cid = T(icn).id;
    for i = 1:D.n
        r = cell(1, numel(allhdr));
        r{1} = cid;
        for j = 1:numel(D.header)
            r{j+1} = D.col{j}{i};
        end
        allrows{end+1,1} = r; %#ok<AGROW>
    end
end
if ~isempty(allhdr)
    nt6_write_table(fullfile(C.res_dir,'per_case_all.csv'), allhdr, allrows);
end

R.summary = summary; R.gains = gains; R.deltas = deltas; R.displ = displ;
fprintf('  STATS: %d rows, %d summary, %d gains, %d delta, %d displacement rows\n', ...
    R.n_rows,numel(summary),numel(gains),numel(deltas),numel(displ));
end
% ------------------------------------------------------------------------
function T = local_read_dir(d)
% EVERY CASE FILE OF A CONDITION DIRECTORY, IN THE FILE-NAME ORDER.
% THE RETURNED TABLE IS A STRUCT OF COLUMNS; EVERY COLUMN IS A CELL ARRAY
% OF **CHARACTER VECTORS** (THE PARENT's NESTED READER FORM IS NORMALISED
% HERE, ONCE).
T = struct('n',0,'header',{{}},'col',{{}});
if exist(d,'dir')~=7, return; end
f = dir(fullfile(d,'*.csv'));
names = {f.name};
[~,ord] = sort(names);
names = names(ord);
hdr = {}; cols = {};
for i = 1:numel(names)
    [h,r] = nt6_read_csv(fullfile(d,names{i}));
    if isempty(hdr)
        hdr = h;
        cols = cell(1,numel(h));
        for j = 1:numel(h), cols{j} = cell(0,1); end %#ok<AGROW>
    else
        assert(isequal(hdr,h),'CFO:STATS','the case files have different headers');
    end
    for k = 1:size(r,1)
        for j = 1:numel(h)
            v = r{k,j};
            if iscell(v), v = v{1}; end
            if ~ischar(v), v = ''; end
            cols{j}{end+1,1} = v; %#ok<AGROW>
        end
    end
end
T.n = numel(cols{1});
T.header = hdr;
T.col = cols;
end
% ------------------------------------------------------------------------
function c = local_col(T,name)
i = find(strcmp(T.header,name),1);
assert(~isempty(i),'CFO:STATS','the column %s is missing',name);
c = T.col{i};
end
% ------------------------------------------------------------------------
function v = local_num(D)
v = zeros(numel(D),1);
for i = 1:numel(D)
    v(i) = str2double(D{i});
end
end
% ------------------------------------------------------------------------
function ok = local_valid(c_st,c_nm,r)
% THE PARENT's VALIDITY RULE (nt6_stats.m): NOT 'failed' AND FINITE AND
% NON-NEGATIVE. A 'short_budget' IS THE ARM's NATIVE NON-CONVERGENCE, NOT
% A MISSING SLOT.
ok = false;
if isempty(r), return; end
if strcmp(c_st{r},'failed'), return; end
v = str2double(c_nm{r});
if ~isfinite(v) || v<0, return; end
ok = true;
end
% ------------------------------------------------------------------------
function r = local_find(c_case,c_arm,c_st,sel_snr,cid,arm,c_nm)
r = [];
for i = 1:numel(sel_snr)
    if ~sel_snr(i), continue; end
    if strcmp(c_case{i},cid) && strcmp(c_arm{i},arm)
        if ~local_valid(c_st,c_nm,i), continue; end
        r = i; return;
    end
end
end
% ------------------------------------------------------------------------
function k = local_diag(dmap,DD,d_case,d_snr,d_arm,d_val,cid,snr,arm)
k = [];
key = sprintf('%s|%s|%s',cid,snr,arm);
if isKey(dmap,key)
    k = dmap(key);
end
end
% ------------------------------------------------------------------------
function i = local_find_cond(T,id)
i = [];
for k = 1:numel(T)
    if strcmp(T(k).id,id), i = k; return; end
end
end
% ------------------------------------------------------------------------
function m = local_arm_mean(c_wall,sel_snr,arm,c_arm)
v = [];
for i = 1:numel(sel_snr)
    if sel_snr(i) && strcmp(c_arm{i},arm)
        x = str2double(c_wall{i});
        if ~isnan(x), v(end+1) = x; end %#ok<AGROW>
    end
end
if isempty(v), m = NaN; else, m = mean(v); end
end
% ------------------------------------------------------------------------
function s = local_arm_sum(c_wall,sel_snr,arm,c_arm)
v = [];
for i = 1:numel(sel_snr)
    if sel_snr(i) && strcmp(c_arm{i},arm)
        x = str2double(c_wall{i});
        if ~isnan(x), v(end+1) = x; end %#ok<AGROW>
    end
end
if isempty(v), s = 0; else, s = sum(v); end
end
% ------------------------------------------------------------------------
function m = local_mean_num(v)
v = v(isfinite(v));
if isempty(v), m = NaN; else, m = mean(v); end
end
