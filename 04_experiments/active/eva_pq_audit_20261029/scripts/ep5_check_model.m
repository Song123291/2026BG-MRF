function res = ep5_check_model()
% EP5_CHECK_MODEL -- physical-link consistency (task A) and model closure (task B).
%
% Pre-registered acceptance gates (fixed BEFORE the formal run; they are
% NOT derived from the formal curves):
%   A1  OTFS round trip (TX->RX on an arbitrary DD grid)   rel <= 1e-12
%   A2  physical FIR reconstruction  y = sum_i pg_i .* FIR_i(x)   rel <= 1e-9
%   A3  CP covers the FIR memory and the physical delay spread
%   A4  receiver noise variance per DD cell == sigma2 (unitary RX chain)
%   A5  dictionary / truth / RX agree on the (k,l) ordering   rel <= 1e-12
%       (negative control: the transposed layout must FAIL this gate)
%   B1  model closure  mean|e|^2 <= C.closure_abs_thresh (= 0.10*sigma2(30 dB))
%   B2  the dictionary path and the time-domain path give the SAME omission
%
% Everything the formal run depends on is measured here and written to
% checks/model_check.{txt,mat}.  No frozen file is touched.
%
% 2026-10-29
here = fileparts(mfilename('fullpath'));
root = fileparts(here);
addpath(fullfile(root, 'src'));

outdir = fullfile(root, 'checks');
if ~isfolder(outdir), mkdir(outdir); end
fid = fopen(fullfile(outdir, 'model_check.txt'), 'w');
assert(fid >= 0, 'EP5:CHK_OPEN', 'cannot write the model-check log');
cleanup = onCleanup(@() fclose(fid));

C    = ep5_config();
geom = ep5_geom(C);
par  = ep5_params(C, geom);

fprintf(fid, 'EP5 MODEL CHECK -- physical link (A) and model closure (B)\n');
fprintf(fid, 'round    : EVA_PQ_FIVE_ARM_20261028\n');
fprintf(fid, 'run at   : %s\n', datestr(now, 'yyyy-mm-dd HH:MM:SS'));
fprintf(fid, 'MATLAB   : %s\n', version);
fprintf(fid, '\n');

res = struct();
res.run_at = datestr(now, 'yyyy-mm-dd HH:MM:SS');

% =====================================================================
% A1  OTFS round trip on an arbitrary DD grid
% =====================================================================
rs = RandStream('mt19937ar', 'Seed', C.pilot_seed + 1);
Xr = (rand(rs, C.N, C.M) + 1i*rand(rs, C.N, C.M))/sqrt(2);
txr = ep5_otfs_tx(Xr, C);
Yr  = ep5_otfs_rx(txr, C);
a1_rel = norm(Yr - Xr)/max(norm(Xr), eps);
res.a1_rel = a1_rel;

% =====================================================================
% pilot, tx, dictionary (channel-independent: built ONCE for the round)
% =====================================================================
% The pilot is the REGISTERED 9-column band (geom.pilot_band), not a
% full-grid pilot: a full-grid pilot puts energy at Doppler frequencies
% where the physical channel has leakage energy that no finite candidate
% grid can represent, which is exactly the model error this check measures.
Xdd = ep5_pilot_band(C, C.pilot_seed, geom.pilot_band);
assert(isequal(find(any(abs(Xdd) > 0, 1)), geom.pilot_cols), ...
    'EP5:CHK_PILOTBAND', 'the pilot band does not match the registered columns');
tx  = ep5_otfs_tx(Xdd, C);
t0 = tic; A = ep5_dict(C, tx, geom.cand_k, geom.cand_l, geom.obsIndex); t_dict = toc(t0);
res.t_dict_s = t_dict;
res.P = geom.P; res.Q = geom.Q;
res.pilot_frame_power = mean(abs(tx).^2);

% =====================================================================
% A2/A3  physical link: reconstruction + CP coverage
% =====================================================================
devSeed = C.dev_chan_seeds(1);
L = ep5_link(C, Xdd, devSeed);
nf = size(L.coeff, 2);
a2_rel = L.phys_recon_err;
a3_fir = nf - 1;                     % FIR memory in samples
a3_phys = C.max_delay_samples;        % longest path delay in samples
res.a2_rel = a2_rel; res.a3_fir = a3_fir; res.a3_phys = a3_phys;
res.a3_ok = (a3_fir <= C.cp) && (a3_phys <= C.cp);

% =====================================================================
% A4  noise variance: per observed cell and over the whole DD grid
% =====================================================================
[~, pg, coeff, y_clean] = ep5_channel(C, tx, devSeed);
Ydd_clean = ep5_otfs_rx(y_clean, C);
snr_probe = [0 15 30];
noise_ratio_cell = zeros(numel(snr_probe), 1);
noise_ratio_grid = zeros(numel(snr_probe), 1);
for si = 1:numel(snr_probe)
    s2 = C.sigma2_of(snr_probe(si));
    ratios_cell = zeros(4,1); ratios_grid = zeros(4,1);
    for k = 1:4
        nseed = C.dev_noise_base + 1000*k;
        rsn = RandStream('mt19937ar', 'Seed', nseed);
        n  = sqrt(s2/2)*(randn(rsn, C.ns, 1) + 1i*randn(rsn, C.ns, 1));
        Yn = ep5_otfs_rx(y_clean + n, C);
        d  = Yn - Ydd_clean;
        ratios_cell(k) = mean(abs(d(geom.obsIndex)).^2)/s2;
        ratios_grid(k) = mean(abs(d(:)).^2)/s2;
    end
    noise_ratio_cell(si) = mean(ratios_cell);
    noise_ratio_grid(si) = mean(ratios_grid);
end
res.snr_probe = snr_probe;
res.noise_ratio_cell = noise_ratio_cell;
res.noise_ratio_grid = noise_ratio_grid;

% =====================================================================
% A5  (k,l) ordering: the dictionary, the truth layout and the RX chain
%      must describe the same linear system.
% =====================================================================
rs2 = RandStream('mt19937ar', 'Seed', C.pilot_seed + 7);
hKxL = (rand(rs2, geom.K_grid, geom.L_grid) + 1i*rand(rs2, geom.K_grid, geom.L_grid))/sqrt(2);
hvec = reshape(hKxL.', [], 1);           % lag-fastest (the registered contract)

% time-domain per-lag gains whose frame DFT reproduces hKxL exactly
G = zeros(C.ns, geom.L_grid);
for a = 1:geom.K_grid
    G(mod(geom.cand_k(a), C.ns)+1, :) = hKxL(a, :);
end
g = ifft(G, [], 1)*C.ns;
y_model = complex(zeros(C.ns, 1));
for l = 0:geom.L_grid-1
    if l == 0, d = tx; else, d = [zeros(l,1); tx(1:end-l)]; end
    y_model = y_model + g(:,l+1).*d;
end
Y_model = ep5_otfs_rx(y_model, C);
a5_rel = norm(Y_model(geom.obsIndex) - A*hvec)/max(norm(A*hvec), eps);

% negative control: the transposed (Doppler-fastest) layout must FAIL
h_wrong = hKxL(:);
a5_rel_wrong = norm(Y_model(geom.obsIndex) - A*h_wrong)/max(norm(A*h_wrong), eps);
res.a5_rel = a5_rel; res.a5_rel_wrong = a5_rel_wrong;

% =====================================================================
% B1/B2  model closure on the DEV channels
% =====================================================================
nCh = 5;
ch_seeds = C.dev_chan_seeds(1:nCh);
cl = struct('e_obs_power', [], 'e_obs_rel', [], 'e_over_s2_30', [], ...
            'dd_vs_rx_rel', [], 'win_frac', [], 'meas_snr', [], 'clean_pow', []);
for ci = 1:nCh
    % each DEV channel is its own physical realisation
    [~, pgc, coeffc, ycc] = ep5_channel(C, tx, ch_seeds(ci));
    cs = ep5_case(C, geom, tx, A, pgc, coeffc, ycc, 30, ...
                  C.dev_noise_base + ci, true);
    cs.A = A;
    cl.e_obs_power(ci)   = cs.res.e_obs_power;
    cl.e_obs_rel(ci)     = cs.res.e_obs_rel;
    cl.e_over_s2_30(ci)  = cs.res.e_obs_over_s2_30;
    cl.dd_vs_rx_rel(ci)  = cs.res.dd_vs_rx_rel;
    cl.meas_snr(ci)      = cs.diag.measured_snr_dB;
    cl.clean_pow(ci)     = cs.diag.clean_obs_power;
    % window energy: fraction of the physical DD channel energy inside the
    % candidate window (|k| <= 8, l <= 24).  DIAGNOSTIC ONLY -- the task
    % forbids declaring the model correct from the coverage alone.
    Gf = fft(pgc*coeffc, [], 1)/C.ns;                    % ns x nf
    Etot = sum(abs(Gf(:)).^2);
    bins = mod(geom.cand_k, C.ns)+1;
    Ewin = sum(abs(Gf(bins, :)).^2, 'all');
    cl.win_frac(ci) = Ewin/Etot;
end
res.closure = cl;
res.closure_mean = mean(cl.e_obs_power);
res.closure_max  = max(cl.e_obs_power);
res.closure_thresh = C.closure_abs_thresh;
res.dd_vs_rx_max = max(cl.dd_vs_rx_rel);
res.win_frac_mean = mean(cl.win_frac);

% =====================================================================
% measured received SNR across the SNR grid (one DEV channel, no noise
% effect on the clean reference: recorded, never mixed with the nominal SNR)
% =====================================================================
meas = zeros(numel(C.snr_grid_dB), 1);
for si = 1:numel(C.snr_grid_dB)
    cs = ep5_case(C, geom, tx, A, pg, coeff, y_clean, C.snr_grid_dB(si), ...
                  C.dev_noise_base + 77, false);
    meas(si) = cs.diag.measured_snr_dB;
end
res.snr_grid = C.snr_grid_dB;
res.measured_snr_dB = meas;

% =====================================================================
% report
% =====================================================================
fprintf(fid, '== A. PHYSICAL LINK CONSISTENCY ==\n');
fprintf(fid, 'A1  OTFS round trip (TX->RX), arbitrary DD grid : rel %.3e   [gate <= 1e-12] %s\n', ...
    a1_rel, pf(a1_rel <= 1e-12));
fprintf(fid, 'A2  physical FIR reconstruction                 : rel %.3e   [gate <= 1e-9]  %s\n', ...
    a2_rel, pf(a2_rel <= 1e-9));
fprintf(fid, 'A3  CP coverage: FIR memory %d <= cp %d : %s ; physical delay %.4f <= cp : %s\n', ...
    a3_fir, C.cp, pf(a3_fir <= C.cp), a3_phys, pf(a3_phys <= C.cp));
fprintf(fid, 'A4  noise variance per DD cell / sigma2 (observed cells): %s\n', ...
    mat2str(round(noise_ratio_cell, 4)));
fprintf(fid, '    noise variance per DD cell / sigma2 (full grid)   : %s\n', ...
    mat2str(round(noise_ratio_grid, 4)));
fprintf(fid, '    (SNR probe %s dB; gate: |ratio-1| <= 0.15) %s\n', ...
    mat2str(snr_probe), pf(max(abs(noise_ratio_cell-1)) <= 0.15 && max(abs(noise_ratio_grid-1)) <= 0.15));
fprintf(fid, 'A5  (k,l) ordering: ||RX(model) - A*h|| / ||A*h|| = %.3e   [gate <= 1e-12] %s\n', ...
    a5_rel, pf(a5_rel <= 1e-12));
fprintf(fid, '    negative control (transposed layout)          = %.3e   (must be LARGE) %s\n', ...
    a5_rel_wrong, pf(a5_rel_wrong > 1e-3));
fprintf(fid, '\n');
fprintf(fid, '== B. MODEL CLOSURE ==\n');
fprintf(fid, '  e = Y_clean(obs) - A*h_true(obs)   (the omitted Doppler content)\n');
fprintf(fid, '  threshold (pre-registered): mean|e|^2 <= %.3e  (= %.2f x sigma2(30 dB))\n', ...
    C.closure_abs_thresh, C.closure_frac_of_noise30);
fprintf(fid, '  per DEV channel:\n');
fprintf(fid, '    chan seed   mean|e|^2    rel|e|^2   |e|^2/s2(30)   dd_vs_rx_rel   window energy frac\n');
for ci = 1:nCh
    fprintf(fid, '    %10d   %.4e   %.4e   %12.4e   %12.4e   %.6f\n', ...
        ch_seeds(ci), cl.e_obs_power(ci), cl.e_obs_rel(ci), cl.e_over_s2_30(ci), ...
        cl.dd_vs_rx_rel(ci), cl.win_frac(ci));
end
fprintf(fid, '  MEAN mean|e|^2 = %.4e   MAX = %.4e   -> %s\n', ...
    res.closure_mean, res.closure_max, pf(res.closure_max <= C.closure_abs_thresh));
fprintf(fid, '  B2 dictionary path vs time-domain path: max rel diff = %.3e   [gate <= 1e-9] %s\n', ...
    res.dd_vs_rx_max, pf(res.dd_vs_rx_max <= 1e-9));
fprintf(fid, '  window energy fraction (DIAGNOSTIC ONLY, not a gate): %.6f\n', res.win_frac_mean);
fprintf(fid, '\n');
fprintf(fid, '== MEASURED RECEIVED SNR (recorded separately from the nominal SNR) ==\n');
fprintf(fid, '  nominal SNR dB : %s\n', mat2str(C.snr_grid_dB));
fprintf(fid, '  measured  dB   : %s\n', mat2str(round(meas, 3)));
fprintf(fid, '\n');
fprintf(fid, 'dictionary build time: %.2f s (once for the whole round)\n', t_dict);
fprintf(fid, 'pilot frame power   : %.6f (unit-symbol pilot)\n', res.pilot_frame_power);

% ---- overall verdict -------------------------------------------------
gates = struct();
gates.A1 = a1_rel <= 1e-12;
gates.A2 = a2_rel <= 1e-9;
gates.A3 = res.a3_ok;
gates.A4 = max(abs(noise_ratio_cell-1)) <= 0.15 && max(abs(noise_ratio_grid-1)) <= 0.15;
gates.A5 = (a5_rel <= 1e-12) && (a5_rel_wrong > 1e-3);
gates.B1 = res.closure_max <= C.closure_abs_thresh;
gates.B2 = res.dd_vs_rx_max <= 1e-9;
res.gates = gates;
res.pass_all = all(struct2array(gates));
fprintf(fid, '\n== VERDICT ==\n');
fn = fieldnames(gates);
for i = 1:numel(fn)
    fprintf(fid, '  %s : %s\n', fn{i}, pf(gates.(fn{i})));
end
fprintf(fid, '  MODEL CHECK: %s\n', pf(res.pass_all));

save(fullfile(outdir, 'model_check.mat'), 'res');
fprintf('model check written to %s\n', fullfile(outdir, 'model_check.txt'));
fprintf('  A1 %.3e | A2 %.3e | A5 %.3e (wrong layout %.3e)\n', a1_rel, a2_rel, a5_rel, a5_rel_wrong);
fprintf('  closure mean %.4e max %.4e (threshold %.4e) -> %s\n', ...
    res.closure_mean, res.closure_max, C.closure_abs_thresh, pf(gates.B1));
fprintf('  MODEL CHECK: %s\n', pf(res.pass_all));
end

% =======================================================================
function s = pf(b)
if b, s = 'PASS'; else, s = 'FAIL'; end
end
