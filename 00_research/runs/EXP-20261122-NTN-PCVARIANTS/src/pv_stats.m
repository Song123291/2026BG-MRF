function R = pv_stats(C)
%PV_STATS -- THE SUMMARY, THE GAINS, THE COSTS AND THE MECHANISM TABLES.
%
% IDENTITY: EXP-20261122-NTN-PCVARIANTS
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
H = pv_headers();

% ---- the DELIVERED TABLE (READ FROM DISK) ------------------------------
rows = nt6_read_all(C);
R.n_rows = size(rows.data,1);
R.header = rows.header;
D = rows.data;
c_case = rows.idx('the_case_id'); c_snr = rows.idx('the_snr_dB');
c_arm  = rows.idx('the_arm'); c_id = rows.idx('the_algorithm_id');
c_nm   = rows.idx('the_nmse_linear'); c_db = rows.idx('the_nmse_dB');
c_st   = rows.idx('the_status'); c_wall = rows.idx('the_wall_s');
c_it   = rows.idx('the_iters_actual');

% ---- the ROW INDEX ------------------------------------------------------
key = {};
for i = 1:size(D,1)
    key{end+1} = sprintf('%s|%g|%s', D{i,c_case}, str2double(D{i,c_snr}), D{i,c_arm}); %#ok<AGROW>
end
[~,~,iu] = unique(key);
assert(numel(iu)==numel(key),'PV:DUP', ...
    'the delivered table has a duplicated (case, SNR, arm) key');
rowidx = containers.Map(key,num2cell(1:size(D,1)));

snrs = sort(unique(local_num(D,c_snr)));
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
        [lo,hi] = nt6_bootstrap_mean(C,v,'linear_to_db');
        costs{end+1} = {arms{ia}, C.arm_ids{ia}, snr, numel(common), ...
            local_arm_mean(D,sel_snr,arms{ia},c_arm,c_wall), ...
            local_arm_mean(D,sel_snr,arms{ia},c_arm,c_it), ...
            local_arm_sum(D,sel_snr,arms{ia},c_arm,c_wall)}; %#ok<AGROW>
        summary{end+1} = {arms{ia}, C.arm_ids{ia}, snr, numel(cases), ...
            numel(cases)-numel(common), numel(common), numel(v), m, db, lo, hi, ...
            C.bootstrap_B, local_arm_sum(D,sel_snr,arms{ia},c_arm,c_wall)}; %#ok<AGROW>
    end
    % ---- THE PAIRED GAINS ----------------------------------------------
    pairs = local_gain_pairs(C);
    for ip = 1:size(pairs,1)
        gains{end+1} = local_gain(C,D,rowidx,sel_snr,common,snr, ...
            pairs{ip,1},pairs{ip,2},c_case,c_arm,c_db,c_wall); %#ok<AGROW>
    end
end

% ======================================================================
% THE INSTRUMENTED TABLES (THE FOUR PC BUILDS)
% ======================================================================
[slot_hdr, slot_rows] = pv_read_dir(fullfile(C.res_dir,'inst_slot'),H.slot);
[rnd_hdr, rnd_rows] = pv_read_dir(fullfile(C.res_dir,'inst_round'),H.round);
R.n_inst_slot = size(slot_rows,1);
R.n_inst_round = size(rnd_rows,1);
s_arm = local_col(slot_hdr,'the_arm');
s_snr = local_col(slot_hdr,'the_snr_dB');
s_nm  = local_col(slot_hdr,'the_nmse_linear');
s_oc  = local_col(slot_hdr,'the_nmse_occupied_linear');
s_99  = local_col(slot_hdr,'the_nmse_occ99_linear');
s_in  = local_col(slot_hdr,'the_alpha_in_mean');
s_out = local_col(slot_hdr,'the_alpha_out_mean');
s_rat = local_col(slot_hdr,'the_alpha_ratio_in_out');
s_ce  = local_col(slot_hdr,'the_alpha_ceiling');
s_nc  = local_col(slot_hdr,'the_n_at_ceiling');
s_cr  = local_col(slot_hdr,'the_ceiling_rate');
s_r2  = local_col(slot_hdr,'the_rate_alpha_ge_200');
s_be  = local_col(slot_hdr,'the_b_eff');
s_ei  = local_col(slot_hdr,'the_effprec_in_mean');
s_eo  = local_col(slot_hdr,'the_effprec_out_mean');
s_nsup = local_col(slot_hdr,'the_n_occupied_cells');
s_efo = local_col(slot_hdr,'the_energy_frac_occupied');

% ---- the OCCUPIED-CELL AND THE FULL-GRID VIEW (THE SAME INSTRUMENT) ----
occ = {}; mech = {};
for is = 1:numel(snrs)
    snr = snrs(is);
    for ia = 1:numel(C.arm_instrumented_names)
        an = C.arm_instrumented_names{ia};
        sel = strcmp(slot_rows(:,s_arm),an) & str2double(slot_rows(:,s_snr))==snr;
        vfull = local_vals(slot_rows,sel,s_nm);
        vocc  = local_vals(slot_rows,sel,s_oc);
        v99   = local_vals(slot_rows,sel,s_99);
        if isempty(vfull), continue; end
        [lo,hi] = nt6_bootstrap_mean(C,vocc,'linear_to_db');
        occ{end+1} = {an, snr, numel(vocc), mean(vfull), ...
            10*log10(max(mean(vfull),realmin)), mean(vocc), ...
            10*log10(max(mean(vocc),realmin)), lo, hi, mean(v99), ...
            10*log10(max(mean(v99),realmin))}; %#ok<AGROW>
        mech{end+1} = {an, snr, numel(vfull), ...
            mean(local_vals(slot_rows,sel,s_in)), mean(local_vals(slot_rows,sel,s_out)), ...
            mean(local_vals(slot_rows,sel,s_rat)), mean(local_vals(slot_rows,sel,s_be)), ...
            mean(local_vals(slot_rows,sel,s_ce)), mean(local_vals(slot_rows,sel,s_nc)), ...
            mean(local_vals(slot_rows,sel,s_cr)), mean(local_vals(slot_rows,sel,s_r2)), ...
            mean(local_vals(slot_rows,sel,s_ei)), mean(local_vals(slot_rows,sel,s_eo)), ...
            mean(local_vals(slot_rows,sel,s_nsup)), mean(local_vals(slot_rows,sel,s_efo))}; %#ok<AGROW>
    end
end

% ---- the PER-ROUND TRAJECTORY (THE MEAN OVER THE CHANNELS) -------------
r_arm = local_col(rnd_hdr,'the_arm');
r_snr = local_col(rnd_hdr,'the_snr_dB');
r_rnd = local_col(rnd_hdr,'the_round');
r_nm  = local_col(rnd_hdr,'the_nmse_linear');
r_oc  = local_col(rnd_hdr,'the_nmse_occupied_linear');
traj = {};
for is = 1:numel(snrs)
    snr = snrs(is);
    for ia = 1:numel(C.arm_instrumented_names)
        an = C.arm_instrumented_names{ia};
        for t = 1:C.T_budget
            sel = strcmp(rnd_rows(:,r_arm),an) & str2double(rnd_rows(:,r_snr))==snr & ...
                str2double(rnd_rows(:,r_rnd))==t;
            v = local_vals(rnd_rows,sel,r_nm);
            vo = local_vals(rnd_rows,sel,r_oc);
            if isempty(v), continue; end
            traj{end+1} = {an, snr, t, numel(v), mean(v), ...
                10*log10(max(mean(v),realmin)), mean(vo), ...
                10*log10(max(mean(vo),realmin))}; %#ok<AGROW>
        end
    end
end

% ---- WRITE EVERYTHING --------------------------------------------------
nt6_write_table(fullfile(C.res_dir,'per_case_all.csv'),rows.header,local_as_rowcells(D));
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
nt6_write_table(fullfile(C.res_dir,'pc_slot_all.csv'),slot_hdr,local_as_rowcells(slot_rows));
nt6_write_table(fullfile(C.res_dir,'pc_round_all.csv'),rnd_hdr,local_as_rowcells(rnd_rows));
nt6_write_table(fullfile(C.res_dir,'occupied_cell_by_snr.csv'), ...
    {'the_arm','the_snr_dB','the_n_channels','the_mean_nmse_linear','the_nmse_dB', ...
     'the_mean_nmse_occupied_linear','the_nmse_occupied_dB','the_ci95_lo_dB', ...
     'the_ci95_hi_dB','the_mean_nmse_occ99_linear','the_nmse_occ99_dB'},occ);
nt6_write_table(fullfile(C.res_dir,'alpha_mechanism_by_snr.csv'), ...
    {'the_arm','the_snr_dB','the_n_channels','the_alpha_in_mean','the_alpha_out_mean', ...
     'the_alpha_ratio_in_out','the_b_eff','the_alpha_ceiling','the_n_at_ceiling', ...
     'the_ceiling_rate','the_rate_alpha_ge_200','the_effprec_in_mean', ...
     'the_effprec_out_mean','the_n_occupied_cells','the_energy_frac_occupied'},mech);
nt6_write_table(fullfile(C.res_dir,'trajectory_by_snr_round.csv'), ...
    {'the_arm','the_snr_dB','the_round','the_n_channels','the_mean_nmse_linear', ...
     'the_nmse_dB','the_mean_nmse_occupied_linear','the_nmse_occupied_dB'},traj);

% ---- the ROW PROVENANCE (THE REUSED / THE FITTED ARE KEPT APART) -------
prov = pv_row_provenance(C,D,c_case,c_snr,c_arm,c_id);
nt6_write_table(fullfile(C.res_dir,'row_provenance.csv'), ...
    {'the_case_id','the_snr_dB','the_arm','the_algorithm_id','the_row_source'},prov);

fprintf('  STATS: %d delivered rows, %d summary, %d gains, %d cost, %d inst-slot, %d inst-round\n', ...
    R.n_rows,numel(summary),numel(gains),numel(costs),R.n_inst_slot,R.n_inst_round);
R.summary = summary; R.gains = gains; R.costs = costs;
R.occ = occ; R.mech = mech; R.traj = traj;
end
% ------------------------------------------------------------------------
function pairs = local_gain_pairs(C)
% THE PAIRED GAINS OF THIS ROUND. THE FIRST GROUP IS THE PARENT ROUND's
% CONVENTION (BG+MRF AGAINST EVERY OTHER ARM); THE SECOND GROUP IS THE
% QUESTION OF THIS ROUND (THE PC FACTORS).
pairs = {};
for ia = 1:numel(C.arm_names)
    if strcmp(C.arm_names{ia},'BG+MRF'), continue; end
    pairs(end+1,:) = {'BG+MRF', C.arm_names{ia}}; %#ok<AGROW>
end
pairs(end+1,:) = {'PC-SBL(paper_rel)','PC-SBL'};
pairs(end+1,:) = {'PC-SBL(paper)','PC-SBL'};
pairs(end+1,:) = {'PC-SBL(no-coupling)','PC-SBL'};
pairs(end+1,:) = {'PC-SBL(paper)','PC-SBL(paper_rel)'};
pairs(end+1,:) = {'PC-SBL(paper_rel)','PC-SBL(no-coupling)'};
pairs(end+1,:) = {'E-SBL','PC-SBL'};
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
function [hdr, rows] = pv_read_dir(d, hdr)
% READ EVERY CSV OF A DIRECTORY INTO ONE TABLE (THE HEADER MUST MATCH).
files = dir(fullfile(d,'*.csv'));
names = {files.name};
[~,ord] = sort(names);
names = names(ord);
hdr = {}; rows = {};
for i = 1:numel(names)
    [h, r] = nt6_read_csv(fullfile(d,names{i}));
    if isempty(hdr)
        hdr = h;
    else
        assert(isequal(hdr,h),'PV:READDIR', ...
            'the files in %s have different headers',d);
    end
    rows = [rows; r]; %#ok<AGROW>
end
end
% ------------------------------------------------------------------------
function i = local_col(hdr,name)
i = find(strcmp(hdr,name),1);
assert(~isempty(i),'PV:COL','the column %s is missing',name);
end
% ------------------------------------------------------------------------
function v = local_vals(rows, sel, col)
v = [];
for i = 1:size(rows,1)
    if sel(i)
        x = str2double(rows{i,col});
        if isfinite(x), v(end+1) = x; end %#ok<AGROW>
    end
end
end
% ------------------------------------------------------------------------
function out = local_as_rowcells(D)
out = cell(size(D,1),1);
for i = 1:size(D,1)
    out{i} = D(i,:);
end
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
