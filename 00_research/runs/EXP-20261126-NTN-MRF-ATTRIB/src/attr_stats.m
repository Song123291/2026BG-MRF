% identity_group: STAT

function R = attr_stats(C)
%ATTR_STATS -- THE SUMMARY, THE GAINS, THE DECOMPOSITION AND THE STRUCTURE.
%
% IDENTITY: EXP-20261126-NTN-MRF-ATTRIB
%
% THE AGGREGATE RULE (THE SIX-ARM ROUND's RULE, VERBATIM):
% THE **LINEAR** NMSE IS AVERAGED OVER THE CHANNELS OF A CONDITION **FIRST**
% AND 10log10 IS TAKEN AFTERWARDS. THE INDEPENDENT UNIT IS THE **CHANNEL**.
%
% THE GAINS ARE **PAIRED**: THE SAME CHANNEL, THE SAME OBSERVATION. THE GAIN
% IS A PER-CHANNEL dB DIFFERENCE AND THE DELIVERED MEAN IS THE MEAN OF
% THOSE PER-CHANNEL DIFFERENCES (NOT THE dB OF A MEAN): THE TWO CONVENTIONS
% ARE NOT THE SAME NUMBER, AND THE STANDING DIRECTION GATE RECOMPUTES THE
% GAIN THE FIRST WAY.
%
% THE COMMON VALID SET: THE CHANNELS WHERE **ALL SEVEN ARMS** ARE VALID. A
% CHANNEL LOST BY ONE ARM IS COUNTED AND REPORTED, NOT SILENTLY DROPPED.
%
% THE DECOMPOSITION IS AN **IDENTITY** ON THE MEAN OF THE PER-CASE GAINS:
%   A (the coupling, in the MCL engine)  + B (the marginal learning) +
%   C (the engine, at a fixed marginal)   =  the headline.
% THE CLOSURE RESIDUAL IS DELIVERED AND CHECKED (CARD Sec.10, C6).
R = struct();
rows = nt6_read_all(C);
D = rows.data; hdr = rows.header;
R.n_rows = size(D,1);
c_case = local_find(hdr,'the_case_id'); c_snr = local_find(hdr,'the_snr_dB');
c_arm  = local_find(hdr,'the_arm');     c_nm  = local_find(hdr,'the_nmse_linear');
c_st   = local_find(hdr,'the_status');  c_wall= local_find(hdr,'the_wall_s');
c_db   = local_find(hdr,'the_nmse_dB');
arms = C.arm_names;
snrs = unique(local_num(D,c_snr));

summary = {}; gains = {}; gains_all = {}; decomp = {};
for is = 1:numel(snrs)
    snr = snrs(is);
    sel = str2double(D(:,c_snr))==snr;
    cases = unique(D(sel,c_case));
    % ---- the COMMON VALID SET (ALL SEVEN ARMS) --------------------------
    valid = true(numel(cases),1);
    for ia = 1:numel(arms)
        for ic = 1:numel(cases)
            r = local_find_row(D,sel,cases{ic},arms{ia},c_case,c_arm);
            if isempty(r) || ~local_valid(D,r,c_st,c_nm), valid(ic)=false; end
        end
    end
    common = cases(valid);
    n_common = numel(common);
    % ---- the per-arm aggregate ------------------------------------------
    V = nan(n_common,numel(arms));
    W = nan(n_common,numel(arms));
    for ia = 1:numel(arms)
        for ic = 1:n_common
            r = local_find_row(D,sel,common{ic},arms{ia},c_case,c_arm);
            V(ic,ia) = str2double(D{r,c_nm});
            W(ic,ia) = str2double(D{r,c_wall});
        end
        v = V(:,ia); v = v(isfinite(v) & v>=0);
        [lo,hi] = attr_bootstrap_mean(C,v,'linear_to_db',sprintf('arm|%s|%g',arms{ia},snr));
        summary{end+1} = {arms{ia}, snr, n_common, ...
            10*log10(max(mean(v),realmin)), lo, hi, mean(W(:,ia))}; %#ok<AGROW>
    end
    % ---- the GAINS (THE PAIRS THE CARD NAMES) ---------------------------
    pairs = attr_pairs(C);
    for ip = 1:size(pairs,1)     % **THE ROWS**, NOT numel (A 7-BY-2 CELL HAS numel 14)
        new = pairs{ip,1}; ref = pairs{ip,2};
        ia = find(strcmp(arms,new),1); ib = find(strcmp(arms,ref),1);
        g = nan(n_common,1);
        for ic = 1:n_common
            if V(ic,ia)>0 && V(ic,ib)>0
                g(ic) = 10*log10(V(ic,ib)) - 10*log10(V(ic,ia));
            end
        end
        g = g(isfinite(g));
        [lo,hi] = attr_bootstrap_mean(C,g,'mean',sprintf('%s|%s|%g',new,ref,snr));
        gains{end+1} = {new, ref, snr, numel(g), mean(g), median(g), lo, hi, ...
            sum(g>0), mean(W(:,ib)), mean(W(:,ia))}; %#ok<AGROW>
    end
    % ---- the ALL-PAIRS POINT ESTIMATES (NO INTERVAL: A REFERENCE TABLE) --
    for ia = 1:numel(arms)
        for ib = 1:numel(arms)
            if ia==ib, continue; end
            g = nan(n_common,1);
            for ic = 1:n_common
                if V(ic,ia)>0 && V(ic,ib)>0
                    g(ic) = 10*log10(V(ic,ib)) - 10*log10(V(ic,ia));
                end
            end
            g = g(isfinite(g));
            if isempty(g), continue; end
            gains_all{end+1} = {arms{ia}, arms{ib}, snr, numel(g), ...
                mean(g), median(g), sum(g>0)}; %#ok<AGROW>
        end
    end
    % ---- the DECOMPOSITION (AN IDENTITY ON THE MEAN GAIN) ----------------
    A = local_gain(gains,arms,new_label(C,'A_coupling'),ref_label(C,'A_coupling'),snr);
    B = local_gain(gains,arms,new_label(C,'B_marginal'),ref_label(C,'B_marginal'),snr);
    Cc= local_gain(gains,arms,new_label(C,'C_engine'),ref_label(C,'C_engine'),snr);
    T = local_gain(gains,arms,new_label(C,'total'),ref_label(C,'total'),snr);
    decomp{end+1} = {snr, T, A, B, Cc, (A+B+Cc)-T, ...
        local_gain(gains,arms,new_label(C,'x1'),ref_label(C,'x1'),snr), ...
        local_gain(gains,arms,new_label(C,'x2'),ref_label(C,'x2'),snr), ...
        local_gain(gains,arms,new_label(C,'x3'),ref_label(C,'x3'),snr)}; %#ok<AGROW>
end

% ---- write the delivered tables -----------------------------------------
% **THE READ-BACK TABLE MUST BE UNWRAPPED** (SEE attr_unwrap.m): WITHOUT
% IT EVERY FIELD WOULD BE WRITTEN EMPTY.
nt6_write_table(fullfile(C.res_dir,'per_case_all.csv'), hdr, attr_unwrap(D));
nt6_write_table(fullfile(C.res_dir,'summary_by_snr.csv'), ...
    {'the_arm','the_snr_dB','the_n_channels','the_mean_nmse_dB', ...
     'the_ci95_lo_dB','the_ci95_hi_dB','the_mean_wall_s'}, summary);
nt6_write_table(fullfile(C.res_dir,'gains_by_snr.csv'), ...
    {'the_arm_new','the_arm_reference','the_snr_dB','the_n_channels_paired', ...
     'the_mean_gain_dB','the_median_gain_dB','the_ci95_lo_dB','the_ci95_hi_dB', ...
     'the_n_channels_new_better','the_mean_wall_s_reference','the_mean_wall_s_new'}, gains);
nt6_write_table(fullfile(C.res_dir,'gains_all_by_snr.csv'), ...
    {'the_arm_new','the_arm_reference','the_snr_dB','the_n_channels_paired', ...
     'the_mean_gain_dB','the_median_gain_dB','the_n_channels_new_better'}, gains_all);
nt6_write_table(fullfile(C.res_dir,'decomposition.csv'), ...
    {'the_snr_dB','the_total_gain_dB','the_A_coupling_dB','the_B_marginal_dB', ...
     'the_C_engine_dB','the_closure_residual_dB', ...
     'the_x_coupling_tud_dB','the_x_marginal_bg_dB','the_x_adjacency_specificity_dB'}, decomp);

% ---- the CASE STRUCTURE TABLE (THE ADJACENCY STATISTIC) -----------------
attr_collect_structure(C);

R.n_summary = numel(summary);
R.n_gains = numel(gains);
R.n_decomp = numel(decomp);
% THE CLOSURE RESIDUALS (THE CELL-OF-CELLS SHAPE: decomp{i} IS ROW i)
R.max_closure_residual = 0;
for i = 1:numel(decomp)
    R.max_closure_residual = max(R.max_closure_residual, abs(decomp{i}{6}));
end
% ---- BLOCK B: THE CONTINUOUS-TRUTH WORLD ------------------------------
R.offgrid = attr_stats_offgrid(C);
fprintf('  STATS: %d summary rows, %d gain rows, %d decomposition rows, max closure residual %.3e dB\n', ...
    R.n_summary,R.n_gains,R.n_decomp,R.max_closure_residual);
end
% ------------------------------------------------------------------------
function p = attr_pairs(C)
% THE ORDERED PAIRS THE CARD NAMES (THE DELIVERED GAINS TABLE).
p = {C.decomp_total{1}, C.decomp_total{2}; ...
     C.decomp_terms{1,2}, C.decomp_terms{1,3}; ...
     C.decomp_terms{2,2}, C.decomp_terms{2,3}; ...
     C.decomp_terms{3,2}, C.decomp_terms{3,3}; ...
     C.cross_checks{1,2}, C.cross_checks{1,3}; ...
     C.cross_checks{2,2}, C.cross_checks{2,3}; ...
     C.cross_checks{3,2}, C.cross_checks{3,3}; ...
     };
end
% ------------------------------------------------------------------------
function n = new_label(C,key)
switch key
    case 'total', n = C.decomp_total{1};
    case 'A_coupling', n = C.decomp_terms{1,2};
    case 'B_marginal', n = C.decomp_terms{2,2};
    case 'C_engine',    n = C.decomp_terms{3,2};
    case 'x1', n = C.cross_checks{1,2};
    case 'x2', n = C.cross_checks{2,2};
    case 'x3', n = C.cross_checks{3,2};
end
end
% ------------------------------------------------------------------------
function n = ref_label(C,key)
switch key
    case 'total', n = C.decomp_total{2};
    case 'A_coupling', n = C.decomp_terms{1,3};
    case 'B_marginal', n = C.decomp_terms{2,3};
    case 'C_engine',    n = C.decomp_terms{3,3};
    case 'x1', n = C.cross_checks{1,3};
    case 'x2', n = C.cross_checks{2,3};
    case 'x3', n = C.cross_checks{3,3};
end
end
% ------------------------------------------------------------------------
function g = local_gain(gains,arms,new,ref,snr)
g = NaN;
for i = 1:numel(gains)
    if strcmp(gains{i}{1},new) && strcmp(gains{i}{2},ref) && abs(gains{i}{3}-snr)<1e-12
        g = gains{i}{5}; return;
    end
end
end
% ------------------------------------------------------------------------
function i = local_find(hdr,name)
i = find(strcmp(hdr,name),1);
assert(~isempty(i),'ATTR:STATS','the column %s is missing',name);
end
% ------------------------------------------------------------------------
function r = local_find_row(D,sel,cid,arm,c_case,c_arm)
r = [];
idx = find(sel & strcmp(D(:,c_case),cid) & strcmp(D(:,c_arm),arm));
if isempty(idx), return; end
r = idx(1);
end
% ------------------------------------------------------------------------
function ok = local_valid(D,r,c_st,c_nm)
if isempty(r), ok = false; return; end
ok = ~strcmp(D{r,c_st},'failed');
v = str2double(D{r,c_nm});
ok = ok && isfinite(v) && v>=0;
end
% ------------------------------------------------------------------------
function v = local_num(D,col)
v = str2double(D(:,col));
end
% ------------------------------------------------------------------------
function attr_collect_structure(C)
% THE PER-CASE STRUCTURE FILES (WRITTEN BY THE RUN) ARE ASSEMBLED HERE.
d = dir(fullfile(C.res_dir,'structure','*.csv'));
names = {d.name};
[~,ord] = sort(names); names = names(ord);
hdr = {}; rows = {};
for i = 1:numel(names)
    [h,r] = nt6_read_csv(fullfile(C.res_dir,'structure',names{i}));
    if isempty(hdr), hdr = h; else, assert(isequal(hdr,h),'ATTR:STATS','the structure files differ'); end
    for j = 1:size(r,1), rows{end+1} = attr_row(r(j,:)); %#ok<AGROW>
    end
end
if isempty(rows)
    rows = {};
end
if ~isempty(hdr)
    nt6_write_table(fullfile(C.res_dir,'case_structure.csv'), hdr, rows);
end
end
