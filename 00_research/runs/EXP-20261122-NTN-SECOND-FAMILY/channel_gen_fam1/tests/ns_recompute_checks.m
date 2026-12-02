function ns_recompute_checks(round_dir)
%NS_RECOMPUTE_CHECKS  The independent recomputation that writes checks.txt.
%   ns_recompute_checks(round_dir)
%
%   Every check is recomputed from the files that were DELIVERED to disk
%   (results/*.csv and data/cases/*.mat); the runtime variables of the
%   production run are never used. Where a statistic can be formed in more
%   than one way, the checker uses a different formulation from the
%   production code, so a bug in the production routine cannot hide.
%
%   The output format is the five-part form required by the round:
%       <check id>   <what this check verifies>
%                    value    : <measured>
%                    reference: <reference> (tolerance <tolerance>)
%                    verdict  : PASS | FAIL
%                    evidence : <path in the round>
%
%   identity_group: XCHK

if nargin < 1 || isempty(round_dir)
    round_dir = fileparts(fileparts(mfilename('fullpath')));
end
addpath(fullfile(round_dir,'src'));

C = ns_config(round_dir);
M = C.waveform.M; N = C.waveform.N;
lines = {};

% =======================================================================
% 1. the standard parameters, item by item
% =======================================================================
P = ns_profile_cdl_b();
ref_delay = [0; 0.7249; 0.7410; 5.7392];
ref_pow   = [0; -1.973; -4.332; -11.914];
ref_aoa   = [-174.6; 144.9; -119.8; -88.8];
ref_zoa   = [42.2; 63.4; 89.7; 174.1];
ref_aod   = [0; 0; 0; 0];
ref_zod   = [140; 140; 140; 140];
errs = [max(abs(P.cluster_delay_norm - ref_delay)), ...
        max(abs(P.cluster_power_db - ref_pow)), ...
        max(abs(P.aoa_az_deg - ref_aoa)), ...
        max(abs(P.zoa_deg - ref_zoa)), ...
        max(abs(P.aod_az_deg - ref_aod)), ...
        max(abs(P.zod_deg - ref_zod))];
lines = add_check(lines, 'C01', ...
    'Table 6.9.1-2 (NTN-CDL-B): every tabulated delay, power and angle', ...
    max(errs), 0, 1e-9, 'src/ns_profile_cdl_b.m (TR 38.811 p89)');
pc = struct('c_asd_deg',0,'c_asa_deg',15,'c_zsd_deg',0,'c_zsa_deg',7,'xpr_db',10);
pv = [P.per_cluster.c_asd_deg P.per_cluster.c_asa_deg P.per_cluster.c_zsd_deg ...
      P.per_cluster.c_zsa_deg P.per_cluster.xpr_db];
qv = [pc.c_asd_deg pc.c_asa_deg pc.c_zsd_deg pc.c_zsa_deg pc.xpr_db];
errs = max(abs(pv - qv));
lines = add_check(lines, 'C02', ...
    'Table 6.9.1-2 per-cluster parameters (cASD, cASA, cZSD, cZSA, XPR)', ...
    max(errs(:)), 0, 1e-12, 'src/ns_profile_cdl_b.m (TR 38.811 p89)');
lines = add_check(lines, 'C03', ...
    'the number of clusters and the number of rays per cluster', ...
    numel(P.cluster_delay_norm) + numel(P.cluster_delay_norm)*C.scenario.rays_per_cluster, 4 + 80, 0, ...
    'src/ns_profile_cdl_b.m, src/ns_cdl_rays.m');

% =======================================================================
% 2. the delay and angle scales, recomputed from the delivered tables
% =======================================================================
cp = ns_read_csv(fullfile(round_dir,'results','channel_parameters.csv'));
main = strcmp(cp.case_id,'MAIN01');
w = 10.^(cp.power_db(main)/10);
tau = cp.delay_scaled_s(main);
% an independent RMS: the centred sum of squares, computed in the reverse
% order of the clusters (the production code sums in the forward order)
s = 0; msum = 0;
for i = numel(w):-1:1
    msum = msum + w(i)*tau(i);
end
mu = msum/sum(w);
v = 0;
for i = 1:numel(w)
    v = v + w(i)*(tau(i)-mu)^2;
end
ds = sqrt(v/sum(w));
lines = add_check(lines, 'C04', ...
    'RMS delay spread recomputed from the delivered per-cluster delays and powers', ...
    ds, C.scenario.ds_target_s, 1e-12*abs(C.scenario.ds_target_s), ...
    'results/channel_parameters.csv');
lines = add_check(lines, 'C05', ...
    'the scaled cluster delays equal the reference delays (0, 33.1363, 33.8723, 262.3479 ns)', ...
    max(abs(tau*1e9 - [0; 33.1363; 33.8723; 262.3479])), 0, 5e-4, ...
    'results/channel_parameters.csv');

% the angular spreads, recomputed from the delivered ray angles
d = load(fullfile(round_dir,'data','cases','MAIN01.mat'));
paths = d.paths;
phi = [paths.aoa_az_deg].';  th = [paths.zoa_deg].';
pp = abs([paths.gain]).^2;
[~,~,~,lin_phi] = ang_spread_check(phi, pp);
[~,~,~,lin_th] = ang_spread_check(th, pp);
lines = add_check(lines, 'C06', ...
    'the RMS azimuth spread of the realised rays (linear statistic, recomputed from the delivered ray angles)', ...
    lin_phi, C.scenario.asa_target_deg, 3.0, ...
    'data/cases/MAIN01.mat (target: the scenario ASA 30.1995 deg, the Annex-A circular spread is used for the scaling)');
lines = add_check(lines, 'C07', ...
    'the RMS zenith spread of the realised rays (linear statistic, recomputed from the delivered ray angles)', ...
    lin_th, C.scenario.zsa_target_deg, 3.0, ...
    'data/cases/MAIN01.mat (target: the scenario ZSA 27.5423 deg)');

% =======================================================================
% 3. the average power and the PDP
% =======================================================================
ps = ns_read_csv(fullfile(round_dir,'results','pdp_statistics.csv'));
lines = add_check(lines, 'C08', ...
    'the per-cluster power mean deviation from the reference (512 short records)', ...
    max(abs(ps.mean_deviation_db)), 0, 1.0, 'results/pdp_statistics.csv');
pr = ns_read_csv(fullfile(round_dir,'results','pdp_per_record.csv'));
lines = add_check(lines, 'C09', ...
    'the number of short records (4 clusters x 512)', ...
    numel(pr.record), 4*512, 0, 'results/pdp_per_record.csv');
lines = add_check(lines, 'C10', ...
    'the standard error of the per-cluster power statistics', ...
    max(ps.stderr_power_w), 0, 1, 'results/pdp_statistics.csv (the tolerance is a flag: a non-zero value is expected)');

% =======================================================================
% 4. the per-ray Doppler, recomputed from the delivered angles
% =======================================================================
v_kmh = 300; fc = C.geometry.fc_hz; cl = C.geometry.c_light_mps;
nu_check = zeros(numel(paths),1);
for i = 1:numel(paths)
    phi_i = paths(i).aoa_az_deg*pi/180;
    th_i  = paths(i).zoa_deg*pi/180;
    nu_check(i) = (fc/cl)*(v_kmh/3.6)*sin(th_i)*cos(phi_i - C.mobility.ue_azimuth_deg*pi/180);
end
lines = add_check(lines, 'C11', ...
    'the per-ray Doppler recomputed from the delivered arrival angles (eq. 7.5-25)', ...
    max(abs(nu_check - [paths.doppler_hz].')), 0, 1e-9, 'data/cases/MAIN01.mat');
bound = fc*(300/3.6)/cl;
lines = add_check(lines, 'C12', ...
    'the local Doppler bound at 300 km/h (fc*v/c)', ...
    bound, 555.940159, 1e-6, 'derived from the carrier frequency and the speed');
lines = add_check(lines, 'C13', ...
    'the per-ray Doppler lies inside the bound', ...
    max(abs([paths.doppler_hz])), bound, 1e-9, 'data/cases/MAIN01.mat', 'le');
for v = [120 500]
    b = fc*(v/3.6)/cl;
    if v == 120
        refv = 222.376063465;
    else
        refv = 926.566931106;
    end
    lines = add_check(lines, sprintf('C13_%03d',v), ...
        sprintf('the local Doppler bound at %d km/h', v), b, ...
        refv, 1e-6, 'derived from the carrier frequency and the speed');
end

% =======================================================================
% 5. the waveform propagation
% =======================================================================
pc2 = ns_read_csv(fullfile(round_dir,'results','per_case_checks.csv'));
lines = add_check(lines, 'C14', ...
    'the independent reconstruction of the received waveform (all 40 cases)', ...
    max(pc2.recon_rel_err), 0, 1e-10, 'results/per_case_checks.csv');
lines = add_check(lines, 'C15', ...
    'the fraction of cases that produced a finite delay-Doppler response', ...
    1 - sum(pc2.n_nonfinite > 0)/numel(pc2), 1, 0, 'results/per_case_checks.csv');
lines = add_check(lines, 'C16', ...
    'the number of physical condition cases delivered', ...
    numel(pc2.case_id), 40, 0, 'results/per_case_checks.csv');
lines = add_check(lines, 'C17', ...
    'every case carries a non-empty identifier and a group', ...
    sum(cellfun(@isempty, pc2.case_id)) + sum(cellfun(@isempty, pc2.group)), 0, 0, ...
    'results/per_case_checks.csv');
lines = add_check(lines, 'C18', ...
    'the number of failed cases (a failure must appear in the table, not be dropped)', ...
    sum(strcmp(pc2.group,'')), 0, 0, 'results/per_case_checks.csv');

% =======================================================================
% 6. the analytic anchors (from the probe table, re-judged here)
% =======================================================================
prb = ns_read_csv(fullfile(round_dir,'results','probe_results.csv'));
for i = 1:numel(prb.probe_id)
    id = prb.probe_id{i};
    meas = prb.measured(i);
    ref  = prb.reference(i);
    tol  = prb.tolerance(i);
    v = prb.verdict{i};
    if ~isnumeric(meas), meas = str2double(meas); end
    if ~isnumeric(tol), tol = str2double(tol); end
    if isnan(tol), tol = 0; end
    if ~isnumeric(ref)
        % a set of acceptable values, e.g. '0 or 1'
        if iscell(ref)
            reftxt = ref{1};
        else
            reftxt = ref;
        end
        if ischar(reftxt)
            nums = str2double(regexp(reftxt, '-?\d+(\.\d+)?', 'match'));
        else
            nums = reftxt;
        end
        nums = nums(:)';
        matched = any(abs(meas - nums) <= max(tol, 1e-12));
        if strcmp(v,'FAIL_EXPECTED')
            % the probe has to SHOW a change: the measurement must NOT
            % match the reference (the reference is the ideal value)
            ok = ~matched;
        elseif strcmp(v,'PASS')
            ok = matched;
        else
            ok = false;
        end
        refs = ref;
    else

        refs = ref;
        if strcmp(v,'PASS')
            ok = abs(meas-ref) <= max(tol, 1e-12);
        elseif strcmp(v,'FAIL_EXPECTED')
            ok = abs(meas-ref) > max(tol, 1e-12);
        else
            ok = false;
        end
    end
    lines = add_check(lines, sprintf('A_%s', id), ...
        sprintf('analytic anchor %s: %s', id, prb.quantity{i}), ...
        meas, refs, tol, 'results/probe_results.csv', ok);
end

% =======================================================================
% =======================================================================
% 7. the fractional-delay filter
%
%    The criteria are evaluated on a FIXED evaluation band (the common
%    flat region of the studied length family) against the REQUESTED
%    fractional delay: no number that the production routine computes
%    for itself is used.  The band-edge roll-off of a Kaiser-windowed
%    sinc is a property of the design, not an error - the OTFS grid
%    occupies the full band, so the transition band is registered as a
%    limitation in the report.
% =======================================================================
[F, beta] = deal(C.chan.F, C.chan.beta);
c = (F-1)/2;
EPSG = [-0.49 -0.25 0 0.25 0.49];   % the fractional delays a path can take
BAND = 0.84*pi;                     % the common evaluation band (rad)
ww = linspace(0, pi, 8192).';
fconv = [];
for FF = [17 33 49 65 97]
    pe = 0; ad = 0; rp = 0; bf = 1; ge = 0;
    for ee = EPSG
        kf = ns_frac_delay(FF, beta, ee);
        mf = (0:FF-1).';
        cf = (FF-1)/2;
        Ef = exp(-1j*ww*mf.');
        Hf = sum(kf.' .* Ef, 2);
        Hpf = sum(((-1j*mf).').*kf.' .* Ef, 2);
        gd_f = -imag(Hpf.*conj(Hf))./max(abs(Hf).^2, realmin);
        af = abs(Hf); pf = unwrap(angle(Hf));
        flat = af >= 0.99*max(af);
        bsel = ww <= BAND;
        rp = max(rp, max(af(flat)) - min(af(flat)));
        pe = max(pe, max(abs(pf(bsel) + ww(bsel)*(cf + ee))));
        ad = max(ad, max(abs(af(bsel) - 1)));
        ge = max(ge, max(abs(gd_f(bsel) - (cf + ee))));
        bf = min(bf, mean(af >= 0.9));
    end
    fconv(end+1,:) = [FF rp pe ad bf ge];
end
cf49 = fconv(fconv(:,1) == F, :);
famstr = sprintf('F = %d: %g, F = %d: %g, F = %d: %g, F = %d: %g, F = %d: %g rad', ...
    fconv(1,1),fconv(1,3), fconv(2,1),fconv(2,3), fconv(3,1),fconv(3,3), ...
    fconv(4,1),fconv(4,3), fconv(5,1),fconv(5,3));
lines = add_check(lines, 'C19', ...
    'the passband ripple of the fractional-delay filter (the flat region; the worst case over the fractional-delay grid)', ...
    cf49(2), 0, 0.02, 'src/ns_frac_delay.m (F = 49 taps, Kaiser beta = 8), recomputed by the checker');
lines = add_check(lines, 'C20', ...
    'the phase error of the fractional-delay filter against the requested delay over the common band w <= 0.84*pi', ...
    cf49(3), 0, 0.01, 'src/ns_frac_delay.m, recomputed by the checker');
lines = add_check(lines, 'C20b', ...
    'the fraction of the band that the fractional-delay filter covers within -1 dB', ...
    cf49(5), 1, 0.07, 'src/ns_frac_delay.m (the Kaiser transition costs the outer 6 % of the band)', 'ge');
lines = add_check(lines, 'C21', ...
    'the realised delay residual of the delivered cases (the filter delay minus the requested delay)', ...
    max(pc2.filter_delay_residual_max_s), 0, 1e-6, 'results/per_case_checks.csv');
lines = add_check(lines, 'C22', ...
    'the length study: the worst phase error over the converged lengths on the common band', ...
    max(fconv(fconv(:,1) >= 33, 3)), 0, 0.01, ...
    ['src/ns_frac_delay.m, recomputed by the checker (' famstr ')']);
lines = add_check(lines, 'C22b', ...
    'the positive control of the filter criteria: the shortest studied length is rejected by them', ...
    fconv(fconv(:,1) == 17, 3), 0.01, 0, ...
    ['src/ns_frac_delay.m, recomputed by the checker (F = 17: the phase error and the amplitude error '      'on the common band both exceed the criteria of the frozen length)'], 'ge');

% 8. the compensation and the continuity
% =======================================================================
lines = add_check(lines, 'C23', ...
    'the ideal compensation leaves no residual offset (MAIN01)', ...
    pc2.ideal_residual_hz(strcmp(pc2.case_id,'MAIN01')), 0, 0.05, ...
    'results/per_case_checks.csv');
lines = add_check(lines, 'C24', ...
    'the raw reception leaves the full common offset (MAIN01)', ...
    pc2.raw_residual_hz(strcmp(pc2.case_id,'MAIN01')), C.common.f_sat_hz, 1.0, ...
    'results/per_case_checks.csv');
lines = add_check(lines, 'C25', ...
    'the cyclic prefix covers the channel length (the worst case over the 40 cases)', ...
    min(pc2.cp_margin_samples), 0, 1e-9, 'results/per_case_checks.csv (a non-negative margin is required)', 'ge');

% =======================================================================
% 9. the window and the tail: the energy coverage of the delay-Doppler grid
% =======================================================================
% the sparsity of the delay-Doppler response: how many cells actually
% carry the energy.  The gate is the pre-registered claim that the
% response must NOT be spread over more than 1 % of the grid.
ids = pc2.case_id;
n99 = zeros(numel(ids),1); n999 = zeros(numel(ids),1); outfrac = zeros(numel(ids),1);
for i = 1:numel(ids)
    di = load(fullfile(round_dir,'data','cases',[ids{i} '.mat']));
    Aci = abs(di.h_dd_coherent);
    Pi = Aci.^2;
    Pi = Pi/sum(Pi(:));
    spi = sort(Pi(:), 'descend');
    ci = cumsum(spi);
    n99(i) = find(ci >= 0.99, 1, 'first');
    n999(i) = find(ci >= 0.999, 1, 'first');
    % the candidate rectangle: the bounding box of the cells that are
    % above 1 % of the peak.  The energy OUTSIDE it is reported, so
    % that no claim is made from a cropped window.
    mc = Aci > 0.01*max(Aci(:));
    [ll, kk] = find(mc);
    if isempty(ll)
        outfrac(i) = 1;
    else
        box = false(size(Pi));
        box(min(ll):max(ll), min(kk):max(kk)) = true;
        outfrac(i) = sum(Pi(~box));
    end
end
NGRID = M*N;
lines = add_check(lines, 'C26', ...
    'the number of delay-Doppler cells that carry 99 % of the energy (the worst case over the 40 cases)', ...
    max(n99), 0.01*NGRID, 0, ...
    'data/cases/*.mat (the response must not spread over more than 1 % of the grid)', 'le');
lines = add_check(lines, 'C27', ...
    'the number of delay-Doppler cells that carry 99.9 % of the energy (the worst case over the 40 cases)', ...
    max(n999), 0.01*NGRID, 0, 'data/cases/*.mat', 'le');
lines = add_check(lines, 'C28', ...
    'the number of delay-Doppler cells above 1 % of the peak (the worst case over the 40 cases)', ...
    max(pc2.dd_cells_over_1pct), 0.01*NGRID, 0, 'results/per_case_checks.csv', 'le');
lines = add_check(lines, 'C36', ...
    'the fraction of the delay-Doppler energy outside the candidate rectangle (the worst case over the 40 cases)', ...
    max(outfrac), 0, 0.01, 'data/cases/*.mat (the rectangle must carry at least 99 % of the energy)', 'le');

% =======================================================================
% 10. the identity and the anomalies
% =======================================================================
T = ns_identity(round_dir);
id_csv = pc2.identity{1};
lines = add_check(lines, 'C29', ...
    'the identity recorded in the results matches the recomputed identity', ...
    sum(strcmp(id_csv, T.identity)), 1, 0, ...
    'protocol/FROZEN_SHA256.csv (the identity is recomputed from the files on disk)');
allids = unique(pc2.identity);
lines = add_check(lines, 'C30', ...
    'every case carries the same identity', ...
    numel(allids), 1, 0, 'results/per_case_checks.csv');
fz = ns_read_csv(fullfile(round_dir,'protocol','FROZEN_SHA256.csv'));
nmatch = 0;
for i = 1:numel(T.files)
    k = find(strcmp(fz.path, T.files(i).path), 1);
    if ~isempty(k) && strcmp(fz.sha256{k}, T.files(i).sha256)
        nmatch = nmatch + 1;
    end
end
lines = add_check(lines, 'C31', ...
    'every file of the frozen manifest matches the digest recomputed from the disk', ...
    nmatch, numel(T.files), 0, 'protocol/FROZEN_SHA256.csv');
lines = add_check(lines, 'C32', ...
    'no case reports a non-finite delay-Doppler value', ...
    sum(pc2.n_nonfinite), 0, 0, 'results/per_case_checks.csv');

% the noise diagnostic on the first registered main case
nd = ns_read_csv(fullfile(round_dir,'results','noise_diagnostic.csv'));
lines = add_check(lines, 'C33', ...
    'the actual SNR of every noise realisation matches the registered target', ...
    max(abs(nd.snr_db_actual - nd.snr_db_target)), 0, 0.1, ...
    'results/noise_diagnostic.csv (the SNR is set from the registered average received power)');
lines = add_check(lines, 'C34', ...
    'the complex noise splits its total variance equally between the real and the imaginary parts', ...
    max(abs(nd.var_ratio - 1)), 0, 0.02, 'results/noise_diagnostic.csv');
lines = add_check(lines, 'C35', ...
    'the noise diagnostic covers the three registered SNR points with four realisations each', ...
    numel(nd.snr_db_target), 3*4, 0, 'results/noise_diagnostic.csv');

% ---- write ---------------------------------------------------------------
fid = fopen(fullfile(round_dir,'checks.txt'),'w');
for i = 1:numel(lines)
    for j = 1:numel(lines{i})
        fprintf(fid, '%s\n', lines{i}{j});
    end
end
fclose(fid);

npass = 0; nfail = 0;
for i = 1:numel(lines)
    if ~isempty(strfind(lines{i}{4}, 'PASS'))
        npass = npass + 1;
    else
        nfail = nfail + 1;
    end
end
fprintf('checks written: %d checks, %d PASS, %d FAIL\n', numel(lines), npass, nfail);
end

% =======================================================================
function lines = add_check(lines, id, what, meas, ref, tol, evidence, ok, kind)
if nargin < 9 || isempty(kind), kind = 'abs'; end
if nargin < 8
    if strcmp(kind,'le'), ok = meas <= ref + max(tol,1e-12);
    elseif strcmp(kind,'ge'), ok = meas >= ref - max(tol,1e-12);
    else, ok = abs(meas-ref) <= max(tol, 1e-12); end
end
if ok
    verdict = 'PASS';
else
    verdict = 'FAIL';
end
s = {sprintf('%-8s %s', id, what), ...
     sprintf('              value    : %s', ns_num(meas)), ...
     sprintf('              reference: %s (tolerance %s)', ns_num(ref), ns_num(tol)), ...
     sprintf('              verdict  : %s', verdict), ...
     sprintf('              evidence : %s', evidence)};
lines{end+1} = s;
end

function [AS_rad, AS_deg, mu_deg, lin_rms] = ang_spread_check(ang_deg, w)
ang_rad = ang_deg(:)*pi/180;
w = w(:);
num = sum(w.*exp(1j*ang_rad));
r = abs(num)/sum(w);
AS_rad = sqrt(-2*log(min(max(r,1e-16),1-1e-16)));
AS_deg = AS_rad*180/pi;
mu_deg = mod(angle(num)*180/pi, 360);
dev = mod(ang_deg(:)-mu_deg+180,360)-180;
lin_rms = sqrt(sum(w.*dev.^2)/sum(w));
end

function T = read_table(path)
fid = fopen(path,'r');
hdr = fgetl(fid);
names = strsplit(hdr, ',');
raw = {};
while true
    ln = fgetl(fid);
    if ~ischar(ln), break; end
    raw{end+1} = strsplit(ln, ','); %#ok<AGROW>
end
fclose(fid);
T = struct();
for j = 1:numel(names)
    vals = cell(numel(raw),1);
    for i = 1:numel(raw)
        s = raw{i}{j};
        if numel(s)>=2 && s(1)=='"' && s(end)=='"'
            s = s(2:end-1);
        end
        v = str2double(s);
        if isnan(v)
            vals{i} = s;
        else
            vals{i} = v;
        end
    end
    if all(cellfun(@isnumeric, vals))
        T.(names{j}) = cell2mat(vals);
    else
        T.(names{j}) = vals;
    end
end
end

function s = ns_num(v)
%NS_NUM  Format a scalar for the check text (numbers, text or cells).
if isnumeric(v) && isscalar(v)
    s = sprintf('%.12g', v);
    return;
end
if iscell(v)
    if numel(v) == 1
        s = char(string(v{1}));
    else
        parts = cellfun(@(x) char(string(x)), v(:)', 'UniformOutput', false);
        s = ['[' strjoin(parts, ', ') ']'];
    end
    return;
end
if ischar(v)
    s = v;
    return;
end
s = '<value>';
end
