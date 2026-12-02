function R = sf_gen_reconciliation(C)
%SF_GEN_RECONCILIATION -- THE GENERATOR's OWN ACCEPTANCE SUITE, RECONCILED.
%
% IDENTITY: EXP-20261122-NTN-SECOND-FAMILY
%
% THE FROZEN GENERATOR's OWN TEST SUITE (tests/ns_recompute_checks.m)
% CARRIES **THREE HARD-CODED REFERENCES** THAT WERE WRITTEN FOR THE
% FAMILY-1 SCENARIO POINT AND CANNOT HOLD FOR ANY OTHER SCENARIO:
%
%   C05   THE SCALED CLUSTER DELAYS. THE REFERENCE (0, 33.1363, 33.8723,
%         262.3479 ns) IS THE FAMILY-1 SCALING OF THE NTN-CDL-B TABLE's
%         NORMALISED DELAYS BY THE FAMILY-1 DS (45.7088 ns). THE FAMILY-2
%         SCALING BY THE FAMILY-2 DS (17.7828 ns) IS A DIFFERENT NUMBER.
%   A_P9b THE DOPPLER CELL SHIFT OF THE WRONG-SIGN COMPENSATION. IT IS THE
%         SIGNED CELL OF 2*f_sat/Delta_nu, AND f_sat DEPENDS ON THE
%         ELEVATION (29 637.220476 Hz AT 50 deg, 39 930.119129 Hz AT
%         30 deg).
%   A_P9d THE DOPPLER CELL OF THE RAW (UNCOMPENSATED) OBSERVATION. IT IS
%         THE SIGNED CELL OF f_sat/Delta_nu, WITH THE SAME REASON.
%
% THIS FUNCTION:
%   (1) READS BOTH SUITES: THE FAMILY-2 RUN (channel_gen/checks.txt) AND
%       THE **FAMILY-1 CONTROL** (channel_gen_fam1/checks.txt) -- THE SAME
%       BIT-IDENTICAL COPY OF THE GENERATOR, RUN WITH THE FAMILY-1
%       CONFIGURATION.
%   (2) A CHECK THAT PASSES IN THE CONTROL AND FAILS IN FAMILY 2 IS A
%       **FAMILY-1-SPECIFIC REFERENCE**; ITS FAMILY-2 REFERENCE IS
%       RE-DERIVED HERE **FROM THE REGISTERED CONSTANTS** AND THE MEASURED
%       VALUE IS COMPARED WITH IT.
%   (3) A CHECK THAT FAILS IN **BOTH** IS A REAL PROBLEM AND IS REPORTED
%       AS A FAILURE.
R = struct();
fam2 = local_read_checks(fullfile(C.ntn_root,'checks.txt'));
fam1 = local_read_checks(fullfile(C.root,'channel_gen_fam1','checks.txt'));
% THE REGISTERED FAMILY-2 CONSTANTS (FROM channel_gen/protocol/CONFIG.json,
% RESOLVED BY THE GENERATOR INTO parameters.csv).
prm = local_parameters(fullfile(C.ntn_root,'parameters.csv'));
ds_target = str2double(prm.ds_target_s);
f_sat = str2double(prm.common_satellite_doppler_hz);
dnu = 15000/128;
% THE NTN-CDL-B PROFILE's NORMALISED DELAYS AND CLUSTER POWERS
% (TR 38.811 V15.4.0 Sec.6.9.1 Table 6.9.1-2, printed p89).
delay_raw = [0; 0.7249; 0.7410; 5.7392];
pow_db    = [0; -1.973; -4.332; -11.914];
w = 10.^(pow_db/10); w = w/sum(w);
mu = sum(w.*delay_raw)/sum(w);
rms_norm = sqrt(sum(w.*(delay_raw-mu).^2)/sum(w));
tau_ref_ns = delay_raw * (ds_target/rms_norm) * 1e9;
shift_ref = local_signed_cell(2*f_sat/dnu);
alias_ref  = local_signed_cell(f_sat/dnu);

% THE DELIVERED SCALED DELAYS OF THE FIRST CASE (results/channel_parameters.csv).
[ch,cr] = nt6_read_csv(fullfile(C.ntn_root,'results','channel_parameters.csv'));
cc = find(strcmp(ch,'case_id'),1);
dc = find(strcmp(ch,'delay_scaled_ns'),1);
first = cr{1,cc};
tau_delivered = [];
for i = 1:size(cr,1)
    if strcmp(cr{i,cc},first), tau_delivered(end+1) = str2double(cr{i,dc}); end %#ok<AGROW>
end
c05_measured = max(abs(tau_delivered(:)-tau_ref_ns));

rows = {};
for i = 1:numel(fam2)
    id = fam2{i}.id;
    v2 = fam2{i}.verdict; v1 = local_find_verdict(fam1,id);
    if strcmp(v2,'PASS')
        rows{end+1} = {id,fam2{i}.what,fam2{i}.value,fam2{i}.reference, ...
            'PASS',strjoin({v1,'PASS'},' / '),'the check passes for the second family'}; %#ok<AGROW>
        continue;
    end
    % THE CHECK FAILS IN FAMILY 2. IS IT A FAMILY-1-SPECIFIC REFERENCE?
    if ~strcmp(v1,'PASS')
        rows{end+1} = {id,fam2{i}.what,fam2{i}.value,fam2{i}.reference, ...
            'FAIL','FAIL / FAIL','the check fails for BOTH families: a REAL PROBLEM'}; %#ok<AGROW>
        continue;
    end
    switch id
        case 'C05'
            % THE CHECK's OWN QUANTITY IS **THE MAX DEVIATION** OF THE
            % DELIVERED SCALED DELAYS FROM THE REFERENCE VECTOR, SO THE
            % RE-DERIVED FAMILY-2 REFERENCE IS THE VECTOR AND THE MEASURED
            % VALUE MUST BE (ALMOST) ZERO.
            measured = c05_measured;
            ref = tau_ref_ns; tol = 5e-4;
            dev = measured;
            note = sprintf(['the family-1 hard-coded reference (0, 33.1363, 33.8723, 262.3479 ns) ' ...
                'is the family-1 scaling; the family-2 reference is the tabulated normalised ' ...
                'delays scaled by DS/rms = %.14e s, and the delivered delays match it to %.3g ns'], ...
                ds_target/rms_norm, measured);
        case 'A_P9b'
            % THE PROBE REPORTS AN **INTEGER** DOPPLER CELL; THE THEORETICAL
            % VALUE IS THE SIGNED CELL, WHICH IS ROUNDED FOR THE COMPARISON.
            measured = str2double(fam2{i}.value);
            ref = shift_ref; tol = 0.5;
            dev = abs(measured - round(ref));
            note = sprintf(['the family-1 hard-coded reference (-6) is the signed cell of ' ...
                '2*f_sat/Delta_nu = %.4f cells at 50 deg; at 30 deg f_sat = %.6f Hz and the ' ...
                'signed cell is %.4f'],2*f_sat/dnu,f_sat,shift_ref);
        case 'A_P9d'
            measured = str2double(fam2{i}.value);
            ref = alias_ref; tol = 0.5;
            dev = abs(measured - round(ref));
            note = sprintf(['the family-1 hard-coded reference (-3) is the signed cell of ' ...
                'f_sat/Delta_nu = %.4f cells at 50 deg; at 30 deg it is %.4f'],f_sat/dnu,alias_ref);
        otherwise
            rows{end+1} = {id,fam2{i}.what,fam2{i}.value,fam2{i}.reference, ...
                'FAIL','FAIL / PASS','the check fails for the second family and its reference is NOT a known family-1-specific one'}; %#ok<AGROW>
            continue;
    end
    if dev <= tol
        rows{end+1} = {id,fam2{i}.what,measured,mat2str(ref,8),'RECONCILED','PASS / FAIL',note}; %#ok<AGROW>
    else
        rows{end+1} = {id,fam2{i}.what,measured,mat2str(ref,8),'FAIL','PASS / FAIL', ...
            sprintf('the re-derived family-2 reference does NOT match the measured value (|d| = %.6g)',dev)}; %#ok<AGROW>
    end
end
nt6_write_table(fullfile(C.res_dir,'generator_checks_reconciliation.csv'), ...
    {'the_gate_id','the_what','the_value','the_reference','the_verdict', ...
     'the_verdict_family1_and_family2','the_note'},rows);
n_rec = sum(strcmp(local_col(rows,5),'RECONCILED'));
n_fail = sum(strcmp(local_col(rows,5),'FAIL'));
fprintf('  GENERATOR RECONCILIATION: %d checks, %d PASS, %d RECONCILED, %d FAIL\n', ...
    numel(rows),sum(strcmp(local_col(rows,5),'PASS')),n_rec,n_fail);
R.rows = rows; R.n_fail = n_fail; R.n_reconciled = n_rec;
end
% ------------------------------------------------------------------------
function s = local_signed_cell(x)
% THE SIGNED DOPPLER CELL: mod(x + N/2, N) - N/2.
s = mod(x+64,128)-64;
end
% ------------------------------------------------------------------------
function chk = local_read_checks(fn)
fid = fopen(fn,'r');
assert(fid>0,'SF:RECON','cannot read %s',fn);
cleanup = onCleanup(@() fclose(fid));
chk = {};
lines = {};
ln = fgetl(fid);
while ischar(ln)
    lines{end+1} = ln; %#ok<AGROW>
    ln = fgetl(fid);
end
i = 1;
while i <= numel(lines)
    l = lines{i};
    % THE ID LINE: AN IDENTIFIER FOLLOWED BY TWO OR MORE SPACES.
    tok = regexp(l,'^\s*([A-Za-z][A-Za-z0-9_]{0,9})\s{2,}','tokens','once');
    if isempty(tok), i = i+1; continue; end
    id = tok{1};
    % THE FIELD LINES (value / reference / tolerance / verdict / evidence)
    % ARE NOT CHECK IDS.
    if any(strcmp(id,{'value','reference','tolerance','verdict','evidence'}))
        i = i+1; continue;
    end
    val = ''; ref = ''; tol = ''; ver = ''; what = '';
    j = i+1;
    while j <= numel(lines)
        s = strtrim(lines{j});
        if startsWith(s,'value')
            p = strsplit(s,':'); val = strtrim(p{2});
        elseif startsWith(s,'reference')
            p = strsplit(s,':'); ref = strtrim(p{2});
        elseif startsWith(s,'tolerance')
            p = strsplit(s,':'); tol = strtrim(p{2});
        elseif startsWith(s,'verdict')
            p = strsplit(s,':'); ver = strtrim(p{2});
        elseif startsWith(s,'evidence')
            j = j+1; break;
        end
        j = j+1;
    end
    chk{end+1} = struct('id',id,'value',val,'reference',ref,'tol',tol,'verdict',ver,'what',what); %#ok<AGROW>
    i = j+1;
end
end
% ------------------------------------------------------------------------
function v = local_find_verdict(chk,id)
v = 'MISSING';
for i = 1:numel(chk)
    if strcmp(chk{i}.id,id), v = chk{i}.verdict; return; end
end
end
% ------------------------------------------------------------------------
function prm = local_parameters(fn)
fid = fopen(fn,'r');
assert(fid>0,'SF:RECON','cannot read %s',fn);
cleanup = onCleanup(@() fclose(fid));
hdr = strsplit(strtrim(fgetl(fid)),',');
prm = struct();
while true
    ln = fgetl(fid);
    if ~ischar(ln), break; end
    if isempty(strtrim(ln)), continue; end
    parts = strsplit(strtrim(ln),',');
    if numel(parts)<2, continue; end
    prm.(strtrim(parts{1})) = strtrim(parts{2});
end
end
% ------------------------------------------------------------------------
function c = local_col(rows,k)
% `rows` IS A 1-BY-N CELL ARRAY **OF ROW CELLS** (NOT AN N-BY-M MATRIX),
% SO THE COUNT MUST BE numel(rows), NOT size(rows,1).
c = cell(numel(rows),1);
for i = 1:numel(rows), c{i} = rows{i}{k}; end
end
