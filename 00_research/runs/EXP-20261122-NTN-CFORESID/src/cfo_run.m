function R = cfo_run(C, case_list, snr_list, conds, resumable)
%CFO_RUN -- THE FORMAL GRID, ONE CONDITION AT A TIME.
%
% IDENTITY: EXP-20261122-NTN-CFORESID
%
% THE GRID: |CONDITIONS| x |CASES| x |SNR| x 6 ARMS. EVERY SLOT IS
% RE-FITTED IN **THIS** ROUND's OWN CASE FILES. NO HISTORICAL h_hat, NMSE
% OR CURVE IS REUSED. THE PARENT's RESULTS ARE NEVER WRITTEN.
%
% THE OBSERVATION OF A (CONDITION, CASE, SNR) IS BUILT **ONCE** AND THE SIX
% ARMS OF THAT SLOT SEE **THE SAME** {A, y, tau} (THE INPUT HASH IN THE
% ROW PROVES IT). THE TRUTH IS NEVER REACHABLE FROM AN ARM.
%
% THE INCREMENTAL SAVE: THE SIX ROWS OF A SLOT ARE WRITTEN TO
% results/case/<condition>/<key>.csv IMMEDIATELY AFTER THE SLOT IS DONE,
% AND THE EXTRA PER-SLOT COLUMNS TO
% results/diag/<condition>/<key>.csv. THE FILE IS THE CHECKPOINT: A SLOT
% WHOSE FILE IS PRESENT AND WHOSE KEYS MATCH (THE CASE, THE SNR, THE INPUT
% HASH, THE BUDGET) IS **NOT** RE-RUN; A FILE WHOSE KEYS DO NOT MATCH IS
% RE-COMPUTED (NEVER SILENTLY REUSED).
%
% THE RESULT FILE USES **THE PARENT's OWN WRITER** (nt6_write_case) AND
% **THE PARENT's OWN HEADER**, SO THE ROWS ARE COMPARABLE WITH THE
% PARENT's DELIVERY FIELD FOR FIELD.
%
% A FAILURE IS A ROW, NOT A HOLE: AN EXCEPTION, A NON-FINITE ESTIMATE, A
% SHORT BUDGET OR A NUMERICAL GUARD ALL BECOME ROWS WITH A STATUS AND A
% REASON. NOTHING IS DROPPED.
if nargin < 5 || isempty(resumable), resumable = true; end
R = struct();
R.n_slots = 0; R.n_failed = 0; R.n_reused = 0; R.seconds = 0;
R.per_condition = struct('id',{},'n_slots',{},'n_failed',{},'n_reused',{},'seconds',{});
t0 = tic;
for icn = 1:numel(conds)
    cond = conds(icn);
    case_dir = fullfile(C.res_dir,'case',cond.id);
    diag_dir = fullfile(C.res_dir,'diag',cond.id);
    if exist(case_dir,'dir')~=7, mkdir(case_dir); end
    if exist(diag_dir,'dir')~=7, mkdir(diag_dir); end
    fprintf('  CONDITION %s (kind=%s, df=%.6g Hz, E=%.6g Hz, model=%s)\n', ...
        cond.id,cond.kind,cond.df_hz,cond.E_hz,cond.model);
    tc = tic;
    n_slot = 0; n_fail = 0; n_reuse = 0;
    for ic = 1:numel(case_list)
        cid = case_list{ic};
        for is = 1:numel(snr_list)
            snr = snr_list(is);
            key = sprintf('%s_S%02d',cid,snr);
            fn  = fullfile(case_dir,[key '.csv']);
            dfn = fullfile(diag_dir,[key '.csv']);
            if resumable && exist(fn,'file')==2 && exist(dfn,'file')==2
                S = cfo_scene(C,cid,snr,cond);
                if cfo_case_valid(fn,cid,snr,S,C)
                    n_reuse = n_reuse + 6;
                    continue;
                end
            end
            S = cfo_scene(C,cid,snr,cond);
            obs = struct('A',S.A,'y',S.y,'tau',S.tau);
            input_sha = nt6_sha_num(sprintf('%s|%s|%.17g|%d', ...
                nt6_sha_num(S.A),nt6_sha_num(S.y),S.tau,snr));
            rows = {}; drows = {};
            for ia = 1:numel(C.arm_ids)
                id = C.arm_ids{ia};
                arm = C.arm_names{ia};
                t1 = tic;
                failed = false; fid = ''; msg = ''; reason = '';
                try
                    Ra = nt6_arms(C,S.G,obs,id);
                catch err
                    failed = true; fid = err.identifier; msg = err.message;
                    Ra = struct();
                end
                wall = toc(t1);
                nmse = NaN; nmse_db = NaN; iters = NaN; hsha = ''; st = 'ok';
                nmse_d = NaN; nmse_d_db = NaN;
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
                        nmse_d = nt6_score(S.G,Ra.h_hat,S.H_path_grid_d);
                        nmse_d_db = 10*log10(max(nmse_d,realmin));
                        hsha = nt6_sha_num(Ra.h_hat);
                        iters = Ra.iters;
                        if isfield(Ra,'status') && ~strcmp(Ra.status,'ok'), st = Ra.status; end
                        if isempty(reason) && isfield(Ra,'stop_reason'), reason = Ra.stop_reason; end
                    end
                end
                if strcmp(st,'failed'), n_fail = n_fail + 1; end
                n_slot = n_slot + 1;
                rows(end+1,:) = {cid, snr, C.T_budget, id, arm, input_sha, ...
                    nmse, nmse_db, iters, C.T_budget, wall, ...
                    local_get(Ra,'cost_prep_s',NaN), local_get(Ra,'cost_solver_s',NaN), ...
                    local_get(Ra,'n_outer',NaN), local_get(Ra,'n_inner',NaN), ...
                    local_get(Ra,'n_calls',NaN), st, reason, fid, hsha, ...
                    local_get(Ra,'stop_reason',''), local_get(Ra,'engine_version',''), ...
                    S.tau, S.seed_noise, S.n_paths, S.n_occupied, S.Q, S.P}; %#ok<AGROW>
                drows(end+1,:) = {cid, snr, cond.id, S.cfo_df_hz, id, arm, ...
                    nmse_d, nmse_d_db, S.n_paths, S.cfo_n_moved, S.cfo_energy_moved_frac, ...
                    S.cfo_floor_ideal, S.cfo_floor_displaced, ...
                    local_db(S.cfo_floor_displaced,S.cfo_floor_ideal), ...
                    S.cfo_energy_total, S.Q, S.P, S.cfo_noise_sha, S.cfo_y_sha}; %#ok<AGROW>
            end
            nt6_write_case(fn,rows);
            cfo_write_diag(dfn,drows);
            fprintf('    %s / %s: %d arms (%.0f s so far)\n',cond.id,key,size(rows,1),toc(t0));
        end
    end
    R.per_condition(end+1) = struct('id',cond.id,'n_slots',n_slot, ...
        'n_failed',n_fail,'n_reused',n_reuse,'seconds',toc(tc)); %#ok<AGROW>
    fprintf('  CONDITION %s: %d slots fitted, %d failed, %d reused, %.0f s\n', ...
        cond.id,n_slot,n_fail,n_reuse,toc(tc));
    R.n_slots = R.n_slots + n_slot;
    R.n_failed = R.n_failed + n_fail;
    R.n_reused = R.n_reused + n_reuse;
end
R.seconds = toc(t0);
fprintf('  MAIN: %d slots fitted, %d failed, %d reused, %.0f s\n', ...
    R.n_slots,R.n_failed,R.n_reused,R.seconds);
end
% ------------------------------------------------------------------------
function v = local_get(S,f,d)
v = d;
if isstruct(S) && isfield(S,f) && ~isempty(S.(f)), v = S.(f); end
end
% ------------------------------------------------------------------------
function d = local_db(a,b)
% THE PREDICTED INCREMENT OF THE FLOOR, IN dB. NaN WHEN THE REFERENCE
% FLOOR IS ZERO (A PERFECTLY COVERED IDEAL CHANNEL).
d = NaN;
if isfinite(a) && isfinite(b) && b > 0
    d = 10*log10(max(a,realmin)/b);
end
end
