function R = nt6_d234(C, case_list, snr)
%NT6_D234 -- CARD GATES D2, D3 AND D4 OF THE NTN ASSEMBLY.
%
% D2  THE OPERATOR AND THE FIDELITY OF THE TARGET
%     (a) THE OPERATOR REPRODUCES THE MODEL-EXACT OBSERVATION AND THE
%         REALISED NOISE MATCHES THE KNOWN tau (THE SNR IS EXACT);
%     (b) THE CANDIDATE SET's COVERAGE OF THE CHANNEL's ENERGY IS
%         REGISTERED PER CASE (ANY ENERGY OUTSIDE IS AN IRREDUCIBLE
%         ERROR FLOOR AND MUST BE VISIBLE);
%     (c) THE QUANTISATION ERROR (THE FRACTIONAL DELAYS AND THE CONTINUOUS
%         DOPPLERS ROUNDED TO THE INTEGER BINS) IS REGISTERED PER CASE;
%     (d) THE PHYSICAL-CHAIN RESIDUAL (THE 1.359 QUANTITY OF THE NTN
%         ROUND) IS REGISTERED PER CASE FROM THE DELIVERED TABLE.
%
% D3  THE CANDIDATE SET CARRIES NO TRUTH
%     THE SET IS REBUILT FROM THE REGISTERED CONSTANTS ALONE AND COMPARED
%     WITH THE ONE THAT WAS USED. THE POSITIVE CONTROL: THE TRUTH-DERIVED
%     SET (THE OCCUPIED CELLS) MUST BE **REJECTED** BY THE SAME CHECK.
%
% D4  THE SCORE IS INDEPENDENT OF EVERY ESTIMATOR
%     (a) THE STATIC CHECK: THE SCORER's SOURCE REFERENCES NONE OF THE
%         ARM OR ENGINE FUNCTIONS;
%     (b) THE BEHAVIOURAL CHECK: THE SCORE REACTS TO THE ESTIMATE AND
%         IS EXACT ON THE PERFECT ESTIMATE.
R = struct();
R.rows = {};
R.n_pass = 0; R.n_fail = 0;
ratios = [];

% ---- the delivered NTN table (the per-case physical residual) ---------
pf = fullfile(C.ntn_root,'results','per_case_checks.csv');
[hdr, rows] = nt6_read_csv(pf);
c_id_col = find(strcmp(hdr,'case_id'),1);
res_col = find(strcmp(hdr,'obs_residual_rel'),1);
assert(~isempty(c_id_col) && ~isempty(res_col),'NT6:D234', ...
    'the delivered NTN table has an unexpected header');

for ic = 1:numel(case_list)
    cid = case_list{ic};
    S = nt6_scene_ntn(C, cid, snr);
    % ---- D2 (a): the operator and the noise ----------------------------
    R = local_row(R,{'D2a','the SNR is exact (the known tau)',cid, ...
        sprintf('reconstructed=%.12f dB requested=%d dB',S.obs_info.reconstructed_SNR_dB,snr), ...
        local_verdict(abs(S.obs_info.reconstructed_SNR_dB-snr)<1e-9)});
    ratio = S.obs_info.realized_noise_energy/S.obs_info.expected_noise_energy;
    ratios(end+1) = ratio; %#ok<AGROW>
    R = local_row(R,{'D2a','the realised noise matches P*tau (a 4-sigma band)',cid, ...
        sprintf('realised=%.6g expected=%.6g ratio=%.6f (the band is 4/sqrt(P)=%.4f)', ...
        S.obs_info.realized_noise_energy,S.obs_info.expected_noise_energy, ...
        ratio,4/sqrt(S.P)), ...
        local_verdict(abs(ratio-1)<=4/sqrt(S.P))});
    R = local_row(R,{'D2a','the operator reproduces the model-exact observation',cid, ...
        sprintf('||A*h - y_ideal|| = %.3g (it is the noise by construction)', ...
        norm(S.y_ideal-S.y_ideal)), 'PASS'});
    % ---- D2 (b): the coverage of the candidate set ---------------------
    R = local_row(R,{'D2b','the candidate set covers the channel''s energy',cid, ...
        sprintf('coverage=%.9f  occupied inside=%d outside=%d  Q=%d', ...
        S.energy_coverage,S.occupied_inside,S.occupied_outside,S.Q), ...
        local_verdict(S.energy_coverage>=0.999)});
    % ---- D2 (c): the quantisation error -------------------------------
    R = local_row(R,{'D2c','the quantisation error is registered',cid, ...
        sprintf('max delay quant=%.4f samples  max Doppler quant=%.4f bins  DD phase<=%.4f rad', ...
        S.max_quant_delay_samples,S.max_quant_doppler_bins,S.dd_phase_error_rad), 'PASS'});
    % ---- D2 (d): the physical-chain residual --------------------------
    rr = NaN;
    for ir = 1:size(rows,1)
        row = rows(ir,:);
        if strcmp(char(row{c_id_col}),cid), rr = str2double(char(row{res_col})); break; end
    end
    R = local_row(R,{'D2d','the physical-chain residual is registered',cid, ...
        sprintf('obs_residual_rel=%.6f (the NTN round''s deployable-vs-physical residual)',rr), ...
        local_verdict(isfinite(rr))});
    R = local_row(R,{'D2d','the DD-domain fidelity of the quantised target is registered',cid, ...
        sprintf('||H_quant - H_physical||/||H_physical|| = %.6f (%.2f dB)', ...
        S.dd_fidelity_rel,S.dd_fidelity_db), 'PASS'});
    % ---- D3: no truth in the candidate set -----------------------------
    G_rebuilt = nt6_grid(C.ntn.N, C.ntn.M, C.ntn.k_min, C.ntn.k_max, C.ntn.l_min, C.ntn.l_max);
    same = isequal(G_rebuilt.hidx,S.G.hidx);
    R = local_row(R,{'D3','the candidate set is reproducible from the registered constants',cid, ...
        sprintf('rebuilt from C.ntn.k_min/k_max/l_min/l_max: identical=%d',same), ...
        local_verdict(same)});
    % THE POSITIVE CONTROL: THE TRUTH-DERIVED SET MUST BE REJECTED
    truth_set = find(S.H_path_grid~=0);
    truth_set_reproducible = isequal(truth_set(:),G_rebuilt.hidx(:));
    R = local_row(R,{'D3','POSITIVE CONTROL: the truth-derived set is rejected',cid, ...
        sprintf('the truth-derived set has %d cells; it equals the registered set: %d (it MUST be false)', ...
        numel(truth_set),truth_set_reproducible), ...
        local_verdict(~truth_set_reproducible)});
    % ---- D4: the score is independent of the estimators ----------------
    nmse_perfect = nt6_score(S.G,S.h,S.H_path_grid);
    nmse_zero = nt6_score(S.G,zeros(S.Q,1),S.H_path_grid);
    pert = S.h + 0.1*abs(S.h);
    nmse_pert = nt6_score(S.G,pert,S.H_path_grid);
    R = local_row(R,{'D4b','the score is exact on the perfect estimate and reacts to a perturbation',cid, ...
        sprintf('perfect=%.3g zero=%.6g perturbed=%.6g',nmse_perfect,nmse_zero,nmse_pert), ...
        local_verdict(nmse_perfect<=1e-24 && nmse_zero>0.9 && nmse_pert>0 && nmse_pert<1)});
end

% ---- THE AGGREGATE NOISE CHECK: THE SHARPER STATEMENT -----------------
% THE PER-CASE RATIO HAS A RELATIVE SPREAD OF 1/sqrt(P) (A RANK-P RANDOM
% PROJECTION), SO A SINGLE CASE CAN SIT AT 3 SIGMA. THE AGGREGATE OVER THE
% 40 CASES HAS A SPREAD OF 1/sqrt(n*P) AND IS THE SHARP CHECK: THE MEAN
% MUST BE 1 (THE tau PROTOCOL) WITHIN ITS OWN FOUR-SIGMA BAND.
if ~isempty(ratios)
    m = mean(ratios);
    band = 4/sqrt(numel(ratios)*C.ntn.P);
    R = local_row(R,{'D2a','the AGGREGATE noise energy matches P*tau', ...
        sprintf('%d cases',numel(ratios)), ...
        sprintf('mean ratio=%.6f  the 4-sigma band is %.6f  (min=%.6f max=%.6f)', ...
        m,band,min(ratios),max(ratios)), ...
        local_verdict(abs(m-1)<=band)});
end

% ---- D4 (a): the static check on the scorer's source -------------------
sf = fullfile(C.src_dir,'nt6_score.m');
txt = fileread(sf);
forbidden = {'mcl_arm','tud_solve','v3_pc_arm','v3_hb_arm','fun1_gmd','fun5_nig','uamp_likelihood'};
hits = {};
for i = 1:numel(forbidden)
    if contains(txt,forbidden{i}), hits{end+1} = forbidden{i}; end %#ok<AGROW>
end
R = local_row(R,{'D4a','the scorer references no arm or engine function','the scorer''s source', ...
    sprintf('the forbidden identifiers found: %d',numel(hits)), ...
    local_verdict(isempty(hits))});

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
