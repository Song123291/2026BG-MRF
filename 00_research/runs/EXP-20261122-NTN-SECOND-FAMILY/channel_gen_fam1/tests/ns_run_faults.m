function ns_run_faults(round_dir)
%NS_RUN_FAULTS  The fault fixtures: each injected error must be detected.
%   ns_run_faults(round_dir)
%
%   Six deliberately broken copies of production functions live in
%   faultfixtures/. They are NOT part of the frozen identity and they
%   never write into the round's data or results: the fixtures are run
%   in memory and only the VERDICT table is written.
%
%   Every rejection gate has a positive control: the same gate is applied
%   to the production code and must pass. A gate that rejects everything
%   (including the production code) is reported as a broken gate.
%
%   identity_group: XCHK

if nargin < 1 || isempty(round_dir)
    round_dir = fileparts(fileparts(mfilename('fullpath')));
end
addpath(fullfile(round_dir,'src'));
addpath(fullfile(round_dir,'faultfixtures'));

C = ns_config(round_dir);
N = C.waveform.N; M = C.waveform.M;
ts = C.waveform.ts_s; fs = C.waveform.fs_hz;

PilotDelay   = ones(N,M);
PilotDoppler = zeros(N,M); PilotDoppler(1,1) = 1;

P = ns_profile_cdl_b();
R = ns_cdl_rays(P, C.seeds.main_base, C);
S = ns_scale_profile(P, R, C.scenario.ds_target_s, C.scenario.asa_target_deg, ...
                     C.scenario.zsa_target_deg, C.geometry.elevation_deg);
[paths, ~] = ns_gen_paths(S, R, C, C.mobility.v_ue_kmh_main);

rows = cell(0,7);

% ---- gate 1: the delay and Doppler cells of the DD response ------------
% A SINGLE path is used so that the two cells are unambiguous.  Both
% cells must be non-zero: with a zero-Doppler path the axis swap is
% INVISIBLE on the Doppler axis (the transposed grid still reads 0
% there), which was measured (F1d FAIL) before this correction.  The
% delay cell is 4 and the Doppler cell is +3.
p1 = struct('delay_s', 4*ts, 'gain', 1, 'doppler_hz', 3*C.waveform.dnu_hz);
[~, txd] = ns_otfs_mod(PilotDelay, C);
rx = ns_propagate(txd, p1, C);
h_prod = ifft2(ns_otfs_demod(rx, C));
[~, i1] = max(abs(h_prod(:))); [~, k1] = ind2sub(size(h_prod), i1);
cell_prod = k1-1;
[~, txp2] = ns_otfs_mod(PilotDoppler, C);
rxp = ns_propagate(txp2, p1, C);
Yp = ns_otfs_demod(rxp, C);
[~, i2] = max(abs(Yp(:))); [l2, ~] = ind2sub(size(Yp), i2);
dop_prod = l2-1; if dop_prod >= N/2, dop_prod = dop_prod - N; end;

% the fixture transposes the DD grid, so the two index conventions are
% exchanged
hfix = fx_swap_axes(rx, C);
[~, i4] = max(abs(hfix(:))); [~, k4] = ind2sub(size(hfix), i4);
cell_fix = k4-1;
Yfix = fx_swap_axes(rxp, C);
[~, i3] = max(abs(Yfix(:))); [l3, ~] = ind2sub(size(Yfix), i3);
dop_fix = l3-1; if dop_fix >= N/2, dop_fix = dop_fix - N; end;

gate_dop_ok  = (dop_prod == 3);
gate_dop_bad = (dop_fix ~= dop_prod);
gate_dly_ok  = (cell_prod == 4);
gate_dly_bad = (cell_fix ~= cell_prod);
rows(end+1,:) = {'F1a','the delay cell of the DD response (positive control: production code)', ...
    cell_prod, 4, 0, verdict(gate_dly_ok), 'the fault fixture transposes the two delay-Doppler axes'};
rows(end+1,:) = {'F1b','the Doppler cell of the DD response (positive control: production code)', ...
    dop_prod, 3, 0, verdict(gate_dop_ok), 'the fault fixture transposes the two delay-Doppler axes'};
rows(end+1,:) = {'F1c','the swapped-axes fixture must be rejected on the delay axis', ...
    cell_fix, 4, 0, verdict(gate_dly_bad), 'faultfixtures/fx_swap_axes.m'};
rows(end+1,:) = {'F1d','the swapped-axes fixture must be rejected on the Doppler axis', ...
    dop_fix, 3, 0, verdict(gate_dop_bad), 'faultfixtures/fx_swap_axes.m'};

% ---- gate 2: the km/h as m/s error ---------------------------------------
nu_prod = ns_doppler(paths(1).aoa_az_deg, paths(1).zoa_deg, 300, C.mobility.ue_azimuth_deg, C);
nu_fix  = fx_kmh_as_mps(paths(1).aoa_az_deg, paths(1).zoa_deg, 300, C.mobility.ue_azimuth_deg, C);
gate2_ok  = (abs(nu_prod - paths(1).doppler_hz) < 1e-9);
gate2_bad = (abs(nu_fix - paths(1).doppler_hz) > 1);
rows(end+1,:) = {'F2a','the per-ray Doppler (positive control: production code)', ...
    nu_prod, paths(1).doppler_hz, 1e-9, verdict(gate2_ok), 'src/ns_doppler.m (eq. 7.5-25)'};
rows(end+1,:) = {'F2b','the km/h-as-m/s fixture must be rejected', ...
    nu_fix, paths(1).doppler_hz, 1, verdict(gate2_bad), 'faultfixtures/fx_kmh_as_mps.m'};

% ---- gate 3: the common frequency offset with the wrong sign -------------
txc = ns_apply_cfo(txd, C.common.f_sat_hz, +1, C);
rxc = ns_propagate(txc, p1, C);
ref = ns_propagate(txd, p1, C);
res_prod = ns_residual_offset(ns_apply_cfo(rxc, C.common.f_sat_hz, -1, C), ref, fs);
res_fix  = ns_residual_offset(fx_cfo_wrong_sign(rxc, C.common.f_sat_hz, -1, C), ref, fs);
gate3_ok  = (abs(res_prod) < 0.01);
gate3_bad = (abs(res_fix) > 1e4);
rows(end+1,:) = {'F3a','the residual offset after the ideal compensation (positive control)', ...
    res_prod, 0, 0.01, verdict(gate3_ok), 'results/per_case_checks.csv'};
rows(end+1,:) = {'F3b','the wrong-sign compensation fixture must be rejected', ...
    res_fix, 0, 1e4, verdict(gate3_bad), 'faultfixtures/fx_cfo_wrong_sign.m'};

% ---- gate 4: a missing path ---------------------------------------------
p2 = struct('delay_s', 0.5*ts, 'gain', 1, 'doppler_hz', 0);
p3 = struct('delay_s', 1.5*ts, 'gain', 1, 'doppler_hz', 0);
[~, tx2p] = ns_otfs_mod(PilotDelay, C);
rx_prod = ns_propagate(tx2p, p2, C);
rx_fix  = fx_drop_path(tx2p, p2, C);
w_prod = sum(abs(rx_prod).^2);
w_fix  = sum(abs(rx_fix).^2);
gate4_ok  = (w_prod > 0);
gate4_bad = (abs(w_prod - w_fix) > 0.1*w_prod);
rows(end+1,:) = {'F4a','the received energy of a single path (positive control)', ...
    w_prod, w_prod, 0, verdict(gate4_ok), 'src/ns_propagate.m'};
rows(end+1,:) = {'F4b','the dropped-path fixture must be rejected by the energy check', ...
    w_fix, w_prod, 0.1*w_prod, verdict(gate4_bad), 'faultfixtures/fx_drop_path.m'};

% ---- gate 5: the missing cyclic-prefix boundary -------------------------
Yfixcp = fx_no_cp_removal(rx, C);
[~, i5] = max(abs(Yfixcp(:))); [~, k5] = ind2sub(size(Yfixcp), i5);
cell_cp = k5-1;
gate5_ok  = (cell_prod == 4);
gate5_bad = (cell_cp ~= 4);
rows(end+1,:) = {'F5a','the delay cell of the DD response (positive control)', ...
    cell_prod, 4, 0, verdict(gate5_ok), 'src/ns_otfs_demod.m'};
rows(end+1,:) = {'F5b','the no-CP-removal fixture must be rejected', ...
    cell_cp, 4, 0, verdict(gate5_bad), 'faultfixtures/fx_no_cp_removal.m'};

% ---- gate 6: an injected non-finite sample ------------------------------
rx_nan = fx_inject_nan(tx2p, p2, C);
n_prod = sum(~isfinite(rx_prod));
n_fix  = sum(~isfinite(rx_nan));
gate6_ok  = (n_prod == 0);
gate6_bad = (n_fix > 0);
rows(end+1,:) = {'F6a','the number of non-finite received samples (positive control)', ...
    n_prod, 0, 0, verdict(gate6_ok), 'src/ns_propagate.m'};
rows(end+1,:) = {'F6b','the NaN-injection fixture must be rejected', ...
    n_fix, 0, 0, verdict(gate6_bad), 'faultfixtures/fx_inject_nan.m'};

ns_write_csv(fullfile(round_dir,'results','fault_probes.csv'), ...
    {'probe_id','description','measured','reference','tolerance','verdict','evidence'}, rows);
fprintf('fault fixtures: %d rows written\n', numel(rows));
end

% =======================================================================
function v = verdict(ok)
if ok
    v = 'PASS';
else
    v = 'FAIL';
end
end
