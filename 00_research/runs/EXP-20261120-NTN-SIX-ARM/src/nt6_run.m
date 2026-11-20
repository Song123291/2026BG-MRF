function R = nt6_run(C, case_list, snr_list, resumable)
%NT6_RUN -- THE FORMAL GRID: EVERY CASE, EVERY SNR, EVERY ARM.
%
% IDENTITY: EXP-20261120-NTN-SIX-ARM
%
% THE GRID: |cases| x |SNR| x 6 ARMS. EVERY SLOT IS RE-FITTED. NO HISTORICAL
% h_hat, NMSE OR CURVE IS REUSED.
%
% THE OBSERVATION OF A (CASE, SNR) IS BUILT **ONCE** AND THE SIX ARMS OF
% THAT SLOT SEE **THE SAME** {A, y, tau} (THE INPUT HASH IN THE ROW PROVES
% IT). THE TRUTH IS NEVER REACHABLE FROM AN ARM.
%
% THE INCREMENTAL SAVE: THE SIX ROWS OF A (CASE, SNR) ARE WRITTEN TO
% results/case/<key>.csv IMMEDIATELY AFTER THE SLOT IS DONE. THE FILE IS
% THE CHECKPOINT: A SLOT WHOSE FILE IS PRESENT AND WHOSE KEYS MATCH (THE
% CASE, THE SNR, THE INPUT HASH, THE BUDGET) IS **NOT** RE-RUN; A FILE
% WHOSE KEYS DO NOT MATCH IS RE-COMPUTED (NEVER SILENTLY REUSED).
%
% A FAILURE IS A ROW, NOT A HOLE: AN EXCEPTION, A NON-FINITE ESTIMATE, A
% SHORT BUDGET OR A NUMERICAL GUARD ALL BECOME ROWS WITH A STATUS AND A
% REASON. NOTHING IS DROPPED.
if nargin<4 || isempty(resumable), resumable = true; end
R = struct();
R.n_slots = 0; R.n_failed = 0; R.n_reused = 0; R.seconds = 0;
case_dir = fullfile(C.res_dir,'case');
if ~exist(case_dir,'dir'), mkdir(case_dir); end
t0 = tic;
for ic = 1:numel(case_list)
    cid = case_list{ic};
    for is = 1:numel(snr_list)
        snr = snr_list(is);
        key = sprintf('%s_S%02d',cid,snr);
        fn = fullfile(case_dir,[key '.csv']);
        if resumable && exist(fn,'file')==2
            S = nt6_scene_ntn(C,cid,snr);
            if nt6_case_valid(fn,cid,snr,S)
                R.n_reused = R.n_reused + 6;
                fprintf('    %s: reused\n',key);
                continue;
            end
        end
        S = nt6_scene_ntn(C,cid,snr);
        obs = struct('A',S.A,'y',S.y,'tau',S.tau);
        input_sha = nt6_sha_num(sprintf('%s|%s|%.17g|%d', ...
            nt6_sha_num(S.A),nt6_sha_num(S.y),S.tau,snr));
        rows = {};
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
            rows(end+1,:) = {cid, snr, C.T_budget, id, arm, input_sha, ...
                nmse, nmse_db, iters, C.T_budget, wall, ...
                local_get(Ra,'cost_prep_s',NaN), local_get(Ra,'cost_solver_s',NaN), ...
                local_get(Ra,'n_outer',NaN), local_get(Ra,'n_inner',NaN), ...
                local_get(Ra,'n_calls',NaN), st, reason, fid, hsha, ...
                local_get(Ra,'stop_reason',''), local_get(Ra,'engine_version',''), ...
                S.tau, S.seed_noise, S.n_paths, S.n_occupied, S.Q, S.P}; %#ok<AGROW>
        end
        nt6_write_case(fn,rows);
        fprintf('    %s: %d arms (%.1f s so far)\n',key,size(rows,1),toc(t0));
    end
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
