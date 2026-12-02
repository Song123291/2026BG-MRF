function R = prc_stats(C)
%PRC_STATS -- THE SUMMARY, THE GAINS AND THE COSTS (SEVEN ARMS).
%
% IDENTITY: EXP-20261122-NTN-PCREL
%
% THE STATISTICAL CONTRACT IS **VERBATIM** THE PARENT ROUND's
% (EXP-20261120-NTN-SIX-ARM-CURVE, WHICH IS ITSELF VERBATIM THE
% SOURCE ROUND's):
%   - THE COMPARISON IS **PAIRED** (THE SAME CHANNEL, THE SAME
%     OBSERVATION);
%   - THE INDEPENDENT UNIT IS THE **CHANNEL**;
%   - THE AGGREGATE IS: THE **LINEAR** NMSE IS AVERAGED OVER THE
%     CHANNELS OF A CONDITION **FIRST** AND 10log10 IS TAKEN AFTERWARDS;
%   - THE INTERVAL IS A **POINTWISE** 95 % PERCENTILE **PAIRED
%     BOOTSTRAP** OVER THE CHANNEL, 9999 REPLICATES, SEED 391028001,
%     **NO FAMILY-WISE CORRECTION**;
%   - THE COMMON VALID SET: THE CHANNELS WHERE **ALL SEVEN ARMS** ARE
%     VALID. A SLOT IS VALID IF ITS STATUS IS **NOT** 'failed' AND ITS
%     NMSE IS FINITE AND NON-NEGATIVE. A 'short_budget' OR 'degraded' ROW
%     IS THE ARM's OWN NATIVE NON-CONVERGENCE: ITS ESTIMATE IS STILL A
%     BUDGET-LIMITED ESTIMATE, AND IT IS **COUNTED AND REPORTED**.
%
% THE GAIN SIGN CONVENTION (THE PARENT ROUND's, VERBATIM):
%   the_gain = NMSE_dB(the_arm_reference) - NMSE_dB(the_arm_new)
%   **POSITIVE MEANS the_arm_new IS BETTER.**
R = struct();
rows = nt6_read_all(C);
R.n_rows = size(rows.data,1);
R.header = rows.header;
D = rows.data;

c_case = rows.idx('the_case_id'); c_snr = rows.idx('the_snr_dB');
c_arm  = rows.idx('the_arm'); c_id = rows.idx('the_algorithm_id');
c_nm   = rows.idx('the_nmse_linear'); c_db = rows.idx('the_nmse_dB');
c_st   = rows.idx('the_status'); c_wall = rows.idx('the_wall_s');
c_it   = rows.idx('the_iters_actual');

% ---- the ROW INDEX (THE PARENT ROUND SCANNED THE WHOLE TABLE FOR EVERY
%      LOOKUP; WITH SEVEN ARMS AND 1960 ROWS THAT IS NEEDLESSLY SLOW) --
key = {};
for i = 1:size(D,1)
    key{end+1} = sprintf('%s|%g|%s', D{i,c_case}, str2double(D{i,c_snr}), D{i,c_arm}); %#ok<AGROW>
end
[~,~,iu] = unique(key);
assert(numel(iu)==numel(key),'PRC:DUP', ...
    'the delivered table has a duplicated (case, SNR, arm) key');
rowidx = containers.Map(key,num2cell(1:size(D,1)));

snrs = unique(local_num(D,c_snr));
arms = C.arm_names;

summary = {}; gains = {}; costs = {};
for is = 1:numel(snrs)
    snr = snrs(is);
    sel_snr = str2double(D(:,c_snr))==snr;
    cases = unique(D(sel_snr,c_case));
    % THE COMMON VALID SET OVER **ALL SEVEN** ARMS
    valid = true(numel(cases),1);
    for ia = 1:numel(arms)
        for ic = 1:numel(cases)
            r = local_lookup(rowidx,cases{ic},snr,arms{ia});
            if isempty(r) || ~local_valid(D,r,c_st,c_nm), valid(ic) = false; end
        end
    end
    common = cases(valid);
    for ia = 1:numel(arms)
        v = [];
        for ic = 1:numel(common)
            r = local_lookup(rowidx,common{ic},snr,arms{ia});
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
    % ---- THE PAIRED GAINS ----------------------------------------------
    % (a) BG+MRF AGAINST EVERY OTHER ARM (THE PARENT ROUND's SET, PLUS
    %     THE paper_rel ARM);
    % (b) THE paper_rel ARM AGAINST THE b = 0.01 MAIN-CONTROL ARM (THE
    %     QUESTION OF THIS ROUND).
    for ia = 2:numel(arms)
        gains{end+1} = local_gain(C,D,rowidx,sel_snr,common,snr,arms{1},arms{ia}, ...
            c_case,c_arm,c_db,c_wall); %#ok<AGROW>
    end
    ipc = find(strcmp(arms,'PC-SBL'),1);
    ipr = find(strcmp(arms,'PC-SBL(paper_rel)'),1);
    gains{end+1} = local_gain(C,D,rowidx,sel_snr,common,snr,arms{ipr},arms{ipc}, ...
        c_case,c_arm,c_db,c_wall); %#ok<AGROW>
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
function row = local_gain(C,D,rowidx,sel_snr,common,snr,arm_new,arm_ref,c_case,c_arm,c_db,c_wall)
% THE PAIRED GAIN OF arm_new AGAINST arm_ref:
%   the_gain = NMSE_dB(arm_ref) - NMSE_dB(arm_new);  POSITIVE => arm_new.
g = []; better = 0;
for ic = 1:numel(common)
    r1 = local_lookup(rowidx,common{ic},snr,arm_new);
    r2 = local_lookup(rowidx,common{ic},snr,arm_ref);
    if isempty(r1) || isempty(r2), continue; end
    d = str2double(D{r2,c_db}) - str2double(D{r1,c_db});
    g(end+1) = d;
    if d > 0, better = better + 1; end
end
[lo,hi] = nt6_bootstrap_mean(C,g,'mean');            % THE GAINS ARE ALREADY dB
row = {arm_new,arm_ref,snr,numel(g),mean(g),median(g),lo,hi,better, ...
    local_arm_mean(D,sel_snr,arm_ref,c_arm,c_wall), ...
    local_arm_mean(D,sel_snr,arm_new,c_arm,c_wall)};
end
% ------------------------------------------------------------------------
function r = local_lookup(rowidx,cid,snr,arm)
k = sprintf('%s|%g|%s',cid,snr,arm);
r = [];
if isKey(rowidx,k)
    v = rowidx(k);
    if iscell(v), v = v{1}; end
    r = v;
end
end
% ------------------------------------------------------------------------
function v = local_num(D,col)
v = zeros(size(D,1),1);
for i = 1:size(D,1)
    v(i) = str2double(D{i,col});
end
end
% ------------------------------------------------------------------------
function ok = local_valid(D,r,c_st,c_nm)
% THE SOURCE ROUND's VALIDITY RULE: NOT 'failed' AND FINITE AND
% NON-NEGATIVE.
ok = false;
if isempty(r), return; end
if strcmp(D{r,c_st},'failed'), return; end
v = str2double(D{r,c_nm});
if ~isfinite(v) || v<0, return; end
ok = true;
end
% ------------------------------------------------------------------------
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
% ------------------------------------------------------------------------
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
