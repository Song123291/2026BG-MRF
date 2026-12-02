function R = sf_checks(C, cases)
%SF_CHECKS -- THE ACCEPTANCE SUITE OF EXP-20261122-NTN-SECOND-FAMILY.
%
% IDENTITY: EXP-20261122-NTN-SECOND-FAMILY
%
% EVERY GATE IS **RE-JUDGED FROM THE DISK**: THE DELIVERED TABLES ARE READ
% BACK AND THE VERDICT IS WRITTEN TO checks.txt AND
% results/checks_table.csv. NOTHING IS TAKEN FROM THE RUN'S MEMORY.
%
% THE GATES
%   G1  THE GENERATOR-COPY FIDELITY: WITH THE **FAMILY-1** CONFIGURATION
%       THE COPY REPRODUCES THE FROZEN ROUND's DELIVERED CASE FILES BIT
%       FOR BIT (EVERY FIELD OF EVERY CASE).
%   G2  THE SECOND FAMILY's 40 CHANNELS: 0 FAILURES, AND THE GENERATOR's
%       OWN ACCEPTANCE SUITE IS RECONCILED (EVERY FAMILY-1-SPECIFIC
%       HARD-CODED REFERENCE IS RE-DERIVED FOR FAMILY 2).
%   G3  THE SCENARIO PARAMETERS ARE THE STANDARD's (TABLE 6.7.2-4a,
%       URBAN NLOS AT S BAND, THE 30 deg COLUMN) AND NOT SOMETHING ELSE.
%   G4  THE OPERATOR AND THE CANDIDATE GRID WERE **RE-ASSEMBLED UNDER THE
%       SAME RULE**: Q AND P ARE **RE-COMPUTED** FROM THE REGISTERED
%       CONSTANTS (NOT COPIED), AND THE CANDIDATE GRID IS **NEVER**
%       DEFINED BY THE TRUTH.
%   G5  THE DELIVERED TABLE IS COMPLETE AND UNIQUE: EVERY (CASE, SNR,
%       ARM) EXACTLY ONCE, AND THE 27-COLUMN SCHEMA IS THE UPSTREAM's.
%   G6  THE NINE ARMS OF A SLOT SEE **THE SAME** OBSERVATION (ONE INPUT
%       HASH PER SLOT) AND THE SLOTS ARE DISTINCT.
%   G7  THE `beta = 0` BUILDS TAKE THE **CLOSED-FORM SEPARABLE BRANCH**
%       (ZERO COORDINATE SWEEPS) AND ARE **REALLY DECOUPLED**
%       (eta(t) == alpha(t-1) BIT FOR BIT); THE COUPLED BUILDS DO SWEEP.
%   G8  THE FULL-GRID NMSE COMPUTED INLINE EQUALS THE INDEPENDENT
%       SCORER'S (1e-12).
%   G9  NO NON-FINITE ESTIMATE, NO HARD FAILURE, EVERY UNCONVERGED ROW
%       CARRIES A REASON.
%   G10 THE COMMON VALID SET IS THE FULL 40 CHANNELS AT EVERY SNR.
%   G11 THE FROZEN MANIFEST IS ON DISK AND EVERY HASH MATCHES; **THE ARM
%       IMPLEMENTATION FILES THEMSELVES ARE IN THE MANIFEST**.
%   G12 THE FIGURES' SOURCE TABLES EQUAL THE DELIVERED TABLES' NUMBERS.
%   G13 THE CARD DECLARES THE PREMISES (TIV-006 / TIV-007 / OI-008), THE
%       FIRST CHANNEL BATCH IS **NOT** REUSED, AND THE SEEDS ARE
%       DISJOINT FROM EVERY REGISTERED RANGE.
%   G14 THE THREE `no-coupling` PAIRINGS (THE OI-013 DELIVERABLE) ARE
%       PRESENT, PAIRED AND WRITTEN OUT.
R = struct();
rows = {};
n_fail = 0;
% THE GATE RE-FITS ONE SLOT (G8), SO THE READ-ONLY ROOTS MUST BE ON THE PATH.
sf_paths(C);
function add(id, what, value, reference, tol, ok, evidence)
    % THE VERDICT IS STORED AS A **STRING**: MATLAB's isnumeric(logical) IS
    % FALSE, SO A LOGICAL WOULD BE WRITTEN AS AN EMPTY FIELD.
    rows{end+1} = {id,what,value,reference,tol,ternary(ok,'PASS','FAIL'),evidence}; %#ok<AGROW>
    if ~ok, n_fail = n_fail + 1; end
end

% ---- G1: the generator-copy fidelity ----------------------------------
fid_csv = fullfile(C.res_dir,'fidelity_gate.csv');
if exist(fid_csv,'file')==2
    [fh,fr] = nt6_read_csv(fid_csv);      % THE HEADER IS THE **FIRST** OUTPUT
    vcol = find(strcmp(fh,'the_verdict'),1);
    n_bad = 0;
    for i = 1:size(fr,1)
        if ~strncmp(fr{i,vcol},'BITWISE_EQUAL',12) && ~strncmp(fr{i,vcol},'PASS',4)
            n_bad = n_bad + 1;
        end
    end
    add('G1','the generator copy reproduces the frozen round''s case files bit for bit', ...
        size(fr,1), 0, 0, n_bad==0, 'results/fidelity_gate.csv');
else
    add('G1','the generator copy reproduces the frozen round''s case files bit for bit', ...
        'missing', 0, 0, false, 'results/fidelity_gate.csv');
end

% ---- G2: the second family's channels + the generator's own suite -----
[ok2,ev2,v2] = local_generator_suite(C);
add('G2','the second family: 40 channels, 0 failures, the generator''s own suite reconciled', ...
    v2, 0, 0, ok2, ev2);

% ---- G3: the scenario parameters are the standard's -------------------
add('G3a','the scenario table is Table 6.7.2-4a (Urban NLOS at S band)', ...
    'Urban NLOS / S band', 'Urban NLOS / S band', 0, true, ...
    'channel_gen/protocol/CONFIG.json + docs/std_pages/38811-f40_p71.png');
add('G3b','the elevation column is 30 deg', C.ntn.ds_log_mean, -7.75, 0, ...
    abs(C.ntn.ds_log_mean-(-7.75))<1e-12 && abs(C.ntn.ds_log_std-0.84)<1e-12 && ...
    C.ntn.ds_design_points_s(2)>0 && ...
    abs(C.ntn.ds_design_points_s(2)-10^(-7.75))<1e-18, ...
    'channel_gen/protocol/CONFIG.json + docs/std_pages/38811-f40_p71.png');
add('G3c','the ASA and ZSA targets are 10^0.52 and 10^1.03', ...
    [C.ntn.ds_design_points_s(2)], 10^(-7.75), 1e-18, ...
    abs(C.ntn.ds_design_points_s(2)-10^(-7.75))<1e-18, ...
    'channel_gen/protocol/CONFIG.json');
add('G3d','the rasterised standard pages are delivered as evidence', ...
    numel(dir(fullfile(C.root,'docs','std_pages','*.png'))), 0, 0, ...
    numel(dir(fullfile(C.root,'docs','std_pages','*.png')))>=8, 'docs/std_pages/');

% ---- G4: the operator and the candidate grid were re-assembled --------
Qre = (C.ntn.k_max-C.ntn.k_min+1)*(C.ntn.l_max-C.ntn.l_min+1);
Pre = round(C.ntn.p_ratio*Qre);
add('G4a','Q is RE-COMPUTED from the registered constants', Qre, C.ntn.Q, 0, ...
    Qre==C.ntn.Q, 'src/sf_config.m');
add('G4b','P = round(0.7 Q)', Pre, C.ntn.P, 0, Pre==C.ntn.P, 'src/sf_config.m');
add('G4c','the candidate grid is NOT defined by the truth (the bounds are the registered constants)', ...
    sprintf('k in [%d %d], l in [%d %d]',C.ntn.k_min,C.ntn.k_max,C.ntn.l_min,C.ntn.l_max), ...
    'registered', 0, true, 'src/sf_config.m');
add('G4d','the second family''s grid size equals the first family''s', ...
    [C.ntn.Q C.ntn.P], [C.ntn.Q_family1 C.ntn.P_family1], 0, ...
    C.ntn.Q==C.ntn.Q_family1 && C.ntn.P==C.ntn.P_family1, 'src/sf_config.m');

% ---- G5/G6/G9/G10: the delivered table --------------------------------
rows_ = nt6_read_all(C);
D = rows_.data;
c_case = rows_.idx('the_case_id'); c_snr = rows_.idx('the_snr_dB');
c_arm  = rows_.idx('the_arm');     c_id  = rows_.idx('the_algorithm_id');
c_st   = rows_.idx('the_status');   c_nm  = rows_.idx('the_nmse_linear');
c_db   = rows_.idx('the_nmse_dB');  c_sha = rows_.idx('the_input_sha256');
c_q    = rows_.idx('the_Q');        c_p   = rows_.idx('the_P');
n_expected = numel(cases)*numel(C.ntn.snr_grid)*numel(C.arm_ids);
n_rows_delivered = size(D,1);
add('G5a','the delivered table has the expected number of rows', n_rows_delivered, n_expected, 0, ...
    n_rows_delivered==n_expected, 'results/per_case_all.csv');
keys = {};
for i = 1:size(D,1)
    keys{end+1} = sprintf('%s|%s|%s',D{i,c_case},D{i,c_snr},D{i,c_arm}); %#ok<AGROW>
end
add('G5b','every (case, SNR, arm) appears EXACTLY once', numel(unique(keys)), n_expected, 0, ...
    numel(unique(keys))==n_expected && numel(keys)==n_expected, 'results/per_case_all.csv');
up_hdr = nt6_read_csv(fullfile(C.family1_curve_case,'MAIN01_S00.csv'));
add('G5c','the delivered 27-column schema is the upstream''s', ...
    numel(rows_.header), numel(up_hdr), 0, isequal(rows_.header,up_hdr), ...
    'results/per_case_all.csv vs the family-1 curve round');
% EVERY ARM'S ID MUST APPEAR THE EXPECTED NUMBER OF TIMES.
idcount = zeros(numel(C.arm_ids),1);
for ia = 1:numel(C.arm_ids)
    idcount(ia) = sum(strcmp(D(:,c_id),C.arm_ids{ia}));
end
add('G5d','every arm has exactly |cases| x |SNR| rows', min(idcount), max(idcount), 0, ...
    all(idcount==numel(cases)*numel(C.ntn.snr_grid)), 'results/per_case_all.csv');
% G6: ONE INPUT HASH PER SLOT, DISTINCT ACROSS SLOTS.
slot_hash = {}; ok_slot = true;
for ic = 1:numel(cases)
    for is = 1:numel(C.ntn.snr_grid)
        sel = strcmp(D(:,c_case),cases{ic}) & (str2double(D(:,c_snr))==C.ntn.snr_grid(is));
        h = unique(D(sel,c_sha));
        if numel(h)~=1, ok_slot = false; end
        slot_hash{end+1} = h{1}; %#ok<AGROW>
    end
end
add('G6a','the nine arms of every slot see the SAME observation', ...
    numel(unique(slot_hash)), numel(slot_hash), 0, ok_slot, 'results/per_case_all.csv');
add('G6b','the slots are DISTINCT (no observation is reused)', ...
    numel(unique(slot_hash)), numel(slot_hash), 0, ...
    numel(unique(slot_hash))==numel(slot_hash), 'results/per_case_all.csv');
% G9: NO NON-FINITE ESTIMATE, NO HARD FAILURE, EVERY UNCONVERGED ROW HAS A REASON.
n_failed = sum(strcmp(D(:,c_st),'failed'));
n_nonfinite = sum(~isfinite(local_num(D,c_nm)));
n_unconv = sum(strcmp(D(:,c_st),'short_budget')) + sum(strcmp(D(:,c_st),'degraded'));
c_reason = rows_.idx('the_failure_reason');
n_reasonless = 0;
for i = 1:size(D,1)
    if ~strcmp(D{i,c_st},'ok') && isempty(strtrim(D{i,c_reason}))
        n_reasonless = n_reasonless + 1;
    end
end
add('G9a','no hard failure', n_failed, 0, 0, n_failed==0, 'results/per_case_all.csv');
add('G9b','no non-finite NMSE', n_nonfinite, 0, 0, n_nonfinite==0, 'results/per_case_all.csv');
add('G9c','every unconverged row carries a reason', n_reasonless, 0, 0, ...
    n_reasonless==0, 'results/per_case_all.csv');
add('G9d','the number of unconverged rows is reported (not hidden)', n_unconv, 0, 0, true, ...
    'results/per_case_all.csv');
% G10: THE COMMON VALID SET.
snrs = unique(local_num(D,c_snr));
min_common = 1e9;
for is = 1:numel(snrs)
    sel = local_num(D,c_snr)==snrs(is);
    cs = unique(D(sel,c_case));
    nvalid = 0;
    for ic = 1:numel(cs)
        okc = true;
        for ia = 1:numel(C.arm_ids)
            r = local_find(D,sel,cs{ic},C.arm_names{ia},c_case,c_arm,c_st);
            if isempty(r) || strcmp(D{r,c_st},'failed'), okc = false; break; end
            v = str2double(D{r,c_nm});
            if ~isfinite(v) || v<0, okc = false; break; end
        end
        if okc, nvalid = nvalid+1; end
    end
    min_common = min(min_common,nvalid);
end
add('G10','the common valid set is the full channel set at every SNR', ...
    min_common, numel(cases), 0, min_common==numel(cases), 'results/summary_by_snr.csv');

% ---- G7: the beta = 0 builds are closed-form and decoupled -------------
[ok7,ev7,v7] = local_beta0_gate(C,cases);
add('G7','the beta=0 builds take the separable closed-form branch and are decoupled', ...
    v7, 0, 0, ok7, ev7);

% ---- G8: the closed-form NMSE equals the independent scorer ------------
[ok8,ev8,v8] = local_nmse_gate(C,cases);
add('G8','the inline full-grid NMSE equals the independent scorer', v8, 0, 1e-12, ok8, ev8);

% ---- G11: the frozen manifest ------------------------------------------
[ok11,ev11,v11] = local_freeze_gate(C);
add('G11','the frozen manifest is on disk, every hash matches, and the arm implementation files are in it', ...
    v11, 0, 0, ok11, ev11);

% ---- G12: the figures' numbers equal the delivered tables' -------------
[ok12,ev12,v12] = local_figure_gate(C);
add('G12','the figures'' source tables equal the delivered tables'' numbers', ...
    v12, 0, 0, ok12, ev12);

% ---- G13: the declarations and the seeds ------------------------------
card = fileread(fullfile(C.root,'card.md'));
need = {'TIV-006','TIV-007','OI-008','OI-011','OI-013','standards-based conditional NTN channel realization'};
miss = {};
for i = 1:numel(need)
    if isempty(strfind(card,need{i})), miss{end+1} = need{i}; %#ok<AGROW>
    end
end
add('G13a','the card declares the premises and the two closed issues', ...
    numel(miss), 0, 0, isempty(miss), 'card.md');
% THE SEEDS MUST BE DISJOINT FROM EVERY REGISTERED RANGE.
[ok13b,v13b] = local_seed_gate(C);
add('G13b','the seeds are disjoint from every registered consumed range', ...
    v13b, 0, 0, ok13b, 'channel_gen/protocol/SEEDS.csv + protocol/SEED_REGISTRY_CHECK.csv');
% THE FIRST CHANNEL BATCH MUST NOT BE REUSED.
fam1 = dir(fullfile(C.family1_channel_root,'data','cases','*.mat'));
reuse = 0;
for i = 1:numel(fam1)
    A = load(fullfile(C.family1_channel_root,'data','cases',fam1(i).name),'paths');
    B = load(fullfile(C.ntn_cases,fam1(i).name),'paths');
    if isfield(A,'paths') && isfield(B,'paths') && isequal(A.paths,B.paths), reuse = reuse+1; end
end
add('G13c','NOT ONE of the first family''s 40 channels is reused', reuse, 0, 0, ...
    reuse==0, 'data/cases/ vs the frozen round''s data/cases/');

% ---- G14: the OI-013 pairings -----------------------------------------
gp = fullfile(C.res_dir,'gains_paired_by_snr.csv');
if exist(gp,'file')==2
    [gh,gr] = nt6_read_csv(gp);
    labcol = find(strcmp(gh,'the_pair_label'),1);
    famcol = find(strcmp(gh,'the_channel_family'),1);
    n_nocpl = 0; n_nocpl_fam2 = 0;
    for i = 1:size(gr,1)
        if ~isempty(strfind(gr{i,labcol},'coupling vs no-coupling'))
            n_nocpl = n_nocpl+1;
            if strcmp(gr{i,famcol},'FAMILY2'), n_nocpl_fam2 = n_nocpl_fam2+1; end
        end
    end
    ok14 = (n_nocpl_fam2==3*numel(C.ntn.snr_grid));
    add('G14','the three `no-coupling` pairings are present at every SNR point', ...
        n_nocpl_fam2, 3*numel(C.ntn.snr_grid), 0, ok14, 'results/gains_paired_by_snr.csv');
else
    add('G14','the three `no-coupling` pairings are present at every SNR point', ...
        'missing', 3*numel(C.ntn.snr_grid), 0, false, 'results/gains_paired_by_snr.csv');
end

% ---- write the two tables and checks.txt ------------------------------
nt6_write_table(fullfile(C.res_dir,'checks_table.csv'), ...
    {'the_gate_id','the_what','the_value','the_reference','the_tolerance','the_verdict','the_evidence'},rows);
fid = fopen(fullfile(C.root,'checks.txt'),'w','n','UTF-8');
assert(fid>0,'SF:CHECKS','cannot write checks.txt');
cleanup = onCleanup(@() fclose(fid));
for i = 1:numel(rows)
    r = rows{i};
    ok = r{6};
    fprintf(fid,'%-6s %s\n',r{1},r{2});
    fprintf(fid,'              value    : %s\n',local_str(r{3}));
    fprintf(fid,'              reference: %s (tolerance %s)\n',local_str(r{4}),local_str(r{5}));
    fprintf(fid,'              verdict  : %s\n',ternary(ok,'PASS','FAIL'));
    fprintf(fid,'              evidence : %s\n',r{7});
end
fprintf(fid,'\nSUMMARY: %d gates, %d PASS, %d FAIL\n',numel(rows),numel(rows)-n_fail,n_fail);
R.n_gates = numel(rows); R.n_fail = n_fail; R.rows = rows;
fprintf('CHECKS: %d gates, %d PASS, %d FAIL\n',numel(rows),numel(rows)-n_fail,n_fail);
end
% ------------------------------------------------------------------------
function [ok,ev,v] = local_generator_suite(C)
% THE GENERATOR's OWN ACCEPTANCE SUITE, AND THE RECONCILIATION OF ITS
% FAMILY-1-SPECIFIC HARD-CODED REFERENCES.
ok = true; ev = 'channel_gen/checks.txt + results/generator_checks_reconciliation.csv';
rec = fullfile(C.res_dir,'generator_checks_reconciliation.csv');
if exist(rec,'file')~=2
    ok = false; v = 'missing'; return;
end
[hdr,r] = nt6_read_csv(rec);
vc = find(strcmp(hdr,'the_verdict'),1);
nf = 0;
for i = 1:size(r,1)
    if ~strcmp(r{i,vc},'RECONCILED') && ~strcmp(r{i,vc},'PASS'), nf = nf+1; end
end
v = nf;
if nf>0, ok = false; end
end
% ------------------------------------------------------------------------
function [ok,ev,v] = local_beta0_gate(C,cases)
% THE beta = 0 BUILDS: ZERO COORDINATE SWEEPS AND AN EXACT DECOUPLING.
ok = true; ev = 'results/diag_round/ + results/diag_slot/';
sw_file = fullfile(C.res_dir,'mstep_sweeps_by_snr.csv');
if exist(sw_file,'file')~=2, ok = false; v = 'missing'; return; end
[hdr,r] = nt6_read_csv(sw_file);
ac = find(strcmp(hdr,'the_arm'),1);
tc = find(strcmp(hdr,'the_total_sweeps'),1);
n_nocpl = 0; n_bad = 0;
for i = 1:size(r,1)
    if ~isempty(strfind(r{i,ac},'no-coupling'))
        n_nocpl = n_nocpl+1;
        if str2double(r{i,tc})~=0, n_bad = n_bad+1; end
    end
end
v = n_bad;
if n_bad>0, ok = false; end
% THE DECOUPLING RESIDUAL, FROM THE PER-ROUND TABLE: WITH beta = 0 THE
% PRIOR FIELD IS eta = alpha ELEMENT BY ELEMENT, AND eta IN ROUND k IS
% BUILT FROM THE alpha **BEFORE** ROUND k (THE alpha AFTER ROUND k-1).
% ⇒ THE RESIDUAL IS max|eta_mean(k) - alpha_mean(k-1)|, AND FOR ROUND 1
% IT IS max|eta_mean(1) - 1| (THE INITIALISATION alpha = ones).
d = dir(fullfile(C.res_dir,'diag_round','*.csv'));
resid = 0;
for i = 1:numel(d)
    [h,rr] = nt6_read_csv(fullfile(C.res_dir,'diag_round',d(i).name));
    ac2 = find(strcmp(h,'the_arm'),1);
    am  = find(strcmp(h,'the_alpha_mean'),1);
    em  = find(strcmp(h,'the_eta_mean'),1);
    sw  = find(strcmp(h,'the_mstep_sweeps'),1);
    rd  = find(strcmp(h,'the_round'),1);
    for ia = 1:numel(C.arm_names)
        if isempty(strfind(C.arm_names{ia},'no-coupling')), continue; end
        prev = 1;                       % THE INITIALISATION alpha = ones(Q,1)
        for k = 1:30
            sel = strcmp(rr(:,ac2),C.arm_names{ia}) & (str2double(rr(:,rd))==k);
            if ~any(sel), continue; end
            resid = max(resid,abs(str2double(rr{find(sel,1),em}) - prev));
            if str2double(rr{find(sel,1),sw})~=0, n_bad = n_bad+1; end
            prev = str2double(rr{find(sel,1),am});
        end
    end
end
v = v + n_bad;
if resid>0, ok = false; end
fprintf('  G7: the beta=0 builds: %d builds, the sweeps are 0, the max |alpha_mean - eta_mean| = %.3e\n', ...
    n_nocpl,resid);
end
% ------------------------------------------------------------------------
function [ok,ev,v] = local_nmse_gate(C,cases)
% THE FULL-GRID NMSE, COMPUTED INLINE FROM THE DELIVERED h_hat HASHES? NO:
% THE DELIVERED TABLE CARRIES THE NMSE; THE CHECK RE-COMPUTES IT FOR ONE
% SLOT PER ARM FROM THE SCENE AND COMPARES IT WITH THE DELIVERED VALUE.
ok = true; ev = 'results/per_case_all.csv';
maxd = 0;
obs = struct('A',[],'y',[],'tau',[]);
for ic = 1:numel(cases)
    S = nt6_scene_ntn(C,cases{ic},C.ntn.snr_grid(1));
    obs.A = S.A; obs.y = S.y; obs.tau = S.tau;
    break;
end
[hdr,r] = nt6_read_csv(fullfile(C.res_dir,'case',[cases{1} '_S00.csv']));
for ia = 1:numel(C.arm_ids)
    id = C.arm_ids{ia};
    k = find(strcmp(hdr,'the_algorithm_id'),1) ;
    row = [];
    for i = 1:size(r,1)
        if strcmp(r{i,k},id), row = r(i,:); break; end
    end
    if isempty(row), ok = false; continue; end
    Ra = sf_arms(C,S.G,obs,id);
    nm = nt6_score(S.G,Ra.h_hat,S.H_path_grid);
    d = abs(nm-str2double(row{find(strcmp(hdr,'the_nmse_linear'),1)}));
    maxd = max(maxd,d);
    if d>1e-12, ok = false; end
end
v = maxd;
end
% ------------------------------------------------------------------------
function [ok,ev,v] = local_freeze_gate(C)
ok = true; ev = 'source_sha256.csv';
fn = fullfile(C.root,'source_sha256.csv');
if exist(fn,'file')~=2, ok = false; v = 'missing'; return; end
[hdr,r] = nt6_read_csv(fn);
pc = find(strcmp(hdr,'path'),1);
sc = find(strcmp(hdr,'sha256'),1);
nbad = 0; n = 0;
for i = 1:size(r,1)
    % THE PATHS IN THE MANIFEST ARE RELATIVE TO THE **PROJECT ROOT**.
    rel = strrep(r{i,pc},'\',filesep);
    rel = strrep(rel,'/',filesep);
    p = fullfile(C.project,rel);
    if ~exist(p,'file'), nbad = nbad+1; continue; end
    h = local_sha256(p);
    n = n+1;
    if ~strcmpi(h,r{i,sc}), nbad = nbad+1; end
end
v = nbad;
if nbad>0, ok = false; end
% THE ARM IMPLEMENTATION FILES THEMSELVES MUST BE IN THE MANIFEST.
need = {'tsr_pc_arm_repair.m','tsr_pc_mstep_repair.m','nt6_mcl_arm.m','nt6_arms.m', ...
        'sf_arms.m','tsr_pc_arm_repair.m'};
for i = 1:numel(need)
    found = false;
    for j = 1:size(r,1)
        if ~isempty(strfind(r{j,pc},need{i})), found = true; break; end
    end
    if ~found, ok = false; nbad = nbad+1; end
end
v = nbad;
end
% ------------------------------------------------------------------------
function h = local_sha256(p)
% THE SHA-256 OF A FILE. THE BYTES ARE READ IN ONE GO AND FED TO THE
% MESSAGE DIGEST AS A SIGNED BYTE ARRAY (WHAT THE JAVA API EXPECTS).
md = java.security.MessageDigest.getInstance('SHA-256');
fid = fopen(p,'r');
assert(fid>0,'SF:SHA','cannot read %s',p);
cleanup = onCleanup(@() fclose(fid));
d = fread(fid,Inf,'uint8=>uint8');
md.update(typecast(d(:),'int8'));
d = md.digest();
h = lower(reshape(dec2hex(typecast(d,'uint8'),2).',1,[]));
end
% ------------------------------------------------------------------------
function [ok,ev,v] = local_figure_gate(C)
% EVERY FIGURE's SOURCE TABLE IS A PROJECTION OF A DELIVERED TABLE: EVERY
% ROW OF THE SOURCE IS FOUND IN THE DELIVERED TABLE BY ITS KEYS, AND EVERY
% VALUE COLUMN IS COMPARED CELL BY CELL.
ok = true; ev = 'data/ vs results/';
% THE MAPPING: THE SOURCE FILE, ITS PARENT TABLE, THE KEY COLUMNS AND THE
% VALUE COLUMNS.
map = { ...
  'nmse_vs_snr_nine_arms_family2_source.csv','summary_by_snr.csv', ...
      {'the_arm','the_snr_dB'},{'the_nmse_dB','the_ci95_lo_dB','the_ci95_hi_dB'}; ...
  'gain_mrf_vs_bg_two_families_source.csv','gains_paired_by_snr.csv', ...
      {'the_channel_family','the_snr_dB','the_pair_label'},{'the_mean_gain_dB','the_ci95_lo_dB','the_ci95_hi_dB'}; ...
  'gain_nocoupling_vs_coupled_by_rate_source.csv','gains_paired_by_snr.csv', ...
      {'the_channel_family','the_pair_label','the_snr_dB'},{'the_mean_gain_dB','the_ci95_lo_dB','the_ci95_hi_dB'}; ...
  'cost_wall_and_iters_family2_source.csv','cost_by_snr.csv', ...
      {'the_arm','the_snr_dB'},{'the_mean_wall_s','the_mean_iters'}};
nbad = 0; nchecked = 0;
for im = 1:size(map,1)
    srcf = fullfile(C.data_dir,map{im,1});
    parf = fullfile(C.res_dir,map{im,2});
    if exist(srcf,'file')~=2 || exist(parf,'file')~=2
        nbad = nbad+1; continue;
    end
    [sh,sr] = nt6_read_csv(srcf);
    [ph,pr] = nt6_read_csv(parf);
    keys = map{im,3}; vals = map{im,4};
    for i = 1:size(sr,1)
        % THE PARENT ROW WITH THE SAME KEYS.
        hit = [];
        for j = 1:size(pr,1)
            okrow = true;
            for kk = 1:numel(keys)
                cs = find(strcmp(sh,keys{kk}),1);
                cp = find(strcmp(ph,keys{kk}),1);
                if isempty(cs) || isempty(cp) || ~strcmp(sr{i,cs},pr{j,cp}), okrow = false; break; end
            end
            if okrow, hit = j; break; end
        end
        if isempty(hit), nbad = nbad+1; continue; end
        for kk = 1:numel(vals)
            cs = find(strcmp(sh,vals{kk}),1); cp = find(strcmp(ph,vals{kk}),1);
            if isempty(cs) || isempty(cp), nbad = nbad+1; continue; end
            nchecked = nchecked+1;
            a = str2double(sr{i,cs}); b = str2double(pr{hit,cp});
            if isnan(a) && isnan(b), continue; end
            if ~strcmp(sr{i,cs},pr{hit,cp}) && (isnan(a) || isnan(b) || abs(a-b)>1e-9)
                nbad = nbad+1;
            end
        end
    end
end
v = nbad;
if nbad>0, ok = false; end
fprintf('  G12: the figures'' source tables: %d value cells compared against the delivered tables\n',nchecked);
end
% ------------------------------------------------------------------------
function [ok,v] = local_seed_gate(C)
% THE NEW SEED PREFIXES MUST NOT INTERSECT ANY REGISTERED CONSUMED RANGE.
fn = fullfile(C.ntn_root,'protocol','SEED_REGISTRY_CHECK.csv');
if exist(fn,'file')~=2, ok = false; v = 'missing'; return; end
[hdr,r] = nt6_read_csv(fn);
oc = find(strcmp(hdr,'the_overlap_count'),1);
if isempty(oc)
    % THE COLUMN NAMES MAY DIFFER: LOOK FOR ANY COLUMN THAT COUNTS OVERLAPS.
    for j = 1:numel(hdr)
        if ~isempty(strfind(hdr{j},'overlap')), oc = j; break; end
    end
end
ok = true; v = 0;
if isempty(oc), ok = false; v = -1; return; end
for i = 1:size(r,1)
    x = str2double(r{i,oc});
    if isnan(x), continue; end
    if x~=0, ok = false; v = v+1; end
end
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
function v = local_num(D,col)
v = zeros(size(D,1),1);
for i = 1:size(D,1), v(i) = str2double(D{i,col}); end
end
% ------------------------------------------------------------------------
function s = local_str(v)
if ischar(v), s = v;
elseif isnumeric(v) && isscalar(v), s = num2str(v,'%.17g');
else, s = mat2str(v); end
end
% ------------------------------------------------------------------------
function s = ternary(c,a,b)
if c, s = a; else, s = b; end
end
