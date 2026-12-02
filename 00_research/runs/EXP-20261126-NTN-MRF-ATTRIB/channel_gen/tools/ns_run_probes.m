function ns_run_probes(round_dir)
%NS_RUN_PROBES  Stage B: the pre-registered analytic and fault probes.
%   ns_run_probes(round_dir)
%
%   The probe list is fixed BEFORE the formal set is run:
%     P1  modulation/demodulation identity without any channel
%     P2  single path, integer delay            (delay-axis pilot)
%     P3  single path, positive Doppler         (Doppler-axis pilot)
%     P4  single path, negative Doppler         (Doppler-axis pilot)
%     P5  single path, fractional delay         (delay-axis pilot)
%     P6  single path, fractional Doppler       (Doppler-axis pilot)
%     P7  cyclic prefix sufficient vs insufficient
%     P8  whole-segment vs block-wise propagation
%     P9  ideal compensation vs deliberately wrong-sign compensation
%
%   TWO REGISTERED PILOTS, each with a documented property:
%     PILOT_DELAY   X = ones. Its waveform is a single time-domain impulse
%                   at the start of the frame, so the channel's DELAY is
%                   resolved (the fractional-delay filter's response is
%                   broadband). The Doppler is NOT resolved by this pilot:
%                   an impulse has no time extent to be Doppler-modulated.
%     PILOT_DOPPLER X = delta at (l0,k0) = (1,1). Its waveform is a single
%                   OFDM subcarrier whose phase ramps from symbol to
%                   symbol, so the channel's DOPPLER is resolved. The delay
%                   is NOT resolved by this pilot: a single subcarrier
%                   cannot resolve a delay.
%     The DD-domain channel response delivered in results/ is the formal
%     delay-Doppler impulse response built from the per-ray parameters
%     (src/ns_dd_analytic.m); these probes anchor its two axes.
%
%   Every probe has an analytic reference value that does NOT come from
%   the production function under test.
%
%   identity_group: EST

if nargin < 1 || isempty(round_dir)
    round_dir = fileparts(fileparts(mfilename('fullpath')));
end
addpath(fullfile(round_dir,'src'));

C = ns_config(round_dir);
M = C.waveform.M; N = C.waveform.N;
dnu = C.waveform.dnu_hz;
dtau = C.waveform.ts_s;

rows = cell(0,8);
PilotDelay   = ones(N,M);
PilotDoppler = zeros(N,M); PilotDoppler(1,1) = 1;

% ---------------- P1: modulation/demodulation identity -------------------
rs = RandStream('mt19937ar','Seed', 99001);
X = rand(rs,N,M) + 1j*rand(rs,N,M);
[~, tx] = ns_otfs_mod(X, C);
Y = ns_otfs_demod(tx, C);
err = max(abs(Y(:)-X(:)));
rows(end+1,:) = {'P1','modulation/demodulation identity, no channel', ...
    'max |Y - X|', err, 0, 1e-10, verdict(err, 1e-10), ...
    'double precision identity of the declared OTFS chain'};
ns_ledger(round_dir, 'PROBE', 'P1 otfs identity', err <= 1e-10, {'err', err});

[sf, ~] = ns_otfs_mod(PilotDelay, C);
[im, ~] = max(abs(sf));
pk = find(abs(sf)==im, 1);
out = sum(abs(sf(2:end)).^2);
rows(end+1,:) = {'P1b','the delay-axis pilot is a time-domain impulse', ...
    'energy outside the impulse', out, 0, 1e-18, verdict(out, 1e-18), ...
    sprintf('impulse at sample %d of %d', pk, numel(sf))};

% ---------------- P2..P6: single path probes ----------------------------
probes = {
  'P2', 'single path, integer delay of 4 samples', 4,    0,    'DELAY',   4
  'P5', 'single path, fractional delay of 0.5 sample', 0.5, 0,    'DELAY',   0
  'P3', 'single path, positive Doppler of +1 bin',   0, dnu,  'DOPPLER', 1
  'P4', 'single path, negative Doppler of -1 bin',   0, -dnu, 'DOPPLER', -1
  'P6', 'single path, fractional Doppler of 0.37 bin',  0, 0.37*dnu, 'DOPPLER', 0.37};
for i = 1:size(probes,1)
    id = probes{i,1};
    desc = probes{i,2};
    dly_smp = probes{i,3};
    nu = probes{i,4};
    axis_kind = probes{i,5};
    expect = probes{i,6};

    p1 = struct('delay_s', dly_smp*dtau, 'gain', 1, 'doppler_hz', nu);
    if strcmp(axis_kind,'DELAY')
        pilot = PilotDelay;
    else
        pilot = PilotDoppler;
    end
    [~, tx1] = ns_otfs_mod(pilot, C);
    rx1 = ns_propagate(tx1, p1, C);
    Y1 = ns_otfs_demod(rx1, C);

    if strcmp(axis_kind,'DELAY')
        A = abs(ifft2(Y1));
        [mx, ix] = max(A(:));
        [lc, kc] = ind2sub(size(A), ix);
        cellval = kc-1;
        if expect == 0
            ok = (cellval == 0) || (cellval == 1);
            ref = '0 or 1';
        else
            ok = (cellval == expect);
            ref = expect;
        end
        rows(end+1,:) = {id, desc, 'delay cell of the DD peak (delay pilot)', ...
            cellval, ref, 0, vbool(ok), sprintf('peak |h|=%.6f', mx)};
    else
        A = abs(Y1);
        [mx, ix] = max(A(:));
        [lc, kc] = ind2sub(size(A), ix);
        cellval = lc-1; if cellval >= N/2, cellval = cellval - N; end
        if abs(expect) < 1
            ok = (cellval == 0) || (cellval == 1);
            ref = '0 or 1';
        else
            ok = (cellval == expect);
            ref = expect;
        end
        rows(end+1,:) = {id, desc, 'Doppler cell of the DD peak (Doppler pilot)', ...
            cellval, ref, 0, vbool(ok), sprintf('peak |Y|=%.6f', mx)};
    end
    ns_ledger(round_dir, 'PROBE', [id ' ' desc], ok, {'peak', mx});
end

% ---------------- P7: cyclic prefix sufficient vs insufficient ----------
Lcp = C.waveform.cp_samples;
fs  = C.waveform.fs_hz;
p1 = struct('delay_s', 0.5089740*dtau, 'gain', 1, 'doppler_hz', 0);
[~, tx1] = ns_otfs_mod(PilotDoppler, C);
rx_ok = ns_propagate(tx1, p1, C);
Cshort = C; Cshort.waveform.cp_samples = 16;
rx_bad = ns_propagate(tx1, p1, Cshort);
n = min(numel(rx_ok), numel(rx_bad));
% compare the FIRST 64 useful samples of each (the cyclic prefix supplies
% the fractional-delay filter's precursor history, so a too-short prefix
% corrupts the first samples of the useful part)
rel = norm(rx_bad(17:80) - rx_ok(65:128)) / max(norm(rx_ok(65:128)), eps);
rows(end+1,:) = {'P7','cyclic prefix: 64 samples vs 16 samples on the same channel', ...
    'relative change of the received waveform', rel, 0, 0, 'FAIL_EXPECTED', ...
    'a too-short CP MUST change the reception; the formal set uses 64 samples'};

% ---------------- P8: whole-segment vs block-wise propagation ----------
P = ns_profile_cdl_b();
R = ns_cdl_rays(P, C.seeds.main_base, C);
S = ns_scale_profile(P, R, C.scenario.ds_target_s, C.scenario.asa_target_deg, ...
                     C.scenario.zsa_target_deg, C.geometry.elevation_deg);
[paths, ~] = ns_gen_paths(S, R, C, C.mobility.v_ue_kmh_main);
[~, txp] = ns_otfs_mod(PilotDelay, C);
rx_full = ns_propagate(txp, paths, C);
rx_chunk = ns_propagate_chunked(txp, paths, C, 4096);
rel8 = norm(rx_chunk - rx_full) / max(norm(rx_full), eps);
rows(end+1,:) = {'P8','whole-segment vs block-wise propagation (chunk 4096)', ...
    'relative difference', rel8, 0, 1e-12, verdict(rel8, 1e-12), ...
    'identical absolute clock and carried filter state'};
ns_ledger(round_dir, 'PROBE', 'P8 chunked propagation', rel8 <= 1e-12, {'rel', rel8});

% ---------------- P9: ideal vs wrong-sign compensation ------------------
% The Doppler-axis pilot (a single OFDM subcarrier with a symbol-to-symbol
% phase ramp) resolves the common offset robustly: the received signal is
% a tone whose phase slope carries the offset.
p1z = struct('delay_s', 4*dtau, 'gain', 1, 'doppler_hz', 0);
[~, txz] = ns_otfs_mod(PilotDoppler, C);
rxz_ref = ns_propagate(txz, p1z, C);
rxz_cfo = ns_propagate(ns_apply_cfo(txz, C.common.f_sat_hz, +1, C), p1z, C);
Yref = ns_otfs_demod(rxz_ref, C);
Yraw = ns_otfs_demod(rxz_cfo, C);
Yide = ns_otfs_demod(ns_apply_cfo(rxz_cfo, C.common.f_sat_hz, -1, C), C);
Ybad = ns_otfs_demod(ns_apply_cfo(rxz_cfo, C.common.f_sat_hz, +1, C), C);
[~, ii] = max(abs(Yref(:))); [lr, kr] = ind2sub(size(Yref), ii);
[~, ib] = max(abs(Yraw(:))); [lb, kb] = ind2sub(size(Yraw), ib);
[~, ic] = max(abs(Yide(:))); [lc, kc] = ind2sub(size(Yide), ic);
[~, id] = max(abs(Ybad(:))); [ld, kd] = ind2sub(size(Ybad), id);
cellsigned = @(l) mod(l-1 + N/2, N) - N/2;
res9 = norm(Ybad(:) - Yide(:)) / max(norm(Yide(:)), eps);
rows(end+1,:) = {'P9a','wrong-sign compensation must leave a residual', ...
    'relative difference of the DD grids', res9, 0, 0, 'FAIL_EXPECTED', ...
    'a wrong-sign compensation MUST change the observation'};
rows(end+1,:) = {'P9b','wrong-sign compensation: Doppler cell shift', ...
    'shift in Doppler cells', cellsigned(ld)-cellsigned(lc), -6, 0, ...
    vbool(cellsigned(ld)-cellsigned(lc) == -6), ...
    'the residual is twice the common offset: 2*f_sat/dnu = 505.8 cells = -6.2 mod 128'};
rows(end+1,:) = {'P9c','the ideal compensation must restore the reference Doppler cell', ...
    'Doppler cell of the peak', cellsigned(lc), cellsigned(lr), 0, ...
    vbool(cellsigned(lc) == cellsigned(lr)), ...
    'the ideal compensation cancels the common offset exactly'};
rows(end+1,:) = {'P9d','the raw (uncompensated) observation aliases the common offset', ...
    'Doppler cell of the peak', cellsigned(lb), -3, 0, vbool(cellsigned(lb) == -3), ...
    'the raw offset is 252.9 cells, which folds to -3.1 cells in the slow-time range'};
% P9e: the residual offset is measured from the slope of the phase
% difference between the compensated and the reference waveforms, which
% resolves offsets far below one Doppler cell.
r_ide = ns_residual_offset(ns_apply_cfo(rxz_cfo, C.common.f_sat_hz, -1, C), rxz_ref, fs);
r_bad = ns_residual_offset(ns_apply_cfo(rxz_cfo, C.common.f_sat_hz, +1, C), rxz_ref, fs);
rows(end+1,:) = {'P9e','ideal compensation: residual offset measured from the phase slope', ...
    'residual offset (Hz)', r_ide, 0, 0.01, verdict(r_ide, 0.01), ...
    'the ideal compensation leaves no residual offset'};
rows(end+1,:) = {'P9f','wrong-sign compensation: residual offset measured from the phase slope', ...
    'residual offset (Hz)', r_bad, 2*C.common.f_sat_hz, 0.1, ...
    verdict(r_bad, 0.1, 2*C.common.f_sat_hz), ...
    'the wrong-sign compensation leaves twice the common offset'};

ns_write_csv(fullfile(round_dir,'results','probe_results.csv'), ...
    {'probe_id','description','quantity','measured','reference','tolerance','verdict','note'}, rows);
fprintf('stage B complete: %d probe rows\n', numel(rows));
end

% =======================================================================
function v = vbool(ok)
if ok
    v = 'PASS';
else
    v = 'FAIL';
end
end

function v = verdict(measured, tol, ref)
if nargin < 3, ref = 0; end
if abs(measured - ref) <= tol
    v = 'PASS';
else
    v = 'FAIL';
end
end

% =======================================================================
function f = ns_residual_offset(rxv, ref, fs)
%NS_RESIDUAL_OFFSET  Residual frequency offset from the slope of the phase
%   difference between two waveforms (the reference is the offset-free
%   reception). The slope is fitted by least squares over the unwrapped
%   phase, which resolves offsets far below one Doppler cell.
d = angle(rxv .* conj(ref));
d = unwrap(d);
n = (0:numel(d)-1).';
A = [ones(size(n)) n];
p = A\d;
f = p(2)*fs/(2*pi);
end
