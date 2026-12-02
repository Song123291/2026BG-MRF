function R = prc_dev(C, case_list, snr_list)
%PRC_DEV -- THE DEV GATES OF EXP-20261122-NTN-PCREL (CARD Sec.10).
%
% IDENTITY: EXP-20261122-NTN-PCREL
%
% THE GATES:
%   D1  THE HARNESS REPRODUCES THE PARENT ROUND's b = 0.01 MAIN-CONTROL
%       PC ARM (ON A HANDFUL OF SLOTS): THE INPUT HASH MUST BE EQUAL AND
%       THE NMSE_dB DIFFERENCE MUST BE <= 0.01 dB.
%   D2  **EVERY** SLOT's REBUILT OBSERVATION HASHES TO THE PARENT
%       ROUND's INPUT HASH (THE PROOF THAT THE TWO ROUNDS SEE THE SAME
%       {A, y, tau}).
%   D3  THE IDENTITY-REGISTERED M-STEP BUILD (v3_pc_mstep) AND THE
%       paper_rel BUILD's M-STEP BUILD (tsr_pc_mstep_repair) AGREE BIT
%       BY BIT AT beta = 0.5 (THE ONLY CODE DIFFERENCE BETWEEN THEM IS
%       THE beta == 0 BRANCH, WHICH IS NEVER TAKEN HERE).
%   D4  THE IMPLEMENTATION's IDENTITY: THE paper_rel ARM AND M-STEP ARE
%       BIT-IDENTICAL TO THE 2026-11-15 REPAIR THAT PRODUCED THE
%       paper_rel RESULTS IN THE SOURCE ROUND.
%   D5  THE IDENTITY RECOVERY: THE BASELINE IDENTITY TABLE's PC-SBL ROW
%       (2c304097cd7f...) IS **THE b = 0.01 MAIN-CONTROL FILE PLUS ONE
%       BLANK LINE** -- IT IS **NOT** A paper_rel IMPLEMENTATION. THE
%       RECOVERED BYTES ARE ARCHIVED AND HASH-VERIFIED.
%   D6  THE SMOKE: ONE SLOT, SEVEN ARMS, NO HARD FAILURE.
R = struct();
R.rows = {};
if ~exist(C.evidence_dir,'dir'), mkdir(C.evidence_dir); end

% ======================================================================
% D4 -- THE IMPLEMENTATION's IDENTITY
% ======================================================================
src_arm  = fullfile(C.src_dir,'tsr_pc_arm_repair.m');
src_mst  = fullfile(C.src_dir,'tsr_pc_mstep_repair.m');
org_arm  = fullfile(C.tsr_root,'src','tsr_pc_arm_repair.m');
org_mst  = fullfile(C.tsr_root,'src','tsr_pc_mstep_repair.m');
h_arm = nt6_local_sha(src_arm);
h_mst = nt6_local_sha(src_mst);
h_arm_org = nt6_local_sha(org_arm);
h_mst_org = nt6_local_sha(org_mst);
EXP_ARM = '44da4a593ae4d0bec6f12de33471f8fe3f9422dcc0379a744c9958c62c0490ad';
EXP_MST = '78bbb325ed091c953f2c43a8c4715a36e0d42c9aa7429c9262e3588de7c125e6';
ok = strcmp(h_arm,EXP_ARM) && strcmp(h_mst,EXP_MST) && ...
     strcmp(h_arm,h_arm_org) && strcmp(h_mst,h_mst_org);
R = local_row(R,{'DEV','the paper_rel implementation is the 2026-11-15 repair, bit for bit', ...
    'tsr_pc_arm_repair.m / tsr_pc_mstep_repair.m', ...
    sprintf('arm %s / mstep %s',h_arm(1:12),h_mst(1:12)), local_verdict(ok)});
prc_write_evidence(fullfile(C.evidence_dir,'implementation_identity.csv'), ...
    {'the_check','the_detail','the_verdict'}, ...
    {'the paper_rel implementation of this round', ...
     sprintf(['tsr_pc_arm_repair.m SHA256 %s ; tsr_pc_mstep_repair.m SHA256 %s ' ...
              '(both bit-identical to the 2026-11-15 repair in the source round)'], ...
             h_arm,h_mst), ...
     local_verdict(ok)});
% AND THE SAME FOR THE b = 0.01 MAIN-CONTROL ARM ON DISK (THE ONE THE
% PARENT ROUNDS ACTUALLY RAN) -- IT IS NOT MODIFIED BY THIS ROUND.
disk_arm = fullfile(C.v3_root,'src','v3_pc_arm.m');
h_disk = nt6_local_sha(disk_arm);
ok = strcmp(h_disk,'895508aba148415433a5f401a2570b8c844c809f87a4a6b4da607f5035cfbd73');
R = local_row(R,{'DEV','the frozen b = 0.01 main-control arm on disk is untouched', ...
    'CONTINUOUS_REPAIR_V3_20261110/src/v3_pc_arm.m', ...
    sprintf('SHA256 %s',h_disk(1:16)), local_verdict(ok)});

% ======================================================================
% D5 -- THE IDENTITY RECOVERY (2c304097cd7f...)
% ======================================================================
rec = fullfile(C.evidence_dir,'v3_pc_arm_2c304097_RECOVERED.m');
ok5 = false; d5 = '';
if exist(rec,'file')==2
    h_rec = nt6_local_sha(rec);
    ok5 = strcmp(h_rec,'2c304097cd7ff7ff60509bd37de74e61012c4a590d4c07baeda5dd169d1feef4');
    d5 = sprintf('the recovered file hashes to %s (%d bytes)',h_rec(1:16), ...
        local_bytes(rec));
    % THE RECOVERED FILE MUST DIFFER FROM THE DISK MAIN-CONTROL FILE BY
    % **EXACTLY ONE BLANK LINE** (AND NOTHING ELSE)
    ok5 = ok5 && local_is_main_control_plus_blank_line(disk_arm,rec);
else
    d5 = 'the recovered file is missing';
end
R = local_row(R,{'DEV','the WITHDRAWN identity row is recovered bit-exactly', ...
    'the withdrawn PC-SBL row of algorithm_identity.csv (2026-11-15) vs the recovered bytes', ...
    d5, local_verdict(ok5)});
prc_write_evidence(fullfile(C.evidence_dir,'identity_recovery.csv'), ...
    {'the_check','the_detail','the_verdict'}, ...
    {['the WITHDRAWN identity row 2c304097cd7f... (the one the identity table carried on ' ...
      '2026-11-15 and withdrew on 2026-11-16) is recovered bit-exactly'], ...
     ['it is the b = 0.01 MAIN-CONTROL file (895508aba148...) plus ONE ' ...
      'BLANK LINE, so it is NOT a paper_rel implementation; the identity table now ' ...
      'registers 895508aba148... (re-registered 2026-11-21) and records this hash in ' ...
      'its note column'], ...
     local_verdict(ok5)});

% ======================================================================
% D1 -- THE HARNESS REPRODUCES THE PARENT ROUND's b = 0.01 ARM
% ======================================================================
probe = {'MAIN01',0; 'DS01_10',20; 'SPEED01_500',30};
d1 = {}; ok1 = true;
for i = 1:size(probe,1)
    cid = probe{i,1}; snr = probe{i,2};
    S = nt6_scene_ntn(C,cid,snr);
    input_sha = nt6_sha_num(sprintf('%s|%s|%.17g|%d', ...
        nt6_sha_num(S.A),nt6_sha_num(S.y),S.tau,snr));
    pf = fullfile(C.curve_case,sprintf('%s_S%02d.csv',cid,snr));
    [ph,pr] = nt6_read_csv(pf);
    % THE PARENT ROW OF THE **PC-SBL (b = 0.01)** ARM ITSELF (THE FILE's
    % ROW 1 IS THE BG+MRF ARM, NOT THE PC ARM).
    pc_col = find(strcmp(ph,'the_algorithm_id'),1);
    ipc = find(strcmp(pr(:,pc_col),'PC_CANDIDATE_UAMPE'),1);
    assert(~isempty(ipc),'PRC:DEV','the parent slot %s has no PC-SBL row',pf);
    p_sha = pr{ipc,find(strcmp(ph,'the_input_sha256'),1)};
    p_db  = str2double(pr{ipc,find(strcmp(ph,'the_nmse_dB'),1)});
    obs = struct('A',S.A,'y',S.y,'tau',S.tau);
    Ra = prc_arms(C,S.G,obs,'PC_CANDIDATE_UAMPE');
    nmse = nt6_score(S.G,Ra.h_hat,S.H_path_grid);
    db = 10*log10(max(nmse,realmin));
    same_sha = strcmp(p_sha,input_sha);
    dd = abs(db-p_db);
    good = same_sha && dd<=0.01;
    ok1 = ok1 && good;
    d1{end+1} = sprintf('%s@%ddB: the input hash %s, the NMSE_dB difference %.6f dB', ...
        cid,snr,local_yn(same_sha),dd); %#ok<AGROW>
end
R = local_row(R,{'DEV','the harness reproduces the parent round''s b = 0.01 PC arm', ...
    'three probe slots (MAIN01@0, DS01_10@20, SPEED01_500@30)', ...
    local_list(d1), local_verdict(ok1)});

% ======================================================================
% D2 -- EVERY SLOT's REBUILT OBSERVATION HASHES TO THE PARENT ROUND's
% ======================================================================
n_ok = 0; n_bad = 0; worst = '';
for ic = 1:numel(case_list)
    for is = 1:numel(snr_list)
        cid = case_list{ic}; snr = snr_list(is);
        S = nt6_scene_ntn(C,cid,snr);
        input_sha = nt6_sha_num(sprintf('%s|%s|%.17g|%d', ...
            nt6_sha_num(S.A),nt6_sha_num(S.y),S.tau,snr));
        pf = fullfile(C.curve_case,sprintf('%s_S%02d.csv',cid,snr));
        [ph,pr] = nt6_read_csv(pf);
        p_sha = pr{1,find(strcmp(ph,'the_input_sha256'),1)};
        if strcmp(p_sha,input_sha)
            n_ok = n_ok + 1;
        else
            n_bad = n_bad + 1;
            if isempty(worst)
                worst = sprintf('%s@%ddB: the parent %s, the rebuild %s', ...
                    cid,snr,p_sha(1:12),input_sha(1:12));
            end
        end
    end
end
R = local_row(R,{'DEV','every rebuilt observation hashes to the parent round''s input hash', ...
    sprintf('%d slots (40 cases x 7 SNR)',n_ok+n_bad), ...
    sprintf('%d of %d slots identical%s',n_ok,n_ok+n_bad, ...
    local_tail(worst)), local_verdict(n_bad==0)});

% ======================================================================
% D3 -- THE TWO M-STEP BUILDS AGREE BIT BY BIT AT beta = 0.5
% ======================================================================
cid = case_list{1}; snr = snr_list(1);
S = nt6_scene_ntn(C,cid,snr);
obs = struct('A',S.A,'y',S.y,'tau',S.tau);
cfg = C.pcrel_cfg; cfg.nD = S.G.Lg;
% A **REAL** (alpha, e) PAIR: THE ARM's OWN STATE AFTER THE FIRST M STEP
% AND THE SECOND MOMENTS OF THE SECOND E STEP (EXACTLY THE PAIR THE
% SECOND M STEP RECEIVES).
cfg.save_at = [1 2];
o = tsr_pc_arm_repair(obs.y,obs.A,obs.tau,cfg);
alpha = o.saved{1}.alpha;
e     = o.saved{2}.e;
[a1,q1,q2,n1,i1] = v3_pc_mstep(alpha,e,cfg.a,cfg.b,cfg.beta,cfg.nD,200,1e-13);
[a2,~,~,n2,i2] = tsr_pc_mstep_repair(alpha,e,cfg.a,cfg.b,cfg.beta,cfg.nD,200,1e-13);
same = isequal(a1,a2) && numel(a1)==numel(a2);
d3 = sprintf('the two builds return the same alpha vector: %s (%d entries, %d sweeps)', ...
    local_yn(same),numel(a1),n1);
R = local_row(R,{'DEV','the identity-registered and the paper_rel M-step builds agree', ...
    sprintf('%s@%ddB, a real (alpha, e) pair of the arm''s own trajectory',cid,snr), ...
    d3, local_verdict(same)});
prc_write_evidence(fullfile(C.evidence_dir,'mstep_equivalence.csv'), ...
    {'the_check','the_detail','the_verdict'}, ...
    {'v3_pc_mstep (the identity-registered build) vs tsr_pc_mstep_repair (the paper_rel build)', ...
     ['they differ ONLY in the beta == 0 branch (a missing nsw assignment), ' ...
      'which is never taken at beta = 0.5; the returned alpha vectors are equal'], ...
     local_verdict(same)});

% ======================================================================
% D6 -- THE SMOKE
% ======================================================================
fn = fullfile(C.res_dir,'smoke','SMOKE_S00.csv');
ok6 = false; d6 = 'the smoke file is missing';
if exist(fn,'file')==2
    [~,sr] = nt6_read_csv(fn);
    n_fail = 0; n_fitted = 0;
    sc = find(strcmp(local_hdr(),'the_status'),1);
    ic2 = find(strcmp(local_hdr(),'the_algorithm_id'),1);
    for i = 1:size(sr,1)
        if strcmp(sr{i,sc},'failed'), n_fail = n_fail + 1; end
        if strcmp(sr{i,ic2},C.arm_fitted), n_fitted = n_fitted + 1; end
    end
    ok6 = (n_fail==0) && (size(sr,1)==7) && (n_fitted==1);
    d6 = sprintf('%d rows, %d fitted, %d failed',size(sr,1),n_fitted,n_fail);
end
R = local_row(R,{'DEV','the smoke slot is complete and has no hard failure', ...
    'MAIN01 @ 0 dB, seven arms', d6, local_verdict(ok6)});

R.n_pass = sum(strcmp(R.rows(:,5),'PASS'));
R.n_fail = sum(strcmp(R.rows(:,5),'FAIL'));
% ---- write the DEV check table ----------------------------------------
nt6_write_checks(C,'dev_checks.csv',R);
fprintf('  DEV: %d PASS, %d FAIL\n',R.n_pass,R.n_fail);
end
% ------------------------------------------------------------------------
function R = local_row(R, r)
R.rows(end+1,:) = r(1:5);
end
% ------------------------------------------------------------------------
function v = local_verdict(ok)
if ok, v = 'PASS'; else, v = 'FAIL'; end
end
% ------------------------------------------------------------------------
function s = local_list(c)
if isempty(c), s = '-'; else, s = strjoin(c,'; '); if numel(s)>200, s = [s(1:200) '...']; end, end
end
% ------------------------------------------------------------------------
function s = local_tail(c)
if isempty(c), s = ''; else, s = ['; the first mismatch: ' c]; end
end
% ------------------------------------------------------------------------
function s = local_yn(b)
if b, s = 'identical'; else, s = 'DIFFERENT'; end
end
% ------------------------------------------------------------------------
function n = local_bytes(f)
d = dir(f);
if isempty(d), n = -1; else, n = d(1).bytes; end
end
% ------------------------------------------------------------------------
function ok = local_is_main_control_plus_blank_line(disk_fn, rec_fn)
% THE RECOVERED FILE MUST BE THE MAIN-CONTROL FILE PLUS EXACTLY ONE
% BLANK LINE (ONE '\n' INSERTED), AND NOTHING ELSE.
ok = false;
try
    a = fileread(disk_fn);
    b = fileread(rec_fn);
catch
    ok = false; return;
end
if numel(b)~=numel(a)+1, ok = false; return; end
% THE RECOVERED FILE IS THE MAIN-CONTROL FILE WITH ONE '\n' DELETED
i = 1;
while i<=numel(a) && b(i)==a(i)
    i = i + 1;
end
if i>numel(b) || b(i)~=sprintf('\n'), ok = false; return; end
if ~strcmp(b(i+1:end), a(i:end)), ok = false; return; end
ok = true;
end
% ------------------------------------------------------------------------
function hdr = local_hdr()
hdr = {'the_case_id','the_snr_dB','the_budget','the_algorithm_id','the_arm', ...
    'the_input_sha256','the_nmse_linear','the_nmse_dB','the_iters_actual', ...
    'the_iters_budget','the_wall_s','the_cost_prep_s','the_cost_solver_s', ...
    'the_n_outer','the_n_inner','the_n_calls','the_status','the_failure_reason', ...
    'the_failure_id','the_h_hat_sha256','the_stop_reason','the_engine_version', ...
    'the_tau','the_obs_seed','the_n_paths','the_n_occupied','the_Q','the_P'};
end
% ------------------------------------------------------------------------
function prc_write_evidence(fn, hdr, row)
% A THREE-COLUMN EVIDENCE TABLE (the_check / the_detail / the_verdict).
% **row** IS **ONE** ROW: A 1-BY-N CELL OF STRINGS (NOT A LIST OF ROWS).
fid = fopen(fn,'w','n','UTF-8');
assert(fid>0,'PRC:WRITE','cannot write %s',fn);
cleanup = onCleanup(@() fclose(fid));
fprintf(fid,'%s\n',strjoin(hdr,','));
assert(numel(row)==numel(hdr),'PRC:WRITE', ...
    'the evidence row has %d fields, expected %d',numel(row),numel(hdr));
cells = cell(1,numel(hdr));
for j = 1:numel(hdr)
    v = row{j};
    if ischar(v), cells{j} = v; else, cells{j} = num2str(v); end
    cells{j} = strrep(cells{j},'"','""');
    if contains(cells{j},',') || contains(cells{j},'"')
        cells{j} = ['"' cells{j} '"'];
    end
end
fprintf(fid,'%s\n',strjoin(cells,','));
fprintf('  EVIDENCE: %s (1 row)\n',fn);
end
