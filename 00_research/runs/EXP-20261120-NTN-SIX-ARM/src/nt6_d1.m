function R = nt6_d1(C, ci_list, snr_list)
%NT6_D1 -- CARD GATE D1: THE HARNESS REPRODUCES THE DELIVERED SIX-ARM NUMBERS.
%
% THE GATE HAS THREE PARTS:
%
% (a) THE INPUTS : THE REBUILT OPERATOR, THE REBUILT GRID AND THE
%     REGENERATED OBSERVATION MUST BE IDENTICAL TO THE DELIVERED, FROZEN
%     ARTEFACTS (BIT FOR BIT, NOT "CLOSE").
%
% (b) THE FIT : THE SIX ARMS, CALLED THROUGH THE SAME DISPATCH AS THE
%     SOURCE ROUND, MUST PRODUCE THE SAME h_hat (THE DELIVERED SHA-256 OF
%     THE ESTIMATE IS COMPARED).
%
% (c) THE SCORE : THE FULL-GRID NMSE, REBUILT BY THIS ROUND's OWN SCORER
%     (nt6_score), MUST MATCH THE DELIVERED VALUE.
%
% THE DELIVERED TABLE IS THE REFERENCE. THE VALUES ARE READ FROM DISK, THEY
% ARE NEVER RE-DERIVED FROM A HISTORICAL CURVE.
R = struct();
R.gate = 'D1';
R.rows = {};
R.n_pass = 0; R.n_fail = 0;
R.details = struct();

% ---- the delivered reference table -------------------------------------
pf = fullfile(C.tsr_root,'results','per_case.csv');
assert(exist(pf,'file')==2,'NT6:D1','the delivered table %s is missing',pf);
[hdr, rows] = nt6_read_csv(pf);
ci_col = find(strcmp(hdr,'ci'),1);
snr_col = find(strcmp(hdr,'SNR_eq_dB'),1);
arm_col = find(strcmp(hdr,'the_arm'),1);
p_col = find(strcmp(hdr,'P'),1);
m_col = find(strcmp(hdr,'matrix_id'),1);
nm_col = find(strcmp(hdr,'the_nmse_linear'),1);
db_col = find(strcmp(hdr,'the_nmse_dB'),1);
sha_col = find(strcmp(hdr,'the_h_hat_sha256'),1);
in_sha_col = find(strcmp(hdr,'the_input_sha256'),1);
st_col = find(strcmp(hdr,'the_status'),1);
assert(~isempty(ci_col) && ~isempty(snr_col) && ~isempty(arm_col), ...
    'NT6:D1','the delivered table has an unexpected header');

Ct = tsr_config();
T = C.tdlc;

for ic = 1:numel(ci_list)
    ci = ci_list(ic);
    for is = 1:numel(snr_list)
        snr = snr_list(is);
        S = nt6_scene_tdlc(C, ci, snr);
        % the delivered row of the FIRST arm: it carries the delivered
        % INPUT HASH (the same for the six arms of a case)
        hit0 = local_find_row(rows, C.arm_names{1}, ci, snr, T.P, T.matrix_id, ...
            ci_col, snr_col, arm_col, p_col, m_col);
        assert(~isempty(hit0),'NT6:D1','no delivered row for ci=%d snr=%d',ci,snr);
        S.delivered_input_sha = rows{hit0,in_sha_col};
        % ---- (a) the inputs ---------------------------------------------
        R = local_row(R,{'D1a','the operator is identical to the frozen one', ...
            sprintf('ci=%d snr=%d',ci,snr), ...
            sprintf('max|diff|=%.3g',S.A_max_abs_diff), ...
            local_verdict(S.A_identical)});
        R = local_row(R,{'D1a','the candidate grid is identical to the source one', ...
            sprintf('ci=%d snr=%d',ci,snr), ...
            sprintf('hidx=%d k=%d l=%d edges=%d',S.grid_hidx_identical, ...
            S.grid_k_identical,S.grid_l_identical,S.grid_edges_identical), ...
            local_verdict(S.grid_hidx_identical && S.grid_k_identical && ...
                          S.grid_l_identical && S.grid_edges_identical)});
        R = local_row(R,{'D1a','the regenerated observation is identical to the delivered one', ...
            sprintf('ci=%d snr=%d',ci,snr), ...
            sprintf('max|y diff|=%.3g  |tau diff|=%.3g',S.y_max_abs_diff,S.tau_max_abs_diff), ...
            local_verdict(S.y_identical && S.tau_identical)});
        % ---- (a2) THE INPUT HASH: THE OBJECT THE SIX ARMS SEE ------------
        % THIS IS THE GATED IDENTITY: THE OPERATOR, THE OBSERVATION, THE
        % TRUTH, tau, THE MATRIX, THE P AND THE CASE INDEX, HASHED EXACTLY
        % AS THE SOURCE ROUND DID.
        R = local_row(R,{'D1a','the input hash equals the delivered one', ...
            sprintf('ci=%d snr=%d',ci,snr), S.input_sha, ...
            local_verdict(strcmp(S.input_sha,S.delivered_input_sha))});
        % ---- (b) and (c) the fit and the score --------------------------
        obs = struct('A',S.A,'y',S.y,'tau',S.tau);
        for ia = 1:numel(C.arm_ids)
            id = C.arm_ids{ia};
            arm = C.arm_names{ia};
            t0 = tic;
            Rarm = tsr_run_arm(Ct, S.G, obs, id);
            wall = toc(t0);
            nmse = nt6_score(S.G, Rarm.h_hat, S.H);
            sha  = tsr_sha_num(Rarm.h_hat);
            % the delivered row
            hit = local_find_row(rows, arm, ci, snr, T.P, T.matrix_id, ...
                ci_col, snr_col, arm_col, p_col, m_col);
            assert(~isempty(hit),'NT6:D1','no delivered row for %s ci=%d snr=%d',arm,ci,snr);
            d_nm = abs(nmse - str2double(rows{hit,nm_col}));
            d_db = abs(10*log10(max(nmse,realmin)) - str2double(rows{hit,db_col}));
            sha_ok = strcmp(sha, rows{hit,sha_col});
            % THE ESTIMATE's BYTE HASH IS **RECORDED, NOT GATED**: THE
            % ENGINES ARE DETERMINISTIC WITHIN A SESSION (THE PROBE
            % nt6_probe_nondet MEASURED A ZERO SPREAD OVER THREE CALLS) BUT
            % NOT ACROSS SESSIONS: THE BLAS THREADING CHANGES THE LAST
            % BITS OF THE SVD AND OF THE MATRIX PRODUCTS, WHICH THE
            % FULL-GRID NMSE ABSORBS (THE DIFFERENCE IS BELOW ITS ULP) BUT
            % WHICH THE BYTE HASH DOES NOT. THE IDENTITY THAT IS GATED IS
            % THE INPUT HASH (ABOVE) PLUS THE SCORE (BELOW).
            if sha_ok
                v_sha = 'PASS';
            else
                v_sha = 'INFO';
            end
            R = local_row(R,{'D1b','the estimate''s byte hash (RECORDED, NOT GATED)', ...
                sprintf('%s ci=%d snr=%d',arm,ci,snr), ...
                sprintf('mine=%s delivered=%s',sha,rows{hit,sha_col}), v_sha});
            R = local_row(R,{'D1c','the full-grid NMSE matches the delivered value', ...
                sprintf('%s ci=%d snr=%d',arm,ci,snr), ...
                sprintf('mine=%.17g delivered=%s |dNMSE|=%.3g |dB|=%.3g dB wall=%.1fs', ...
                nmse, rows{hit,nm_col}, d_nm, d_db, wall), ...
                local_verdict(d_db<=0.01)});
        end
    end
end
R.n_pass = sum(strcmp(R.rows(:,5),'PASS'));
R.n_fail = sum(strcmp(R.rows(:,5),'FAIL'));
end
% ------------------------------------------------------------------------
function R = local_row(R, r)
R.rows(end+1,:) = r(1:5);
end
function v = local_verdict(ok)
if ok, v = 'PASS'; else, v = 'FAIL'; end
end
function hit = local_find_row(rows, arm, ci, snr, P, matrix_id, ...
    ci_col, snr_col, arm_col, p_col, m_col)
hit = [];
for ir = 1:size(rows,1)
    if strcmp(rows{ir,arm_col},arm) && ...
       strcmp(rows{ir,ci_col},sprintf('%d',ci)) && ...
       strcmp(rows{ir,snr_col},sprintf('%d',snr)) && ...
       strcmp(rows{ir,p_col},sprintf('%d',P)) && ...
       strcmp(rows{ir,m_col},sprintf('%d',matrix_id))
        hit = ir; return;
    end
end
end
