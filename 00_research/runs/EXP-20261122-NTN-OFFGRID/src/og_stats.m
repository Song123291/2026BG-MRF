function R = og_stats(C)
%OG_STATS -- THE SUMMARY, THE GAINS, THE RANKS AND THE FLOORS.
%
% IDENTITY: EXP-20261122-NTN-OFFGRID
%
% THE AGGREGATE RULE (THE UPSTREAM's, VERBATIM): THE **LINEAR** NMSE IS
% AVERAGED OVER THE CHANNELS OF A CONDITION **FIRST** AND 10log10 IS TAKEN
% AFTERWARDS. THE INDEPENDENT UNIT IS THE **CHANNEL**.
%
% THE COMMON VALID SET: THE CHANNELS WHERE **ALL SEVEN ARMS** ARE VALID.
% A CHANNEL LOST BY ONE ARM IS COUNTED AND REPORTED, NOT SILENTLY DROPPED.
%
% THE BOOTSTRAP: THE CHANNEL IS THE RESAMPLING UNIT, 9999 REPLICATES, THE
% SEED IS THE PROJECT's REGISTERED ONE (391028001). THE INTERVAL IS
% **POINTWISE**: NO FAMILY-WISE CORRECTION, NO POOLING ACROSS CONDITIONS.
%
% EVERY TABLE IS DELIVERED **PER WORLD AND PER SCORER**: THE POINT OF THE
% ROUND IS THE COMPARISON BETWEEN THEM.
R = struct();
[D, hdr] = og_read_all(C);
R.n_rows = size(D,1);
R.header = hdr;
idx = @(name) find(strcmp(hdr,name),1);
c_world = idx('the_world_id'); c_case = idx('the_case_id');
c_snr   = idx('the_snr_dB');    c_arm  = idx('the_arm');
c_id    = idx('the_algorithm_id');
c_nm_i  = idx('the_nmse_grid_linear'); c_db_i = idx('the_nmse_grid_dB');
c_occ_i = idx('the_nmse_grid_occ_linear'); c_occ_c = idx('the_nmse_cont_occ_linear');
c_nm_c  = idx('the_nmse_cont_linear'); c_db_c = idx('the_nmse_cont_dB');
c_st    = idx('the_status');
c_wall  = idx('the_wall_s');    c_it   = idx('the_iters_actual');
c_fl    = idx('the_floor_cont');
c_out   = idx('the_energy_cont_outside_frac');
c_fd    = idx('the_max_abs_frac_delay'); c_fn = idx('the_max_abs_frac_doppler');
c_nog   = idx('the_n_occupied_grid'); c_noc = idx('the_n_occupied_cont');
c_tau   = idx('the_tau');       c_snr_eq = idx('the_snr_eq_dB');
c_seed  = idx('the_obs_seed');
snrs = unique(local_num(D,c_snr));
arms = C.arm_names;
scorers = {'SC_I','SC_C'};
summary = {}; gains = {}; ranks = {}; costs = {}; floor = {};
% ---- the FLOOR TABLE (PER CASE, INDEPENDENT OF THE SNR) ---------------
cases = unique(D(:,c_case));
for ic = 1:numel(cases)
    r = local_find(D,c_case,cases{ic});
    floor{end+1} = {cases{ic}, str2double(D{r,idx('the_n_paths')}), ...
        str2double(D{r,c_nog}), str2double(D{r,c_noc}), ...
        str2double(D{r,c_out}), 10*log10(max(str2double(D{r,c_fl}),realmin)), ...
        str2double(D{r,c_fd}), str2double(D{r,c_fn}), NaN, NaN, NaN, ...
        str2double(D{r,idx('the_max_abs_offset_delay')}), ...
        str2double(D{r,idx('the_max_abs_offset_doppler')}), ...
        str2double(D{r,idx('the_min_abs_offset_delay')}), ...
        str2double(D{r,idx('the_min_abs_offset_doppler')})}; %#ok<AGROW>
end
% ---- the MAIN TABLES --------------------------------------------------
for iw = 1:numel(C.og.worlds)
    world = C.og.worlds{iw};
    sel_w = strcmp(D(:,c_world),world);
    for is = 1:numel(snrs)
        snr = snrs(is);
        sel_snr = sel_w & (str2double(D(:,c_snr))==snr);
        ccases = unique(D(sel_snr,c_case));
        % THE COMMON VALID SET (SEVEN ARMS, BOTH SCORERS)
        valid = true(numel(ccases),1);
        for ia = 1:numel(arms)
            for ic = 1:numel(ccases)
                r = local_find2(D,sel_snr,ccases{ic},arms{ia},c_case,c_arm);
                if ~local_valid(D,r,c_st,c_nm_i,c_nm_c), valid(ic)=false; end
            end
        end
        common = ccases(valid);
        for isc = 1:2
            sc = scorers{isc};
            c_nm = c_nm_i; c_db = c_db_i;
            if strcmp(sc,'SC_C'), c_nm = c_nm_c; c_db = c_db_c; end
            means = zeros(1,numel(arms));
            c_occ = c_occ_i;
            if strcmp(sc,'SC_C'), c_occ = c_occ_c; end
            for ia = 1:numel(arms)
                v = []; vo = [];
                for ic = 1:numel(common)
                    r = local_find2(D,sel_snr,common{ic},arms{ia},c_case,c_arm);
                    v(end+1) = str2double(D{r,c_nm}); %#ok<AGROW>
                    vo(end+1) = str2double(D{r,c_occ}); %#ok<AGROW>
                end
                m = mean(v);
                mo = mean(vo);
                means(ia) = m;
                [lo,hi] = nt6_bootstrap_mean(C,v,'linear_to_db');
                summary{end+1} = {world, sc, arms{ia}, C.arm_ids{ia}, snr, ...
                    numel(ccases), numel(ccases)-numel(common), numel(common), ...
                    m, 10*log10(max(m,realmin)), lo, hi, C.bootstrap_B, ...
                    local_arm_sum(D,sel_snr,arms{ia},c_arm,c_wall), ...
                    mo, 10*log10(max(mo,realmin))}; %#ok<AGROW>
                costs{end+1} = {world, sc, arms{ia}, snr, numel(common), ...
                    local_arm_mean(D,sel_snr,arms{ia},c_arm,c_wall), ...
                    local_arm_mean(D,sel_snr,arms{ia},c_arm,c_it)}; %#ok<AGROW>
            end
            % ---- the RANKS (1 = THE BEST) ------------------------------
            [~,ord] = sort(means,'ascend');
            rk = zeros(1,numel(arms));
            rk(ord) = 1:numel(arms);
            for ia = 1:numel(arms)
                ranks{end+1} = {world, sc, arms{ia}, C.arm_ids{ia}, snr, ...
                    rk(ia), means(ia), 10*log10(max(means(ia),realmin))}; %#ok<AGROW>
            end
            % ---- the PAIRED GAINS (THE FULL PAIRWISE TABLE) ------------
            for ia = 1:numel(arms)
                for ib = 1:numel(arms)
                    if ia==ib, continue; end
                    g = []; better = 0;
                    for ic = 1:numel(common)
                        r1 = local_find2(D,sel_snr,common{ic},arms{ia},c_case,c_arm);
                        r2 = local_find2(D,sel_snr,common{ic},arms{ib},c_case,c_arm);
                        % THE PAIRED GAIN (THE UPSTREAM's SIGN): THE
                        % REFERENCE's NMSE_dB MINUS THE NEW ARM's NMSE_dB.
                        % **POSITIVE MEANS THE NEW ARM IS BETTER.** (IN THE
                        % UPSTREAM's TABLE BG+MRF IS THE "NEW" ARM AND THE
                        % OTHERS ARE THE "REFERENCE", SO A POSITIVE GAIN
                        % MEANS "BG+MRF IS BETTER".)
                        d = str2double(D{r1,c_db}) - str2double(D{r2,c_db});
                        g(end+1) = d;
                        if d>0, better = better+1; end
                    end
                    [lo,hi] = nt6_bootstrap_mean(C,g,'mean');
                    gains{end+1} = {world, sc, arms{ib}, arms{ia}, snr, ...
                        numel(g), mean(g), median(g), lo, hi, better, ...
                        local_arm_mean(D,sel_snr,arms{ia},c_arm,c_wall), ...
                        local_arm_mean(D,sel_snr,arms{ib},c_arm,c_wall)}; %#ok<AGROW>
                end
            end
        end
    end
end
R.summary = summary; R.gains = gains; R.ranks = ranks;
R.costs = costs; R.floor = floor;
% ---- THE DIRICHLET DIAGNOSTIC COLUMNS AND THE QUANTISATION OFFSETS -----
% THE MATCHED-FILTER (DD-DOMAIN) FLOOR AND THE OUTSIDE SHARE ARE THE
% DIAGNOSTIC CONVENTION (THE CARD Sec.2.2); THEY ARE FILLED IN HERE FROM
% results/floor_dirichlet.csv SO THE FLOOR TABLE CARRIES BOTH.
% THE **QUANTISATION OFFSET** (THE DISTANCE FROM THE ROUNDED CELL) IS
% REBUILT HERE FROM THE SCENE: IT IS THE PHYSICALLY MEANINGFUL NUMBER
% (IT IS ALWAYS <= 0.5), WHEREAS THE DELIVERED SLOT COLUMN
% 'the_max_abs_frac_delay' CARRIES THE **FLOOR-RELATIVE** FRACTIONAL
% PART (WHICH LIES IN [0,1)) -- THE TWO MUST NOT BE CONFUSED.
dfn = fullfile(C.res_dir,'floor_dirichlet.csv');
if exist(dfn,'file')==2
    [dh, dr] = nt6_read_csv(dfn);
    d1 = find(strcmp(dh,'the_case_id'),1);
    d2 = find(strcmp(dh,'the_dirichlet_floor_dB'),1);
    d3 = find(strcmp(dh,'the_dirichlet_outside_frac'),1);
    d4 = find(strcmp(dh,'the_n_occ_dirichlet'),1);
    for i = 1:numel(floor)
        k = find(strcmp(dr(:,d1),floor{i}{1}),1);
        if ~isempty(k)
            floor{i}{9}  = str2double(dr{k,d2});
            floor{i}{10} = str2double(dr{k,d3});
            floor{i}{11} = str2double(dr{k,d4});
        end
    end
end
nt6_write_table(fullfile(C.res_dir,'summary_by_snr.csv'), ...
    {'the_world_id','the_scorer','the_arm','the_algorithm_id','the_snr_dB', ...
     'the_n_cases','the_n_lost_common_set','the_n_common_valid', ...
     'the_mean_nmse_linear','the_nmse_dB','the_ci95_lo_dB','the_ci95_hi_dB', ...
     'the_n_bootstrap_replicates','the_total_wall_s', ...
     'the_occ_mean_linear','the_occ_nmse_dB'},summary);
nt6_write_table(fullfile(C.res_dir,'gains_by_snr.csv'), ...
    {'the_world_id','the_scorer','the_arm_new','the_arm_reference','the_snr_dB', ...
     'the_n_channels_paired','the_mean_gain_dB','the_median_gain_dB', ...
     'the_ci95_lo_dB','the_ci95_hi_dB','the_n_channels_new_better', ...
     'the_mean_wall_s_reference','the_mean_wall_s_new'},gains);
nt6_write_table(fullfile(C.res_dir,'ranking_by_snr.csv'), ...
    {'the_world_id','the_scorer','the_arm','the_algorithm_id','the_snr_dB', ...
     'the_rank','the_mean_nmse_linear','the_nmse_dB'},ranks);
nt6_write_table(fullfile(C.res_dir,'cost_by_snr.csv'), ...
    {'the_world_id','the_scorer','the_arm','the_snr_dB','the_n_common_valid', ...
     'the_mean_wall_s','the_mean_iters'},costs);
nt6_write_table(fullfile(C.res_dir,'floor_by_case.csv'), ...
    {'the_case_id','the_n_paths','the_n_occupied_grid','the_n_occupied_cont', ...
     'the_energy_cont_outside_frac', ...
     'the_floor_cont_dB','the_max_abs_frac_delay','the_max_abs_frac_doppler', ...
     'the_dirichlet_floor_dB','the_dirichlet_outside_frac','the_n_occ_dirichlet', ...
     'the_max_abs_offset_delay','the_max_abs_offset_doppler', ...
     'the_min_abs_offset_delay','the_min_abs_offset_doppler'},floor);
% ---- the consolidated per-slot table ----------------------------------
allrows = cell(size(D,1),1);
for i = 1:size(D,1), allrows{i} = D(i,:); end
nt6_write_table(fullfile(C.res_dir,'per_slot_all.csv'),hdr,allrows);
% ---- THE PER-CASE TABLES **IN THE UPSTREAM's COLUMN SHAPE** -------------
% THE SHARED PER-CASE TABLES ARE ONE PER (WORLD, CRITERION), WITH THE
% UPSTREAM's COLUMN NAMES (the_case_id / the_snr_dB / the_arm /
% the_nmse_linear / the_nmse_dB), SO THAT A PER-CASE PAIRED COMPARISON
% CAN BE RECOMPUTED FROM THEM **WITHOUT** KNOWING THIS ROUND's TWO-
% CRITERION SCHEMA. THE VALUES ARE THE SAME NUMBERS, DELIVERED TWICE.
for iw = 1:numel(C.og.worlds)
    for isc = 1:2
        sc = scorers{isc};
        c_nm = c_nm_i; c_db = c_db_i;
        if strcmp(sc,'SC_C'), c_nm = c_nm_c; c_db = c_db_c; end
        sel = strcmp(D(:,c_world),C.og.worlds{iw});
        rows2 = {};
        for i = 1:size(D,1)
            if ~sel(i), continue; end
            rows2{end+1} = {D{i,c_case}, D{i,c_snr}, D{i,c_arm}, ...
                D{i,c_nm}, D{i,c_db}, D{i,c_id}, D{i,c_world}}; %#ok<AGROW>
        end
        nt6_write_table(fullfile(C.res_dir,sprintf('per_case_%s_%s.csv', ...
            lower(C.og.worlds{iw}),lower(sc))), ...
            {'the_case_id','the_snr_dB','the_arm','the_nmse_linear','the_nmse_dB', ...
             'the_algorithm_id','the_world_id'},rows2);
    end
end
fprintf('  STATS: %d rows, %d summary, %d gains, %d rank, %d cost, %d floor rows\n', ...
    R.n_rows,numel(summary),numel(gains),numel(ranks),numel(costs),numel(floor));
end
% ------------------------------------------------------------------------
function v = local_num(D,col)
v = zeros(size(D,1),1);
for i = 1:size(D,1), v(i) = str2double(D{i,col}); end
end
% ------------------------------------------------------------------------
function r = local_find(D,col,val)
r = find(strcmp(D(:,col),val),1);
if isempty(r), r = 1; end
end
% ------------------------------------------------------------------------
function r = local_find2(D,sel,cid,arm,c_case,c_arm)
r = find(sel & strcmp(D(:,c_case),cid) & strcmp(D(:,c_arm),arm),1);
if isempty(r), r = 1; end
end
% ------------------------------------------------------------------------
function ok = local_valid(D,r,c_st,c_nm1,c_nm2)
ok = true;
if strcmp(D{r,c_st},'failed'), ok = false; return; end
v1 = str2double(D{r,c_nm1}); v2 = str2double(D{r,c_nm2});
if ~isfinite(v1) || v1<0 || ~isfinite(v2) || v2<0, ok = false; end
end
% ------------------------------------------------------------------------
function v = local_arm_sum(D,sel,arm,c_arm,c_val)
v = 0;
for i = 1:size(D,1)
    if sel(i) && strcmp(D{i,c_arm},arm), v = v + str2double(D{i,c_val}); end
end
end
% ------------------------------------------------------------------------
function v = local_arm_mean(D,sel,arm,c_arm,c_val)
v = []; s = 0;
for i = 1:size(D,1)
    if sel(i) && strcmp(D{i,c_arm},arm), s = s + str2double(D{i,c_val}); v(end+1)=1; end %#ok<AGROW>
end
if isempty(v), v = NaN; else, v = s/numel(v); end
end
