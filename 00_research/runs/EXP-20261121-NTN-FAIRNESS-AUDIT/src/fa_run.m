function R = fa_run(C, cases, snr_list, do_writes)
%FA_RUN -- THE FAIRNESS-AUDIT ROUND's DIAGNOSTIC RUN.
%
% IDENTITY: EXP-20261121-NTN-FAIRNESS-AUDIT
%
% FOR EVERY (CASE, SNR) IT RUNS **THE TWO ARMS UNDER AUDIT**:
%   PC-SBL = THE FROZEN `v3_pc_arm` (**UNMODIFIED**: IT EXPOSES ITS OWN
%            PER-ROUND TRAJECTORY THROUGH cfg.save_at)
%   E-SBL  = THE INSTRUMENTED COPY `fa_esbl_inst` (GATE **FA1** PROVES IT
%            REPRODUCES THE FROZEN ARM's OUTPUT)
% ON **THE SAME OBSERVATION** (S.A, S.y, S.tau), AND RECORDS:
%   - THE PER-ROUND NMSE AND THE PER-ROUND HYPER-PARAMETER STATISTICS;
%   - THE ALPHA / EFFECTIVE-PRECISION DISTRIBUTIONS **INSIDE AND OUTSIDE**
%     THE TRUE SUPPORT (DIAGNOSTICS ONLY -- THE TRUTH NEVER ENTERS AN
%     ESTIMATOR; THE DRIVER SCORES OUTSIDE);
%   - WHETHER THE ALPHA CEILING (a+1)/b IS TOUCHED;
%   - THE NUMBER OF ESTIMATED ACTIVE CELLS AT THREE DOCUMENTED THRESHOLDS.
%
% IT RE-RUNS **NO** SLOT OF THE DELIVERED ROUNDS: THE DELIVERED NUMBERS ARE
% ONLY **READ** (FOR THE FAITHFULNESS GATES FA1/FA2/FA3).
%
% THE PER-ROUND NMSE IS COMPUTED IN CLOSED FORM (THE TRUTH IS SPARSE ON THE
% CANDIDATE GRID), AND THE FINAL-ROUND VALUE IS CHECKED AGAINST THE
% INDEPENDENT SCORER `nt6_score` (GATE **FA7**).
R = struct();
R.rows_slot = {}; R.rows_round = {}; R.rows_geom = {};
R.n_fail = 0; R.n_slots = 0; R.seconds = 0;
R.max_nmse_diff = 0; R.max_nmse_diff_esbl = 0;
R.input_sha_mismatch = 0;

t_all = tic;
for ic = 1:numel(cases)
    cid = cases{ic};
    for is = 1:numel(snr_list)
        snr = snr_list(is);
        S = nt6_scene_ntn(C, cid, snr);
        obs = struct('A',S.A,'y',S.y,'tau',S.tau);
        input_sha = nt6_sha_num(sprintf('%s|%s|%.17g|%d', ...
            nt6_sha_num(S.A),nt6_sha_num(S.y),S.tau,snr));
        G = S.G;
        sup = find(S.h ~= 0);                 % THE SUPPORT (DIAGNOSTICS ONLY)
        % ---- the scoring constants (the truth on and off the candidate grid)
        Hc = S.H_path_grid(G.hidx);            % the truth ON the candidate cells
        E_tot = sum(abs(S.H_path_grid(:)).^2);
        tmp = zeros(size(S.H_path_grid));
        tmp(G.hidx) = Hc;
        E_out = sum(abs(S.H_path_grid(:)-tmp(:)).^2);
        % ---- the geometry of the support (ONCE PER CASE; the SNR does not
        %      change the truth) ---------------------------------------------
        if is == 1
            gm = local_geometry(G, sup, S.h(sup));
            R.rows_geom{end+1} = gm;
        end
        % =================================================================
        % THE PC ARM (THE FROZEN FILE, UNMODIFIED)
        % =================================================================
        cfgp = C.pc_cfg;
        cfgp.nD = G.Lg;          % THE DELAY-GRID LENGTH (THE STRUCTURE'S SHIFT)
        cfgp.save_at = 1:cfgp.Tmax;   % EVERY ROUND IS KEPT
        cfgp.evidence = true;
        t1 = tic; op = v3_pc_arm(obs.y, obs.A, obs.tau, cfgp); wp = toc(t1);
        ceil_pc = (cfgp.a+1)/cfgp.b;
        nmu = zeros(cfgp.Tmax,1);
        for k = 1:numel(op.saved)
            t = op.saved_at(k);
            sv = op.saved{k};
            nm = local_nmse(sv.mu, Hc, E_out, E_tot);
            nmu(t) = nm;
            R.rows_round{end+1} = local_round_row(cid, snr, 'PC-SBL', t, nm, ...
                sv.alpha, sv.eta, sup, ceil_pc, sv.mu, op.traj, t);
        end
        nmse_pc_final = local_nmse(op.h_hat, Hc, E_out, E_tot);
        nmse_pc_scored = nt6_score(G, op.h_hat, S.H_path_grid);
        R.max_nmse_diff = max(R.max_nmse_diff, abs(nmse_pc_final-nmse_pc_scored));
        R.rows_slot{end+1} = local_slot_row(cid, snr, 'PC-SBL', nmse_pc_final, ...
            op.iters, wp, op.identity, input_sha, op.saved{end}.alpha, ...
            op.saved{end}.eta, sup, ceil_pc, op.h_hat, op.saved{end}.mu, ...
            nmu, op.traj);
        R.n_slots = R.n_slots + 1;
        % =================================================================
        % THE E-SBL ARM (THE INSTRUMENTED COPY)
        % =================================================================
        cfge = struct('Tmax', C.nig_cfg_Tmax);
        t2 = tic; oe = fa_esbl_inst(obs.y, obs.A, obs.tau, cfge); we = toc(t2);
        nmu_e = zeros(cfge.Tmax,1);
        for t = 1:cfge.Tmax
            mu_t = oe.traj.MU(:,t);
            nm = local_nmse(mu_t, Hc, E_out, E_tot);
            nmu_e(t) = nm;
            R.rows_round{end+1} = local_round_row(cid, snr, 'E-SBL', t, nm, ...
                oe.traj.ALPHA(:,t), oe.traj.SREC(:,t), sup, NaN, mu_t, [], t);
        end
        nmse_e_final = local_nmse(oe.h_hat, Hc, E_out, E_tot);
        nmse_e_scored = nt6_score(G, oe.h_hat, S.H_path_grid);
        R.max_nmse_diff_esbl = max(R.max_nmse_diff_esbl, abs(nmse_e_final-nmse_e_scored));
        R.rows_slot{end+1} = local_slot_row(cid, snr, 'E-SBL', nmse_e_final, ...
            oe.iters, we, oe.algorithm_version, input_sha, oe.alpha, ...
            oe.traj.SREC(:,end), sup, NaN, oe.h_hat, oe.traj.MU(:,end), nmu_e, []);
        R.n_slots = R.n_slots + 1;
        if mod(R.n_slots, 20) == 0
            fprintf('    %s @ %d dB: %d slots done\n', cid, snr, R.n_slots);
        end
    end
end
R.seconds = toc(t_all);

if do_writes
    % ---- the per-slot table ----------------------------------------------
    hdr = {'the_case_id','the_snr_dB','the_arm','the_nmse_linear','the_nmse_dB', ...
        'the_iters','the_wall_s','the_engine_version','the_input_sha256', ...
        'the_alpha_mean','the_alpha_max','the_alpha_min','the_alpha_in_mean', ...
        'the_alpha_in_max','the_alpha_out_mean','the_alpha_out_max', ...
        'the_alpha_ratio_in_out','the_effprec_mean','the_effprec_max', ...
        'the_effprec_in_mean','the_effprec_out_mean','the_alpha_ceiling', ...
        'the_n_at_ceiling','the_ceiling_rate','the_n_act_1e1','the_n_act_1e2', ...
        'the_n_act_1e3','the_participation_alpha','the_nmse_r01','the_nmse_r05', ...
        'the_nmse_r10','the_nmse_r20','the_nmse_r30','the_status'};
    nt6_write_table(fullfile(C.res_dir,'per_slot_all.csv'), hdr, R.rows_slot);
    % ---- the per-round table ---------------------------------------------
    hdr2 = {'the_case_id','the_snr_dB','the_arm','the_round','the_nmse_linear', ...
        'the_nmse_dB','the_alpha_mean','the_alpha_max','the_alpha_min', ...
        'the_alpha_in_mean','the_alpha_in_max','the_alpha_out_mean', ...
        'the_alpha_out_max','the_alpha_ratio_in_out','the_effprec_mean', ...
        'the_effprec_max','the_effprec_in_mean','the_effprec_out_mean', ...
        'the_alpha_ceiling','the_n_at_ceiling','the_ceiling_rate', ...
        'the_var_mean','the_n_act_1e1','the_n_act_1e2','the_n_act_1e3', ...
        'the_participation_alpha','the_res_data','the_relh','the_kkt', ...
        'the_logev','the_mstep_sweeps'};
    nt6_write_table(fullfile(C.res_dir,'per_round_all.csv'), hdr2, R.rows_round);
    % ---- the geometry table ----------------------------------------------
    hdr3 = {'the_case_id','the_n_occupied','the_K_doppler_rows','the_Lg_delay_cols', ...
        'the_Q','the_n_pc_adjacent_pairs','the_n_delay_adjacent_pairs', ...
        'the_frac_cells_with_pc_neighbour','the_frac_cells_with_delay_neighbour', ...
        'the_frac_cells_with_pc_only','the_frac_cells_with_neither', ...
        'the_pc_coupled_support_energy_frac','the_status'};
    nt6_write_table(fullfile(C.res_dir,'geometry.csv'), hdr3, R.rows_geom);
end
end
% =========================================================================
function nm = local_nmse(mu, Hc, E_out, E_tot)
%THE FULL-GRID NMSE IN CLOSED FORM (THE TRUTH IS ON AND OFF THE CANDIDATE GRID).
nm = (sum(abs(mu(:)-Hc(:)).^2) + E_out) / E_tot;
end
% =========================================================================
function row = local_round_row(cid, snr, arm, t, nm, alpha, effp, sup, ceil_v, mu, ptraj, tidx)
a_in = alpha(sup); a_out = alpha(setdiff(1:numel(alpha),sup));
e_in = effp(sup); e_out = effp(setdiff(1:numel(effp),sup));
if isempty(a_in), a_in = NaN; end
if isempty(a_out), a_out = NaN; end
if isempty(e_in), e_in = NaN; end
if isempty(e_out), e_out = NaN; end
if ~isfinite(ceil_v), nceil = NaN; crate = NaN; else
    nceil = sum(alpha >= 0.999*ceil_v); crate = nceil/numel(alpha);
end
am = abs(mu(:)); mx = max(am);
if mx<=0, n1 = 0; n2 = 0; n3 = 0; else
    n1 = sum(am >= 0.1*mx); n2 = sum(am >= 0.01*mx); n3 = sum(am >= 0.001*mx);
end
part = (sum(alpha)^2)/max(sum(alpha.^2),eps);
row = {cid, snr, arm, tidx, nm, 10*log10(max(nm,realmin)), ...
    mean(alpha), max(alpha), min(alpha), ...
    mean(a_in), max(a_in), mean(a_out), max(a_out), ...
    mean(a_in)/max(mean(a_out),eps), ...
    mean(effp), max(effp), mean(e_in), mean(e_out), ...
    ceil_v, nceil, crate, ...
    mean(am.^2), n1, n2, n3, part, ...
    local_tr(ptraj,'res_data',tidx), local_tr(ptraj,'relh',tidx), ...
    local_tr(ptraj,'kkt',tidx), local_tr(ptraj,'logev',tidx), ...
    local_tr(ptraj,'mstep_sweeps',tidx)};
end
% =========================================================================
function v = local_tr(ptraj, name, tidx)
if isempty(ptraj), v = NaN; return; end
if ~isfield(ptraj,name), v = NaN; return; end
x = ptraj.(name);
if isempty(x), v = NaN; return; end
v = x(min(tidx,numel(x)));
end
% =========================================================================
function row = local_slot_row(cid, snr, arm, nm, iters, wall, ident, isha, ...
    alpha, effp, sup, ceil_v, hhat, mu_last, nmu, ptraj)
a_in = alpha(sup); a_out = alpha(setdiff(1:numel(alpha),sup));
e_in = effp(sup); e_out = effp(setdiff(1:numel(effp),sup));
if isempty(a_in), a_in = NaN; end
if isempty(a_out), a_out = NaN; end
if isempty(e_in), e_in = NaN; end
if isempty(e_out), e_out = NaN; end
if ~isfinite(ceil_v), nceil = NaN; crate = NaN; else
    nceil = sum(alpha >= 0.999*ceil_v); crate = nceil/numel(alpha);
end
am = abs(mu_last(:)); mx = max(am);
if mx<=0, n1 = 0; n2 = 0; n3 = 0; else
    n1 = sum(am >= 0.1*mx); n2 = sum(am >= 0.01*mx); n3 = sum(am >= 0.001*mx);
end
part = (sum(alpha)^2)/max(sum(alpha.^2),eps);
rr = [1 5 10 20 30];
nmv = nan(1,numel(rr));
for i = 1:numel(rr)
    if rr(i) <= numel(nmu), nmv(i) = nmu(rr(i)); end
end
row = {cid, snr, arm, nm, 10*log10(max(nm,realmin)), iters, wall, ident, isha, ...
    mean(alpha), max(alpha), min(alpha), mean(a_in), max(a_in), ...
    mean(a_out), max(a_out), mean(a_in)/max(mean(a_out),eps), ...
    mean(effp), max(effp), mean(e_in), mean(e_out), ceil_v, nceil, crate, ...
    n1, n2, n3, part, nmv(1), nmv(2), nmv(3), nmv(4), nmv(5), 'ok'};
end
% =========================================================================
function gm = local_geometry(G, sup, hsup)
%THE GEOMETRY OF THE SUPPORT AGAINST THE PC ARM's STRUCTURE.
%
% THE PC ARM's COUPLING IS eta = alpha + beta*(alpha_{q-nD} + alpha_{q+nD}),
% i.e. THE EDGE SET {q <-> q+nD} WITH nD = G.Lg = THE DELAY-GRID LENGTH.
% ON THE DELAY-FAST GRID (q = (k-kmin)*Lg + (l-lmin)) THAT IS EXACTLY THE
% **CONSECUTIVE DOPPLER BINS AT THE SAME DELAY COLUMN** (the MRF ARM's
% `doppler_edges`). THE **DELAY** DIRECTION (q <-> q+1) IS **NOT** COUPLED
% BY THE PC ARM AT ALL.
occ = false(G.Q,1); occ(sup) = true;
ep = G.doppler_edges; el = G.delay_edges;
pc_pairs = sum(occ(ep(:,1)) & occ(ep(:,2)));
dl_pairs = sum(occ(el(:,1)) & occ(el(:,2)));
haspc = false(G.Q,1); hasdl = false(G.Q,1);
for i = 1:size(ep,1)
    if occ(ep(i,1)) && occ(ep(i,2)), haspc(ep(i,1)) = true; haspc(ep(i,2)) = true; end
end
for i = 1:size(el,1)
    if occ(el(i,1)) && occ(el(i,2)), hasdl(el(i,1)) = true; hasdl(el(i,2)) = true; end
end
n = numel(sup);
if n==0
    fp = NaN; fd = NaN; fpo = NaN; fn = NaN; ef = NaN;
else
    fp = mean(haspc(sup)); fd = mean(hasdl(sup));
    fpo = mean(haspc(sup) & ~hasdl(sup)); fn = mean(~haspc(sup) & ~hasdl(sup));
    w = abs(hsup(:)).^2;
    ef = sum(w(haspc(sup)))/max(sum(w),eps);
end
gm = {'', n, G.K, G.Lg, G.Q, pc_pairs, dl_pairs, fp, fd, fpo, fn, ef, 'ok'};
end
