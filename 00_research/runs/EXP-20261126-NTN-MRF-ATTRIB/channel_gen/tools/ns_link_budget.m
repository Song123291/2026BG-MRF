function ns_link_budget(round_dir)
%NS_LINK_BUDGET  Stage D: the link budget for the registered scenario.
%   ns_link_budget(round_dir)
%
%   The downlink budget uses ONLY values with a source:
%     * TR 38.811 V15.4.0 Sec.6.6.2 eq (6.6-3): the slant range from the
%       altitude and the elevation angle;
%     * eq (6.6-2): the free space path loss;
%     * Table 6.6.2-1 (printed p49): the dense-urban S-band NLOS clutter
%       loss and shadow-fading standard deviation at 50 deg;
%     * Table 4.4-1 (printed p20): the S-band handheld RF characteristics
%       (0 dBi antenna, 9 dB noise figure, G/T = -33.6 dB/K, and the
%       3 dB polarisation mismatch giving -36.6 dB/K);
%     * Table A-1 (printed p125): the satellite EIRP reference
%       36 dBW/MHz at 2 GHz.
%   The thermal noise density N0 = -174 dBm/Hz is an EXTERNAL reference
%   (ITU-R kT0 at 290 K), not a TR 38.811 value, and is declared as such.
%
%   identity_group: EST

if nargin < 1 || isempty(round_dir)
    round_dir = fileparts(fileparts(mfilename('fullpath')));
end
addpath(fullfile(round_dir,'src'));

C = ns_config(round_dir);
B_MHz = C.waveform.fs_hz/1e6;          % the occupied bandwidth = M*df
N0_dBmHz = C.link.n0_dbm_per_hz;

rows = cell(0,6);

% ---- the geometry -------------------------------------------------------
d = C.geometry.slant_range_m;
prop_delay = C.geometry.prop_delay_s;
fspl = C.geometry.fspl_db;
cl = C.link.clutter_loss_db;
sf = C.link.shadow_fading_db;

rows(end+1,:) = {'GEO-01','slant range from the 600 km / 50 deg geometry (eq 6.6-3)', ...
    'm', d, 'eq (6.6-3)', 'TR 38.811 p48'};
rows(end+1,:) = {'GEO-02','absolute satellite propagation delay d/c', ...
    'ms', prop_delay*1e3, 'not covered by the CP', 'derived'};
rows(end+1,:) = {'GEO-03','free space path loss at 2 GHz (eq 6.6-2)', ...
    'dB', fspl, 'eq (6.6-2)', 'TR 38.811 p48'};
rows(end+1,:) = {'GEO-04','basic path loss PL_b = FSPL + CL + SF (eq 6.6-4, SF at its mean)', ...
    'dB', fspl + cl, 'eq (6.6-4)', 'TR 38.811 p48-49'};
rows(end+1,:) = {'GEO-05','slant range / propagation delay / FSPL / PL_b summary', ...
    'summary', sprintf('d=%.3f km, delay=%.4f ms, FSPL=%.3f dB, PL_b=%.3f dB', ...
    d/1e3, prop_delay*1e3, fspl, fspl+cl), '-', '-'};

% ---- the receiver figure of merit ---------------------------------------
gt_nopol = C.link.gt_dbi_per_k_nopol;
gt_pol   = C.link.gt_dbi_per_k;
rows(end+1,:) = {'RX-01','UE G/T without the polarisation mismatch (Table 4.4-1 NOTE 1)', ...
    'dB/K', gt_nopol, -33.6, 'TR 38.811 p20'};
rows(end+1,:) = {'RX-02','UE G/T with the 3 dB polarisation mismatch (Table 4.4-1 NOTE 2)', ...
    'dB/K', gt_pol, -36.6, 'TR 38.811 p20'};
rows(end+1,:) = {'RX-03','noise power in the occupied band (N0 + 10log10(B) + NF)', ...
    'dBm', N0_dBmHz + 10*log10(B_MHz*1e6) + C.link.ue_noise_figure_db, ...
    'external N0', 'ITU-R kT0 at 290 K (declared)'};

% ---- the achieved C/N with the standard's EIRP reference -----------------
%   C/N = EIRP_density[dBW/MHz] + G/T[dB/K] - L[dB] + 228.6 - 60
%   (228.6 dB-Hz is kT0 in dB-Hz; the -60 dB converts the MHz-wide
%   EIRP density into the Hz-wide noise bandwidth, and the two cancel
%   because the noise also scales with the bandwidth.)
eirp_ref = C.link.sat_eirp_dbw_per_mhz;
cn_ref_nopol = eirp_ref + gt_nopol - (fspl + cl) + 228.6 - 60;
cn_ref_pol   = eirp_ref + gt_pol   - (fspl + cl) + 228.6 - 60;
rows(end+1,:) = {'LINK-01','whole-band C/N with the Annex A EIRP reference, no polarisation mismatch', ...
    'dB', cn_ref_nopol, 'EIRP 36 dBW/MHz (Table A-1)', 'TR 38.811 p125'};
rows(end+1,:) = {'LINK-02','whole-band C/N with the Annex A EIRP reference and the 3 dB polarisation mismatch', ...
    'dB', cn_ref_pol, 'EIRP 36 dBW/MHz (Table A-1)', 'TR 38.811 p125'};
rows(end+1,:) = {'LINK-03','shadow fading margin at 1 sigma (dense urban S-band NLOS, 50 deg)', ...
    'dB', sf, 'Table 6.6.2-1', 'TR 38.811 p49'};
rows(end+1,:) = {'LINK-04','EIRP spectral density needed for C/N = 10 dB (with the polarisation mismatch)', ...
    'dBW/MHz', 10 - gt_pol + (fspl + cl) - 168.6, 'C/N 10 dB (declared target)', 'derived'};
rows(end+1,:) = {'LINK-05','EIRP spectral density needed for C/N = 10 dB (no polarisation mismatch)', ...
    'dBW/MHz', 10 - gt_nopol + (fspl + cl) - 168.6, 'C/N 10 dB (declared target)', 'derived'};
rows(end+1,:) = {'LINK-06','EIRP spectral density gap with respect to the Annex A reference (polarisation matched)', ...
    'dB', (10 - gt_pol + (fspl + cl) - 168.6) - eirp_ref, '0 dB would close', 'derived'};

% ---- the pilot SNR versus the whole-band SNR ---------------------------
%   The pilot SNR is the whole-band C/N plus the processing gain of the
%   pilot grid, less the pilot's share of the frame power.
npilot = C.waveform.useful_samples;
rows(end+1,:) = {'PILOT-01','processing gain of a full-frame pilot grid (10log10 of the pilot cells)', ...
    'dB', 10*log10(npilot), '-', 'derived'};
rows(end+1,:) = {'PILOT-02','pilot SNR with the Annex A EIRP reference (full-frame pilot, polarisation matched)', ...
    'dB', cn_ref_pol + 10*log10(npilot), 'whole-band C/N + processing gain', 'derived'};

% ---- the parametric table of the required EIRP --------------------------
targets = [0 5 10 15 20];
for i = 1:numel(targets)
    rows(end+1,:) = {sprintf('REQ-%02d', i), ...
        sprintf('required EIRP spectral density for C/N = %d dB (polarisation matched)', targets(i)), ...
        'dBW/MHz', targets(i) - gt_pol + (fspl + cl) - 168.6, ...
        'declared target', 'derived'};
end

ns_write_csv(fullfile(round_dir,'results','link_budget.csv'), ...
    {'item','description','unit','value','reference','source'}, rows);
fprintf('link budget written: %d rows\n', numel(rows));
end
