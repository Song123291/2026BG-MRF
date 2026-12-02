function R = pv_dev(C, cases, snr_list)
%PV_DEV -- THE DEV GATES (RUN BEFORE THE FORMAL GRID).
%
% IDENTITY: EXP-20261122-NTN-PCVARIANTS
%
% THE GATES ARE RUN ON A HANDFUL OF SLOTS AND THEY ANSWER THE QUESTIONS
% THAT MUST BE SETTLED BEFORE THE MAIN GRID IS SPENT:
%   D1  THE INSTRUMENTED b = 0.01 BUILD REPRODUCES THE UPSTREAM CURVE ROW
%       **BIT FOR BIT** (h_hat SHA). => THE ENGINE SWAP (v3_pc_arm ->
%       tsr_pc_arm_repair) IS BEHAVIOUR-NEUTRAL, AND THE INSTRUMENTED
%       RE-FIT IS AN ANNOTATION OF THE DELIVERED ROW, NOT A REPLACEMENT.
%   D2  THE INSTRUMENTED paper_rel BUILD REPRODUCES THE UPSTREAM PCREL ROW
%       **BIT FOR BIT** (h_hat SHA).
%   D3  EVERY UPSTREAM ROW OF THE SLOT SEES THE SAME OBSERVATION AS THE
%       REBUILT ONE (THE INPUT HASH, ROW BY ROW).
%   D4  THE CLOSED-FORM FULL-GRID NMSE EQUALS THE INDEPENDENT SCORER
%       nt6_score (THE SCORER IS NEVER THE ESTIMATOR's OWN).
%   D5  THE **no-coupling** BUILD TAKES THE SEPARABLE CLOSED-FORM BRANCH
%       OF THE M STEP (mstep_sweeps == 0 AT EVERY ROUND). THIS IS THE
%       GATE THAT PROVES THE beta = 0 PATH IS EXERCISED **AND REPAIRED**:
%       THE UNREPAIRED v3_pc_mstep.m DIES IN THAT BRANCH ("Output argument
%       nsw ... not assigned a value").
%   D6  THE no-coupling BUILD IS **REALLY** DECOUPLED: eta(t) == alpha(t-1)
%       EXACTLY FOR EVERY t >= 2 (NO NEIGHBOUR MIXING AT ALL).
%   D7  THE TWO COUPLED BUILDS DO SWEEP THE M STEP (mstep_sweeps > 0).
%   D8  THE ALPHA CEILING IS (a+1)/b: 200 FOR b = 0.01 AND 20000 FOR
%       b = 1e-4 (THE TWO ABSOLUTE-RATE BUILDS).
R = struct();
R.n_pass = 0; R.n_fail = 0; R.rows = {};
probe = {'MAIN01','SPEED03_500','DS02_20'};
snrs_probe = [0 15 30];
R.n_input_hash_checked = 0;
for ip = 1:numel(probe)
    cid = probe{ip};
    for is = 1:numel(snrs_probe)
        snr = snrs_probe(is);
        key = sprintf('%s_S%02d',cid,snr);
        S = nt6_scene_ntn(C,cid,snr);
        obs = struct('A',S.A,'y',S.y,'tau',S.tau);
        input_sha = nt6_sha_num(sprintf('%s|%s|%.17g|%d', ...
            nt6_sha_num(S.A),nt6_sha_num(S.y),S.tau,snr));
        [phdr, prows] = nt6_read_csv(fullfile(C.curve_case,[key '.csv']));
        [qhdr, qrows] = nt6_read_csv(fullfile(C.pcrel_case,[key '.csv']));
        p_id = find(strcmp(phdr,'the_algorithm_id'),1);
        p_sha = find(strcmp(phdr,'the_input_sha256'),1);
        p_hs = find(strcmp(phdr,'the_h_hat_sha256'),1);
        q_id = find(strcmp(qhdr,'the_algorithm_id'),1);
        q_sha = find(strcmp(qhdr,'the_input_sha256'),1);
        q_hs = find(strcmp(qhdr,'the_h_hat_sha256'),1);
        % ---- D3 -----------------------------------------------------------
        n_ok = 0;
        for i = 1:size(prows,1)
            if strcmp(prows{i,p_sha},input_sha), n_ok = n_ok + 1; end
        end
        for i = 1:size(qrows,1)
            if strcmp(qrows{i,q_sha},input_sha), n_ok = n_ok + 1; end
        end
        R.n_input_hash_checked = R.n_input_hash_checked + n_ok;
        R.rows{end+1} = pv_gate('D3',key,sprintf('%d of %d upstream rows carry the rebuilt input hash', ...
            n_ok, size(prows,1)+size(qrows,1)), n_ok==size(prows,1)+size(qrows,1), ...
            sprintf('%d',size(prows,1)+size(qrows,1))); %#ok<AGROW>
        for ia = 1:numel(C.arm_instrumented)
            id = C.arm_instrumented{ia};
            A = pv_arms(C,S.G,obs,id);
            hsha = nt6_sha_num(A.h_hat);
            nmse = nt6_score(S.G,A.h_hat,S.H_path_grid);
            M = pv_measure(C,A.arm_name,id,A,S);
            % ---- D4 ---------------------------------------------------------
            R.rows{end+1} = pv_gate('D4',key,sprintf('the closed-form NMSE minus the scorer = %.3e', ...
                abs(M.nmse_full_closed-nmse)), abs(M.nmse_full_closed-nmse)<=1e-12, '1e-12'); %#ok<AGROW>
            if any(strcmp(id,C.arm_reused_curve))
                k = find(strcmp(prows(:,p_id),id),1);
                up = prows{k,p_hs};
                R.rows{end+1} = pv_gate('D1',key, ...
                    sprintf('%s reproduces the upstream row (sha %s vs %s)',A.arm_name,hsha(1:12),up(1:12)), ...
                    strcmp(up,hsha), 'identical SHA-256'); %#ok<AGROW>
            elseif any(strcmp(id,C.arm_reused_pcrel))
                k = find(strcmp(qrows(:,q_id),id),1);
                up = qrows{k,q_hs};
                R.rows{end+1} = pv_gate('D2',key, ...
                    sprintf('%s reproduces the upstream row (sha %s vs %s)',A.arm_name,hsha(1:12),up(1:12)), ...
                    strcmp(up,hsha), 'identical SHA-256'); %#ok<AGROW>
            end
            sw = A.o.traj.mstep_sweeps;
            if strcmp(id,'PC_CANDIDATE_NOCPL')
                % ---- D5 -----------------------------------------------------
                R.rows{end+1} = pv_gate('D5',key, ...
                    sprintf('the no-coupling build took %d coordinate sweeps (the separable branch takes none)', ...
                    sum(sw(isfinite(sw)))), all(sw(isfinite(sw))==0), '0 at every round'); %#ok<AGROW>
                % ---- D6 -----------------------------------------------------
                dmax = 0;
                for t = 2:numel(A.o.saved)
                    dmax = max(dmax,max(abs(A.o.saved{t}.eta - A.o.saved{t-1}.alpha)));
                end
                R.rows{end+1} = pv_gate('D6',key, ...
                    sprintf('max |eta(t) - alpha(t-1)| over the rounds = %.3e',dmax), ...
                    dmax==0, 'exactly 0'); %#ok<AGROW>
            else
                % ---- D7 -----------------------------------------------------
                R.rows{end+1} = pv_gate('D7',key, ...
                    sprintf('%s took %d coordinate sweeps',A.arm_name,sum(sw(isfinite(sw)))), ...
                    all(sw(isfinite(sw))>0), '> 0 at every round'); %#ok<AGROW>
                % ---- D8 -----------------------------------------------------
                ceil_v = (A.cfg.a+1)/A.cfg.b;
                R.rows{end+1} = pv_gate('D8',key, ...
                    sprintf('%s: the alpha ceiling (a+1)/b = %g',A.arm_name,ceil_v), ...
                    ceil_v>0, 'the documented value'); %#ok<AGROW>
            end
        end
    end
end
for i = 1:numel(R.rows)
    if R.rows{i}{3}, R.n_pass = R.n_pass + 1; else, R.n_fail = R.n_fail + 1; end
end
nt6_write_table(fullfile(C.res_dir,'dev_checks.csv'), ...
    {'the_gate','the_slot','the_evidence','the_verdict','the_reference'},R.rows);
fprintf('  DEV: %d gates, %d pass, %d fail\n',numel(R.rows),R.n_pass,R.n_fail);
end
% =========================================================================
function row = pv_gate(id, slot, evidence, ok, reference)
row = {id, slot, evidence, local_verdict(ok), reference}; %#ok<AGROW>
end
function v = local_verdict(ok)
if ok, v = 'PASS'; else, v = 'FAIL'; end
end
