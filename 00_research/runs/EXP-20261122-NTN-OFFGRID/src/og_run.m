function R = og_run(C, case_list, snr_list, world, resumable)
%OG_RUN -- THE MAIN LOOP OF ONE WORLD.
%
% IDENTITY: EXP-20261122-NTN-OFFGRID
%
% FOR EVERY (CASE, SNR) SLOT OF ONE WORLD:
%   1. THE SCENE IS REBUILT (og_scene) AND THE INPUT HASH OF THE
%      OBSERVATION IS COMPUTED;
%   2. THE SEVEN ARMS ARE FITTED ON THE **SAME** OBSERVATION
%      ({A, y, tau} ONLY -- THE TRUTH IS NEVER REACHABLE FROM THE ARM);
%   3. THE SEVEN ROWS ARE MEASURED UNDER **BOTH** SCORERS AND WRITTEN TO
%      results/slot/<WORLD>/<case>_S<snr>.csv (THE CHECKPOINT).
%
% A SLOT IS RE-USED ONLY IF THE CHECKPOINT IS PRESENT AND ITS INPUT HASH
% MATCHES THE REBUILT ONE. A FAILURE IS A ROW, NOT A HOLE.
%
% THE TWO WORLDS ARE RUN **SEPARATELY** (ONE PROCESS EACH, OR SEVERAL
% PROCESSES SHARDED BY CASE): THE SCENES ARE INDEPENDENT, SO A SHARD
% WRITES ITS OWN DIRECTORY.
if nargin < 5 || isempty(resumable), resumable = true; end
R = struct();
R.world = world;
R.n_slots = 0; R.n_failed = 0; R.n_reused = 0; R.seconds = 0;
R.n_rows = 0; R.n_input_hash = {};
R.rows = {};
slot_dir = fullfile(C.res_dir,'slot',world);
if ~exist(slot_dir,'dir'), mkdir(slot_dir); end
H = og_headers();
t0 = tic;
for ic = 1:numel(case_list)
    cid = case_list{ic};
    for is = 1:numel(snr_list)
        snr = snr_list(is);
        key = sprintf('%s_S%02d',cid,snr);
        fn = fullfile(slot_dir,[key '.csv']);
        S = og_scene(C,cid,snr,world);
        % ---- THE CHECKPOINT --------------------------------------------
        if resumable && exist(fn,'file')==2
            ok = false; rows = {};
            try
                [hdr, rr] = nt6_read_csv(fn);
                if isequal(hdr,H.slot) && size(rr,1)==numel(C.arm_ids)
                    c_col = find(strcmp(hdr,'the_case_id'),1);
                    s_col = find(strcmp(hdr,'the_snr_dB'),1);
                    h_col = find(strcmp(hdr,'the_input_sha256'),1);
                    w_col = find(strcmp(hdr,'the_world_id'),1);
                    good = true;
                    for i = 1:size(rr,1)
                        if ~strcmp(rr{i,c_col},cid), good=false; break; end
                        if str2double(rr{i,s_col})~=snr, good=false; break; end
                        if ~strcmp(rr{i,w_col},world), good=false; break; end
                        if ~strcmp(rr{i,h_col},S.input_sha), good=false; break; end
                    end
                    if good, ok = true; rows = rr; end
                end
            catch
                ok = false;
            end
            if ok
                R.n_reused = R.n_reused + 1;
                R.n_slots = R.n_slots + 1;
                R.rows = [R.rows, local_as_rowcells(rows)]; %#ok<AGROW>
                R.n_rows = R.n_rows + size(rows,1);
                fprintf('    %s/%s: reused\n',world,key);
                continue;
            end
        end
        % ---- THE SEVEN ARMS ---------------------------------------------
        obs = struct('A',S.A,'y',S.y,'tau',S.tau);
        rows = {};
        for ia = 1:numel(C.arm_ids)
            id = C.arm_ids{ia};
            nm = C.arm_names{ia};
            t1 = tic; failed = false; msg = ''; fid = ''; A = struct();
            try
                A = og_arms(C,S.G,obs,id);
            catch err
                failed = true; fid = err.identifier; msg = err.message;
            end
            wall = toc(t1);
            if failed
                R.n_failed = R.n_failed + 1;
                rows(end+1,:) = local_failed_row(S,nm,id,wall,fid,msg); %#ok<AGROW>
                fprintf('    %s/%s %s: FAILED %s\n',world,key,nm,fid);
                continue;
            end
            if isempty(A.h_hat) || numel(A.h_hat)~=S.Q
                R.n_failed = R.n_failed + 1;
                rows(end+1,:) = local_failed_row(S,nm,id,wall,'OG:LENGTH', ...
                    'the estimate has the wrong length'); %#ok<AGROW>
                continue;
            end
            if ~all(isfinite(A.h_hat(:)))
                R.n_failed = R.n_failed + 1;
                rows(end+1,:) = local_failed_row(S,nm,id,wall,'OG:NONFINITE', ...
                    'a nonfinite estimate'); %#ok<AGROW>
                continue;
            end
            M = og_measure(C,nm,id,A,S);

            assert(numel(M.row)==numel(H.slot),'OG:ROW', ...
                'the measured row has %d columns, expected %d',numel(M.row),numel(H.slot));
            rows(end+1,:) = M.row; %#ok<AGROW>
        end
        assert(size(rows,1)==numel(C.arm_ids),'OG:ROWCOUNT', ...
            'the slot %s has %d rows, expected %d',key,size(rows,1),numel(C.arm_ids));
        % nt6_write_table EXPECTS A 1-BY-M CELL OF ROW CELLS (NOT AN
        % M-BY-N MATRIX): numel(rows) IS THE NUMBER OF ROWS THERE.
        nt6_write_table(fn,H.slot,local_as_rowcells(rows));
        R.rows = [R.rows, local_as_rowcells(rows)]; %#ok<AGROW>
        R.n_rows = R.n_rows + size(rows,1);
        R.n_slots = R.n_slots + 1;
        fprintf('    %s/%s: %d arms (%.1f s so far)\n',world,key, ...
            size(rows,1),toc(t0));
    end
end
R.seconds = toc(t0);
fprintf('  MAIN %s: %d slots, %d failed, %d reused, %.0f s\n', ...
    world,R.n_slots,R.n_failed,R.n_reused,R.seconds);
end
% ------------------------------------------------------------------------
function out = local_as_rowcells(D)
% AN M-BY-N CELL OF CHARS -> A 1-BY-M CELL OF ROW CELLS.
out = cell(1,size(D,1));
for i = 1:size(D,1)
    out{i} = D(i,:);
end
end
% ------------------------------------------------------------------------
function row = local_failed_row(S,arm_name,id,wall,fid,msg)
% THE COLUMN COUNT MUST MATCH og_headers.m's H.slot EXACTLY (45 COLUMNS).
% THE POSITIONS ARE WRITTEN OUT ONE BY ONE SO THE COUNT CAN BE CHECKED:
%   1-7   world, case, snr, budget, algorithm_id, arm, input_sha
%   8-17  the four NMSE columns and the four occupied-cell columns, then
%         the_iters_actual and the_iters_budget
%   18    the_wall_s
%   19-22 the_cost_solver_s, the_n_outer, the_n_inner, the_n_calls
%   23-28 the_status, the_failure_reason, the_failure_id, the h_hat hash,
%         the_stop_reason, the_engine_version
%   29-35 the_tau, the_obs_seed, the_n_paths, the occupied counts, Q, P
%   36-41 the_floor_cont, the outside fraction, the two fractions, the
%         SNR and the signal energy
%   42-45 the four quantisation offsets
row = {S.the_world_id, S.case_id, S.snr, NaN, id, arm_name, S.input_sha, ...
    NaN, NaN, NaN, NaN, NaN, NaN, NaN, NaN, NaN, NaN, wall, NaN, NaN, NaN, NaN, ...
    'failed', ['EXCEPTION ' fid ': ' msg], fid, '', '', '', ...
    S.tau, S.seed_noise, S.n_paths, NaN, NaN, S.Q, S.P, ...
    S.floor_cont, NaN, NaN, NaN, NaN, NaN, NaN, ...
    NaN, NaN, NaN, NaN};
assert(numel(row)==45,'OG:ROW','the failed row has %d columns, expected 45', ...
    numel(row));
end
