% identity_group: EST

function R = attr_run_offgrid(C, case_list, snr_list, resumable)
%ATTR_RUN_OFFGRID -- BLOCK B: THE SAME ARMS ON THE **CONTINUOUS-TRUTH** WORLD.
%
% IDENTITY: EXP-20261126-NTN-MRF-ATTRIB
%
% THE FOUR ARMS ARE THE ONES THAT CARRY THE DECOMPOSITION: BG (the reference),
% BG+MRF (the production treatment), MCL_learn_nocpl (the coupling-off
% counterpart) AND MCL_permuted (the NEGATIVE CONTROL: the observation is
% randomly permuted, so the prior's adjacency no longer matches the data).
%
% THE SCORING IS THE **CONTINUOUS CRITERION** (attr_score_cont.m): THE
% ESTIMATE IS COMPARED WITH THE SPLIT REPRESENTATION OF THE CONTINUOUS
% TRUTH, NOT WITH THE ROUNDED PATH MAP. THE TWO SCORERS ARE CHARACTER FOR
% CHARACTER THE SAME EXPRESSION, SO THEY ARE BITWISE IDENTICAL WHENEVER THE
% TWO TRUTHS ARE.
%
% THE CHECKPOINTING IS THE SAME AS IN BLOCK A.
if nargin<4 || isempty(resumable), resumable = true; end
R = struct();
R.n_slots = 0; R.n_failed = 0; R.n_reused = 0; R.seconds = 0;
R.n_rows_fitted = 0;
case_dir = fullfile(C.res_dir,'offgrid','case');
stru_dir = fullfile(C.res_dir,'offgrid','structure');
if ~exist(case_dir,'dir'), mkdir(case_dir); end
if ~exist(stru_dir,'dir'), mkdir(stru_dir); end
arms = {'BG+MRF','BG','MCL_learn_nocpl','MCL_permuted'};
ids  = {'MCL_CLOSED_LOOP_V1','UAMP_BG_EMV','MCL_NOCPL_LEARN','MCL_CLOSED_LOOP_V1_PERM'};
rng(C.perm_seed,'twister');
C.perm = randperm(C.ntn.Q);
t0 = tic;
for ic = 1:numel(case_list)
    cid = case_list{ic};
    for is = 1:numel(snr_list)
        snr = snr_list(is);
        key = sprintf('%s_S%02d',cid,snr);
        fn = fullfile(case_dir,[key '.csv']);
        S = attr_scene_cont(C,cid,snr);
        input_sha = S.input_sha;
        % THE PERMUTED PROBLEM (THE NEGATIVE CONTROL).
        Ap = S.A(:,C.perm);
        vc = S.H_cont(S.G.hidx);
        Hp = S.H_cont; Hp(S.G.hidx) = vc(C.perm);
        obs_p = struct('A',Ap,'y',S.y,'tau',S.tau);
        input_sha_p = nt6_sha_num(sprintf('%s|%s|%.17g|%d', ...
            nt6_sha_num(Ap),nt6_sha_num(S.y),S.tau,snr));
        if is == 1
            attr_write_csv(fullfile(stru_dir,[cid '.csv']), ...
                {'the_case_id','the_n_paths','the_n_occupied_cont','the_Q','the_P', ...
                 'the_n_edges','the_adjacent_occupied_pairs', ...
                 'the_expected_adjacent_pairs_random','the_floor_cont', ...
                 'the_n_occupied_grid'}, ...
                {{cid, S.n_paths, numel(S.sup_cont), S.Q, S.P, S.n_edges, ...
                 S.n_adjacent_cont, S.expected_adjacent_cont, S.floor_cont, ...
                 numel(S.sup_grid)}});
        end
        if resumable && exist(fn,'file')==2 && attr_slot_valid(fn,cid,snr,input_sha,input_sha_p,ids,C)
            R.n_reused = R.n_reused + numel(ids);
            fprintf('    %s: reused\n',key);
            continue;
        end
        obs = struct('A',S.A,'y',S.y,'tau',S.tau);
        rows = {};
        for ia = 1:numel(ids)
            id = ids{ia}; arm = arms{ia};
            is_perm = strcmp(id,'MCL_CLOSED_LOOP_V1_PERM');
            if is_perm, o_use = obs_p; H_use = Hp; sha_use = input_sha_p;
            else, o_use = obs; H_use = S.H_cont; sha_use = input_sha; end
            t1 = tic; failed = false; fid = ''; msg = ''; reason = '';
            try
                Ra = attr_arms(C,S.G,o_use,id);
            catch err
                failed = true; fid = err.identifier; msg = err.message; Ra = struct();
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
                    nmse = attr_score_cont(S.G,Ra.h_hat,H_use);
                    nmse_db = 10*log10(max(nmse,realmin));
                    hsha = nt6_sha_num(Ra.h_hat);
                    iters = Ra.iters;
                    if isfield(Ra,'status') && ~strcmp(Ra.status,'ok'), st = Ra.status; end
                    if isempty(reason) && isfield(Ra,'stop_reason'), reason = Ra.stop_reason; end
                end
            end
            if strcmp(st,'failed'), R.n_failed = R.n_failed + 1; end
            rows(end+1,:) = {cid, snr, C.T_budget, id, arm, sha_use, ...
                nmse, nmse_db, iters, C.T_budget, wall, ...
                local_get(Ra,'cost_prep_s',NaN), local_get(Ra,'cost_solver_s',NaN), ...
                local_get(Ra,'n_outer',NaN), local_get(Ra,'n_inner',NaN), ...
                local_get(Ra,'n_calls',NaN), st, reason, fid, hsha, ...
                local_get(Ra,'stop_reason',''), local_get(Ra,'engine_version',''), ...
                S.tau, S.seed_noise, S.n_paths, numel(S.sup_cont), S.Q, S.P}; %#ok<AGROW>
            R.n_rows_fitted = R.n_rows_fitted + 1;
        end
        assert(size(rows,1)==numel(ids),'ATTR:OG:ROWCOUNT', ...
            'the slot %s has %d rows, expected %d',key,size(rows,1),numel(ids));
        nt6_write_case(fn,rows);
        R.n_slots = R.n_slots + 1;
        fprintf('    %s: %d arms (%.1f s so far)\n',key,size(rows,1),toc(t0));
    end
end
R.seconds = toc(t0);
fprintf('  MAIN-OFFGRID: %d slots fitted, %d failed, %d reused, %.0f s\n', ...
    R.n_slots,R.n_failed,R.n_reused,R.seconds);
end
% ------------------------------------------------------------------------
function ok = attr_slot_valid(fn, cid, snr, input_sha, input_sha_p, ids, C)
ok = false;
try
    [hdr, rows] = nt6_read_csv(fn);
catch
    ok = false; return;
end
if isempty(rows) || size(rows,1)~=numel(ids), ok = false; return; end
c_case = find(strcmp(hdr,'the_case_id'),1);
c_snr = find(strcmp(hdr,'the_snr_dB'),1);
c_h = find(strcmp(hdr,'the_input_sha256'),1);
c_b = find(strcmp(hdr,'the_budget'),1);
c_i = find(strcmp(hdr,'the_algorithm_id'),1);
if isempty(c_case)||isempty(c_snr)||isempty(c_h)||isempty(c_b)||isempty(c_i)
    ok = false; return;
end
got = {};
for i = 1:size(rows,1)
    if ~strcmp(rows{i,c_case},cid), ok = false; return; end
    if str2double(rows{i,c_snr})~=snr, ok = false; return; end
    if str2double(rows{i,c_b})~=C.T_budget, ok = false; return; end
    want = input_sha;
    if strcmp(rows{i,c_i},'MCL_CLOSED_LOOP_V1_PERM'), want = input_sha_p; end
    if ~strcmp(rows{i,c_h},want), ok = false; return; end
    got{end+1} = rows{i,c_i}; %#ok<AGROW>
end
if numel(unique(got))~=numel(ids), ok = false; return; end
ok = true;
end
% ------------------------------------------------------------------------
function v = local_get(S,f,d)
v = d;
if isstruct(S) && isfield(S,f) && ~isempty(S.(f)), v = S.(f); end
end
% ------------------------------------------------------------------------
function attr_write_csv(fn, hdr, rows)
% A QUOTE-AWARE CSV WRITER (THE FREE-TEXT FIELDS CARRY NO COMMA).
fid = fopen(fn,'w','n','UTF-8');
assert(fid>0,'ATTR:OG:WRITE','cannot write %s',fn);
cleanup = onCleanup(@() fclose(fid));
fprintf(fid,'%s\n',strjoin(hdr,','));
for i = 1:numel(rows)
    cells = cell(1,numel(hdr));
    for j = 1:numel(hdr)
        cells{j} = local_str(rows{i}{j});   % THE COMMA FORM: THE ROWS ARE CELL MATRICES
    end
    fprintf(fid,'%s\n',strjoin(cells,','));
end
end
% ------------------------------------------------------------------------
function s = local_str(v)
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
