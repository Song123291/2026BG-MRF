function R = nt6_stats(C)
%NT6_STATS -- THE SUMMARY, THE GAINS AND THE COSTS.
%
% IDENTITY: EXP-20261120-NTN-SIX-ARM
%
% THE AGGREGATE RULE (CARD Sec.8, VERBATIM FROM THE SOURCE ROUND):
% THE **LINEAR** NMSE IS AVERAGED OVER THE CHANNELS OF A CONDITION **FIRST**
% AND 10log10 IS TAKEN AFTERWARDS. THE INDEPENDENT UNIT IS THE **CHANNEL**.
%
% THE COMMON VALID SET: THE CHANNELS WHERE **ALL SIX ARMS** ARE VALID.
% A CHANNEL LOST BY ONE ARM IS COUNTED AND REPORTED, NOT SILENTLY DROPPED.
%
% THE BOOTSTRAP: THE CHANNEL IS THE RESAMPLING UNIT, 9999 REPLICATES, THE
% SEED IS THE PROJECT's REGISTERED ONE (391028001). THE INTERVAL IS
% **POINTWISE**: NO FAMILY-WISE CORRECTION, NO POOLING ACROSS CONDITIONS.
%
% THE GAINS ARE **PAIRED**: THE SAME CHANNEL, THE SAME OBSERVATION.
R = struct();
rows = nt6_read_all(C);
R.n_rows = size(rows,1);
R.header = rows.header;
D = rows.data;

% ---- the columns -------------------------------------------------------
c_case = rows.idx('the_case_id'); c_snr = rows.idx('the_snr_dB');
c_arm  = rows.idx('the_arm'); c_id = rows.idx('the_algorithm_id');
c_nm   = rows.idx('the_nmse_linear'); c_db = rows.idx('the_nmse_dB');
c_st   = rows.idx('the_status'); c_wall = rows.idx('the_wall_s');
c_it   = rows.idx('the_iters_actual'); c_sha = rows.idx('the_input_sha256');

snrs = unique(local_num(D,c_snr));
arms = C.arm_names;

% ---- per SNR: the aggregate over the common valid set ------------------
summary = {}; gains = {}; costs = {};
for is = 1:numel(snrs)
    snr = snrs(is);
    sel_snr = str2double(D(:,c_snr))==snr;
    % THE COMMON VALID SET: THE CHANNELS WHERE ALL SIX ARMS ARE VALID
    cases = unique(D(sel_snr,c_case));
    valid = true(numel(cases),1);
    for ia = 1:numel(arms)
        for ic = 1:numel(cases)
            r = local_find(D,sel_snr,cases{ic},arms{ia},c_case,c_arm,c_st);
            % THE VALIDITY RULE IS THE SOURCE ROUND's (tsr_stats.m:58): A SLOT
            % IS VALID IF ITS STATUS IS **NOT** 'failed' AND ITS NMSE IS
            % FINITE AND NON-NEGATIVE. A 'short_budget' (THE ARM USED THE
            % WHOLE BUDGET WITHOUT MEETING ITS OWN STOPPING RULE) IS THE
            % ARM's NATIVE NON-CONVERGENCE, NOT A MISSING SLOT: ITS
            % BUDGET-LIMITED ESTIMATE IS STILL AN ESTIMATE.
            if ~local_valid(D,r,c_st,c_nm), valid(ic) = false; end
        end
    end
    common = cases(valid);
    for ia = 1:numel(arms)
        v = [];
        for ic = 1:numel(common)
            r = local_find(D,sel_snr,common{ic},arms{ia},c_case,c_arm,c_st);
            v(end+1) = str2double(D{r,c_nm}); %#ok<AGROW>
        end
        m = mean(v);
        db = 10*log10(max(m,realmin));
        [lo,hi] = nt6_bootstrap_mean(C,v,'linear_to_db');   % THE AGGREGATE IS dB
        costs{end+1} = {arms{ia}, C.arm_ids{ia}, snr, numel(common), ...
            local_arm_mean(D,sel_snr,arms{ia},c_arm,c_wall), ...
            local_arm_mean(D,sel_snr,arms{ia},c_arm,c_it), ...
            local_arm_sum(D,sel_snr,arms{ia},c_arm,c_wall)}; %#ok<AGROW>
        summary{end+1} = {arms{ia}, C.arm_ids{ia}, snr, numel(cases), ...
            numel(cases)-numel(common), numel(common), numel(v), m, db, lo, hi, ...
            C.bootstrap_B, local_arm_sum(D,sel_snr,arms{ia},c_arm,c_wall)}; %#ok<AGROW>
    end
    % ---- THE PAIRED GAINS (BG+MRF AGAINST EVERY OTHER ARM) ------------
    for ia = 2:numel(arms)
        g = []; better = 0;
        for ic = 1:numel(common)
            r1 = local_find(D,sel_snr,common{ic},arms{1},c_case,c_arm,c_st);
            r2 = local_find(D,sel_snr,common{ic},arms{ia},c_case,c_arm,c_st);
            % THE PAIRED GAIN (CARD Sec.7): NMSE_dB(REFERENCE) -
            % NMSE_dB(TREATMENT). **POSITIVE MEANS THE TREATMENT (BG+MRF)
            % IS BETTER.** (THE SIGN WAS ONCE INVERTED HERE: A GAIN OF
            % -7 dB WOULD HAVE MEANT "MRF IS 7 dB BETTER".)
            d = str2double(D{r2,c_db}) - str2double(D{r1,c_db});
            g(end+1) = d;                                        % reference - treatment
            if d > 0, better = better + 1; end
        end
        [lo,hi] = nt6_bootstrap_mean(C,g,'mean');            % THE GAINS ARE ALREADY dB
        gains{end+1} = {arms{1},arms{ia},snr,numel(g),mean(g),median(g),lo,hi,better, ...
            local_arm_mean(D,sel_snr,arms{ia},c_arm,c_wall), ...
            local_arm_mean(D,sel_snr,arms{1},c_arm,c_wall)}; %#ok<AGROW>
    end
end

R.summary = summary; R.gains = gains; R.costs = costs;
% ---- write the three tables -------------------------------------------
nt6_write_table(fullfile(C.res_dir,'summary_by_snr.csv'), ...
    {'the_arm','the_algorithm_id','the_snr_dB','the_n_cases','the_n_lost_common_set', ...
     'the_n_common_valid','the_n_valid_this_arm','the_mean_nmse_linear','the_nmse_dB', ...
     'the_ci95_lo_dB','the_ci95_hi_dB','the_n_bootstrap_replicates','the_total_wall_s'},summary);
nt6_write_table(fullfile(C.res_dir,'gains_by_snr.csv'), ...
    {'the_arm_new','the_arm_reference','the_snr_dB','the_n_channels_paired', ...
     'the_mean_gain_dB','the_median_gain_dB','the_ci95_lo_dB','the_ci95_hi_dB', ...
     'the_n_channels_new_better','the_mean_wall_s_reference','the_mean_wall_s_new'},gains);
nt6_write_table(fullfile(C.res_dir,'cost_by_snr.csv'), ...
    {'the_arm','the_algorithm_id','the_snr_dB','the_n_cases','the_mean_wall_s', ...
     'the_mean_iters','the_total_wall_s'},costs);
% ---- and the consolidated per-case table ------------------------------
allrows = cell(size(D,1),1);
for i = 1:size(D,1)
    allrows{i} = D(i,:);
end
nt6_write_table(fullfile(C.res_dir,'per_case_all.csv'),rows.header,allrows);
fprintf('  STATS: %d rows, %d summary, %d gains, %d cost rows\n', ...
    R.n_rows,numel(summary),numel(gains),numel(costs));
end
% ------------------------------------------------------------------------
function v = local_num(D,col)
% A CELL COLUMN OF STRINGS TO A NUMERIC VECTOR (str2double DOES NOT
% ACCEPT A CELL ARRAY).
v = zeros(size(D,1),1);
for i = 1:size(D,1)
    v(i) = str2double(D{i,col});
end
end
% ------------------------------------------------------------------------
function ok = local_valid(D,r,c_st,c_nm)
% THE SOURCE ROUND's VALIDITY RULE (tsr_stats.m:58), VERBATIM IN SPIRIT:
% NOT 'failed' AND FINITE AND NON-NEGATIVE.
ok = false;
if isempty(r), return; end
if strcmp(D{r,c_st},'failed'), return; end
v = str2double(D{r,c_nm});
if ~isfinite(v) || v<0, return; end
ok = true;
end
% ------------------------------------------------------------------------
function r = local_find(D,sel_snr,cid,arm,c_case,c_arm,c_st)
r = [];
for i = 1:size(D,1)
    if ~sel_snr(i), continue; end
    if strcmp(D{i,c_case},cid) && strcmp(D{i,c_arm},arm)
        r = i; return;
    end
end
end
function m = local_arm_mean(D,sel_snr,arm,c_arm,c_v)
v = [];
for i = 1:size(D,1)
    if sel_snr(i) && strcmp(D{i,c_arm},arm)
        x = str2double(D{i,c_v});
        if ~isnan(x), v(end+1) = x; end %#ok<AGROW>
    end
end
if isempty(v), m = NaN; else, m = mean(v); end
end
function s = local_arm_sum(D,sel_snr,arm,c_arm,c_v)
v = [];
for i = 1:size(D,1)
    if sel_snr(i) && strcmp(D{i,c_arm},arm)
        x = str2double(D{i,c_v});
        if ~isnan(x), v(end+1) = x; end %#ok<AGROW>
    end
end
if isempty(v), s = 0; else, s = sum(v); end
end
