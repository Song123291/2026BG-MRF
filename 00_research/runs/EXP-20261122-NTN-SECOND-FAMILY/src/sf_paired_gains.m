function R = sf_paired_gains(C, case_dirs, pairs, tag)
%SF_PAIRED_GAINS -- THE PAIRED GAINS OF AN ARBITRARY LIST OF ARM PAIRS.
%
% IDENTITY: EXP-20261122-NTN-SECOND-FAMILY
%
%   sf_paired_gains(C, case_dirs, pairs, tag)
%
% case_dirs : A CELL ARRAY OF PER-SLOT CASE DIRECTORIES. THEIR ROWS ARE
%             CONCATENATED (THE FIRST OCCURRENCE OF AN ARM WINS, SO THE
%             DELIBERATELY DUPLICATED UPSTREAM ARMS ARE TAKEN ONCE).
% pairs     : A CELL ARRAY OF {ARM_A, ARM_B, LABEL}. THE GAIN OF A PAIR IS
%                 gain = NMSE_dB(ARM_B) - NMSE_dB(ARM_A)
%             I.E. **POSITIVE MEANS ARM_A IS BETTER**. THE TWO USES:
%               * {'BG+MRF','BG'}                => POSITIVE = BG+MRF WINS.
%               * {coupled,'no-coupling'}       => POSITIVE = THE COUPLING
%                 HELPS (THE OI-013 READING).
% tag       : A LABEL FOR THE CHANNEL FAMILY ('FAMILY1' / 'FAMILY2').
%
% EVERY PAIR IS **PAIRED**: THE SAME CHANNEL, THE SAME OBSERVATION, THE
% SAME SNR POINT. THE COMMON VALID SET IS THE INTERSECTION OF THE TWO
% ARMS' VALID CHANNELS (status <> 'failed' AND A FINITE, NON-NEGATIVE
% NMSE) AND ITS SIZE IS **WRITTEN OUT** FOR EVERY PAIR AND EVERY SNR.
%
% THE INTERVAL IS THE 95 % PERCENTILE PAIRED BOOTSTRAP OVER THE
% CHANNELS (9999 REPLICATES, THE PROJECT's REGISTERED SEED 391028001,
% POINTWISE, NO FAMILY-WISE CORRECTION) -- THE SAME RULE AS EVERY OTHER
% TABLE OF THIS PROJECT.
if nargin < 4, tag = 'FAMILY'; end
R = struct();
rows = local_read(C,case_dirs);
D = rows.data;
c_case = rows.idx('the_case_id'); c_snr = rows.idx('the_snr_dB');
c_arm  = rows.idx('the_arm');     c_db  = rows.idx('the_nmse_dB');
c_nm   = rows.idx('the_nmse_linear'); c_st = rows.idx('the_status');

snrs = unique(local_num(D,c_snr));
out = {};
for ip = 1:numel(pairs)
    a_a = pairs{ip}{1}; a_b = pairs{ip}{2}; lab = pairs{ip}{3};
    for is = 1:numel(snrs)
        snr = snrs(is);
        sel = (local_num(D,c_snr)==snr);
        cases = unique(D(sel,c_case));
        g = []; better = 0;
        for ic = 1:numel(cases)
            r1 = local_find(D,sel,cases{ic},a_a,c_case,c_arm,c_st);
            r2 = local_find(D,sel,cases{ic},a_b,c_case,c_arm,c_st);
            if isempty(r1) || isempty(r2), continue; end
            if ~local_valid(D,r1,c_st,c_nm) || ~local_valid(D,r2,c_st,c_nm), continue; end
            d = str2double(D{r2,c_db}) - str2double(D{r1,c_db});
            g(end+1) = d;                                  %#ok<AGROW>
            if d > 0, better = better + 1; end
        end
        if isempty(g)
            out{end+1} = {tag,lab,a_a,a_b,snr,0,NaN,NaN,NaN,NaN,0}; %#ok<AGROW>
            continue;
        end
        [lo,hi] = nt6_bootstrap_mean(C,g,'mean');
        out{end+1} = {tag,lab,a_a,a_b,snr,numel(g),mean(g),median(g),lo,hi,better}; %#ok<AGROW>
    end
end
R.rows = out;
fprintf('  PAIRED GAINS (%s): %d rows\n',tag,numel(out));
end
% ------------------------------------------------------------------------
function rows = local_read(C,case_dirs)
hdr = {}; data = {};
for idir = 1:numel(case_dirs)
    d = dir(fullfile(case_dirs{idir},'*.csv'));
    names = {d.name};
    [~,ord] = sort(names);
    names = names(ord);
    for i = 1:numel(names)
        [h,r] = nt6_read_csv(fullfile(case_dirs{idir},names{i}));
        if isempty(hdr), hdr = h; else, assert(isequal(hdr,h),'SF:PAIR:HDR','the case files have different headers'); end
        data = [data; r]; %#ok<AGROW>
    end
end
rows = struct();
rows.header = hdr;
rows.data = data;
rows.idx = @(name) local_idx(hdr,name);
end
% ------------------------------------------------------------------------
function i = local_idx(hdr,name)
i = find(strcmp(hdr,name),1);
assert(~isempty(i),'SF:PAIR:IDX','the column %s is missing',name);
end
% ------------------------------------------------------------------------
function v = local_num(D,col)
v = zeros(size(D,1),1);
for i = 1:size(D,1), v(i) = str2double(D{i,col}); end
end
% ------------------------------------------------------------------------
function r = local_find(D,sel,cid,arm,c_case,c_arm,c_st)
r = [];
for i = 1:size(D,1)
    if ~sel(i), continue; end
    if strcmp(D{i,c_case},cid) && strcmp(D{i,c_arm},arm)
        r = i; return;
    end
end
end
% ------------------------------------------------------------------------
function ok = local_valid(D,r,c_st,c_nm)
ok = false;
if isempty(r), return; end
if strcmp(D{r,c_st},'failed'), return; end
v = str2double(D{r,c_nm});
if ~isfinite(v) || v<0, return; end
ok = true;
end
