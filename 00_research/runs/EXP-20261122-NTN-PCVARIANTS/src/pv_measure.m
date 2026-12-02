function R = pv_measure(C, arm_name, arm_id, A, S)
%PV_MEASURE -- THE PER-ROUND AND PER-SLOT DIAGNOSTICS OF ONE PC BUILD.
%
% IDENTITY: EXP-20261122-NTN-PCVARIANTS
%
% A IS THE OUTPUT OF pv_arms (IT CARRIES THE RAW ENGINE OUTPUT o AND
% THE EFFECTIVE CONFIG cfg).
%
% THE MEASUREMENTS ARE **THE FAIRNESS-AUDIT ROUND's DEFINITIONS** (EXP-
% 20261121-NTN-FAIRNESS-AUDIT/src/fa_run.m), SO THE NUMBERS ARE
% COMPARABLE WITH THE REGISTERED CLAIM CLM-NTN-008:
%   - the ALPHA AND THE EFFECTIVE-PRECISION STATISTICS ARE SPLIT BY THE
%     TRUE SUPPORT (THE OCCUPIED CANDIDATE CELLS): **DIAGNOSTICS ONLY**,
%     THE TRUTH NEVER ENTERS AN ESTIMATOR;
%   - the ALPHA CEILING IS (a+1)/b_eff, i.e. **THE RATE THAT WAS ACTUALLY
%     USED IN THAT ROUND** (FOR THE SCALE-RELATIVE BUILD b_eff MOVES);
%   - a cell IS "AT THE CEILING" WHEN alpha >= 0.999 * ceiling;
%   - the NUMBER OF ESTIMATED ACTIVE CELLS AT THREE DOCUMENTED THRESHOLDS.
%
% TWO NMSE VIEWS ARE PRODUCED PER ROUND:
%   - the FULL-GRID NMSE (the delivered metric), in closed form;
%   - the OCCUPIED-CELL NMSE (the error on the true occupied cells only),
%     plus the K99 VIEW (the cells carrying 99 % of the candidate-grid
%     truth energy).
%
% THE TRUTH IS SPARSE ON THE CANDIDATE GRID, SO THE FULL-GRID NMSE OF A
% CANDIDATE-GRID ESTIMATE HAS THE CLOSED FORM
%     (||mu - Hc||^2 + E_out) / E_tot.
G = S.G;
o = A.o;
cfg = A.cfg;
Hc = S.H_path_grid(G.hidx);                  % the truth ON the candidate cells
E_tot = sum(abs(S.H_path_grid(:)).^2);
tmp = zeros(size(S.H_path_grid));
tmp(G.hidx) = Hc;
E_out = sum(abs(S.H_path_grid(:)-tmp(:)).^2);
sup = find(Hc ~= 0);                        % the occupied candidate cells
nsup = numel(sup);
E_sup = sum(abs(Hc(sup)).^2);
% THE K99 SET: THE SMALLEST PREFIX (BY ENERGY) THAT CARRIES 99 % OF THE
% CANDIDATE-GRID TRUTH ENERGY.
[~,ord] = sort(abs(Hc).^2,'descend');
cum = cumsum(abs(Hc(ord)).^2);
tot = cum(end);
k99 = find(cum >= 0.99*tot, 1);
occ99 = ord(1:k99);
E_99 = sum(abs(Hc(occ99)).^2);

% THE RATE THAT WAS ACTUALLY USED IN EACH ROUND (b_eff).
%   ROUND 1: b_eff = b (eh2_prev IS EMPTY);
%   ROUND t>1: b_eff = b * b_rel * MEAN(the second moments of round t-1).
brel = 0;
if isfield(cfg,'b_rel') && ~isempty(cfg.b_rel), brel = cfg.b_rel; end
b_eff = zeros(o.iters,1);
for t = 1:o.iters
    if brel > 0 && t > 1
        b_eff(t) = cfg.b * brel * (sum(o.saved{t-1}.e)/G.Q);
    else
        b_eff(t) = cfg.b;
    end
end

rows = {};
nmse_full = nan(o.iters,1);
nmse_occ = nan(o.iters,1);
nmse_99 = nan(o.iters,1);
for k = 1:numel(o.saved)
    t = o.saved_at(k);
    sv = o.saved{k};
    mu = sv.mu;
    nm = (sum(abs(mu(:)-Hc(:)).^2) + E_out)/E_tot;
    nmse_full(t) = nm;
    nmse_occ(t) = sum(abs(mu(sup)-Hc(sup)).^2)/E_sup;
    nmse_99(t) = sum(abs(mu(occ99)-Hc(occ99)).^2)/E_99;
    alpha = sv.alpha;
    eta = sv.eta;
    a_in = alpha(sup);
    a_out = alpha(setdiff(1:numel(alpha),sup));
    e_in = eta(sup);
    e_out = eta(setdiff(1:numel(eta),sup));
    if isempty(a_in),  a_in  = NaN; end
    if isempty(a_out), a_out = NaN; end
    if isempty(e_in),  e_in  = NaN; end
    if isempty(e_out), e_out = NaN; end
    ceil_v = (cfg.a + 1)/b_eff(t);
    nceil = sum(alpha >= 0.999*ceil_v);
    crate = nceil/numel(alpha);
    rate200 = sum(alpha >= 200)/numel(alpha);
    am = abs(mu(:)); mx = max(am);
    if mx <= 0
        n1 = 0; n2 = 0; n3 = 0;
    else
        n1 = sum(am >= 0.1*mx); n2 = sum(am >= 0.01*mx); n3 = sum(am >= 0.001*mx);
    end
    part = (sum(alpha)^2)/max(sum(alpha.^2),eps);
    rows{end+1} = {S.case_id, S.snr, arm_name, arm_id, t, ...
        nm, 10*log10(max(nm,realmin)), ...
        nmse_occ(t), 10*log10(max(nmse_occ(t),realmin)), ...
        nmse_99(t), 10*log10(max(nmse_99(t),realmin)), ...
        mean(alpha), max(alpha), min(alpha), ...
        mean(a_in), max(a_in), mean(a_out), max(a_out), ...
        mean(a_in)/max(mean(a_out),eps), ...
        mean(eta), max(eta), mean(e_in), mean(e_out), ...
        b_eff(t), ceil_v, nceil, crate, rate200, ...
        mean(am.^2), n1, n2, n3, part, ...
        local_tr(o.traj,'res_data',t), local_tr(o.traj,'relh',t), ...
        local_tr(o.traj,'kkt',t), local_tr(o.traj,'logev',t), ...
        local_tr(o.traj,'mstep_sweeps',t)}; %#ok<AGROW>
end

% ---- the PER-SLOT ROW ----------------------------------------------------
alpha_f = o.saved{end}.alpha;
eta_f = o.saved{end}.eta;
a_in = alpha_f(sup);  a_out = alpha_f(setdiff(1:numel(alpha_f),sup));
e_in = eta_f(sup);    e_out = eta_f(setdiff(1:numel(eta_f),sup));
if isempty(a_in),  a_in  = NaN; end
if isempty(a_out), a_out = NaN; end
if isempty(e_in),  e_in  = NaN; end
if isempty(e_out), e_out = NaN; end
ceil_f = (cfg.a + 1)/b_eff(end);
nceil_f = sum(alpha_f >= 0.999*ceil_f);
amf = abs(A.h_hat(:)); mxf = max(amf);
if mxf <= 0
    n1 = 0; n2 = 0; n3 = 0;
else
    n1 = sum(amf >= 0.1*mxf); n2 = sum(amf >= 0.01*mxf); n3 = sum(amf >= 0.001*mxf);
end
part_f = (sum(alpha_f)^2)/max(sum(alpha_f.^2),eps);
nm_f = (sum(abs(A.h_hat(:)-Hc(:)).^2) + E_out)/E_tot;
nm_occ_f = sum(abs(A.h_hat(sup)-Hc(sup)).^2)/E_sup;
nm_99_f = sum(abs(A.h_hat(occ99)-Hc(occ99)).^2)/E_99;
slot = {S.case_id, S.snr, arm_name, arm_id, ...
    nm_f, 10*log10(max(nm_f,realmin)), ...
    nm_occ_f, 10*log10(max(nm_occ_f,realmin)), ...
    nm_99_f, 10*log10(max(nm_99_f,realmin)), ...
    A.iters, A.wall_s, A.cost_solver_s, A.stop_reason, ...
    mean(alpha_f), max(alpha_f), min(alpha_f), ...
    mean(a_in), max(a_in), mean(a_out), max(a_out), ...
    mean(a_in)/max(mean(a_out),eps), ...
    mean(eta_f), max(eta_f), mean(e_in), mean(e_out), ...
    b_eff(end), ceil_f, nceil_f, nceil_f/numel(alpha_f), ...
    sum(alpha_f >= 200)/numel(alpha_f), ...
    n1, n2, n3, part_f, ...
    nsup, E_sup/E_tot, E_out/E_tot, numel(occ99), ...
    nt6_sha_num(A.h_hat), A.engine_version, A.status};

R.rows_round = rows;
R.slot_row = slot;
R.nmse_full = nmse_full;
R.nmse_occ = nmse_occ;
R.nmse_99 = nmse_99;
R.b_eff = b_eff;
R.nsup = nsup;
R.nmse_full_closed = nm_f;
end
% =========================================================================
function v = local_tr(ptraj, name, tidx)
if isempty(ptraj) || ~isfield(ptraj,name), v = NaN; return; end
x = ptraj.(name);
if isempty(x), v = NaN; return; end
v = x(min(tidx,numel(x)));
end
