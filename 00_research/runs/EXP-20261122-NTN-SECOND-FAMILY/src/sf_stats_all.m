function sf_stats_all(C, cases)
%SF_STATS_ALL -- EVERY STATISTICAL TABLE OF THIS ROUND.
%
% IDENTITY: EXP-20261122-NTN-SECOND-FAMILY
%
% (1) THE SUMMARY, THE GAINS (BG+MRF AGAINST EVERY OTHER ARM), THE COSTS
%     AND THE CONSOLIDATED PER-CASE TABLE: THE **FAMILY-1 ROUND's OWN**
%     STATISTICS CODE (nt6_stats.m, A BIT-IDENTICAL COPY), SO THE RULES
%     ARE THE SAME BY CONSTRUCTION.
% (2) THE PAIRED GAINS OF AN EXPLICIT LIST OF ARM PAIRS, FOR **BOTH**
%     CHANNEL FAMILIES: THE FAMILY-2 ROWS ARE COMPUTED FROM THIS ROUND's
%     OWN DELIVERED ROWS; THE FAMILY-1 ROWS ARE COMPUTED FROM THE
%     UPSTREAM ROUNDS' READ-ONLY DELIVERED ROWS WITH THE **SAME** CODE.
%     THE `no-coupling` PAIRINGS ARE THE OI-013 DELIVERABLE.
% (3) THE OCCUPIED-CELL NMSE, THE ALPHA MECHANISM AND THE PER-ROUND
%     TRAJECTORY, AGGREGATED OVER THE CHANNELS.
% (4) THE CHANNEL-STRUCTURE COMPARISON BETWEEN THE TWO FAMILIES (THE
%     MEASURED STRUCTURAL DIFFERENCE, NOT AN ASSUMED ONE).
nt6_stats(C);

% ---- (2) the paired gains of the explicit arm pairs --------------------
pairs2 = { ...
    {'BG+MRF','BG','BG+MRF vs BG'}, ...
    {'PC-SBL','PC-SBL(no-coupling)','coupling vs no-coupling (b=0.01 absolute)'}, ...
    {'PC-SBL(paper)','PC-SBL(no-coupling, paper)','coupling vs no-coupling (b=1e-4 absolute)'}, ...
    {'PC-SBL(paper_rel)','PC-SBL(no-coupling, paper_rel)','coupling vs no-coupling (b=1e-4 scale-relative)'}};
R2 = sf_paired_gains(C,{fullfile(C.res_dir,'case')},pairs2,'FAMILY2');
% THE FAMILY-1 ROWS (READ-ONLY): THE MAIN COMPARISON AND THE ONE `no-coupling`
% PAIRING THAT EXISTS THERE (b = 0.01). THE TWO MISSING PAIRINGS ARE THE
% ROWS OI-013 ASKED FOR AND THIS ROUND ADDS THEM.
pairs1 = { ...
    {'BG+MRF','BG','BG+MRF vs BG'}, ...
    {'PC-SBL','PC-SBL(no-coupling)','coupling vs no-coupling (b=0.01 absolute)'}};
R1 = sf_paired_gains(C,{C.family1_curve_case,C.family1_pcv_case},pairs1,'FAMILY1');
allrows = [R1.rows R2.rows];
nt6_write_table(fullfile(C.res_dir,'gains_paired_by_snr.csv'), ...
    {'the_channel_family','the_pair_label','the_arm_a','the_arm_b','the_snr_dB', ...
     'the_n_channels_paired','the_mean_gain_dB','the_median_gain_dB', ...
     'the_ci95_lo_dB','the_ci95_hi_dB','the_n_channels_a_better'}, allrows);

% ---- (3) the diagnostics, aggregated over the channels -----------------
sf_agg_diag_slot(C);
sf_agg_diag_round(C);

% ---- (4) the channel-structure comparison -----------------------------
sf_channel_comparison(C);
% ---- (5) THE GENERATOR's OWN ACCEPTANCE SUITE, RECONCILED -------------
sf_gen_reconciliation(C);
fprintf('  STATS: every table written\n');
end
% ------------------------------------------------------------------------
function sf_agg_diag_slot(C)
d = dir(fullfile(C.res_dir,'diag_slot','*.csv'));
names = {d.name}; [~,ord] = sort(names); names = names(ord);
hdr = {}; data = {};
for i = 1:numel(names)
    [h,r] = nt6_read_csv(fullfile(C.res_dir,'diag_slot',names{i}));
    if isempty(hdr), hdr = h; else, assert(isequal(hdr,h),'SF:AGG:HDR','the diag files have different headers'); end
    data = [data; r]; %#ok<AGROW>
end
c_snr = find(strcmp(hdr,'the_snr_dB'),1);
c_arm = find(strcmp(hdr,'the_arm'),1);
c_occ = find(strcmp(hdr,'the_nmse_occupied_linear'),1);
c_ain = find(strcmp(hdr,'the_alpha_in_mean'),1);
c_aou = find(strcmp(hdr,'the_alpha_out_mean'),1);
c_rat = find(strcmp(hdr,'the_alpha_ratio_in_out'),1);
c_200 = find(strcmp(hdr,'the_alpha_ceil200_touch_rate'),1);
c_nin = find(strcmp(hdr,'the_n_occupied_in'),1);
% EVERY NUMERIC COLUMN IS CONVERTED **ONCE** (A PER-ROW str2double INSIDE
% THE GROUPING LOOP WOULD BE ~200 MILLION CALLS).
snr_v = cellfun(@str2double,data(:,c_snr));
occ_v = cellfun(@str2double,data(:,c_occ));
ain_v = cellfun(@str2double,data(:,c_ain));
aou_v = cellfun(@str2double,data(:,c_aou));
rat_v = cellfun(@str2double,data(:,c_rat));
t200_v = cellfun(@str2double,data(:,c_200));
nin_v = cellfun(@str2double,data(:,c_nin));
snrs = unique(snr_v);
arms = unique(data(:,c_arm));
occ = {}; alpha = {};
for is = 1:numel(snrs)
    for ia = 1:numel(arms)
        sel = (snr_v==snrs(is)) & strcmp(data(:,c_arm),arms{ia});
        v = occ_v(sel); v = v(isfinite(v) & (v>=0));
        if isempty(v), continue; end
        occ{end+1} = {arms{ia},snrs(is),numel(v),mean(v),10*log10(max(mean(v),realmin))}; %#ok<AGROW>
        ain = ain_v(sel); aou = aou_v(sel);
        rat = rat_v(sel); t200 = t200_v(sel);
        nin = nin_v(sel);
        alpha{end+1} = {arms{ia},snrs(is), ...
            mean(ain(isfinite(ain))), mean(aou(isfinite(aou))), ...
            mean(rat(isfinite(rat))), mean(t200(isfinite(t200))), ...
            mean(nin(isfinite(nin)))}; %#ok<AGROW>
    end
end
nt6_write_table(fullfile(C.res_dir,'occupied_cell_by_snr.csv'), ...
    {'the_arm','the_snr_dB','the_n_channels','the_mean_nmse_occupied_linear','the_nmse_occupied_dB'},occ);
nt6_write_table(fullfile(C.res_dir,'alpha_mechanism_by_snr.csv'), ...
    {'the_arm','the_snr_dB','the_alpha_in_mean','the_alpha_out_mean', ...
     'the_alpha_ratio_in_out','the_alpha_ceil200_touch_rate','the_n_occupied_in'},alpha);
end
% ------------------------------------------------------------------------
function sf_agg_diag_round(C)
d = dir(fullfile(C.res_dir,'diag_round','*.csv'));
names = {d.name}; [~,ord] = sort(names); names = names(ord);
hdr = {}; data = {};
for i = 1:numel(names)
    [h,r] = nt6_read_csv(fullfile(C.res_dir,'diag_round',names{i}));
    if isempty(hdr), hdr = h; else, assert(isequal(hdr,h),'SF:AGR2:HDR','the diag files have different headers'); end
    data = [data; r]; %#ok<AGROW>
end
c_snr = find(strcmp(hdr,'the_snr_dB'),1);
c_arm = find(strcmp(hdr,'the_arm'),1);
c_rd  = find(strcmp(hdr,'the_round'),1);
c_nm  = find(strcmp(hdr,'the_nmse_linear'),1);
c_al  = find(strcmp(hdr,'the_alpha_mean'),1);
c_sw  = find(strcmp(hdr,'the_mstep_sweeps'),1);
% EVERY NUMERIC COLUMN IS CONVERTED **ONCE**.
snr_v = cellfun(@str2double,data(:,c_snr));
rd_v  = cellfun(@str2double,data(:,c_rd));
nm_v  = cellfun(@str2double,data(:,c_nm));
al_v  = cellfun(@str2double,data(:,c_al));
sw_v  = cellfun(@str2double,data(:,c_sw));
snrs = unique(snr_v);
arms = unique(data(:,c_arm));
traj = {}; sweep = {};
for is = 1:numel(snrs)
    for ia = 1:numel(arms)
        for k = 1:30
            sel = (snr_v==snrs(is)) & strcmp(data(:,c_arm),arms{ia}) & (rd_v==k);
            if ~any(sel), continue; end
            v = nm_v(sel); v = v(isfinite(v) & (v>=0));
            a = al_v(sel);
            if isempty(v), continue; end
            traj{end+1} = {arms{ia},snrs(is),k,mean(v),10*log10(max(mean(v),realmin)),mean(a)}; %#ok<AGROW>
        end
        sel = (snr_v==snrs(is)) & strcmp(data(:,c_arm),arms{ia});
        s = sw_v(sel); s = s(isfinite(s));
        if isempty(s), continue; end
        sweep{end+1} = {arms{ia},snrs(is),sum(s),mean(s),max(s)}; %#ok<AGROW>
    end
end
nt6_write_table(fullfile(C.res_dir,'trajectory_by_snr_round.csv'), ...
    {'the_arm','the_snr_dB','the_round','the_mean_nmse_linear','the_nmse_dB','the_alpha_mean'},traj);
nt6_write_table(fullfile(C.res_dir,'mstep_sweeps_by_snr.csv'), ...
    {'the_arm','the_snr_dB','the_total_sweeps','the_mean_sweeps','the_max_sweeps'},sweep);
end
% ------------------------------------------------------------------------
function v = local_num(D,col)
v = zeros(size(D,1),1);
for i = 1:size(D,1), v(i) = str2double(D{i,col}); end
end
