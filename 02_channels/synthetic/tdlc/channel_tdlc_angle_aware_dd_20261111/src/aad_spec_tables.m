function T = aad_spec_tables(tables_dir)
% BPLUS_SPEC_TABLES  THE EXTRACTED SPECIFICATION TABLES (READ ONLY).
%
% IDENTITY: channel_tdlc_angle_aware_dd_20261111
%
% THE TABLES COME FROM THE READ-ONLY FOLDER OF THE EARLIER ROUND
% (channel_tdlc_physical_expansion_20261110/tables), WHICH RECORDS THE
% PROVENANCE OF EVERY FILE: the extracted ETSI TR 138 901 V18.0.0 PDF and
% its SHA-256 983c5c4028f64fc41012ce4c8d20db91184e3cb80962f07d3b56615c9de7daaa.
%
%   ray_tdlc_table.csv   Table 7.7.2-3, the 24 TDL-C taps
%   ray_cdlc_table.csv   Table 7.7.1-3, the 24 CDL-C clusters
%   ray_offset_table.csv Table 7.5-3, the ray offset angles
%
% THE CSV READER HANDLES THE QUOTED FIELDS AND SKIPS THE HEADER ROW.

if nargin<1 || isempty(tables_dir), error('BPLUS:TAB:DIR','the tables directory is required'); end
T = struct();
T.source = 'ETSI TR 138 901 V18.0.0 (2024-05), Tables 7.5-3, 7.7.1-3 and 7.7.2-3';
T.pdf_sha256 = '983c5c4028f64fc41012ce4c8d20db91184e3cb80962f07d3b56615c9de7daaa';

% ---- Table 7.7.2-3 : the 24 TDL-C taps --------------------------------------
r = aad_read_csv(fullfile(tables_dir,'ray_tdlc_table.csv'));
n = numel(r);
T.tap_index = zeros(n,1);
T.norm_delay = zeros(n,1);
T.tap_power_db = zeros(n,1);
for i = 1:n
    T.tap_index(i) = str2double(r{i}{1});
    T.norm_delay(i) = str2double(r{i}{2});
    T.tap_power_db(i) = str2double(r{i}{3});
end
assert(isequal(T.tap_index,(1:n).'),'BPLUS:TAB:TDL','the TDL-C tap indices are not 1..24');
assert(numel(unique(T.norm_delay))==n,'BPLUS:TAB:TDL','the TDL-C normalised delays are not distinct');

% ---- Table 7.7.1-3 : the 24 CDL-C clusters ---------------------------------
r = aad_read_csv(fullfile(tables_dir,'ray_cdlc_table.csv'));
nc = numel(r);
T.cluster_index = zeros(nc,1);
T.c_norm_delay = zeros(nc,1);
T.c_power_db = zeros(nc,1);
T.aoa_deg = zeros(nc,1);
T.zoa_deg = zeros(nc,1);
T.c_asa_deg = zeros(nc,1);
T.c_zsa_deg = zeros(nc,1);
T.aod_deg = zeros(nc,1);
T.zod_deg = zeros(nc,1);
T.xpr_db = zeros(nc,1);
for i = 1:nc
    T.cluster_index(i) = str2double(r{i}{1});
    T.c_norm_delay(i) = str2double(r{i}{2});
    T.c_power_db(i) = str2double(r{i}{3});
    T.aod_deg(i) = str2double(r{i}{4});
    T.aoa_deg(i) = str2double(r{i}{5});
    T.zod_deg(i) = str2double(r{i}{6});
    T.zoa_deg(i) = str2double(r{i}{7});
    T.c_asa_deg(i) = str2double(r{i}{9});
    T.c_zsa_deg(i) = str2double(r{i}{11});
    T.xpr_db(i) = str2double(r{i}{12});
end
assert(isequal(T.cluster_index,(1:nc).'),'BPLUS:TAB:CDL','the CDL-C cluster indices are not 1..24');
assert(nc==n,'BPLUS:TAB:N','the CDL-C clusters and the TDL-C taps have a different count');

% ---- the CROSS CHECK: the 24 CDL-C clusters and the 24 TDL-C taps ---------
T.cdl_tdlc_delay_max_abs_diff = max(abs(T.c_norm_delay - T.norm_delay));
T.cdl_tdlc_power_max_abs_diff = max(abs(T.c_power_db - T.tap_power_db));

% ---- Table 7.5-3 : the ray offsets -----------------------------------------
r = aad_read_csv(fullfile(tables_dir,'ray_offset_table.csv'));
T.offset_base = zeros(numel(r),1);
for i = 1:numel(r)
    T.offset_base(i) = str2double(r{i}{2});
end
T.offset_base = sort(T.offset_base);
T.alpha_signed = [T.offset_base(:).'; -T.offset_base(:).'];
T.alpha_signed = T.alpha_signed(:).';
assert(numel(T.alpha_signed)==20,'BPLUS:TAB:OFF','Table 7.5-3 does not give 20 signed offsets');

% ---- the cluster view, in the shape the reused angle builder expects ---------
T.clusters = struct('norm_delay',T.norm_delay, 'power_db',T.tap_power_db, ...
    'aoa_deg',T.aoa_deg, 'zoa_deg',T.zoa_deg, ...
    'c_asa_deg',T.c_asa_deg, 'c_zsa_deg',T.c_zsa_deg);
T.offsets = struct('alpha_signed',T.alpha_signed);
end

% =====================================================================
function C = aad_read_csv(f)
fid = fopen(f,'r');
if fid<0, error('BPLUS:CSV','cannot open %s',f); end
C = {};
while true
    ln = fgetl(fid);
    if ~ischar(ln), break; end
    if isempty(strtrim(ln)), continue; end
    parts = aad_split_line(ln);
    if isempty(C) && isnan(str2double(parts{1}))
        continue;                       % the header row
    end
    C{end+1} = parts; %#ok<AGROW>
end
fclose(fid);
end
% =====================================================================
function parts = aad_split_line(ln)
parts = {};  cur = '';  inq = false;  i = 1;  n = numel(ln);
while i<=n
    ch = ln(i);
    if ch=='"'
        if inq && i<n && ln(i+1)=='"'
            cur = [cur '"']; i = i+2; continue;
        end
        inq = ~inq; i = i+1; continue;
    end
    if ch==',' && ~inq
        parts{end+1} = strtrim(cur);  cur = '';  i = i+1;  continue;
    end
    cur = [cur ch];  i = i+1;
end
parts{end+1} = strtrim(cur);
end
