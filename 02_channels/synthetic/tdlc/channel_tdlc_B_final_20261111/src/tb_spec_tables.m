function T = tb_spec_tables(tables_dir)
% TB_SPEC_TABLES  THE EXTRACTED SPECIFICATION TABLES.
%
% IDENTITY: channel_tdlc_B_final_20261111
%
% THE TABLES ARE READ FROM THE CSV FILES THAT WERE EXTRACTED FROM THE
% TEXT LAYER OF ETSI TR 138 901 V18.0.0 (the provenance, the PDF path and
% its SHA-256 are in tables/PROVENANCE.md, which is copied here from the
% read-only round that extracted them).
%
%   ray_tdlc_table.csv   Table 7.7.2-3, the 24 TDL-C taps
%   ray_cdlc_table.csv   Table 7.7.1-3, the 24 CDL-C clusters
%   ray_offset_table.csv Table 7.5-3, the ray offset angles
%
% THE CSV READER HANDLES QUOTED FIELDS, BECAUSE ONE FIELD ("1,2") CONTAINS
% A COMMA.

if nargin<1 || isempty(tables_dir), error('TB:TAB:DIR','the tables directory is required'); end
T = struct();
T.source = 'ETSI TR 138 901 V18.0.0 (2024-05), Tables 7.5-3, 7.7.1-3 and 7.7.2-3';
T.pdf_sha256 = '983c5c4028f64fc41012ce4c8d20db91184e3cb80962f07d3b56615c9de7daaa';

% ---- Table 7.7.2-3 : the 24 TDL-C taps --------------------------------------
r = tb_read_csv(fullfile(tables_dir,'ray_tdlc_table.csv'));
n = numel(r);
T.tap_index = zeros(n,1);
T.norm_delay = zeros(n,1);
T.tap_power_db = zeros(n,1);
for i = 1:n
    T.tap_index(i) = str2double(r{i}{1});
    T.norm_delay(i) = str2double(r{i}{2});
    T.tap_power_db(i) = str2double(r{i}{3});
end
assert(isequal(T.tap_index,(1:n).'),'TB:TAB:TDL','the TDL-C tap indices are not 1..24');
assert(numel(unique(T.norm_delay))==n,'TB:TAB:TDL','the TDL-C normalised delays are not distinct');

% ---- Table 7.7.1-3 : the 24 CDL-C clusters ---------------------------------
r = tb_read_csv(fullfile(tables_dir,'ray_cdlc_table.csv'));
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
end
assert(isequal(T.cluster_index,(1:nc).'),'TB:TAB:CDL','the CDL-C cluster indices are not 1..24');

% ---- the CROSS CHECK that this round has to make explicit ------------------
% The 24 CDL-C clusters and the 24 TDL-C taps MUST carry the same normalised
% delays and the same powers; the angle reference is then attached to the
% TDL-C tap of the same index.
T.cdl_tdlc_delay_max_abs_diff = max(abs(T.c_norm_delay - T.norm_delay));
T.cdl_tdlc_power_max_abs_diff = max(abs(T.c_power_db - T.tap_power_db));

% ---- Table 7.5-3 : the ray offsets -----------------------------------------
r = tb_read_csv(fullfile(tables_dir,'ray_offset_table.csv'));
T.offset_base = zeros(10,1);
for i = 1:numel(r)
    T.offset_base(i) = str2double(r{i}{2});
end
T.offset_base = sort(T.offset_base);
% the signed offsets: every magnitude of Table 7.5-3 appears with both signs
T.alpha_signed = [T.offset_base(:).'; -T.offset_base(:).'];
T.alpha_signed = T.alpha_signed(:).';
assert(numel(T.alpha_signed)==20,'TB:TAB:OFF','Table 7.5-3 does not give 20 signed offsets');
end

% =====================================================================
function C = tb_read_csv(f)
% A CSV reader that handles quoted fields.  THE HEADER ROW IS SKIPPED WHEN
% ITS FIRST FIELD IS NOT A NUMBER.
fid = fopen(f,'r');
if fid<0, error('TB:CSV','cannot open %s',f); end
C = {};
while true
    ln = fgetl(fid);
    if ~ischar(ln), break; end
    if isempty(strtrim(ln)), continue; end
    parts = tb_split_line(ln);
    if isempty(C) && isnan(str2double(parts{1}))
        continue;                       % the header row
    end
    C{end+1} = parts; %#ok<AGROW>
end
fclose(fid);
end
% =====================================================================
function parts = tb_split_line(ln)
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
