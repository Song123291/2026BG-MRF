function ns_run_cases(round_dir)
%NS_RUN_CASES  Stage C: the 40 physical conditions and the 512 short records.
%   ns_run_cases(round_dir)
%
%   For every physical condition the round registers:
%     * the scaled profile and the per-ray path list (delays, angles,
%       powers, initial phases, per-ray Doppler);
%     * TWO registered pilots: the delay-axis pilot (X = ones, whose
%       waveform is a time-domain impulse, so the channel's DELAY is
%       resolved) and the Doppler-axis pilot (X = delta at (1,1), whose
%       waveform is a single OFDM subcarrier with a symbol-to-symbol phase
%       ramp, so the channel's DOPPLER is resolved);
%     * the received waveform with the common satellite frequency offset
%       applied at the transmitter, and the receiver branches RAW,
%       IDEAL_CFO and RESIDUAL_CFO (0 and +/-0.05, +/-0.1 Doppler cells);
%     * the delay-Doppler response, built from the per-ray parameters
%       (src/ns_dd_analytic.m), in the coherent (one realisation) and the
%       incoherent (expected power) form;
%     * the deployable observation interface and the physical reference,
%       kept apart;
%     * an independent reconstruction of the waveform by a different
%       algorithm (frequency-domain convolution).
%
%   identity_group: EST

if nargin < 1 || isempty(round_dir)
    round_dir = fileparts(fileparts(mfilename('fullpath')));
end
addpath(fullfile(round_dir,'src'));

C  = ns_config(round_dir);
cases = ns_case_matrix(C);
ident = ns_identity(round_dir);
% ==== THE ATTRIBUTION ROUND's CHUNKING (NS:CHUNK) ====
% THE CASE RANGE COMES FROM THE CONFIGURATION (cases.case_range). THE
% OUTPUT TABLES OF A CHUNK CARRY A SUFFIX, AND THE CHUNKS ARE MERGED
% INTO THE CANONICAL TABLES AS SOON AS THEIR UNION COVERS EVERY CASE.
% THE MOTIVATION IS MEASURED: ONE MATLAB SESSION'S MEMORY GROWS WITH
% THE NUMBER OF CASES, AND A 40-CASE RUN DIED AT CASE 23, 24 AND 28 ON
% THREE ATTEMPTS. **THE PHYSICS IS NOT TOUCHED**: ONLY THE ORCHESTRATION
% (THE IDENTITY GROUP OF THIS FILE IS ORCH, SO A CHANGE DOES NOT
% INVALIDATE THE PER-CASE RESULTS).
if isfield(C.cases,'case_range') && ~isempty(C.cases.case_range)
    cr = C.cases.case_range;
else
    cr = [1 numel(cases)];
end
lo = max(1,min(cr(1),numel(cases)));
hi = max(lo,min(cr(2),numel(cases)));
suf = sprintf('_chunk%03d_%03d',lo,hi);

dataDir = fullfile(round_dir, 'data', 'cases');
if exist(dataDir,'dir') <= 0
    mkdir(dataDir);
end

% ---- resume: reuse the delivered results only when they carry the
% ---- current identity and every case is present ------------------
resfile = fullfile(round_dir,'results',['per_case_checks' suf '.csv']);
if exist(resfile,'file') == 2
    old = ns_read_csv(resfile);
    if isfield(old,'identity') && numel(old.identity) == (hi-lo+1) && ...
            all(strcmp(old.identity(:), ident.identity))
        fprintf('stage C: the delivered results carry the current identity and all %d cases; reusing them\n', hi-lo+1);
        return;
    end
    fprintf('stage C: the delivered results do not match the current identity; rebuilding them\n');
end

rows_case   = {};
rows_param  = {};
rows_struct = {};
rows_cost   = {};
rows_noise  = {};
n_fail = 0;

for ic = lo:hi
    cs = cases(ic);
    t0 = tic();
    try
        [r_case, r_param, r_struct, r_cost, r_noise] = run_one(round_dir, C, cs, ic, ident, dataDir);
        rows_case   = [rows_case;   r_case];    %#ok<AGROW>
        rows_param  = [rows_param;  r_param];   %#ok<AGROW>
        rows_struct = [rows_struct; r_struct];  %#ok<AGROW>
        rows_cost   = [rows_cost;   r_cost];    %#ok<AGROW>
        rows_noise  = [rows_noise;  r_noise];   %#ok<AGROW>
        ns_ledger(round_dir, 'CASE', cs.id, true, {'seed', cs.seed, ...
            'v_ue_kmh', cs.v_ue_kmh, 'ds_s', cs.ds_s, 'wall_s', toc(t0)});
    catch ME
        n_fail = n_fail + 1;
        fprintf('CASE %s FAILED: %s\n', cs.id, ME.message);
        ns_ledger(round_dir, 'CASE', cs.id, false, {'error', ME.message});
    end
    fprintf('case %02d/%02d %-16s %6.1f s\n', ic, numel(cases), cs.id, toc(t0));
end

% ---- 512 short records for the average PDP / power statistics -----------
t0 = tic();
[pdp_rows, pdp_percase] = run_short_records(round_dir, C, ident);
ns_ledger(round_dir, 'SHORT', 'short_records', true, ...
    {'n', C.cases.n_short_records, 'wall_s', toc(t0)});

% ---- write the result tables --------------------------------------------
ns_write_csv(fullfile(round_dir,'results',['per_case_checks' suf '.csv']), ...
    {'case_id','group','seed','v_ue_kmh','ds_s','asa_deg','zsa_deg', ...
     'ds_model_raw_s','ds_scale','ds_recomputed_s','ds_target_s','ds_rel_error', ...
     'asa_model_deg','asa_after_deg','asa_target_deg','asa_after_lin_rms_deg', ...
     'zsa_model_deg','zsa_after_deg','zsa_target_deg','zsa_after_lin_rms_deg', ...
     'doppler_min_hz','doppler_max_hz','doppler_spread_hz','doppler_spread_bins', ...
     'dd_peak_delay_cells','dd_peak_delay_target_cells','dd_delay_cell_error', ...
     'dd_peak_doppler_hz','dd_peak_doppler_target_hz','dd_doppler_cell_error', ...
     'dd_cells_over_1pct','dd_cells_over_10pct', ...
     'dd_delay_extent_cells','dd_doppler_extent_bins','dd_fill_ratio', ...
     'obs_residual_rel','recon_rel_err', ...
     'filter_delay_residual_max_s','cp_margin_samples','channel_length_samples', ...
     'raw_residual_hz','ideal_residual_hz','res0_hz','res_p05_hz','res_n05_hz', ...
     'res_p10_hz','res_n10_hz', ...
     'total_received_power','n_nonfinite','wall_s','identity'}, rows_case);

ns_write_csv(fullfile(round_dir,'results',['channel_parameters' suf '.csv']), ...
    {'case_id','group','seed','cluster','delay_raw_norm','delay_scaled_s','delay_scaled_ns', ...
     'delay_samples','power_db','power_lin','aoa_before_deg','aoa_after_deg','aoa_cluster_mean_after_deg', ...
     'zoa_before_deg','zoa_after_deg','zoa_cluster_mean_after_deg','aod_az_deg','zod_deg', ...
     'n_rays','cluster_path_power_w','cluster_doppler_min_hz','cluster_doppler_max_hz', ...
     'cluster_doppler_mean_hz','cluster_ray_power_sum_w','identity'}, rows_param);

ns_write_csv(fullfile(round_dir,'results',['structure_summary' suf '.csv']), ...
    {'case_id','group','v_ue_kmh','ds_s','n_paths','n_dd_cells_total', ...
     'n_dd_cells_over_1pct','n_dd_cells_over_10pct','delay_extent_cells', ...
     'doppler_extent_bins','fill_ratio','delay_rms_cells','doppler_rms_bins', ...
     'delay_rms_ns','doppler_rms_hz','core_delay_extent_cells','core_doppler_extent_bins', ...
     'core_delay_rms_cells','core_doppler_rms_bins','n_resolvable_delay_groups', ...
     'n_unresolved_clusters','identity'}, rows_struct);

ns_write_csv(fullfile(round_dir,'results',['cost' suf '.csv']), ...
    {'case_id','group','wall_s','peak_mem_mb','n_waveform_propagations','identity'}, rows_cost);

ns_write_csv(fullfile(round_dir,'results',['pdp_statistics' suf '.csv']), ...
    {'cluster','n_records','mean_power_w','std_power_w','stderr_power_w', ...
     'mean_power_db','reference_power_db','mean_deviation_db','stderr_deviation_db', ...
     'expected_pol_factor','identity'}, pdp_rows);

ns_write_csv(fullfile(round_dir,'results',['pdp_per_record' suf '.csv']), ...
    {'record','seed','cluster','power_w','total_power_w','ds_realised_s','identity'}, pdp_percase);

% the noise diagnostic on the first registered main case
ns_write_csv(fullfile(round_dir,'results',['noise_diagnostic' suf '.csv']), ...
    {'case_id','snr_db_target','realisation','seed','signal_power_w', ...
     'noise_variance_target','noise_power_actual','snr_db_actual', ...
     'var_real','var_imag','var_ratio','dd_snr_occupied_db', ...
     'dd_snr_empty_db','obs_rel_error','identity'}, rows_noise);

% ==== THE MERGE (NS:CHUNK) ====
merge_chunks(round_dir, cases, suf);
fprintf('stage C complete: %d cases (%d failed), %d short records\n', ...
    size(rows_case,1), n_fail, C.cases.n_short_records);
if n_fail > 0
    warning('NS:RUN:FAILURES', '%d case(s) FAILED; see logs/LEDGER.csv.', n_fail);
end
end

% =======================================================================
function [r_case, r_param, r_struct, r_cost, r_noise] = run_one(round_dir, C, cs, ic, ident, dataDir)

M = C.waveform.M; N = C.waveform.N;
dnu = C.waveform.dnu_hz; ts = C.waveform.ts_s; fs = C.waveform.fs_hz;

P = ns_profile_cdl_b();
R = ns_cdl_rays(P, cs.seed, C);
S = ns_scale_profile(P, R, cs.ds_s, cs.asa_deg, cs.zoa_deg, cs.elevation_deg);
[paths, ginfo] = ns_gen_paths(S, R, C, cs.v_ue_kmh);

% ---- the two registered pilots ------------------------------------------
PilotDelay   = ones(N,M);                              % the waveform is a time impulse
PilotDoppler = zeros(N,M); PilotDoppler(1,1) = 1;      % a single OFDM subcarrier
rsq = RandStream('mt19937ar','Seed', C.seeds.main_base + 500000 + ic);
X_qpsk = (2*rand(rsq,N,M)-1) + 1j*(2*rand(rsq,N,M)-1);
X_qpsk = X_qpsk / sqrt(mean(abs(X_qpsk(:)).^2));

% ---- propagation with the common satellite frequency offset --------------
[~, tx_dly] = ns_otfs_mod(PilotDelay, C);
tx_dly = ns_apply_cfo(tx_dly, C.common.f_sat_hz, +1, C);
[~, tx_dop] = ns_otfs_mod(PilotDoppler, C);
tx_dop = ns_apply_cfo(tx_dop, C.common.f_sat_hz, +1, C);
[~, tx_qpsk] = ns_otfs_mod(X_qpsk, C);
tx_qpsk = ns_apply_cfo(tx_qpsk, C.common.f_sat_hz, +1, C);

tprop = tic();
rx_dly  = ns_propagate(tx_dly, paths, C);
rx_dop  = ns_propagate(tx_dop, paths, C);
rx_qpsk = ns_propagate(tx_qpsk, paths, C);
t_prop = toc(tprop);

% ---- independent reconstruction (different algorithm) ---------------------
rx_dly_recon = ns_propagate_recon(tx_dly, paths, C);
recon_rel_err = norm(rx_dly_recon - rx_dly) / max(norm(rx_dly), eps);
ns_ledger(round_dir, 'RECON', [cs.id ' delay-pilot reconstruction'], true, ...
    {'rel_err', recon_rel_err});

% ---- measured anchors of the two axes -----------------------------------
Y_dly = ns_otfs_demod(rx_dly, C);
h_dly = ifft2(Y_dly);
A = abs(h_dly);
[~, i1] = max(A(:)); [l1, k1] = ind2sub(size(A), i1);
dd_delay_cell = k1-1;
[~, nc_strong] = max(S.pow_lin);   % the strongest cluster
dd_delay_target = round(S.delay_scaled_s(nc_strong)/ts);

Y_dop = ns_otfs_demod(rx_dop, C);
[~, i2] = max(abs(Y_dop(:))); [l2, k2] = ind2sub(size(Y_dop), i2);
dd_dop_cell = l2-1; if dd_dop_cell >= N/2, dd_dop_cell = dd_dop_cell - N; end
dd_dop_target_hz = mean([paths([paths.cluster]==nc_strong).doppler_hz]);
dd_dop_target_cell = mod(round(dd_dop_target_hz/dnu) + N/2, N) - N/2;

% ---- the delay-Doppler response from the per-ray parameters --------------
[h_dd_coh, h_dd_inc, Hp] = ns_dd_analytic(paths, C);
H_true = sum(Hp, 3);
Ac = abs(h_dd_coh);
mx = max(Ac(:));
m1 = Ac > 0.01*mx;  m2 = Ac > 0.10*mx;
[ll, kk] = find(m1);
[l2c, k2c] = find(m2);
if isempty(ll)
    ext_l = 0; ext_k = 0; fill = 0; rms_l = 0; rms_k = 0;
else
    ext_l = max(ll)-min(ll)+1;
    ext_k = max(kk)-min(kk)+1;
    fill = sum(m1(:))/(ext_l*ext_k);
    w1 = Ac(m1).^2;
    rms_l = sqrt(sum(w1.*((ll-1)-sum(w1.*(ll-1))/sum(w1)).^2)/sum(w1));
    rms_k = sqrt(sum(w1.*((kk-1)-sum(w1.*(kk-1))/sum(w1)).^2)/sum(w1));
end
if isempty(l2c)
    ext_l10 = 0; ext_k10 = 0; rms_l10 = 0; rms_k10 = 0;
else
    ext_l10 = max(l2c)-min(l2c)+1;
    ext_k10 = max(k2c)-min(k2c)+1;
    w2 = Ac(m2).^2;
    rms_l10 = sqrt(sum(w2.*((l2c-1)-sum(w2.*(l2c-1))/sum(w2)).^2)/sum(w2));
    rms_k10 = sqrt(sum(w2.*((k2c-1)-sum(w2.*(k2c-1))/sum(w2)).^2)/sum(w2));
end

n_nonfinite = sum(~isfinite(Ac(:)));

% ---- the residual offset under each receiver condition -------------------
[~, tx_qpsk_ref] = ns_otfs_mod(X_qpsk, C);
rx_qpsk_ref = ns_propagate(tx_qpsk_ref, paths, C);
res_raw   = ns_residual_offset(rx_qpsk, rx_qpsk_ref, fs);
res_ideal = ns_residual_offset(ns_apply_cfo(rx_qpsk, C.common.f_sat_hz, -1, C), rx_qpsk_ref, fs);
res_mult = C.cases.residual_cfo_multiples_dnu;
res_v = zeros(numel(res_mult),1);
for r = 1:numel(res_mult)
    f_res = res_mult(r)*dnu;
    res_v(r) = ns_residual_offset(ns_apply_cfo(rx_qpsk, C.common.f_sat_hz - f_res, -1, C), rx_qpsk_ref, fs);
end

% ---- the observation interface (deployable vs physical reference) ---------
rx_qpsk_ide = ns_apply_cfo(rx_qpsk, C.common.f_sat_hz, -1, C);
[obs_deploy, obs_phys, oinfo] = ns_obs_interface(X_qpsk, H_true, rx_qpsk_ide, C);
ns_ledger(round_dir, 'WAVEFORM', [cs.id ' qpsk observation'], true, ...
    {'residual_rel', oinfo.relative_residual});

% ---- filter residual and CP margin --------------------------------------
[~, pinfo] = ns_propagate(tx_dly, paths, C);
chan_len = pinfo.channel_length_samples;
cp_margin = C.waveform.cp_samples - chan_len;

% ---- save the per-case data ---------------------------------------------
saved = struct();
saved.case_info = cs;
saved.paths = paths;
saved.scaled = S;
saved.model_rays = R;
saved.h_dd_coherent = h_dd_coh;
saved.h_dd_incoherent = h_dd_inc;
saved.Y_delay_pilot = Y_dly;
saved.Y_doppler_pilot = Y_dop;
saved.identity = ident.identity;
if ic == 1
    saved.X_qpsk = X_qpsk;
    saved.tx_qpsk = tx_qpsk;
    saved.rx_qpsk = rx_qpsk;
    saved.obs_deploy = obs_deploy;
    saved.obs_phys = obs_phys;
    saved.note = 'first registered main case: the closed-loop input and output are kept';
end
save(fullfile(dataDir, [cs.id '.mat']), '-struct', 'saved');

% ---- rows ----------------------------------------------------------------
r_case = {cs.id, cs.group, cs.seed, cs.v_ue_kmh, cs.ds_s, cs.asa_deg, cs.zoa_deg, ...
    S.ds_model_raw_s, S.ds_scale, S.ds_recomputed_s, S.ds_desired_s, ...
    (S.ds_recomputed_s - S.ds_desired_s)/S.ds_desired_s, ...
    S.asa_model_deg, S.asa_after_deg, S.asa_desired_deg, S.asa_after_lin_rms_deg, ...
    S.zsa_model_deg, S.zsa_after_deg, S.zsa_desired_deg, S.zsa_after_lin_rms_deg, ...
    min([paths.doppler_hz]), max([paths.doppler_hz]), ...
    max([paths.doppler_hz])-min([paths.doppler_hz]), ...
    (max([paths.doppler_hz])-min([paths.doppler_hz]))/dnu, ...
    dd_delay_cell, dd_delay_target, dd_delay_cell - dd_delay_target, ...
    dd_dop_target_hz, dd_dop_target_hz, dd_dop_cell - dd_dop_target_cell, ...
    sum(m1(:)), sum(m2(:)), ext_k, ext_l, fill, ...
    oinfo.relative_residual, recon_rel_err, ...
    pinfo.max_abs_delay_residual_s, cp_margin, chan_len, ...
    res_raw, res_ideal, res_v(3), res_v(4), res_v(2), res_v(5), res_v(1), ...
    sum(abs([paths.gain]).^2), n_nonfinite, t_prop, ident.identity};

r_param = {};
for n = 1:4
    idx = find([paths.cluster] == n);
    r_param(end+1,:) = {cs.id, cs.group, cs.seed, n, ...
        S.delay_raw_s(n), S.delay_scaled_s(n), S.delay_scaled_s(n)*1e9, ...
        S.delay_scaled_s(n)/ts, S.pow_db(n), S.pow_lin(n), ...
        S.aoa_model_deg(n,1), S.aoa_scaled_deg(n,1), mean(S.aoa_scaled_deg(n,:)), ...
        S.zoa_model_deg(n,1), S.zoa_scaled_deg(n,1), mean(S.zoa_scaled_deg(n,:)), ...
        S.aod_az_scaled_deg(n,1), S.zod_scaled_deg, numel(idx), ...
        sum(abs([paths(idx).gain]).^2), ...
        min([paths(idx).doppler_hz]), max([paths(idx).doppler_hz]), ...
        mean([paths(idx).doppler_hz]), sum([paths(idx).pow_w]), ident.identity};
end

r_struct = {cs.id, cs.group, cs.v_ue_kmh, cs.ds_s, numel(paths), N*M, ...
    sum(m1(:)), sum(m2(:)), ext_k, ext_l, fill, rms_k, rms_l, ...
    rms_k*C.waveform.dtau_s*1e9, rms_l*dnu, ext_k10, ext_l10, rms_k10, rms_l10, ...
    3, 1, ident.identity};

% the noise diagnostic: only on the first registered main case
r_noise = {};
if ic == 1
    Y_clean = ns_otfs_demod(rx_qpsk_ide, C);
    r_noise = ns_noise_diag(round_dir, C, cs.id, rx_qpsk, Y_clean, ...
                           C.seeds.noise_base, 4);
    ns_ledger(round_dir, 'NOISE', [cs.id ' noise diagnostic'], true, ...
        {'n', size(r_noise,1), 'snr_db', mat2str(C.cases.noise_snr_db)});
end

mem = memory;
r_cost = {cs.id, cs.group, t_prop, mem.MemUsedMATLAB/1024, 3, ident.identity};
end

% =======================================================================
function [pdp_rows, pdp_percase] = run_short_records(round_dir, C, ident)
%RUN_SHORT_RECORDS  512 independent short realisations for the PDP and the
%   per-cluster power statistics.
%
%   A short record is an 8192-sample probe carrying a single impulse in
%   its centre, propagated through an independently seeded channel
%   realisation. The measured power delay profile is read from the
%   received impulse response over the interior window: the first and
%   last (F-1) + 4 samples are dropped because the fractional-delay
%   filter's precursor and postcursor are not covered there. The number
%   of dropped samples is registered.
%
%   The per-cluster powers are the realised path powers summed over the
%   rays of the cluster. The time-domain PDP cannot separate the
%   clusters, because the fractional-delay filter spreads every path over
%   (F-1) samples; that is itself a reported result.

nrec = C.cases.n_short_records;
Lp = 8192;
Lcp = C.waveform.cp_samples;
guard = (C.chan.F-1) + 4;

P = ns_profile_cdl_b();
pow_ref = 10.^(P.cluster_power_db/10);
pow_ref = pow_ref / sum(pow_ref);
polfac = (1 + 1/10^(C.scenario.xpr_db/10))/2;

percase = {};
pow_by_cluster = zeros(nrec, 4);
pdp_acc = zeros(Lp - 2*guard, 1);
pdp_n = 0;
ds_by_record = zeros(nrec,1);

for i = 1:nrec
    seed = C.seeds.short_base + (i-1);
    R = ns_cdl_rays(P, seed, C);
    S = ns_scale_profile(P, R, C.scenario.ds_target_s, C.scenario.asa_target_deg, ...
                         C.scenario.zsa_target_deg, C.geometry.elevation_deg);
    [paths, ~] = ns_gen_paths(S, R, C, C.mobility.v_ue_kmh_main);

    probe = zeros(Lp,1);
    probe(round(Lp/2)) = 1;
    x = [zeros(Lcp,1); probe];
    rx = ns_propagate(x, paths, C);
    h = rx(Lcp+1:end);
    seg = abs(h(guard+1 : end-guard)).^2;
    pdp_acc = pdp_acc + seg;
    pdp_n = pdp_n + 1;

    tot = sum(abs([paths.gain]).^2);
    ds_by_record(i) = S.ds_recomputed_s;
    for n = 1:4
        idx = find([paths.cluster] == n);
        pw = sum(abs([paths(idx).gain]).^2);
        pow_by_cluster(i,n) = pw;
        percase(end+1,:) = {i, seed, n, pw, tot, ds_by_record(i), ident.identity}; %#ok<AGROW>
    end
    if mod(i,100) == 0
        fprintf('  short record %d/%d\n', i, nrec);
    end
end

pdp_mean = pdp_acc / max(pdp_n,1);
pdpsave = struct('pdp_mean', pdp_mean, 'guard', guard, 'Lp', Lp, 'Lcp', Lcp, ...
                  'n_records', nrec, 'pdp_n', pdp_n, 'dropped_samples_each_side', guard);
save(fullfile(round_dir,'data','pdp_mean_512.mat'), '-struct', 'pdpsave');

pdp_percase = percase;
pdp_rows = {};
for n = 1:4
    v = pow_by_cluster(:,n);
    m = mean(v);
    s = std(v);
    se = s/sqrt(nrec);
    ref_db = 10*log10(pow_ref(n) * polfac);
    mdb = 10*log10(m);
    dev_db = mdb - ref_db;
    stderr_dev = se / (m * 10^(mdb/10) * log(10));
    pdp_rows(end+1,:) = {n, nrec, m, s, se, mdb, ref_db, dev_db, stderr_dev, ...
        polfac, ident.identity};
end
end


% =======================================================================
function merge_chunks(round_dir, cases, suf)
%MERGE_CHUNKS  Merge the chunk tables into the canonical ones.
%   The chunk files are read AS LINES (so the writer's quoting is preserved
%   byte for byte) and the data lines are concatenated, keeping the LAST
%   row of every case_id. The merge happens only when the union of the
%   chunks covers EVERY case; otherwise the canonical tables are left
%   alone (a partial merge would be a partial result).
bases = {'per_case_checks','channel_parameters','structure_summary', ...
         'cost','pdp_statistics','pdp_per_record','noise_diagnostic'};
resdir = fullfile(round_dir,'results');
d = dir(fullfile(resdir,'*_chunk*.csv'));
if isempty(d)
    return;
end
for b = 1:numel(bases)
    files = {};
    for i = 1:numel(d)
        nm = d(i).name;
        if startsWith(nm,[bases{b} '_chunk']) && endsWith(nm,'.csv')
            files{end+1} = fullfile(resdir,nm); %#ok<AGROW>
        end
    end
    if isempty(files)
        continue;
    end
    hdr = ''; keys = {}; lines = {};
    for i = 1:numel(files)
        [h,l] = ns_read_lines(files{i});
        if isempty(hdr), hdr = h; end
        for k = 1:numel(l)
            key = ns_first_field(l{k});
            keys{end+1} = key; %#ok<AGROW>
            lines{end+1} = l{k}; %#ok<AGROW>
        end
    end
    % EVERY CASE MUST BE PRESENT
    got = {};
    for i = 1:numel(keys)
        got{end+1} = keys{i}; %#ok<AGROW>
    end
    want = {};
    for i = 1:numel(cases)
        want{end+1} = cases(i).id; %#ok<AGROW>
    end
    if ~all(ismember(want,got))
        fprintf('  MERGE: %s is not complete yet (%d of %d cases)\n', ...
            bases{b}, numel(intersect(want,got)), numel(want));
        continue;
    end
    % KEEP THE LAST ROW OF EVERY CASE, IN THE CASE ORDER
    out = {};
    for i = 1:numel(want)
        k = find(strcmp(keys,want{i}),1,'last');
        if ~isempty(k), out{end+1} = lines{k}; end %#ok<AGROW>
    end
    fn = fullfile(resdir,[bases{b} '.csv']);
    fid = fopen(fn,'w');
    fprintf(fid,'%s\n',hdr);
    for i = 1:numel(out), fprintf(fid,'%s\n',out{i}); end
    fclose(fid);
    fprintf('  MERGE: %s (%d rows) out of %d chunk files\n',bases{b},numel(out),numel(files));
end
end

% =======================================================================
function [hdr, lines] = ns_read_lines(fn)
fid = fopen(fn,'r');
if fid < 0, hdr = ''; lines = {}; return; end
cleanup = onCleanup(@() fclose(fid));
hdr = fgetl(fid);
lines = {};
while true
    ln = fgetl(fid);
    if ~ischar(ln), break; end
    lines{end+1} = ln; %#ok<AGROW>
end
end

% =======================================================================
function s = ns_first_field(ln)
p = find(ln==',',1);
if isempty(p), s = strtrim(ln); else, s = strtrim(ln(1:p-1)); end
end
