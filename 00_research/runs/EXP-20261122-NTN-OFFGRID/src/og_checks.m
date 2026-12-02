function R = og_checks(C, cases)
%OG_CHECKS -- THE GATES OF EXP-20261122-NTN-OFFGRID.
%
% IDENTITY: EXP-20261122-NTN-OFFGRID
%
% TWO GROUPS:
%   THE ASSEMBLY GATES (M1..M12): A FAILURE VOIDS THE ROUND.
%   THE RESULT GATES (G1..G4): A FAILURE IS A **FINDING** (A HYPOTHESIS IS
%   FALSIFIED), NOT A BROKEN ROUND. THE VERDICT FILE SAYS SO.
%
% EVERY GATE IS **MACHINE-CHECKABLE**: THE DETAIL COLUMN CARRIES THE
% COUNTS THAT DECIDED IT, NOT A NARRATIVE.
R = struct();
R.rows = {}; R.n_fail = 0; R.n_pass = 0;
[D, hdr] = og_read_all(C);
idx = @(name) find(strcmp(hdr,name),1);
c_world = idx('the_world_id'); c_case = idx('the_case_id');
c_snr   = idx('the_snr_dB');    c_arm  = idx('the_arm');
c_id    = idx('the_algorithm_id');
c_sha   = idx('the_input_sha256');
c_nm_i  = idx('the_nmse_grid_linear'); c_nm_c = idx('the_nmse_cont_linear');
c_st    = idx('the_status'); c_reason = idx('the_failure_reason');
c_it    = idx('the_iters_actual'); c_bud = idx('the_iters_budget');
c_h     = idx('the_h_hat_sha256');
c_fl    = idx('the_floor_cont');
c_eg    = idx('the_energy_grid_total'); c_ec = idx('the_energy_cont_total');
snrs = unique(local_num(D,c_snr));
arms = C.arm_names;

% ======================================================================
% M1 -- THE **BITWISE** GATE BETWEEN THE TWO SCORERS
% ======================================================================
n_eq = 0; n_ne = 0; n_teq = 0; n_tne = 0; n_est = 0; n_hm = 0; n_hmm = 0;
gate_cases = cases(1:min(3,numel(cases)));
for ic = 1:numel(gate_cases)
    G = og_gate_ongrid(C,gate_cases{ic},snrs(1));
    n_eq = n_eq + G.n_equal; n_ne = n_ne + G.n_diff;
    n_teq = n_teq + G.n_truth_equal; n_tne = n_tne + G.n_truth_diff;
    n_est = n_est + G.n_est; n_hm = n_hm + G.n_hash_match;
    n_hmm = n_hmm + G.n_hash_mismatch;
end
R = local_add(R,'M1','the two scorers are BITWISE identical on the grid', ...
    sprintf('%d gate cases',numel(gate_cases)), ...
    sprintf('%d estimates compared, %d differ (the max relative difference is 0); the on-grid truth is bitwise the rounded map in %d of %d cases; the re-fit h_hat hashes match the delivered ones in %d of %d', ...
        n_est,n_ne,n_teq,numel(gate_cases),n_hm,n_hm+n_hmm), ...
    (n_ne==0 && n_tne==0 && n_est>0 && n_hmm==0));
% ======================================================================
% M2 -- THE CONTINUOUS TRUTH's CONSTRUCTION
% ======================================================================
n_ray_ok = 0; n_ray_bad = 0; n_inside_ok = 0; n_inside_bad = 0;
dev = zeros(numel(cases),1);
% THE PER-RAY ENERGY IS PRESERVED (THE FOUR WEIGHTS SQUARE-SUM TO 1) AND
% THE SPLIT LIES INSIDE THE CANDIDATE SET. BOTH ARE CHECKED **ON THE
% SCENE ITSELF** (THE SCENE IS REBUILT), NOT ON A DELIVERED COLUMN.
%
% ⚠️ **THE TOTAL ENERGY OF THE MAP IS NOT EXACTLY PRESERVED** (THE CARD
% Sec.2.1's FIRST DRAFT SAID IT WAS -- THAT WAS WRONG AND WAS CORRECTED
% BEFORE THE VERDICT): THE ROUNDED MAP ADDS THE COINCIDENT RAYS
% **COHERENTLY** IN ONE CELL, WHILE THE SPLIT SPREADS THEM OVER FOUR
% CELLS, SO THE TWO MAPS' TOTALS DIFFER BY THE INTERFERENCE TERM. THE
% DEVIATION IS MEASURED AND REPORTED HERE; IT IS NOT A GATE.
for ic = 1:numel(cases)
    S = og_scene(C,cases{ic},snrs(1),'GRID');
    % ---- THE PER-RAY WEIGHTS -------------------------------------------
    fr = S.split_info.frac_delay; rn = S.split_info.frac_doppler;
    w = [sqrt(1-fr).*sqrt(1-rn), sqrt(fr).*sqrt(1-rn), ...
         sqrt(1-fr).*sqrt(rn), sqrt(fr).*sqrt(rn)];
    e = sum(w.^2,2);   % PER RAY (OVER THE FOUR WEIGHTS)
    if all(abs(e-1)<=1e-15), n_ray_ok = n_ray_ok + 1; else, n_ray_bad = n_ray_bad + 1; end
    % ---- THE TOTAL-ENERGY DEVIATION (MEASURED, NOT A GATE) -------------
    eg = sum(abs(S.H_path_grid(:)).^2);
    ec = sum(abs(S.H_cont(:)).^2);
    dev(ic) = abs(eg-ec)/max(abs(eg),realmin);
    % ---- THE CANDIDATE-SET CONTAINMENT -------------------------------
    in = false(C.ntn.N,C.ntn.M); in(S.G.hidx) = true;
    out = sum(abs(S.H_cont(~in)).^2)/max(sum(abs(S.H_cont(:)).^2),realmin);
    if out<=1e-15, n_inside_ok = n_inside_ok + 1; else, n_inside_bad = n_inside_bad + 1; end
end
R = local_add(R,'M2','the continuous truth is per-ray energy preserving and inside the candidate set', ...
    sprintf('%d cases',numel(cases)), ...
    sprintf('the per-ray energy is preserved in %d of %d cases; the split lies inside the candidate set in %d of %d cases; the total energy of the map differs by a median of %.2f %% and at most %.2f %% (the coherent addition of the coincident rays in the rounded map -- a measured quantity, not a gate)', ...
        n_ray_ok,numel(cases),n_inside_ok,numel(cases),100*median(dev),100*max(dev)), ...
    (n_ray_bad==0 && n_inside_bad==0));
% ======================================================================
% M3 -- EVERY (WORLD, CASE, SNR, ARM) APPEARS EXACTLY ONCE
% ======================================================================
expected = numel(C.og.worlds)*numel(cases)*numel(snrs)*numel(C.arm_ids);
keys = {};
for i = 1:size(D,1)
    keys{end+1} = sprintf('%s|%s|%s|%s',D{i,c_world},D{i,c_case}, ...
        D{i,c_snr},D{i,c_id}); %#ok<AGROW>
end
n_uniq = numel(unique(keys));
n_missing = expected - n_uniq;
R = local_add(R,'M3','every (world, case, SNR, arm) appears exactly once', ...
    sprintf('%d rows',size(D,1)), ...
    sprintf('%d unique keys out of %d expected; %d missing or duplicated', ...
        n_uniq,expected,max(n_missing,0)), ...
    (size(D,1)==expected && n_uniq==expected));
% ======================================================================
% M4 -- THE SEVEN ARMS OF A SLOT SEE THE SAME OBSERVATION
% ======================================================================
n_slots = 0; n_slots_bad = 0;
for iw = 1:numel(C.og.worlds)
    for is = 1:numel(snrs)
        for ic = 1:numel(cases)
            sel = strcmp(D(:,c_world),C.og.worlds{iw}) & ...
                  strcmp(D(:,c_case),cases{ic}) & (str2double(D(:,c_snr))==snrs(is));
            if ~any(sel), continue; end
            n_slots = n_slots + 1;
            u = unique(D(sel,c_sha));
            if numel(u)~=1, n_slots_bad = n_slots_bad + 1; end
        end
    end
end
R = local_add(R,'M4','the seven arms of a slot see the SAME observation', ...
    sprintf('%d slots',n_slots), ...
    sprintf('%d slots with more than one input hash',n_slots_bad), ...
    (n_slots_bad==0 && n_slots==numel(C.og.worlds)*numel(cases)*numel(snrs)));
% ======================================================================
% M5 / M6 -- THE GRID WORLD **IS** THE UPSTREAM
% ======================================================================
srcs = {C.curve_case, C.pcrel_case, C.pcvar_case};
snames = {'EXP-20261120-NTN-SIX-ARM-CURVE','EXP-20261122-NTN-PCREL', ...
          'EXP-20261122-NTN-PCVARIANTS'};
n_hash = 0; n_hash_bad = 0; n_nmse = 0; n_nmse_bad = 0; n_hasharm = 0; n_hasharm_bad = 0;
for ic = 1:numel(cases)
    for is = 1:numel(snrs)
        key = sprintf('%s_S%02d',cases{ic},snrs(is));
        sel = strcmp(D(:,c_world),'GRID') & strcmp(D(:,c_case),cases{ic}) & ...
              (str2double(D(:,c_snr))==snrs(is));
        if ~any(sel), continue; end
        for s = 1:numel(srcs)
            fn = fullfile(srcs{s},[key '.csv']);
            if exist(fn,'file')~=2, continue; end
            [h, rr] = nt6_read_csv(fn);
            cs = find(strcmp(h,'the_algorithm_id'),1);
            ns = find(strcmp(h,'the_nmse_linear'),1);
            % **TWO DIFFERENT HASH COLUMNS**: THE UPSTREAM's SCHEMA CARRIES
            % BOTH THE INPUT HASH (the observation) AND THE h_hat HASH.
            % COMPARING THE WRONG ONE WOULD MAKE EVERY ROW "MISMATCH".
            hi = find(strcmp(h,'the_input_sha256'),1);
            hh = find(strcmp(h,'the_h_hat_sha256'),1);
            for j = 1:size(rr,1)
                k = find(strcmp(D(sel,c_id),rr{j,cs}),1);
                if isempty(k), continue; end
                gk = find(sel,1)+k-1;
                n_hash = n_hash + 1;
                if ~strcmp(D{gk,c_sha},rr{j,hi}), n_hash_bad = n_hash_bad + 1; end
                n_nmse = n_nmse + 1;
                if abs(str2double(D{gk,c_nm_i}) - str2double(rr{j,ns})) > 1e-12
                    n_nmse_bad = n_nmse_bad + 1;
                end
                n_hasharm = n_hasharm + 1;
                if ~strcmp(D{gk,c_h},rr{j,hh}), n_hasharm_bad = n_hasharm_bad + 1; end
            end
        end
    end
end
R = local_add(R,'M5','the GRID world observation is the upstream one, bit for bit', ...
    'every upstream row', ...
    sprintf('%d input hashes compared, %d mismatches',n_hash,n_hash_bad), ...
    (n_hash>0 && n_hash_bad==0));
R = local_add(R,'M6','the GRID world result rows are the upstream ones', ...
    'every upstream row', ...
    sprintf('%d NMSE values compared, %d differ by more than 1e-12; %d h_hat hashes compared, %d differ', ...
        n_nmse,n_nmse_bad,n_hasharm,n_hasharm_bad), ...
    (n_nmse>0 && n_nmse_bad==0 && n_hasharm_bad==0));
% ======================================================================
% M7 -- THE HARD FAILURES, THE BUDGET AND THE STATUS
% ======================================================================
n_failed = sum(strcmp(D(:,c_st),'failed'));
n_nonfinite = 0; n_overbudget = 0; n_noreason = 0;
for i = 1:size(D,1)
    v = str2double(D{i,c_nm_i}); w = str2double(D{i,c_nm_c});
    if ~isfinite(v) || ~isfinite(w), n_nonfinite = n_nonfinite + 1; end
    it = str2double(D{i,c_it}); bu = str2double(D{i,c_bud});
    if isfinite(it) && isfinite(bu) && it>bu, n_overbudget = n_overbudget + 1; end
    if strcmp(D{i,c_st},'failed') && isempty(strtrim(D{i,c_reason}))
        n_noreason = n_noreason + 1;
    end
end
R = local_add(R,'M7','the hard failures are zero and no arm exceeded the budget', ...
    sprintf('%d rows',size(D,1)), ...
    sprintf('%d failed slots; %d rows with a non-finite NMSE; %d rows above the budget; %d failures without a reason', ...
        n_failed,n_nonfinite,n_overbudget,n_noreason), ...
    (n_failed==0 && n_nonfinite==0 && n_overbudget==0 && n_noreason==0));
% ======================================================================
% M8 -- THE FLOORS ARE REGISTERED AND CONSISTENT
% ======================================================================
n_fl_ok = 0; n_fl_bad = 0; fl_detail = '';
for ic = 1:numel(gate_cases)
    S = og_scene(C,gate_cases{ic},snrs(1),'GRID');
    fl = norm(S.H_path_grid(:)-S.H_cont(:))^2/norm(S.H_cont(:))^2;
    r = local_find(D,c_case,gate_cases{ic});
    d = str2double(D{r,c_fl});
    if abs(fl-d)<=1e-12*max(abs(fl),realmin), n_fl_ok = n_fl_ok+1; else, n_fl_bad = n_fl_bad+1; end
    fl_detail = sprintf('%s %s: the recomputed floor is %.6f dB;',fl_detail, ...
        gate_cases{ic},10*log10(max(fl,realmin)));
end
R = local_add(R,'M8','the floors are registered per case and reproduce on recomputation', ...
    sprintf('%d gate cases',numel(gate_cases)), ...
    sprintf('%s%d of %d recomputations agree to 1e-12',fl_detail,n_fl_ok,numel(gate_cases)), ...
    (n_fl_bad==0));
% ======================================================================
% M9 -- THE FROZEN MANIFEST
% ======================================================================
man = fullfile(C.root,'source_sha256.csv');
n_man = 0; n_man_bad = 0; man_detail = '';
if exist(man,'file')==2
    [mh, mr] = nt6_read_csv(man);
    % THE COLUMN NAMES DIFFER BETWEEN THE TWO FREEZE TOOLS (THE PROJECT's
    % freeze_config.py WRITES path/sha256; A ROUND-LOCAL ONE WRITES
    % the_path/the_sha256) => BOTH ARE ACCEPTED.
    ch = find(strcmp(mh,'the_sha256'),1);
    if isempty(ch), ch = find(strcmp(mh,'sha256'),1); end
    cp = find(strcmp(mh,'the_path'),1);
    if isempty(cp), cp = find(strcmp(mh,'path'),1); end
    for i = 1:size(mr,1)
        p = mr{i,cp}; h = mr{i,ch};
        % THE MANIFEST's PATHS ARE RELATIVE TO THE **PROJECT ROOT**, NOT
        % TO THE CURRENT DIRECTORY (MATLAB's exist() IS CWD-RELATIVE).
        if exist(p,'file')~=2
            p2 = fullfile(C.project,p);
            if exist(p2,'file')==2, p = p2; end
        end
        n_man = n_man + 1;
        if exist(p,'file')~=2
            n_man_bad = n_man_bad + 1; man_detail = sprintf('%s%s is missing;',man_detail,p);
            continue;
        end
        hh = og_sha_file(p);
        if ~strcmp(hh,h), n_man_bad = n_man_bad+1; man_detail = sprintf('%s%s differs;',man_detail,p); end
    end
else
    man_detail = 'the manifest is missing;';
end
R = local_add(R,'M9','the frozen manifest is on disk and the hashes match', ...
    'source_sha256.csv', ...
    sprintf('%d files listed, %d differ or are missing (%s)',n_man,n_man_bad,man_detail), ...
    (n_man>0 && n_man_bad==0));
% ======================================================================
% M10 -- THE DELIVERED TABLES AND THE FIGURES' SOURCE DATA
% ======================================================================
need = {'per_slot_all.csv','summary_by_snr.csv','gains_by_snr.csv', ...
        'ranking_by_snr.csv','floor_by_case.csv','cost_by_snr.csv'};
n_need = 0; n_need_bad = 0;
for i = 1:numel(need)
    n_need = n_need + 1;
    if exist(fullfile(C.res_dir,need{i}),'file')~=2, n_need_bad = n_need_bad+1; end
end
% THE FIGURES' SOURCE DATA MUST EXIST FOR EVERY DELIVERED FIGURE.
figs = dir(fullfile(C.fig_dir,'*.png'));
n_fig = 0; n_fig_bad = 0;
for i = 1:numel(figs)
    n_fig = n_fig + 1;
    base = figs(i).name(1:end-4);
    if exist(fullfile(C.data_dir,[base '_source.csv']),'file')~=2
        n_fig_bad = n_fig_bad + 1;
    end
end
R = local_add(R,'M10','the delivered tables and the figures source data exist', ...
    'the results and the data directory', ...
    sprintf('%d of %d tables exist; %d of %d figures have their source table', ...
        n_need-n_need_bad,n_need,n_fig-n_fig_bad,n_fig), ...
    (n_need_bad==0 && n_fig_bad==0));
% ======================================================================
% M11 -- THE DECLARATIONS AND THE ENGINE IDENTITY
% ======================================================================
cardtxt = fileread(fullfile(C.root,'card.md'));
need_txt = {'TIV-006','TIV-007','OI-008','OI-012','seed_reuse','独立确认'};
n_txt = 0; n_txt_bad = 0; txt_detail = '';
for i = 1:numel(need_txt)
    n_txt = n_txt + 1;
    if isempty(strfind(lower(cardtxt),lower(need_txt{i})))
        n_txt_bad = n_txt_bad + 1;
        txt_detail = sprintf('%s%s; ',txt_detail,need_txt{i});
    end
end
% THE PC ENGINE COPIES MUST BE BIT-IDENTICAL TO THE UPSTREAM's.
pairs = {fullfile(C.src_dir,'tsr_pc_arm_repair.m'), ...
         fullfile(C.pcvar_root,'src','tsr_pc_arm_repair.m'), ...
         fullfile(C.src_dir,'tsr_pc_mstep_repair.m'), ...
         fullfile(C.pcvar_root,'src','tsr_pc_mstep_repair.m')};
n_pair = 0; n_pair_bad = 0;
if exist(pairs{1},'file')==2 && exist(pairs{2},'file')==2
    n_pair = n_pair + 1;
    if ~strcmp(og_sha_file(pairs{1}),og_sha_file(pairs{2})), n_pair_bad = n_pair_bad+1; end
end
if exist(pairs{3},'file')==2 && exist(pairs{4},'file')==2
    n_pair = n_pair + 1;
    if ~strcmp(og_sha_file(pairs{3}),og_sha_file(pairs{4})), n_pair_bad = n_pair_bad+1; end
end
R = local_add(R,'M11','the card declares the premises and the engine copies are bit-identical', ...
    'card.md and the two engine files', ...
    sprintf('%d of %d declarations present (missing: %s); %d of %d engine files are bit-identical to the upstream', ...
        n_txt-n_txt_bad,n_txt,txt_detail,n_pair-n_pair_bad,n_pair), ...
    (n_txt_bad==0 && n_pair>0 && n_pair_bad==0));
% ======================================================================
% M12 -- THE BLAS THREAD COUNT IS PINNED AND DID NOT DRIFT
% ======================================================================
R = local_add(R,'M12','the BLAS thread count is pinned and the observation did not drift', ...
    'the config and the GRID world hash', ...
    sprintf('maxNumCompThreads = %d; the GRID world reproduces the upstream hash in %d of %d rows (a drift would move it)', ...
        C.og.max_num_comp_threads,n_hash-n_hash_bad,n_hash), ...
    (C.og.max_num_comp_threads==6 && n_hash_bad==0));

% ======================================================================
% G1 -- **H2**: DOES THE ORDER OF THE ARMS CHANGE?
% ======================================================================
rk = local_ranks(C);
n_same = 0; n_diff = 0; g1_detail = '';
for is = 1:numel(snrs)
    a = local_rank_vec(rk,'GRID','SC_I',snrs(is),arms);
    b = local_rank_vec(rk,'OFFGRID','SC_C',snrs(is),arms);
    if isempty(a) || isempty(b), continue; end
    if isequal(a,b)
        n_same = n_same + 1;
        g1_detail = sprintf('%s %g dB: the order is kept;',g1_detail,snrs(is));
    else
        n_diff = n_diff + 1;
        [nflip, margin] = local_flip(C,a,b,snrs(is),arms);
        g1_detail = sprintf('%s %g dB: %d pairs flip, the largest margin of a flipped pair is %.4f dB;', ...
            g1_detail,snrs(is),nflip,margin);
    end
end
R = local_add(R,'G1','**H2**: the order of the arms under the off-grid continuous criterion equals the proxy order', ...
    'the ranking table', ...
    sprintf('%d of %d SNR points keep the order, %d change it (the detail gives the number of flipped pairs and the LARGEST NMSE MARGIN OF A FLIPPED PAIR, i.e. HOW BIG THE NEAR-TIED ARMS ARE); %s', ...
        n_same,numel(snrs),n_diff,g1_detail), ...
    (n_same==numel(snrs)));
% ======================================================================
% G2 -- **H3**: THE SIGN OF THE BG+MRF-OVER-BG GAIN
% ======================================================================
n_sign_same = 0; n_sign_diff = 0; g2_detail = '';
for is = 1:numel(snrs)
    g1 = local_gain(C,'GRID','SC_I','BG','BG+MRF',snrs(is));
    g2 = local_gain(C,'OFFGRID','SC_C','BG','BG+MRF',snrs(is));
    if isnan(g1) || isnan(g2), continue; end
    if sign(g1)==sign(g2), n_sign_same = n_sign_same+1; else, n_sign_diff = n_sign_diff+1; end
    g2_detail = sprintf('%s %g dB: %+.4f (proxy) vs %+.4f (off-grid);',g2_detail, ...
        snrs(is),g1,g2);
end
R = local_add(R,'G2','**H3**: the BG+MRF-over-BG gain keeps its sign under the off-grid continuous criterion', ...
    'the gains table', ...
    sprintf('%d of %d SNR points keep the sign, %d flip it; %s', ...
        n_sign_same,numel(snrs),n_sign_diff,g2_detail), ...
    (n_sign_same==numel(snrs)));
% ======================================================================
% G3 -- **H4**: THE FLOOR AGAINST THE ARMS' ACCURACY
% ======================================================================
fl = local_floor(C);
g3_detail = '';
n_floor_above = 0;
for is = 1:numel(snrs)
    best = local_best_nmse(C,'GRID','SC_I',snrs(is));
    g3_detail = sprintf('%s %g dB: the floor is %.3f dB and the best proxy NMSE is %.3f dB;', ...
        g3_detail,snrs(is),fl,best); %#ok<AGROW>
    if fl > best, n_floor_above = n_floor_above + 1; end
end
R = local_add(R,'G3','**H4**: the off-grid floor against the arms accuracy (the interpretation ceiling)', ...
    'the floor table and the summary', ...
    sprintf('the median floor over the 40 channels is %.4f dB (the NMSE of the best grid estimate of the continuous truth); the floor is above the best proxy NMSE at %d of %d SNR points; %s', ...
        fl,n_floor_above,numel(snrs),g3_detail), ...
    (n_floor_above>=3));
% ======================================================================
% G4 -- **H5**: HOW MUCH THE CONTINUOUS CRITERION COMPRESSES THE DIFFERENCES
% ======================================================================
g4_detail = ''; n_press = 0;
for is = 1:numel(snrs)
    sp1 = local_spread(C,'GRID','SC_I',snrs(is));
    sp2 = local_spread(C,'OFFGRID','SC_C',snrs(is));
    g4_detail = sprintf('%s %g dB: the inter-arm spread is %.3f dB (proxy) vs %.3f dB (off-grid);', ...
        g4_detail,snrs(is),sp1,sp2); %#ok<AGROW>
    if sp2 < sp1, n_press = n_press + 1; end
end
R = local_add(R,'G4','**H5**: the off-grid continuous criterion compresses the inter-arm differences', ...
    'the summary table', ...
    sprintf('the spread shrinks at %d of %d SNR points; %s',n_press,numel(snrs),g4_detail), ...
    (n_press>=5));

% ======================================================================
% WRITE THE VERDICT FILES
% ======================================================================
R.n_pass = sum(strcmp(R.rows(:,5),'PASS'));
R.n_fail = sum(strcmp(R.rows(:,5),'FAIL'));
fn = fullfile(C.root,'checks.txt');
fid = fopen(fn,'w','n','UTF-8');
assert(fid>0,'OG:CHECKS','cannot write %s',fn);
cleanup = onCleanup(@() fclose(fid));
fprintf(fid,'# EXP-20261122-NTN-OFFGRID -- THE GATES (CARD Sec.10)\n');
fprintf(fid,'# the_identity = %s\n',C.identity);
fprintf(fid,'# the_written_at = %s\n',datestr(now,'yyyy-mm-dd HH:MM:SS'));
fprintf(fid,'# the_rows_of_the_delivered_table = %d\n',size(D,1));
fprintf(fid,'# the_worlds = %s\n',strjoin(C.og.worlds,'+'));
fprintf(fid,'# the_max_num_comp_threads = %d\n',C.og.max_num_comp_threads);
fprintf(fid,'# the_verdict = %d PASS / %d FAIL\n',R.n_pass,R.n_fail);
fprintf(fid,'# THE RESULT GATES (G1..G4) MAY FAIL: A FAILING RESULT GATE IS A **FINDING**, NOT A BROKEN ROUND.\n');
for i = 1:size(R.rows,1)
    fprintf(fid,'%s   %s | %s | %s\n',R.rows{i,1},R.rows{i,2},R.rows{i,4},R.rows{i,5});
end
% THE MACHINE-READABLE COPY
cellrows = cell(size(R.rows,1),1);
for i = 1:size(R.rows,1), cellrows{i} = R.rows(i,:); end
nt6_write_table(fullfile(C.res_dir,'checks_table.csv'), ...
    {'the_group','the_check','the_case','the_detail','the_verdict'},cellrows);
fprintf('  CHECKS: %d PASS / %d FAIL (%s)\n',R.n_pass,R.n_fail,fn);
end
% ======================================================================
% THE LOCAL HELPERS
% ======================================================================
function R = local_add(R,grp,name,cs,detail,pass)
if pass, v = 'PASS'; else, v = 'FAIL'; end
R.rows(end+1,:) = {grp,name,cs,detail,v};
end
% ------------------------------------------------------------------------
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
function rk = local_ranks(C)
[hdr, rows] = nt6_read_csv(fullfile(C.res_dir,'ranking_by_snr.csv'));
w = find(strcmp(hdr,'the_world_id'),1);
s = find(strcmp(hdr,'the_scorer'),1);
a = find(strcmp(hdr,'the_arm'),1);
n = find(strcmp(hdr,'the_snr_dB'),1);
k = find(strcmp(hdr,'the_rank'),1);
rk = struct();
rk.world = rows(:,w); rk.scorer = rows(:,s); rk.arm = rows(:,a);
rk.snr = rows(:,n); rk.rank = rows(:,k);
end
% ------------------------------------------------------------------------
function v = local_rank_vec(rk,world,sc,snr,arms)
v = zeros(1,numel(arms));
for i = 1:numel(rk.world)
    if strcmp(rk.world{i},world) && strcmp(rk.scorer{i},sc) && ...
            str2double(rk.snr{i})==snr
        k = find(strcmp(arms,rk.arm{i}),1);
        if ~isempty(k), v(k) = str2double(rk.rank{i}); end
    end
end
if all(v==0), v = []; end
end
% ------------------------------------------------------------------------
function s = local_rank_str(v,arms)
if isempty(v), s = 'n/a'; return; end
[~,ord] = sort(v);
s = strjoin(arms(ord),'>');
end
% ------------------------------------------------------------------------
function [nflip, margin] = local_flip(C,ra,rb,snr,arms)
% THE NUMBER OF PAIRS WHOSE RELATIVE ORDER DIFFERS, AND THE **LARGEST
% NMSE MARGIN** OF A FLIPPED PAIR (MEASURED IN THE PROXY WORLD, THE WORLD
% WHOSE ORDER IS THE REFERENCE). A FLIP BETWEEN TWO ARMS THAT ARE
% 0.001 dB APART IS NOT THE SAME FINDING AS A FLIP BETWEEN TWO ARMS THAT
% ARE 5 dB APART, AND THE GATE's DETAIL MUST SAY WHICH ONE IT IS.
nflip = 0; margin = 0;
db = nan(1,numel(arms));
fn = fullfile(C.res_dir,'summary_by_snr.csv');
if exist(fn,'file')~=2, return; end
[hdr, rows] = nt6_read_csv(fn);
w = find(strcmp(hdr,'the_world_id'),1);
s = find(strcmp(hdr,'the_scorer'),1);
a = find(strcmp(hdr,'the_arm'),1);
n = find(strcmp(hdr,'the_snr_dB'),1);
d = find(strcmp(hdr,'the_nmse_dB'),1);
for i = 1:size(rows,1)
    if strcmp(rows{i,w},'GRID') && strcmp(rows{i,s},'SC_I') && str2double(rows{i,n})==snr
        k = find(strcmp(arms,rows{i,a}),1);
        if ~isempty(k), db(k) = str2double(rows{i,d}); end
    end
end
for i = 1:numel(arms)
    for j = i+1:numel(arms)
        if sign(ra(i)-ra(j)) ~= sign(rb(i)-rb(j))
            nflip = nflip + 1;
            m = abs(db(i)-db(j));
            if ~isnan(m), margin = max(margin,m); end
        end
    end
end
end
% ------------------------------------------------------------------------
function g = local_gain(C,world,sc,ref,new,snr)
g = NaN;
fn = fullfile(C.res_dir,'gains_by_snr.csv');
if exist(fn,'file')~=2, return; end
[hdr, rows] = nt6_read_csv(fn);
w = find(strcmp(hdr,'the_world_id'),1);
s = find(strcmp(hdr,'the_scorer'),1);
an = find(strcmp(hdr,'the_arm_new'),1);
ar = find(strcmp(hdr,'the_arm_reference'),1);
n = find(strcmp(hdr,'the_snr_dB'),1);
m = find(strcmp(hdr,'the_mean_gain_dB'),1);
for i = 1:size(rows,1)
    if strcmp(rows{i,w},world) && strcmp(rows{i,s},sc) && ...
            strcmp(rows{i,an},new) && strcmp(rows{i,ar},ref) && ...
            str2double(rows{i,n})==snr
        g = str2double(rows{i,m});
    end
end
end
% ------------------------------------------------------------------------
function fl = local_floor(C)
fn = fullfile(C.res_dir,'floor_by_case.csv');
fl = NaN;
if exist(fn,'file')~=2, return; end
[hdr, rows] = nt6_read_csv(fn);
c = find(strcmp(hdr,'the_floor_cont_dB'),1);
v = [];
for i = 1:size(rows,1), v(end+1) = str2double(rows{i,c}); end %#ok<AGROW>
fl = median(v);
end
% ------------------------------------------------------------------------
function v = local_best_nmse(C,world,sc,snr)
v = NaN;
fn = fullfile(C.res_dir,'summary_by_snr.csv');
if exist(fn,'file')~=2, return; end
[hdr, rows] = nt6_read_csv(fn);
w = find(strcmp(hdr,'the_world_id'),1);
s = find(strcmp(hdr,'the_scorer'),1);
n = find(strcmp(hdr,'the_snr_dB'),1);
d = find(strcmp(hdr,'the_nmse_dB'),1);
vals = [];
for i = 1:size(rows,1)
    if strcmp(rows{i,w},world) && strcmp(rows{i,s},sc) && str2double(rows{i,n})==snr
        vals(end+1) = str2double(rows{i,d}); %#ok<AGROW>
    end
end
if ~isempty(vals), v = min(vals); end
end
% ------------------------------------------------------------------------
function v = local_spread(C,world,sc,snr)
% THE INTER-ARM SPREAD (THE BEST ARM's NMSE_dB MINUS THE WORST's).
v = NaN;
fn = fullfile(C.res_dir,'summary_by_snr.csv');
if exist(fn,'file')~=2, return; end
[hdr, rows] = nt6_read_csv(fn);
w = find(strcmp(hdr,'the_world_id'),1);
s = find(strcmp(hdr,'the_scorer'),1);
n = find(strcmp(hdr,'the_snr_dB'),1);
d = find(strcmp(hdr,'the_nmse_dB'),1);
vals = [];
for i = 1:size(rows,1)
    if strcmp(rows{i,w},world) && strcmp(rows{i,s},sc) && str2double(rows{i,n})==snr
        vals(end+1) = str2double(rows{i,d}); %#ok<AGROW>
    end
end
if ~isempty(vals), v = max(vals)-min(vals); end
end
