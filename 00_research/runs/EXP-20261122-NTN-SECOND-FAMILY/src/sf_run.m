function R = sf_run(C, case_list, snr_list, resumable)
%SF_RUN -- THE NINE-ARM TABLE ON THE SECOND CHANNEL FAMILY.
%
% IDENTITY: EXP-20261122-NTN-SECOND-FAMILY
%
% THE GRID: |cases| x |SNR| x 9 ARMS. EVERY SLOT IS RE-FITTED. NO HISTORICAL
% h_hat, NMSE OR CURVE IS REUSED: THE CHANNELS ARE NEW, SO THE UPSTREAM
% ROWS ARE NOT COMPARABLE AND ARE NOT COPIED.
%
% THE OBSERVATION OF A (CASE, SNR) IS BUILT **ONCE** AND THE NINE ARMS OF
% THAT SLOT SEE **THE SAME** {A, y, tau} (THE INPUT HASH IN THE ROW PROVES
% IT). THE TRUTH IS NEVER REACHABLE FROM AN ARM.
%
% THE INCREMENTAL SAVE: THE NINE ROWS OF A (CASE, SNR) ARE WRITTEN TO
% results/case/<key>.csv IMMEDIATELY AFTER THE SLOT IS DONE. THE FILE IS
% THE CHECKPOINT: A SLOT WHOSE FILE IS PRESENT AND WHOSE KEYS MATCH (THE
% CASE, THE SNR, THE INPUT HASH, THE BUDGET, THE NINE ARM IDS) IS **NOT**
% RE-RUN; A FILE WHOSE KEYS DO NOT MATCH IS RE-COMPUTED (NEVER SILENTLY
% REUSED).
%
% THE PER-ROUND DIAGNOSTICS OF THE SIX PC BUILDS ARE WRITTEN TO
% results/diag_round/ AND results/diag_slot/ (THE OCCUPIED-CELL NMSE AND
% THE ALPHA FIELD). THEY ARE **ANNOTATIONS**: THEY NEVER REPLACE A
% DELIVERED ROW.
%
% A FAILURE IS A ROW, NOT A HOLE: AN EXCEPTION, A NON-FINITE ESTIMATE, A
% SHORT BUDGET OR A NUMERICAL GUARD ALL BECOME ROWS WITH A STATUS AND A
% REASON. NOTHING IS DROPPED.
if nargin<4 || isempty(resumable), resumable = true; end
R = struct();
R.n_slots = 0; R.n_failed = 0; R.n_reused = 0; R.seconds = 0;
R.n_rows_fitted = 0;
R.max_nmse_closed_vs_scored = 0;
R.n_input_hash_checked = 0;
R.n_beta0_sweeps = 0;            % THE TOTAL COORDINATE SWEEPS OF THE beta=0 BUILDS
R.max_eta_minus_alpha_prev = 0;  % THE DECOUPLING RESIDUAL OF THE beta=0 BUILDS
case_dir = fullfile(C.res_dir,'case');
rnd_dir  = fullfile(C.res_dir,'diag_round');
slt_dir  = fullfile(C.res_dir,'diag_slot');
if ~exist(case_dir,'dir'), mkdir(case_dir); end
if ~exist(rnd_dir,'dir'), mkdir(rnd_dir); end
if ~exist(slt_dir,'dir'), mkdir(slt_dir); end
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
        % ---- the CHECKPOINT ----------------------------------------------
        if resumable && exist(fn,'file')==2 && sf_slot_valid(fn,cid,snr,input_sha,C)
            R.n_reused = R.n_reused + 9;
            R.n_slots_reused = R.n_slots_reused + 1;
            fprintf('    %s: reused\n',key);
            continue;
        end
        obs = struct('A',S.A,'y',S.y,'tau',S.tau);
        rows = {};
        diag_round = {};
        diag_slot  = {};
        for ia = 1:numel(C.arm_ids)
            id = C.arm_ids{ia};
            arm = C.arm_names{ia};
            t1 = tic;
            failed = false; fid = ''; msg = ''; reason = '';
            try
                Ra = sf_arms(C,S.G,obs,id);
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
            % ---- the diagnostics of the PC builds -------------------------
            if ~failed && isfield(Ra,'o')
                [dr, ds, extra] = sf_diagnose(C,arm,id,Ra,S);
                diag_round = [diag_round, dr]; %#ok<AGROW>
                diag_slot{end+1} = ds; %#ok<AGROW>
                R.max_nmse_closed_vs_scored = max(R.max_nmse_closed_vs_scored, extra.max_nmse_diff);
                if extra.is_beta0
                    R.n_beta0_sweeps = R.n_beta0_sweeps + extra.total_sweeps;
                    R.max_eta_minus_alpha_prev = max(R.max_eta_minus_alpha_prev, extra.max_eta_residual);
                end
            end
            rows(end+1,:) = {cid, snr, C.T_budget, id, arm, input_sha, ...
                nmse, nmse_db, iters, C.T_budget, wall, ...
                local_get(Ra,'cost_prep_s',NaN), local_get(Ra,'cost_solver_s',NaN), ...
                local_get(Ra,'n_outer',NaN), local_get(Ra,'n_inner',NaN), ...
                local_get(Ra,'n_calls',NaN), st, reason, fid, hsha, ...
                local_get(Ra,'stop_reason',''), local_get(Ra,'engine_version',''), ...
                S.tau, S.seed_noise, S.n_paths, S.n_occupied, S.Q, S.P}; %#ok<AGROW>
            R.n_rows_fitted = R.n_rows_fitted + 1;
        end
        assert(size(rows,1)==numel(C.arm_ids),'SF:ROWCOUNT', ...
            'the slot %s has %d rows, expected %d',key,size(rows,1),numel(C.arm_ids));
        nt6_write_case(fn,rows);
        sf_write_csv(fullfile(rnd_dir,[key '.csv']), sf_round_header(), diag_round);
        sf_write_csv(fullfile(slt_dir,[key '.csv']), sf_slot_header(), diag_slot);
        R.n_slots = R.n_slots + 1;
        fprintf('    %s: %d arms (%.1f s so far)\n',key,size(rows,1),toc(t0));
    end
end
R.seconds = toc(t0);
fprintf('  MAIN: %d slots fitted, %d failed, %d reused, %.0f s\n', ...
    R.n_slots,R.n_failed,R.n_reused,R.seconds);
end
% ------------------------------------------------------------------------
function ok = sf_slot_valid(fn, cid, snr, input_sha, C)
% MAY THIS SLOT's FILE BE REUSED? THE KEYS MUST MATCH.
ok = false;
try
    [hdr, rows] = nt6_read_csv(fn);
catch
    ok = false; return;
end
if isempty(rows) || size(rows,1)~=numel(C.arm_ids), ok = false; return; end
c_col = find(strcmp(hdr,'the_case_id'),1);
s_col = find(strcmp(hdr,'the_snr_dB'),1);
h_col = find(strcmp(hdr,'the_input_sha256'),1);
b_col = find(strcmp(hdr,'the_budget'),1);
i_col = find(strcmp(hdr,'the_algorithm_id'),1);
q_col = find(strcmp(hdr,'the_Q'),1);
p_col = find(strcmp(hdr,'the_P'),1);
if isempty(c_col) || isempty(s_col) || isempty(h_col) || isempty(b_col) || ...
        isempty(i_col) || isempty(q_col) || isempty(p_col)
    ok = false; return;
end
ids = {};
for i = 1:size(rows,1)
    if ~strcmp(rows{i,c_col},cid), ok = false; return; end
    if str2double(rows{i,s_col})~=snr, ok = false; return; end
    if str2double(rows{i,b_col})~=C.T_budget, ok = false; return; end
    if ~strcmp(rows{i,h_col},input_sha), ok = false; return; end
    if str2double(rows{i,q_col})~=C.ntn.Q, ok = false; return; end
    if str2double(rows{i,p_col})~=C.ntn.P, ok = false; return; end
    ids{end+1} = rows{i,i_col}; %#ok<AGROW>
end
% EVERY ARM MUST BE PRESENT EXACTLY ONCE.
if numel(unique(ids))~=numel(C.arm_ids), ok = false; return; end
ok = true;
end
% ------------------------------------------------------------------------
function v = local_get(S,f,d)
v = d;
if isstruct(S) && isfield(S,f) && ~isempty(S.(f)), v = S.(f); end
end
% ------------------------------------------------------------------------
function h = sf_round_header()
h = {'the_case_id','the_snr_dB','the_arm','the_algorithm_id','the_round', ...
     'the_nmse_linear','the_nmse_dB','the_alpha_mean','the_alpha_max', ...
     'the_eta_mean','the_res_data','the_kkt','the_logev','the_support_pr', ...
     'the_mstep_sweeps'};
end
% ------------------------------------------------------------------------
function h = sf_slot_header()
h = {'the_case_id','the_snr_dB','the_arm','the_algorithm_id', ...
     'the_nmse_occupied_linear','the_nmse_occupied_dB','the_n_occupied_in', ...
     'the_alpha_in_mean','the_alpha_out_mean','the_alpha_ratio_in_out', ...
     'the_alpha_ceil200_touch_rate','the_n_occupied_total','the_energy_coverage'};
end
% ------------------------------------------------------------------------
function sf_write_csv(fn, hdr, rows)
% A QUOTE-AWARE CSV WRITER FOR THE DIAGNOSTIC TABLES.
if isempty(rows)
    fid = fopen(fn,'w','n','UTF-8');
    cleanup = onCleanup(@() fclose(fid));
    fprintf(fid,'%s\n',strjoin(hdr,','));
    return;
end
fid = fopen(fn,'w','n','UTF-8');
assert(fid>0,'SF:WRITE','cannot write %s',fn);
cleanup = onCleanup(@() fclose(fid));
fprintf(fid,'%s\n',strjoin(hdr,','));
for i = 1:numel(rows)
    cells = cell(1,numel(hdr));
    for j = 1:numel(hdr)
        cells{j} = sf_str(rows{i}{j});
    end
    fprintf(fid,'%s\n',strjoin(cells,','));
end
end
% ------------------------------------------------------------------------
function s = sf_str(v)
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
