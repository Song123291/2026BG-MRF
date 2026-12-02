function R = prc_run(C, case_list, snr_list, resumable)
%PRC_RUN -- THE ONLY FITTED ARM, ON EVERY (CASE, SNR) SLOT.
%
% IDENTITY: EXP-20261122-NTN-PCREL
%
% THE GRID: |cases| x |SNR| x **1 FITTED ARM** = 280 SLOTS. THE SIX REUSED
% ARMS ARE **NOT** RE-FITTED: THEIR ROWS ARE COPIED VERBATIM FROM THE
% PARENT ROUND's PER-SLOT CHECKPOINT FILES.
%
% THE OBSERVATION OF A (CASE, SNR) IS REBUILT **ONCE** AND THE PARENT
% ROUND's SIX ROWS AND THIS ROUND's NEW ROW MUST SEE **THE SAME**
% {A, y, tau}: THE INPUT HASH IS COMPARED ROW BY ROW, AND ANY MISMATCH IS
% A HARD ERROR (THE COMPARISON WOULD NOT BE PAIRED).
%
% THE PER-SLOT FILE IS THE CHECKPOINT: A SLOT WHOSE FILE IS PRESENT AND
% WHOSE KEYS MATCH (THE CASE, THE SNR, THE INPUT HASH, THE BUDGET, THE
% ROW COUNT) IS **NOT** RE-RUN; A FILE WHOSE KEYS DO NOT MATCH IS
% RE-COMPUTED (NEVER SILENTLY REUSED).
%
% A FAILURE IS A ROW, NOT A HOLE: AN EXCEPTION, A NON-FINITE ESTIMATE OR
% A WRONG LENGTH BECOMES A ROW WITH A STATUS AND A REASON.
if nargin<4 || isempty(resumable), resumable = true; end
R = struct();
R.n_slots = 0; R.n_failed = 0; R.n_reused = 0; R.seconds = 0;
R.n_reused_rows = 0; R.n_new_rows = 0;
case_dir = fullfile(C.res_dir,'case');
if ~exist(case_dir,'dir'), mkdir(case_dir); end
t0 = tic;
for ic = 1:numel(case_list)
    cid = case_list{ic};
    for is = 1:numel(snr_list)
        snr = snr_list(is);
        key = sprintf('%s_S%02d',cid,snr);
        fn = fullfile(case_dir,[key '.csv']);
        S = nt6_scene_ntn(C,cid,snr);
        input_sha = nt6_sha_num(sprintf('%s|%s|%.17g|%d', ...
            nt6_sha_num(S.A),nt6_sha_num(S.y),S.tau,snr));
        % ---- the parent's SIX ROWS (READ-ONLY) ------------------------
        pfn = fullfile(C.curve_case,[key '.csv']);
        assert(exist(pfn,'file')==2,'PRC:NOPARENT', ...
            'the parent slot file %s is missing',pfn);
        [phdr, prows] = nt6_read_csv(pfn);
        assert(isequal(phdr,local_hdr()),'PRC:PARENTHDR', ...
            'the parent slot file %s has a different header',pfn);
        assert(size(prows,1)==numel(C.arm_reused),'PRC:PARENTROWS', ...
            'the parent slot file %s has %d rows, expected %d', ...
            pfn,size(prows,1),numel(C.arm_reused));
        p_sha_col = find(strcmp(phdr,'the_input_sha256'),1);
        p_id_col  = find(strcmp(phdr,'the_algorithm_id'),1);
        for i = 1:size(prows,1)
            assert(strcmp(prows{i,p_sha_col},input_sha),'PRC:INPUTHASH', ...
                ['the parent row %d of %s has the input hash %s, but the ' ...
                 'rebuilt observation hashes to %s'],i,pfn, ...
                prows{i,p_sha_col},input_sha);
            assert(strcmp(prows{i,p_id_col},C.arm_reused{i}),'PRC:PARENTARM', ...
                'the parent row %d of %s is the arm %s, expected %s', ...
                i,pfn,prows{i,p_id_col},C.arm_reused{i});
        end
        % ---- the CHECKPOINT --------------------------------------------
        if resumable && exist(fn,'file')==2 && prc_slot_valid(fn,cid,snr,input_sha)
            R.n_reused = R.n_reused + 1;
            R.n_reused_rows = R.n_reused_rows + size(prows,1);
            R.n_new_rows = R.n_new_rows + 1;
            fprintf('    %s: reused\n',key);
            continue;
        end
        % ---- the FITTED ARM --------------------------------------------
        obs = struct('A',S.A,'y',S.y,'tau',S.tau);
        t1 = tic;
        failed = false; fid = ''; msg = ''; reason = '';
        try
            Ra = prc_arms(C,S.G,obs,C.arm_fitted);
        catch err
            failed = true; fid = err.identifier; msg = err.message;
            Ra = struct();
        end
        wall = toc(t1);
        nmse = NaN; nmse_db = NaN; iters = NaN; hsha = ''; st = 'ok';
        if failed
            st = 'failed'; reason = ['EXCEPTION ' fid ': ' msg];
        else
            if isempty(Ra.h_hat) || numel(Ra.h_hat)~=S.Q
                failed = true; st = 'failed'; reason = 'the estimate has the wrong length';
            elseif ~all(isfinite(Ra.h_hat(:)))
                failed = true; st = 'failed'; reason = 'a nonfinite estimate';
            else
                nmse = nt6_score(S.G,Ra.h_hat,S.H_path_grid);
                nmse_db = 10*log10(max(nmse,realmin));
                hsha = nt6_sha_num(Ra.h_hat);
                iters = Ra.iters;
                if isfield(Ra,'status') && ~strcmp(Ra.status,'ok'), st = Ra.status; end
                if isempty(reason) && isfield(Ra,'stop_reason'), reason = Ra.stop_reason; end
            end
        end
        if strcmp(st,'failed'), R.n_failed = R.n_failed + 1; end
        R.n_slots = R.n_slots + 1;
        newrow = {cid, snr, C.T_budget, C.arm_fitted, C.arm_names{C.arm_fitted_ix}, ...
            input_sha, nmse, nmse_db, iters, C.T_budget, wall, ...
            local_get(Ra,'cost_prep_s',NaN), local_get(Ra,'cost_solver_s',NaN), ...
            local_get(Ra,'n_outer',NaN), local_get(Ra,'n_inner',NaN), ...
            local_get(Ra,'n_calls',NaN), st, reason, fid, hsha, ...
            local_get(Ra,'stop_reason',''), local_get(Ra,'engine_version',''), ...
            S.tau, S.seed_noise, S.n_paths, S.n_occupied, S.Q, S.P};
        % ---- the SEVEN ROWS OF THE SLOT (SIX REUSED + ONE NEW) ----------
        % THE NEW ROW IS PLACED NEXT TO THE PC-SBL (b = 0.01) ROW
        ic_pc = find(strcmp(prows(:,p_id_col),'PC_CANDIDATE_UAMPE'),1);
        assert(~isempty(ic_pc),'PRC:PARENTARM','no PC-SBL row in %s',pfn);
        rows = [prows(1:ic_pc,:); newrow; prows(ic_pc+1:end,:)];
        nt6_write_case(fn,rows);
        R.n_reused_rows = R.n_reused_rows + size(prows,1);
        R.n_new_rows = R.n_new_rows + 1;
        fprintf('    %s: %d arms (%.1f s so far)\n',key,size(rows,1),toc(t0));
    end
end
R.seconds = toc(t0);
fprintf('  MAIN: %d slots fitted, %d failed, %d reused, %.0f s\n', ...
    R.n_slots,R.n_failed,R.n_reused,R.seconds);
end
% ------------------------------------------------------------------------
function ok = prc_slot_valid(fn, cid, snr, input_sha)
% MAY THIS SLOT's FILE BE REUSED? THE KEYS MUST MATCH.
ok = false;
try
    [hdr, rows] = nt6_read_csv(fn);
catch
    ok = false; return;
end
if isempty(rows) || size(rows,1)~=7, ok = false; return; end
c_col = find(strcmp(hdr,'the_case_id'),1);
s_col = find(strcmp(hdr,'the_snr_dB'),1);
h_col = find(strcmp(hdr,'the_input_sha256'),1);
b_col = find(strcmp(hdr,'the_budget'),1);
if isempty(c_col) || isempty(s_col) || isempty(h_col) || isempty(b_col)
    ok = false; return;
end
for i = 1:size(rows,1)
    if ~strcmp(rows{i,c_col},cid), ok = false; return; end
    if str2double(rows{i,s_col})~=snr, ok = false; return; end
    if str2double(rows{i,b_col})~=30, ok = false; return; end
    if ~strcmp(rows{i,h_col},input_sha), ok = false; return; end
end
ok = true;
end
% ------------------------------------------------------------------------
function hdr = local_hdr()
% THE COLUMN ORDER OF THE PER-SLOT FILES (nt6_write_case.m's HEADER).
hdr = {'the_case_id','the_snr_dB','the_budget','the_algorithm_id','the_arm', ...
    'the_input_sha256','the_nmse_linear','the_nmse_dB','the_iters_actual', ...
    'the_iters_budget','the_wall_s','the_cost_prep_s','the_cost_solver_s', ...
    'the_n_outer','the_n_inner','the_n_calls','the_status','the_failure_reason', ...
    'the_failure_id','the_h_hat_sha256','the_stop_reason','the_engine_version', ...
    'the_tau','the_obs_seed','the_n_paths','the_n_occupied','the_Q','the_P'};
end
% ------------------------------------------------------------------------
function v = local_get(S,f,d)
v = d;
if isstruct(S) && isfield(S,f) && ~isempty(S.(f)), v = S.(f); end
end
