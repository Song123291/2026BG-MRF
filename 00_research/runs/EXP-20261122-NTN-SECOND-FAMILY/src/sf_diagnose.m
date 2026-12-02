function [rows_round, row_slot, extra] = sf_diagnose(C, arm_name, arm_id, Ra, S)
%SF_DIAGNOSE -- THE PER-ROUND AND PER-SLOT DIAGNOSTICS OF THE PC BUILDS.
%
% IDENTITY: EXP-20261122-NTN-SECOND-FAMILY
%
% THE DIAGNOSTICS ARE **ANNOTATIONS**: THEY NEVER REPLACE A DELIVERED ROW.
%
% WHAT IS RECORDED
%   * THE PER-ROUND NMSE OF THE POSTERIOR MEAN (THE CLOSED-FORM FULL-GRID
%     NMSE), THE ALPHA FIELD's MEAN AND MAXIMUM, THE MEAN OF eta, THE
%     NORMALISED DATA MISFIT, THE KKT RESIDUAL, THE EXACT MARGINAL
%     EVIDENCE, THE SUPPORT PURITY AND THE NUMBER OF COORDINATE SWEEPS.
%   * THE OCCUPIED-CELL NMSE: THE NMSE RESTRICTED TO THE CANDIDATE CELLS
%     WHERE THE TRUTH IS NOT ZERO.
%   * THE ALPHA FIELD SPLIT INTO THE SUPPORT (INSIDE) AND THE COMPLEMENT
%     (OUTSIDE), AND THE **FIXED THRESHOLD 200** TOUCH RATE (THE FIXED
%     THRESHOLD IS CROSS-ARM COMPARABLE, THE ARM's OWN CEILING IS NOT:
%     FOR THE SCALE-RELATIVE BUILD THE EFFECTIVE RATE IS DATA-DEPENDENT).
%
% THE beta == 0 BUILDS ARE CHECKED STRUCTURALLY HERE:
%   * THE TOTAL NUMBER OF COORDINATE SWEEPS MUST BE ZERO (THE CLOSED-FORM
%     SEPARABLE BRANCH TAKES NONE).
%   * THE DECOUPLING RESIDUAL max|eta(t) - alpha(t-1)| MUST BE **EXACTLY**
%     ZERO, BIT FOR BIT: WITH beta = 0 THE PRIOR FIELD IS eta = alpha.
G = S.G;
o = Ra.o;
cfg = Ra.cfg;
T = numel(o.saved);
h_true = S.H_path_grid(G.hidx);
mask = (h_true ~= 0);
n_occ_in = sum(mask);
% ---- the per-round rows -------------------------------------------------
rows_round = {};
for k = 1:T
    mu = o.saved{k}.mu;
    nm = nt6_score(G,mu,S.H_path_grid);
    rows_round{end+1} = {S.case_id, S.snr, arm_name, arm_id, k, ...
        nm, 10*log10(max(nm,realmin)), o.saved{k}.alpha_mean, o.saved{k}.alpha_max, ...
        o.traj.eta_mean(k), o.traj.res_data(k), o.traj.kkt(k), o.traj.logev(k), ...
        o.traj.support_pr(k), o.traj.mstep_sweeps(k)}; %#ok<AGROW>
end
% ---- the per-slot row ---------------------------------------------------
a_final = o.saved{end}.alpha(:);
if n_occ_in > 0
    a_in = mean(a_final(mask));
    nm_occ = norm(o.h_hat(mask)-h_true(mask))^2/norm(h_true(mask))^2;
else
    a_in = NaN; nm_occ = NaN;
end
if sum(~mask) > 0
    a_out = mean(a_final(~mask));
else
    a_out = NaN;
end
if n_occ_in > 0 && sum(~mask) > 0
    ratio = a_in/max(a_out,realmin);
else
    ratio = NaN;
end
touch200 = mean(a_final >= 200);
row_slot = {S.case_id, S.snr, arm_name, arm_id, ...
    nm_occ, 10*log10(max(nm_occ,realmin)), n_occ_in, ...
    a_in, a_out, ratio, touch200, S.n_occupied, S.energy_coverage};
% ---- the structural checks of the beta == 0 builds -----------------------
extra = struct('max_nmse_diff',0,'is_beta0',false,'total_sweeps',0,'max_eta_residual',0);
% THE FULL-GRID NMSE IS **RE-IMPLEMENTED HERE** (THE FULL GRID IS REBUILT
% FROM THE CANDIDATE INDEX MAP AND THE TRUTH IS READ DIRECTLY) AND COMPARED
% WITH THE INDEPENDENT SCORER nt6_score: THE TWO MUST AGREE TO 1e-12.
HH = zeros(G.N,G.M);
HH(G.hidx) = o.h_hat(:);
HT = S.H_path_grid;
nm_inline = norm(HH(:)-HT(:))^2/norm(HT(:))^2;
nm_scored = nt6_score(G,o.h_hat,S.H_path_grid);
extra.max_nmse_diff = abs(nm_inline-nm_scored);
if isfield(cfg,'beta') && cfg.beta==0
    extra.is_beta0 = true;
    sw = o.traj.mstep_sweeps;
    extra.total_sweeps = sum(sw(isfinite(sw)));
    resid = 0;
    for k = 1:T
        if k==1
            a_prev = ones(G.Q,1);
        else
            a_prev = o.saved{k-1}.alpha(:);
        end
        resid = max(resid, max(abs(o.saved{k}.eta(:)-a_prev)));
    end
    extra.max_eta_residual = resid;
end
end
