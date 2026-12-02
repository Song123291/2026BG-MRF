% identity_group: STAT

function R = attr_stats_offgrid(C)
%ATTR_STATS_OFFGRID -- BLOCK B's STATISTICS (THE CONTINUOUS-TRUTH WORLD).
%
% IDENTITY: EXP-20261126-NTN-MRF-ATTRIB
%
% THE SAME AGGREGATION AND THE SAME GAIN CONVENTION AS BLOCK A:
% THE LINEAR NMSE IS AVERAGED FIRST AND 10log10 IS TAKEN AFTERWARDS FOR
% THE ARM's AGGREGATE; THE GAIN IS THE MEAN OF THE PER-CHANNEL dB
% DIFFERENCES; THE INTERVAL IS THE 95 % PERCENTILE PAIRED BOOTSTRAP WITH
% **PER-CONDITION** SEEDS.
%
% THE THREE PAIRS: THE HEADLINE (BG+MRF vs BG), THE COUPLING'S NET
% CONTRIBUTION (BG+MRF vs MCL_learn_nocpl) AND THE ADJACENCY SPECIFICITY
% (BG+MRF vs MCL_permuted).
R = struct();
rows = attr_read_all(fullfile(C.res_dir,'offgrid','case'));
if isempty(rows.data)
    fprintf('  STATS-OFFGRID: no rows; skipped\n');
    return;
end
hdr = rows.header; D = rows.data;
c_case = local_find(hdr,'the_case_id'); c_snr = local_find(hdr,'the_snr_dB');
c_arm = local_find(hdr,'the_arm');     c_nm = local_find(hdr,'the_nmse_linear');
c_st = local_find(hdr,'the_status');   c_wall = local_find(hdr,'the_wall_s');
arms = {'BG+MRF','BG','MCL_learn_nocpl','MCL_permuted'};
pairs = {'BG+MRF','BG'; 'BG+MRF','MCL_learn_nocpl'; 'MCL_permuted','BG+MRF'};
snrs = unique(str2double(D(:,c_snr)));
gains = {};
for is = 1:numel(snrs)
    snr = snrs(is);
    sel = str2double(D(:,c_snr))==snr;
    cases = unique(D(sel,c_case));
    valid = true(numel(cases),1);
    for ia = 1:numel(arms)
        for ic = 1:numel(cases)
            r = local_find_row(D,sel,cases{ic},arms{ia},c_case,c_arm);
            if isempty(r) || ~local_valid(D,r,c_st,c_nm), valid(ic)=false; end
        end
    end
    common = cases(valid);
    n_common = numel(common);
    V = nan(n_common,numel(arms)); W = V;
    for ia = 1:numel(arms)
        for ic = 1:n_common
            r = local_find_row(D,sel,common{ic},arms{ia},c_case,c_arm);
            V(ic,ia) = str2double(D{r,c_nm});
            W(ic,ia) = str2double(D{r,c_wall});
        end
    end
    for ip = 1:size(pairs,1)
        a = pairs{ip,1}; b = pairs{ip,2};
        ia = find(strcmp(arms,a),1); ib = find(strcmp(arms,b),1);
        g = nan(n_common,1);
        for ic = 1:n_common
            if V(ic,ia)>0 && V(ic,ib)>0
                g(ic) = 10*log10(V(ic,ib)) - 10*log10(V(ic,ia));
            end
        end
        g = g(isfinite(g));
        [lo,hi] = attr_bootstrap_mean(C,g,'mean',sprintf('OG|%s|%s|%g',a,b,snr));
        gains{end+1} = {a, b, snr, numel(g), mean(g), median(g), lo, hi, ...
            sum(g>0), mean(W(:,ib)), mean(W(:,ia))}; %#ok<AGROW>
    end
end
nt6_write_table(fullfile(C.res_dir,'per_case_offgrid.csv'), hdr, attr_unwrap(D));
nt6_write_table(fullfile(C.res_dir,'gains_offgrid_by_snr.csv'), ...
    {'the_arm_new','the_arm_reference','the_snr_dB','the_n_channels_paired', ...
     'the_mean_gain_dB','the_median_gain_dB','the_ci95_lo_dB','the_ci95_hi_dB', ...
     'the_n_channels_new_better','the_mean_wall_s_reference','the_mean_wall_s_new'}, gains);
% ---- the STRUCTURE OF THE CONTINUOUS TARGET ----------------------------
srows = attr_read_all(fullfile(C.res_dir,'offgrid','structure'));
if ~isempty(srows.data)
    nt6_write_table(fullfile(C.res_dir,'offgrid_structure.csv'), ...
        srows.header, attr_unwrap(srows.data));
end
R.n_gains = numel(gains);
R.n_rows = size(D,1);
fprintf('  STATS-OFFGRID: %d rows, %d gain rows\n',R.n_rows,R.n_gains);
end
% ------------------------------------------------------------------------
function rows = attr_read_all(dirp)
rows = struct('header',{},'data',{{}});
d = dir(fullfile(dirp,'*.csv'));
names = {d.name};
[~,ord] = sort(names); names = names(ord);
hdr = {}; data = {};
for i = 1:numel(names)
    [h,r] = nt6_read_csv(fullfile(dirp,names{i}));
    if isempty(hdr), hdr = h; else, assert(isequal(hdr,h),'ATTR:OG:STATS','the headers differ'); end
    data = [data; r]; %#ok<AGROW>
end
rows = struct();
rows.header = hdr;
rows.data = data;
end
% ------------------------------------------------------------------------
function i = local_find(hdr,name)
i = find(strcmp(hdr,name),1);
assert(~isempty(i),'ATTR:OG:STATS','the column %s is missing',name);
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
