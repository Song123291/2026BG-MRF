function R = pv_run(C, case_list, snr_list, resumable)
%PV_RUN -- THE SEVEN-ARM TABLE: TWO NEW BUILDS FITTED, FIVE ROWS REUSED.
%
% IDENTITY: EXP-20261122-NTN-PCVARIANTS
%
% FOR EVERY (CASE, SNR) SLOT:
%   1. THE OBSERVATION IS REBUILT **ONCE** (nt6_scene_ntn) AND ITS INPUT
%      HASH IS COMPARED WITH **EVERY** UPSTREAM ROW OF THAT SLOT (THE
%      FOUR CURVE ROWS AND THE PCREL ROW). A MISMATCH IS A HARD ERROR:
%      THE COMPARISON WOULD NOT BE PAIRED.
%   2. THE **TWO NEW** BUILDS ARE FITTED (PC_CANDIDATE_PAPER_ABS AND
%      PC_CANDIDATE_NOCPL) AND THE **TWO UPSTREAM** PC BUILDS ARE
%      RE-FITTED **INSTRUMENTED** (THE PER-ROUND TRAJECTORY AND THE ALPHA
%      DIAGNOSTICS NEED h_hat AT EVERY ROUND, WHICH THE UPSTREAM
%      DELIVERABLES DO NOT CARRY). GATES G1/G2 PROVE THE RE-FIT REPRODUCES
%      THE UPSTREAM ROW BIT FOR BIT, SO THE INSTRUMENT IS AN ANNOTATION,
%      NOT A REPLACEMENT: **THE DELIVERED TABLE's ROWS FOR THOSE TWO ARMS
%      ARE THE UPSTREAM ONES.**
%   3. THE DELIVERED PER-SLOT FILE HAS SEVEN ROWS, IN THE CARD's ORDER:
%      FOUR ROWS COPIED VERBATIM FROM THE CURVE ROUND, ONE ROW COPIED
%      VERBATIM FROM THE PCREL ROUND, AND TWO ROWS FITTED HERE.
%
% THE THREE PER-SLOT FILE FAMILIES ARE THE CHECKPOINTS:
%   results/case/<key>.csv        THE DELIVERED SEVEN ROWS;
%   results/inst_slot/<key>.csv   THE FOUR INSTRUMENTED SLOT ROWS;
%   results/inst_round/<key>.csv  THE 4 x 30 PER-ROUND ROWS.
% A SLOT IS RE-USED ONLY IF ALL THREE ARE PRESENT AND CONSISTENT.
%
% A FAILURE IS A ROW, NOT A HOLE: AN EXCEPTION, A NON-FINITE ESTIMATE OR
% A WRONG LENGTH BECOMES A ROW WITH A STATUS AND A REASON.
if nargin < 4 || isempty(resumable), resumable = true; end
R = struct();
R.n_slots = 0; R.n_failed = 0; R.n_reused = 0; R.seconds = 0;
R.n_rows_fitted = 0; R.n_rows_reused = 0;
R.rows_round = {}; R.rows_slot = {}; R.rows_prov = {};
R.max_nmse_closed_vs_scored = 0;
R.n_input_hash_checked = 0;
R.n_slots_reused_delivered = 0; R.n_slots_reused_full = 0;
case_dir = fullfile(C.res_dir,'case');
inst_dir = fullfile(C.res_dir,'inst_slot');
rnd_dir = fullfile(C.res_dir,'inst_round');
if ~exist(case_dir,'dir'), mkdir(case_dir); end
if ~exist(inst_dir,'dir'), mkdir(inst_dir); end
if ~exist(rnd_dir,'dir'), mkdir(rnd_dir); end
H = pv_headers();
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
        % ---- the UPSTREAM ROWS (READ-ONLY) ------------------------------
        pfn = fullfile(C.curve_case,[key '.csv']);
        assert(exist(pfn,'file')==2,'PV:NOCURVE', ...
            'the CURVE slot file %s is missing',pfn);
        [phdr, prows] = nt6_read_csv(pfn);
        assert(isequal(phdr,H.case),'PV:CURVEHDR', ...
            'the CURVE slot file %s has a different header',pfn);
        qfn = fullfile(C.pcrel_case,[key '.csv']);
        assert(exist(qfn,'file')==2,'PV:NOPCREL', ...
            'the PCREL slot file %s is missing',qfn);
        [qhdr, qrows] = nt6_read_csv(qfn);
        assert(isequal(qhdr,H.case),'PV:PCRELHDR', ...
            'the PCREL slot file %s has a different header',qfn);
        % ---- GATE G2: EVERY UPSTREAM ROW MUST SEE THE SAME OBSERVATION --
        p_sha = find(strcmp(phdr,'the_input_sha256'),1);
        p_id  = find(strcmp(phdr,'the_algorithm_id'),1);
        for i = 1:size(prows,1)
            assert(strcmp(prows{i,p_sha},input_sha),'PV:INPUTHASH', ...
                ['the CURVE row %d of %s has the input hash %s, but the ' ...
                 'rebuilt observation hashes to %s'],i,pfn, ...
                prows{i,p_sha},input_sha);
            R.n_input_hash_checked = R.n_input_hash_checked + 1;
        end
        q_sha = find(strcmp(qhdr,'the_input_sha256'),1);
        q_id  = find(strcmp(qhdr,'the_algorithm_id'),1);
        for i = 1:size(qrows,1)
            assert(strcmp(qrows{i,q_sha},input_sha),'PV:INPUTHASH', ...
                ['the PCREL row %d of %s has the input hash %s, but the ' ...
                 'rebuilt observation hashes to %s'],i,qfn, ...
                qrows{i,q_sha},input_sha);
            R.n_input_hash_checked = R.n_input_hash_checked + 1;
        end
        % ---- the CHECKPOINT ----------------------------------------------
        sfn = fullfile(inst_dir,[key '.csv']);
        rfn = fullfile(rnd_dir,[key '.csv']);
        delivered_ok = resumable && exist(fn,'file')==2 && ...
            pv_slot_valid(fn,cid,snr,input_sha,H);
        if delivered_ok
            R.n_slots_reused_delivered = R.n_slots_reused_delivered + 1;
            [sok,srows] = pv_read_inst(sfn,cid,snr,H.slot,4);
            [rok,rrows] = pv_read_inst(rfn,cid,snr,H.round,4*C.T_budget);
            if sok && rok
                R.rows_slot = [R.rows_slot, local_as_rowcells(srows)]; %#ok<AGROW>
                R.rows_round = [R.rows_round, local_as_rowcells(rrows)]; %#ok<AGROW>
                R.n_slots_reused_full = R.n_slots_reused_full + 1;
                R.n_reused = R.n_reused + 1;
                R.n_rows_reused = R.n_rows_reused + (numel(C.arm_ids)-numel(C.arm_fitted));
                R.rows_prov = [R.rows_prov, local_prov(C,cid,snr)]; %#ok<AGROW>
                fprintf('    %s: reused\n',key);
                continue;
            end
        end
        % ---- the FOUR INSTRUMENTED FITS ----------------------------------
        obs = struct('A',S.A,'y',S.y,'tau',S.tau);
        newrows = {}; new_ids = C.arm_fitted;
        inst_slot_rows = {}; inst_round_rows = {};
        for ia = 1:numel(C.arm_instrumented)
            id = C.arm_instrumented{ia};
            arm_name = local_arm_name(C,id);
            t1 = tic; failed = false; fid = ''; msg = ''; reason = '';
            A = struct(); nmse = NaN; nmse_db = NaN; iters = NaN; hsha = '';
            st = 'ok'; eid = ''; wall = 0;
            try
                A = pv_arms(C,S.G,obs,id);
            catch err
                failed = true; fid = err.identifier; msg = err.message;
            end
            wall = toc(t1);
            if failed
                st = 'failed'; reason = ['EXCEPTION ' fid ': ' msg];
            else
                if isempty(A.h_hat) || numel(A.h_hat)~=S.Q
                    failed = true; st = 'failed'; reason = 'the estimate has the wrong length';
                elseif ~all(isfinite(A.h_hat(:)))
                    failed = true; st = 'failed'; reason = 'a nonfinite estimate';
                else
                    nmse = nt6_score(S.G,A.h_hat,S.H_path_grid);
                    nmse_db = 10*log10(max(nmse,realmin));
                    hsha = nt6_sha_num(A.h_hat);
                    iters = A.iters;
                    st = A.status;
                    reason = A.stop_reason;
                    eid = A.engine_version;
                end
            end
            if strcmp(st,'failed'), R.n_failed = R.n_failed + 1; end
            % ---- the MEASUREMENT ------------------------------------------
            if ~failed
                M = pv_measure(C,arm_name,id,A,S);
                % THE CLOSED-FORM NMSE MUST EQUAL THE INDEPENDENT SCORER.
                R.max_nmse_closed_vs_scored = max(R.max_nmse_closed_vs_scored, ...
                    abs(M.nmse_full_closed - nmse));
                inst_round_rows = [inst_round_rows, M.rows_round]; %#ok<AGROW>
                inst_slot_rows{end+1} = M.slot_row; %#ok<AGROW>
            else
                % A FAILURE IS A ROW, NOT A HOLE.
                inst_slot_rows{end+1} = local_failed_slot(cid,snr,arm_name,id, ...
                    iters,wall,reason,fid); %#ok<AGROW>
            end
            % ---- THE DELIVERED ROW (ONLY THE TWO NEW BUILDS ARE DELIVERED
            %      FROM THIS FIT; THE OTHER TWO ARE DELIVERED FROM UPSTREAM)
            if any(strcmp(id,new_ids))
                newrows{end+1} = {cid, snr, C.T_budget, id, arm_name, ...
                    input_sha, nmse, nmse_db, iters, C.T_budget, wall, ...
                    NaN, local_get(A,'cost_solver_s',NaN), ...
                    local_get(A,'n_outer',NaN), local_get(A,'n_inner',NaN), ...
                    local_get(A,'n_calls',NaN), st, reason, fid, hsha, ...
                    local_get(A,'stop_reason',''), eid, ...
                    S.tau, S.seed_noise, S.n_paths, S.n_occupied, S.Q, S.P}; %#ok<AGROW>
            end
            R.n_rows_fitted = R.n_rows_fitted + 1;
        end
        % ---- the SEVEN DELIVERED ROWS, IN THE CARD's ORDER ---------------
        rows = {};
        for ia = 1:numel(C.arm_ids)
            id = C.arm_ids{ia};
            nm = C.arm_names{ia};
            if any(strcmp(id,C.arm_fitted))
                k = find(strcmp(new_ids,id),1);
                r = newrows{k};
            elseif any(strcmp(id,C.arm_reused_pcrel))
                k = find(strcmp(qrows(:,q_id),id),1);
                assert(~isempty(k),'PV:PCRELARM','no %s row in %s',id,qfn);
                r = qrows(k,:);
            elseif any(strcmp(id,C.arm_reused_curve))
                k = find(strcmp(prows(:,p_id),id),1);
                assert(~isempty(k),'PV:CURVEARM','no %s row in %s',id,pfn);
                r = prows(k,:);
            else
                error('PV:ARMSRC','the arm %s has no source',id);
            end
            rows(end+1,:) = r;
        end
        assert(size(rows,1)==numel(C.arm_ids),'PV:ROWCOUNT', ...
            'the slot %s has %d rows, expected %d',key,size(rows,1),numel(C.arm_ids));
        nt6_write_case(fn,rows);
        % ---- the INSTRUMENTED CHECKPOINTS -------------------------------
        pv_write_inst(sfn,H.slot,inst_slot_rows);
        pv_write_inst(rfn,H.round,inst_round_rows);
        R.rows_slot = [R.rows_slot, inst_slot_rows]; %#ok<AGROW>
        R.rows_round = [R.rows_round, inst_round_rows]; %#ok<AGROW>
        R.rows_prov = [R.rows_prov, local_prov(C,cid,snr)]; %#ok<AGROW>
        R.n_rows_reused = R.n_rows_reused + (numel(C.arm_ids)-numel(C.arm_fitted));
        R.n_slots = R.n_slots + 1;
        fprintf('    %s: %d arms (%.1f s so far)\n',key,size(rows,1),toc(t0));
    end
end
R.seconds = toc(t0);
fprintf('  MAIN: %d slots fitted, %d failed, %d reused, %.0f s\n', ...
    R.n_slots,R.n_failed,R.n_reused,R.seconds);
end
% ------------------------------------------------------------------------
function prov = local_prov(C,cid,snr)
prov = {};
for ia = 1:numel(C.arm_ids)
    id = C.arm_ids{ia};
    if any(strcmp(id,C.arm_fitted))
        src = C.row_source_fitted;
    elseif any(strcmp(id,C.arm_reused_pcrel))
        src = C.row_source_pcrel;
    else
        src = C.row_source_curve;
    end
    prov{end+1} = {cid, snr, C.arm_names{ia}, id, src}; %#ok<AGROW>
end
end
% ------------------------------------------------------------------------
function nm = local_arm_name(C,id)
k = find(strcmp(C.arm_ids,id),1);
assert(~isempty(k),'PV:ARMNAME','the arm id %s is not in the arm list',id);
nm = C.arm_names{k};
end
% ------------------------------------------------------------------------
function ok = pv_slot_valid(fn, cid, snr, input_sha, H)
% MAY THIS SLOT's FILE BE REUSED? THE KEYS MUST MATCH.
ok = false;
try
    [hdr, rows] = nt6_read_csv(fn);
catch
    ok = false; return;
end
if isempty(rows) || size(rows,1)~=7 || ~isequal(hdr,H.case), ok = false; return; end
c_col = find(strcmp(hdr,'the_case_id'),1);
s_col = find(strcmp(hdr,'the_snr_dB'),1);
h_col = find(strcmp(hdr,'the_input_sha256'),1);
b_col = find(strcmp(hdr,'the_budget'),1);
i_col = find(strcmp(hdr,'the_algorithm_id'),1);
if isempty(c_col) || isempty(s_col) || isempty(h_col) || isempty(b_col) || isempty(i_col)
    ok = false; return;
end
ids = {};
for i = 1:size(rows,1)
    if ~strcmp(rows{i,c_col},cid), ok = false; return; end
    if str2double(rows{i,s_col})~=snr, ok = false; return; end
    if str2double(rows{i,b_col})~=30, ok = false; return; end
    if ~strcmp(rows{i,h_col},input_sha), ok = false; return; end
    ids{end+1} = rows{i,i_col}; %#ok<AGROW>
end
% EVERY ARM MUST BE PRESENT EXACTLY ONCE.
if numel(unique(ids))~=7, ok = false; return; end
ok = true;
end
% ------------------------------------------------------------------------
function [ok, rows] = pv_read_inst(fn, cid, snr, hdr, nrows)
% READ AN INSTRUMENTED CHECKPOINT; IT MUST MATCH THE KEYS AND THE COUNT.
ok = false; rows = {};
if exist(fn,'file')~=2, return; end
try
    [h, r] = nt6_read_csv(fn);
catch
    return;
end
if ~isequal(h,hdr) || size(r,1)~=nrows, return; end
c_col = find(strcmp(h,'the_case_id'),1);
s_col = find(strcmp(h,'the_snr_dB'),1);
if isempty(c_col) || isempty(s_col), return; end
for i = 1:size(r,1)
    if ~strcmp(r{i,c_col},cid), return; end
    if str2double(r{i,s_col})~=snr, return; end
end
rows = r;
ok = true;
end
% ------------------------------------------------------------------------
function pv_write_inst(fn, hdr, rows)
% WRITE AN INSTRUMENTED CHECKPOINT (THE SAME QUOTE-AWARE WRITER).
fid = fopen(fn,'w','n','UTF-8');
assert(fid>0,'PV:WRITE','cannot write %s',fn);
cleanup = onCleanup(@() fclose(fid));
fprintf(fid,'%s\n',strjoin(hdr,','));
for i = 1:numel(rows)
    cells = cell(1,numel(hdr));
    for j = 1:numel(hdr)
        cells{j} = pv_str(rows{i}{j});
    end
    fprintf(fid,'%s\n',strjoin(cells,','));
end
end
% ------------------------------------------------------------------------
function s = pv_str(v)
if ischar(v)
    s = v;
elseif isnumeric(v) && isscalar(v)
    if isnan(v), s = 'NaN'; elseif isinf(v), s = num2str(v); else, s = num2str(v,'%.17g'); end
else
    s = '';
end
s = strrep(s,'"','""');
if contains(s,',') || contains(s,'"') || contains(s,sprintf('\n'))
    s = ['"' s '"'];
end
end
% ------------------------------------------------------------------------
function out = local_as_rowcells(D)
% AN M-BY-N CELL OF CHARS -> A 1-BY-M CELL OF ROW CELLS (THE SHAPE THE
% nt6_write_table WRITER EXPECTS).
out = cell(1,size(D,1));
for i = 1:size(D,1)
    out{i} = D(i,:);
end
end
% ------------------------------------------------------------------------
function row = local_failed_slot(cid,snr,arm_name,id,iters,wall,reason,fid)
% A FAILED FIT STILL GETS A ROW (WITH NaNs), SO NOTHING IS A HOLE.
row = {cid, snr, arm_name, id, NaN, NaN, NaN, NaN, iters, NaN, wall, ...
    NaN, NaN, NaN, NaN, NaN, 'failed', reason, fid, '', '', '', ...
    NaN, NaN, NaN, NaN, NaN, NaN};
end
% ------------------------------------------------------------------------
function v = local_get(S,f,d)
v = d;
if isstruct(S) && isfield(S,f) && ~isempty(S.(f)), v = S.(f); end
end
