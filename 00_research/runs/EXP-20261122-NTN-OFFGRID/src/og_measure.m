function M = og_measure(C, arm_name, arm_id, A, S)
%OG_MEASURE -- THE PER-SLOT MEASUREMENT OF ONE ARM IN ONE WORLD.
%
% IDENTITY: EXP-20261122-NTN-OFFGRID
%
% **TWO SCORES PER SLOT**:
%   SC_I  nt6_score(G, hhat, H_path_grid)  -- THE FROZEN SCORE AGAINST
%         THE INTEGER-GRID PROXY (THE PROGRAM's OWN TARGET).
%   SC_C  og_score_cont(G, hhat, H_cont)   -- THE CONTINUOUS CRITERION
%         AGAINST THE CONTINUOUS TRUTH's SPLIT REPRESENTATION.
% THE OCCUPIED-CELL VERSIONS OF BOTH ARE DELIVERED TOO (THE SUPPORT OF
% THE RESPECTIVE TRUTH).
%
% THE CLOSED FORM OF THE FULL-GRID NMSE IS ALSO COMPUTED AND COMPARED
% WITH THE INDEPENDENT SCORER (GATE M7).
G = S.G;
hh = A.h_hat(:);
% ---- THE TWO SCORES ----------------------------------------------------
nm_i = nt6_score(G, hh, S.H_path_grid);
nm_c = og_score_cont(G, hh, S.H_cont);
% ---- THE OCCUPIED-CELL VERSIONS ---------------------------------------
hc_i = S.H_path_grid(G.hidx);
hc_c = S.H_cont(G.hidx);
sup_i = S.sup_grid; sup_c = S.sup_cont;
if isempty(sup_i)
    occ_i = NaN; occ_i_db = NaN;
else
    occ_i = sum(abs(hh(sup_i)-hc_i(sup_i)).^2)/max(sum(abs(hc_i(sup_i)).^2),realmin);
    occ_i_db = 10*log10(max(occ_i,realmin));
end
if isempty(sup_c)
    occ_c = NaN; occ_c_db = NaN;
else
    occ_c = sum(abs(hh(sup_c)-hc_c(sup_c)).^2)/max(sum(abs(hc_c(sup_c)).^2),realmin);
    occ_c_db = 10*log10(max(occ_c,realmin));
end
% ---- THE CLOSED FORM (FOR THE INTERNAL CONSISTENCY GATE) --------------
tmp = zeros(C.ntn.N,C.ntn.M);
tmp(G.hidx) = hc_i;
E_out = sum(abs(S.H_path_grid(:)-tmp(:)).^2);
E_tot = sum(abs(S.H_path_grid(:)).^2);
closed_i = (sum(abs(hh-hc_i).^2)+E_out)/E_tot;
M.max_closed_vs_scored = abs(closed_i-nm_i);
% ---- THE ROW -----------------------------------------------------------
row = {S.the_world_id, S.case_id, S.snr, C.T_budget, arm_id, arm_name, ...
    S.input_sha, ...
    nm_i, 10*log10(max(nm_i,realmin)), ...
    nm_c, 10*log10(max(nm_c,realmin)), ...
    occ_i, occ_i_db, occ_c, occ_c_db, ...
    A.iters, C.T_budget, A.wall_s, local_get(A,'cost_solver_s',NaN), ...
    local_get(A,'n_outer',NaN), local_get(A,'n_inner',NaN), ...
    local_get(A,'n_calls',NaN), ...
    A.status, local_get(A,'stop_reason',''), '', ...
    nt6_sha_num(hh), local_get(A,'stop_reason',''), local_get(A,'engine_version',''), ...
    S.tau, S.seed_noise, S.n_paths, ...
    numel(S.sup_grid), numel(S.sup_cont), S.Q, S.P, ...
    S.floor_cont, S.energy_cont_outside/max(S.energy_cont_total,realmin), ...
    S.split_info.max_abs_frac_delay, S.split_info.max_abs_frac_doppler, ...
    local_get(S.obs_info,'reconstructed_SNR_dB',NaN), ...
    local_get(S.obs_info,'signal_energy',NaN), ...
    S.max_abs_offset_delay, S.max_abs_offset_doppler, ...
    S.min_abs_offset_delay, S.min_abs_offset_doppler};
M.row = row;
M.nmse_grid = nm_i;
M.nmse_cont = nm_c;
end
% ------------------------------------------------------------------------
function v = local_get(S,f,d)
v = d;
if isstruct(S) && isfield(S,f) && ~isempty(S.(f)), v = S.(f); end
end
