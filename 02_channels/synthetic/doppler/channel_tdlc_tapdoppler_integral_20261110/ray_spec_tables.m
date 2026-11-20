function T = ray_spec_tables(tables_dir)
% RAY_SPEC_TABLES  READ AND CROSS-CHECK THE TABLES EXTRACTED FROM
% ETSI TR 138 901 V18.0.0 (2024-05).
%
%   ray_cdlc_table.csv    Table 7.7.1-3, the 24 CDL-C clusters:
%                          normalised delay, power, AOD, AOA, ZOD, ZOA and the
%                          per-cluster cASD / cASA / cZSD / cZSA / XPR.
%   ray_tdlc_table.csv    Table 7.7.2-3, the 24 TDL-C taps.
%   ray_offset_table.csv  Table 7.5-3, the ray offset angles within a cluster.
%
% THE FILES WERE EXTRACTED FROM THE SPECIFICATION PDF TEXT LAYER BY
% extract_spec_tables.py.  THIS FUNCTION ONLY READS AND CROSS-CHECKS THEM.
% NOT A SINGLE NUMBER IS RE-TYPED HERE.
%
% THE CROSS-CHECK THE TASK ASKS FOR: the 24 CDL-C clusters and the 24 TDL-C
% taps must correspond ITEM BY ITEM in normalised delay AND in power.
%
% ZERO ESTIMATOR CALLS.  ZERO GENERATOR CALLS.

if nargin < 1 || isempty(tables_dir)
    tables_dir = fullfile(fileparts(mfilename('fullpath')),'tables');
end

C = local_read_csv(fullfile(tables_dir,'ray_cdlc_table.csv'));
T_ = local_read_csv(fullfile(tables_dir,'ray_tdlc_table.csv'));
O = local_read_csv(fullfile(tables_dir,'ray_offset_table.csv'));

assert(numel(C)==25,'RAY:TAB:CLROWS','the CDL-C table must have a header and 24 clusters, it has %d rows',numel(C));
assert(numel(T_)==25,'RAY:TAB:TDROWS','the TDL-C table must have a header and 24 taps, it has %d rows',numel(T_));
assert(numel(O)==11,'RAY:TAB:OFFROWS','the offset table must have a header and 10 ray pairs, it has %d rows',numel(O));

%% ---- the CDL-C cluster table --------------------------------------------
ch = lower(strtrim(C{1}));
cl = struct();
cl.cluster_index = zeros(24,1);
cl.norm_delay    = zeros(24,1);
cl.power_db      = zeros(24,1);
cl.aod_deg       = zeros(24,1);
cl.aoa_deg       = zeros(24,1);
cl.zod_deg       = zeros(24,1);
cl.zoa_deg       = zeros(24,1);
cl.c_asd_deg     = zeros(24,1);
cl.c_asa_deg     = zeros(24,1);
cl.c_zsd_deg     = zeros(24,1);
cl.c_zsa_deg     = zeros(24,1);
cl.xpr_db        = zeros(24,1);
for i = 1:24
    f = C{i+1};
    assert(numel(f)==13,'RAY:TAB:CLFIELDS','cluster row %d has %d fields, 13 are needed',i,numel(f));
    cl.cluster_index(i) = local_num(f,ch,'cluster_index',i);
    cl.norm_delay(i)    = local_num(f,ch,'normalized_delay',i);
    cl.power_db(i)      = local_num(f,ch,'power_db',i);
    cl.aod_deg(i)       = local_num(f,ch,'aod_deg',i);
    cl.aoa_deg(i)       = local_num(f,ch,'aoa_deg',i);
    cl.zod_deg(i)       = local_num(f,ch,'zod_deg',i);
    cl.zoa_deg(i)       = local_num(f,ch,'zoa_deg',i);
    cl.c_asd_deg(i)     = local_num(f,ch,'c_asd_deg',i);
    cl.c_asa_deg(i)     = local_num(f,ch,'c_asa_deg',i);
    cl.c_zsd_deg(i)     = local_num(f,ch,'c_zsd_deg',i);
    cl.c_zsa_deg(i)     = local_num(f,ch,'c_zsa_deg',i);
    cl.xpr_db(i)        = local_num(f,ch,'xpr_db',i);
end
assert(isequal(cl.cluster_index(:)',1:24),'RAY:TAB:CLIDX','the cluster indices must be 1..24');
assert(all(cl.norm_delay>=0) && all(isfinite(cl.norm_delay)),'RAY:TAB:CLDELAY','the normalised delays must be finite and non-negative');
assert(all(isfinite(cl.power_db)),'RAY:TAB:CLPOWER','the cluster powers must be finite');
assert(all(isfinite(cl.aoa_deg)) && all(isfinite(cl.zoa_deg)),'RAY:TAB:CLANGLE','the arrival angles must be finite');
% the per-cluster scalars are constant over the table
assert(all(cl.c_asd_deg==cl.c_asd_deg(1)) && all(cl.c_asa_deg==cl.c_asa_deg(1)) && ...
       all(cl.c_zsd_deg==cl.c_zsd_deg(1)) && all(cl.c_zsa_deg==cl.c_zsa_deg(1)) && ...
       all(cl.xpr_db==cl.xpr_db(1)),'RAY:TAB:CLPARAM','the per-cluster CDL-C scalars must be constant over the table');
% the task's cASA = 15 deg and cZSA = 7 deg must be the ones in the table
assert(cl.c_asa_deg(1)==15,'RAY:TAB:CASA','the table cASA is %g, the task asks for 15',cl.c_asa_deg(1));
assert(cl.c_zsa_deg(1)==7,'RAY:TAB:CZSA','the table cZSA is %g, the task asks for 7',cl.c_zsa_deg(1));

%% ---- the TDL-C tap table -------------------------------------------------
th = lower(strtrim(T_{1}));
td = zeros(24,1); tp = zeros(24,1); tidx = zeros(24,1);
for i = 1:24
    f = T_{i+1};
    assert(numel(f)==4,'RAY:TAB:TDFIELDS','tap row %d has %d fields, 4 are needed',i,numel(f));
    tidx(i) = local_num(f,th,'tap_index',i);
    td(i)   = local_num(f,th,'normalized_delay',i);
    tp(i)   = local_num(f,th,'power_db',i);
end
assert(isequal(tidx(:)',1:24),'RAY:TAB:TDIDX','the tap indices must be 1..24');

%% ---- THE CROSS-CHECK: 24 items, delay and power, item by item -----------
ddev = max(abs(cl.norm_delay-td));
pdev = max(abs(cl.power_db-tp));
assert(ddev==0,'RAY:TAB:CORR','the CDL-C and TDL-C normalised delays differ by up to %g',ddev);
assert(pdev==0,'RAY:TAB:CORR','the CDL-C and TDL-C powers differ by up to %g',pdev);

%% ---- Table 7.5-3, the ray offset angles ----------------------------------
oh = lower(strtrim(O{1}));
opair = zeros(10,2); omag = zeros(10,1);
for i = 1:10
    f = O{i+1};
    assert(numel(f)==3,'RAY:TAB:OFFFIELDS','offset row %d has %d fields, 3 are needed',i,numel(f));
    % the pair column holds the quoted text "a,b"
    pstr = local_col_text(f,oh,'ray_pair',i);
    pnum = sscanf(pstr,'%f,%f');
    assert(numel(pnum)==2,'RAY:TAB:OFFPAIR','offset row %d pair "%s" is not two numbers',i,pstr);
    opair(i,:) = pnum(:).';
    omag(i) = local_num(f,oh,'base_magnitude_signed_pm',i);
end
assert(all(abs(opair(:,1)-opair(:,2))==1),'RAY:TAB:OFFPAIR','each offset pair must be two consecutive ray numbers');
assert(isequal(opair(:,1)',1:2:19) && isequal(opair(:,2)',2:2:20), ...
    'RAY:TAB:OFFIDX','the offset pairs must be (1,2) ... (19,20)');
assert(all(omag>0) && all(diff(omag)>0),'RAY:TAB:OFFMAG','the offset magnitudes must be positive and increasing');
assert(max(abs(omag(:).'-[0.0447 0.1413 0.2492 0.3715 0.5129 0.6797 0.8844 1.1481 1.5195 2.1551]))<1e-9, ...
    'RAY:TAB:OFFMAG','the offset magnitudes are not the Table 7.5-3 values');

% the 20 signed ray offsets: every base magnitude appears once with + and once with -
alpha_signed = zeros(1,20);
for i = 1:10
    alpha_signed(2*i-1) =  omag(i);
    alpha_signed(2*i)   = -omag(i);
end

T.clusters = cl;
T.tdl_taps = struct('index',tidx,'norm_delay',td,'power_db',tp);
T.offsets = struct('pair',opair,'base_magnitude',omag,'alpha_signed',alpha_signed);
T.source = ['ETSI TR 138 901 V18.0.0 (2024-05) = 3GPP TR 38.901 Rel-18; ' ...
    'Table 7.7.1-3 (CDL-C clusters), Table 7.7.2-3 (TDL-C taps), Table 7.5-3 (ray offsets). ' ...
    'Extracted from the specification PDF text layer; cross-checked item by item.'];
T.crosscheck = struct('delay_max_dev',ddev,'power_max_dev',pdev,'items',24);
end

% ===========================================================================
function k = local_col(hdr,name)
k = find(strcmp(hdr,name));
assert(numel(k)==1,'RAY:TAB:COLUMN','the column %s must appear exactly once in the header',name);
end

function v = local_num(f,hdr,name,i)
k = local_col(hdr,name);
v = str2double(strtrim(f{k}));
assert(isfinite(v),'RAY:TAB:NUM','row %d column %s is not a finite number',i,name);
end

function s = local_col_text(f,hdr,name,i)
k = local_col(hdr,name);
s = strtrim(f{k});
end

function rows = local_read_csv(path)
% A CSV READER THAT RESPECTS DOUBLE QUOTES, BECAUSE A FIELD MAY CONTAIN A
% COMMA INSIDE QUOTES.
txt = fileread(path);
txt = strrep(txt, sprintf('\r\n'), sprintf('\n'));
txt = strrep(txt, sprintf('\r'), sprintf('\n'));
lines = strsplit(txt, sprintf('\n'));
rows = {};
for i = 1:numel(lines)
    if isempty(strtrim(lines{i})), continue; end
    rows{end+1} = local_split(lines{i}); %#ok<AGROW>
end
end

function f = local_split(ln)
f = {}; cur = ''; inq = false; i = 1; n = numel(ln);
while i <= n
    ch = ln(i);
    if ch == '"'
        if inq && i < n && ln(i+1) == '"'
            cur = [cur '"']; %#ok<AGROW>
            i = i + 2; continue;
        end
        inq = ~inq; i = i + 1; continue;
    end
    if ch == ',' && ~inq
        f{end+1} = cur; %#ok<AGROW>
        cur = ''; i = i + 1; continue;
    end
    cur = [cur ch]; %#ok<AGROW>
    i = i + 1;
end
f{end+1} = cur;
end
