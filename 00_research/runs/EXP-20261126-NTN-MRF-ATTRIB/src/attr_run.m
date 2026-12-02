function R = attr_run(C, case_list, snr_list, resumable)
%ATTR_RUN -- THE SEVEN-ARM ATTRIBUTION TABLE.
%
% IDENTITY: EXP-20261126-NTN-MRF-ATTRIB
%
% THE GRID: |cases| x |SNR| x 7 ARMS. EVERY SLOT IS RE-FITTED.
%
% THE OBSERVATION OF A (CASE, SNR) IS BUILT **ONCE** AND THE SIX
% UNPERMUTED ARMS OF THAT SLOT SEE **THE SAME** {A, y, tau} (THE INPUT HASH
% IN THE ROW PROVES IT). THE SEVENTH ARM (MCL_permuted) SEES THE PERMUTED
% OBSERVATION AND IS SCORED AGAINST THE PERMUTED TRUTH: THE PERMUTATION IS
% A FIXED, REGISTERED ONE, SO ITS PRIOR's SPATIAL ADJACENCY NO LONGER
% MATCHES THE DATA WHILE THE TARGET's ENERGY AND THE NOISE ARE UNCHANGED.
% THE TRUTH IS NEVER REACHABLE FROM AN ARM.
%
% **THE DELIVERED PER-CASE TABLE KEEPS THE FROZEN 30-COLUMN SCHEMA** OF THE
% SIX-ARM ROUNDS (nt6_write_case), SO THE ROWS ARE DIRECTLY COMPARABLE WITH
% THE DELIVERED TABLES OF THOSE ROUNDS. THE NEW DIAGNOSTICS GO TO THEIR OWN
% TABLES: results/diag_slot/<key>.csv (PER ARM) AND results/structure/<case>.csv
% (PER CASE: THE ADJACENCY STATISTIC OF THE TARGET).
%
% THE INCREMENTAL SAVE: THE SEVEN ROWS OF A (CASE, SNR) ARE WRITTEN TO
% results/case/<key>.csv IMMEDIATELY AFTER THE SLOT IS DONE. THE FILE IS
% THE CHECKPOINT: A SLOT WHOSE FILE IS PRESENT AND WHOSE KEYS MATCH (THE
% CASE, THE SNR, THE INPUT HASHES, THE BUDGET, THE SEVEN ARM IDS) IS **NOT**
% RE-RUN; A FILE WHOSE KEYS DO NOT MATCH IS RE-COMPUTED (NEVER SILENTLY
% REUSED).
%
% A FAILURE IS A ROW, NOT A HOLE: AN EXCEPTION, A NON-FINITE ESTIMATE, A
% SHORT BUDGET OR A NUMERICAL GUARD ALL BECOME ROWS WITH A STATUS AND A
% REASON. NOTHING IS DROPPED.
if nargin<4 || isempty(resumable), resumable = true; end
R = struct();
R.n_slots = 0; R.n_failed = 0; R.n_reused = 0; R.seconds = 0;
R.n_rows_fitted = 0;
R.n_slots_reused = 0;   % **IT MUST BE INITIALISED**: THE RESUME BRANCH
                         % INCREMENTS IT, AND WITHOUT THIS THE **FIRST** RESUME
                         % AFTER A PAUSE DIES WITH AN INDEX ERROR.
case_dir = fullfile(C.res_dir,'case');
diag_dir = fullfile(C.res_dir,'diag_slot');
stru_dir = fullfile(C.res_dir,'structure');
if ~exist(case_dir,'dir'), mkdir(case_dir); end
if ~exist(diag_dir,'dir'), mkdir(diag_dir); end
if ~exist(stru_dir,'dir'), mkdir(stru_dir); end
% THE PERMUTATION (FIXED, REGISTERED, THE SAME FOR EVERY CASE AND SNR).
rng(C.perm_seed,'twister');
C.perm = randperm(C.ntn.Q);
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
        % ---- the PERMUTED PROBLEM (THE NEGATIVE CONTROL) --------------
        Ap = S.A(:,C.perm);
        hp = S.h(C.perm);
        Hp = S.H_path_grid; Hp(S.G.hidx) = hp;
        obs_p = struct('A',Ap,'y',S.y,'tau',S.tau);
        input_sha_p = nt6_sha_num(sprintf('%s|%s|%.17g|%d', ...
            nt6_sha_num(Ap),nt6_sha_num(S.y),S.tau,snr));
        % ---- the ADJACENCY STATISTIC OF THE TARGET (ONCE PER CASE) ----
        [n_adj, n_edges] = attr_adjacent(S);
        exp_adj = n_edges * (S.n_occupied/S.Q)^2;
        if is == 1
            attr_write_csv(fullfile(stru_dir,[cid '.csv']), ...
                {'the_case_id','the_n_paths','the_n_occupied','the_Q','the_P', ...
                 'the_n_edges','the_adjacent_occupied_pairs', ...
                 'the_expected_adjacent_pairs_random','the_energy_coverage'}, ...
                {{cid, S.n_paths, S.n_occupied, S.Q, S.P, n_edges, n_adj, ...
                 exp_adj, S.energy_coverage}});
        end
        % ---- the CHECKPOINT ----------------------------------------------
        if resumable && exist(fn,'file')==2 && attr_slot_valid(fn,cid,snr,input_sha,input_sha_p,C)
            R.n_reused = R.n_reused + numel(C.arm_ids);
            R.n_slots_reused = R.n_slots_reused + 1;
            fprintf('    %s: reused\n',key);
            continue;
        end
        obs = struct('A',S.A,'y',S.y,'tau',S.tau);
        rows = {};
        drows = {};
        for ia = 1:numel(C.arm_ids)
            id = C.arm_ids{ia};
            arm = C.arm_names{ia};
            is_perm = strcmp(id,'MCL_CLOSED_LOOP_V1_PERM');
            if is_perm
                o_use = obs_p; H_use = Hp; sha_use = input_sha_p;
            else
                o_use = obs; H_use = S.H_path_grid; sha_use = input_sha;
            end
            t1 = tic;
            failed = false; fid = ''; msg = ''; reason = '';
            try
                Ra = attr_arms(C,S.G,o_use,id);
            catch err
                failed = true; fid = err.identifier; msg = err.message;
                Ra = struct();
            end
            wall = toc(t1);
            nmse = NaN; nmse_db = NaN; iters = NaN; hsha = ''; st = 'ok';
            th = [NaN NaN NaN]; pmean = NaN; pactive = NaN; pm_post = NaN;
            nbpnc = NaN;
            if failed
                st = 'failed'; reason = ['EXCEPTION ' fid ': ' msg];
            else
                if isempty(Ra.h_hat) || numel(Ra.h_hat)~=S.Q
                    failed = true; st = 'failed'; reason = 'the estimate has the wrong length';
                elseif ~all(isfinite(Ra.h_hat(:)))
                    failed = true; st = 'failed'; reason = 'a nonfinite estimate';
                else
                    nmse = nt6_score(S.G,Ra.h_hat,H_use);
                    nmse_db = 10*log10(max(nmse,realmin));
                    hsha = nt6_sha_num(Ra.h_hat);
                    iters = Ra.iters;
                    if isfield(Ra,'status') && ~strcmp(Ra.status,'ok'), st = Ra.status; end
                    if isempty(reason) && isfield(Ra,'stop_reason'), reason = Ra.stop_reason; end
                    if isfield(Ra,'theta') && numel(Ra.theta)==3
                        th = reshape(Ra.theta,1,3);
                    end
                    [pmean, pactive] = attr_prior_marginal(C,S,id);
                    if isfield(Ra,'rho') && ~isempty(Ra.rho)
                        pm_post = mean(Ra.rho(:));
                    end
                    if isfield(Ra,'n_bp_not_conv'), nbpnc = Ra.n_bp_not_conv; end
                end
            end
            if strcmp(st,'failed'), R.n_failed = R.n_failed + 1; end
            rows(end+1,:) = {cid, snr, C.T_budget, id, arm, sha_use, ...
                nmse, nmse_db, iters, C.T_budget, wall, ...
                local_get(Ra,'cost_prep_s',NaN), local_get(Ra,'cost_solver_s',NaN), ...
                local_get(Ra,'n_outer',NaN), local_get(Ra,'n_inner',NaN), ...
                local_get(Ra,'n_calls',NaN), st, reason, fid, hsha, ...
                local_get(Ra,'stop_reason',''), local_get(Ra,'engine_version',''), ...
                S.tau, S.seed_noise, S.n_paths, S.n_occupied, S.Q, S.P}; %#ok<AGROW>
            drows{end+1} = {cid, snr, id, arm, pmean, pactive, th(1), th(2), ...
                th(3), pm_post, nbpnc, n_adj, exp_adj, S.n_occupied}; %#ok<AGROW>
            R.n_rows_fitted = R.n_rows_fitted + 1;
        end
        assert(size(rows,1)==numel(C.arm_ids),'ATTR:ROWCOUNT', ...
            'the slot %s has %d rows, expected %d',key,size(rows,1),numel(C.arm_ids));
        nt6_write_case(fn,rows);
        attr_write_csv(fullfile(diag_dir,[key '.csv']), ...
            {'the_case_id','the_snr_dB','the_algorithm_id','the_arm', ...
             'the_prior_marginal_mean','the_prior_active_cells', ...
             'the_theta_eta_final','the_theta_beta_nu_final', ...
             'the_theta_beta_delay_final','the_post_marginal_mean', ...
             'the_n_bp_not_converged','the_adjacent_occupied_pairs', ...
             'the_expected_adjacent_pairs_random','the_n_occupied'}, drows);
        R.n_slots = R.n_slots + 1;
        fprintf('    %s: %d arms (%.1f s so far)\n',key,size(rows,1),toc(t0));
    end
end
R.seconds = toc(t0);
fprintf('  MAIN: %d slots fitted, %d failed, %d reused, %.0f s\n', ...
    R.n_slots,R.n_failed,R.n_reused,R.seconds);
end
% ------------------------------------------------------------------------
function [n_adj, n_edges] = attr_adjacent(S)
% THE NUMBER OF CANDIDATE-GRAPH EDGES WHOSE BOTH ENDS ARE OCCUPIED.
% THE ADJACENCY IS THE **CANDIDATE GRAPH's** (THE k/l NEIGHBOURS), NOT THE
% FULL DD GRID's: THE CANDIDATE k AXIS IS LINEAR IN k WHILE THE FULL GRID's
% ROWS ARE mod(k,N) (SO THE FULL GRID's ROW NEIGHBOURS ARE NOT THE CANDIDATE
% GRAPH's DOPPLER NEIGHBOURS).
G = S.G;
v = S.h;                        % THE TRUTH ON THE CANDIDATE CELLS
occ = v(:) ~= 0;
n_edges = G.n_doppler + G.n_delay;
n_adj = 0;
E = [G.doppler_edges; G.delay_edges];
for i = 1:size(E,1)
    if occ(E(i,1)) && occ(E(i,2)), n_adj = n_adj + 1; end
end
end
% ------------------------------------------------------------------------
function [pmean, pactive] = attr_prior_marginal(C,S,id)
% THE ARM's PRIOR NODE MARGINAL (THE FIELD THE PRIOR IMPOSES, BEFORE ANY
% DATA). THE tud ARMS USE A FIXED FIELD OR THE MATCHED ONE; THE MCL ARMS
% START FROM theta = (eta_init, beta_init, beta_init) AND THEIR PRIOR's
% MARGINAL IS THE ZERO-EVIDENCE BP MARGINAL OF THAT PRIOR.
switch id
    case 'UAMP_BG_EMV'
        p = repmat(1/(1+exp(2*0.4)), S.Q, 1);   % sigmoid(-2*eta)
    case 'UAMP_BG_MATCHED_EMV'
        Ct = tud_config(); Ct.Q = S.Q;
        p = tud_prior_marginal(Ct,S.G);
    case 'UAMP_MRF_EMV'
        Ct = tud_config(); Ct.Q = S.Q;
        p = tud_prior_marginal(Ct,S.G);
    otherwise
        % THE MCL FAMILY: THE PRIOR MARGINAL AT THE INITIAL PARAMETERS.
        % beta == 0 (THE TWO COUPLING-OFF ARMS) LEAVES THE UNARY FIELD ALONE;
        % beta == 0.3 (THE PRODUCTION ARM) LOWERS IT (THE EDGE FEEDBACK).
        if any(strcmp(id,{'MCL_NOCPL_LEARN','MCL_NOCPL_FIXED'}))
            Cf = fa_config();
            p = repmat(1/(1+exp(2*Cf.learn_spec.eta_init)), S.Q, 1);
        else
            Ct = tud_config(); Ct.Q = S.Q;
            p = tud_prior_marginal(Ct,S.G);
        end
end
pmean = mean(p(:));
pactive = sum(p(:) > 0.5);
end
% ------------------------------------------------------------------------
function ok = attr_slot_valid(fn, cid, snr, input_sha, input_sha_p, C)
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
    if str2double(rows{i,q_col})~=C.ntn.Q, ok = false; return; end
    if str2double(rows{i,p_col})~=C.ntn.P, ok = false; return; end
    this_sha = rows{i,h_col};
    want = input_sha;
    if strcmp(rows{i,i_col},'MCL_CLOSED_LOOP_V1_PERM'), want = input_sha_p; end
    if ~strcmp(this_sha,want), ok = false; return; end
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
function attr_write_csv(fn, hdr, rows)
% A QUOTE-AWARE CSV WRITER (THE FREE-TEXT FIELDS CARRY NO COMMA).
if isempty(rows)
    fid = fopen(fn,'w','n','UTF-8');
    assert(fid>0,'ATTR:WRITE','cannot write %s',fn);
    cleanup = onCleanup(@() fclose(fid));
    fprintf(fid,'%s\n',strjoin(hdr,','));
    return;
end
fid = fopen(fn,'w','n','UTF-8');
assert(fid>0,'ATTR:WRITE','cannot write %s',fn);
cleanup = onCleanup(@() fclose(fid));
fprintf(fid,'%s\n',strjoin(hdr,','));
for i = 1:numel(rows)
    cells = cell(1,numel(hdr));
    for j = 1:numel(hdr)
        cells{j} = local_str(rows{i}{j});   % THE BRACE FORM: THE ROWS ARE CELL-OF-CELLS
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
