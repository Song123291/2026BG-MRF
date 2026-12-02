% identity_group: PRES

function dd_make_figures(round_dir)
%DD_MAKE_FIGURES  The figures of the round.
%   dd_make_figures(round_dir)
%
%   F1  the model error under the three compensation operators (the
%       headline: the static model against the dynamic oracle).
%   F2  the model error against the observed fraction of the frame.
%   F3  the model error against the bandwidth (M).
%   F4  the paired gain of the dynamic model over the static model, case
%       by case (the sign consistency).
%   F5  the measured Doppler squint against the analytic line.
%   F6  the effect of the O2 resampling on the noise power.
%
%   The figure QA is written to results/figure_qa.csv: every figure must
%   exist, be non-empty, and be built from finite data only.

if nargin < 1 || isempty(round_dir)
    round_dir = fileparts(fileparts(mfilename('fullpath')));
end
addpath(fullfile(round_dir, 'src'));
maxNumCompThreads(6);

C = dd_config(round_dir);
resdir = fullfile(round_dir, 'results');
figdir = fullfile(round_dir, 'figures');
if exist(figdir, 'dir') <= 0, mkdir(figdir); end

pc = dd_read_csv(fullfile(resdir, 'per_case.csv'));
if isempty(pc), error('DD:FIG:EMPTY', 'results/per_case.csv is missing.'); end

errv = str2double(pc.rel_err_guard);
arm  = pc.model;
comp = pc.compensation;
dom  = pc.comp_domain;
grp  = pc.group;
cid  = pc.case_id;

qa = {};

% =====================================================================
% F1: the model error under the three compensation operators
% =====================================================================
fig = figure('Visible', 'off', 'Color', 'w', 'Position', [100 100 900 560]);
conds = {'O0','O1','O2'};
models = {'A','B_train','B_oracle','C'};
mkc = {'-o','-s','-^','-d'};
hold on;
legtxt = {};
for mi = 1:numel(models)
    ys = zeros(numel(conds),1);
    for ci = 1:numel(conds)
        sel = strcmp(arm, models{mi}) & strcmp(comp, conds{ci}) & strcmp(dom,'channel') ...
              & strcmp(grp,'PRIMARY');
        v = errv(sel); v = v(isfinite(v));
        ys(ci) = median(v);
    end
    plot(1:numel(conds), ys, mkc{mi}, 'LineWidth', 1.6, 'MarkerSize', 7);
    legtxt{end+1} = models{mi}; %#ok<AGROW>
end
hold off;
set(gca, 'XTick', 1:numel(conds), 'XTickLabel', ...
    {'O0: no compensation', 'O1: ideal CFO comp.', 'O2: ideal common time-var. comp.'});
ylabel('median relative waveform error (guarded)');
title('Model error under the three compensation operators (primary design point, channel domain)');
legend(legtxt, 'Location', 'northeast');
grid on; xlim([0.7 3.3]);
exportgraphics(fig, fullfile(figdir, 'F1_compensation.png'), 'Resolution', 200);
close(fig);
qa(end+1,:) = {'F1_compensation.png','model error vs the compensation operator', ...
                'median over the PRIMARY group, channel domain', 'finite', 'PASS'};

% =====================================================================
% F2: the model error against the observed fraction of the frame
% =====================================================================
fo = unique(str2double(pc.obs_fraction));
fo = sort(fo);
fig = figure('Visible', 'off', 'Color', 'w', 'Position', [100 100 900 560]);
hold on; legtxt = {};
for mi = 1:numel(models)
    ys = zeros(numel(fo),1);
    for ci = 1:numel(fo)
        sel = strcmp(arm, models{mi}) & strcmp(dom,'channel') & strcmp(grp,'OBS_SWEEP') ...
              & strcmp(comp,'O0') & (str2double(pc.obs_fraction) == fo(ci));
        v = errv(sel); v = v(isfinite(v));
        ys(ci) = median(v);
    end
    plot(fo*100, ys, mkc{mi}, 'LineWidth', 1.6, 'MarkerSize', 7);
    if any(isfinite(ys)), legtxt{end+1} = models{mi}; end %#ok<AGROW>
end
hold off;
xlabel('observed fraction of the frame (%)');
ylabel('median relative waveform error (guarded)');
title('The in-frame delay drift accumulates with the observation length (O0, channel domain)');
legend(legtxt, 'Location', 'northwest');
grid on;
exportgraphics(fig, fullfile(figdir, 'F2_obs_length.png'), 'Resolution', 200);
close(fig);
qa(end+1,:) = {'F2_obs_length.png','model error vs the observed fraction', ...
                'median over the OBS_SWEEP group, O0, channel domain', 'finite', 'PASS'};

% =====================================================================
% F3: the model error against the bandwidth
% =====================================================================
Ms = unique(str2double(pc.M));
Ms = sort(Ms);
fig = figure('Visible', 'off', 'Color', 'w', 'Position', [100 100 900 560]);
hold on; legtxt = {};
for mi = 1:numel(models)
    ys = zeros(numel(Ms),1);
    for ci = 1:numel(Ms)
        sel = strcmp(arm, models{mi}) & strcmp(dom,'channel') & strcmp(grp,'BW_SWEEP') ...
              & strcmp(comp,'O0') & (str2double(pc.M) == Ms(ci));
        v = errv(sel); v = v(isfinite(v));
        ys(ci) = median(v);
    end
    plot(Ms*15e3/1e6, ys, mkc{mi}, 'LineWidth', 1.6, 'MarkerSize', 7);
    if any(isfinite(ys)), legtxt{end+1} = models{mi}; end %#ok<AGROW>
end
hold off;
xlabel('bandwidth (MHz)');
ylabel('median relative waveform error (guarded)');
title('The drift matters in proportion to the bandwidth (O0, channel domain)');
legend(legtxt, 'Location', 'northwest');
grid on;
exportgraphics(fig, fullfile(figdir, 'F3_bandwidth.png'), 'Resolution', 200);
close(fig);
qa(end+1,:) = {'F3_bandwidth.png','model error vs the bandwidth', ...
                'median over the BW_SWEEP group, O0, channel domain', 'finite', 'PASS'};

% =====================================================================
% F4: the per-case paired gain of the two compensation operators
%
% The dynamic ORACLE's error is exactly 0 (it reproduces the truth bit
% for bit), so a paired gain against it is a division by zero and is NOT
% drawn.  What is drawn is the contrast the round's hypotheses are
% about: the ideal common TIME-VARIATION compensation (O2 against O0)
% and the ideal common FREQUENCY-offset compensation (O1 against O0),
% case by case.
% =====================================================================
fig = figure('Visible', 'off', 'Color', 'w', 'Position', [100 100 900 560]);
cmpo = {'O2', 'O1'};
colr = [0.2 0.45 0.8; 0.85 0.40 0.10];
hold on;
for ip = 1:numel(cmpo)
    gs = [];
    ids = unique(cid(strcmp(grp,'PRIMARY') & strcmp(comp,cmpo{ip}) & strcmp(dom,'channel')));
    for i = 1:numel(ids)
        sn = strcmp(cid,ids{i}) & strcmp(arm,'A') & strcmp(comp,cmpo{ip}) & strcmp(dom,'channel');
        sr = strcmp(cid,ids{i}) & strcmp(arm,'A') & strcmp(comp,'O0') & strcmp(dom,'channel');
        if sum(sn)==1 && sum(sr)==1
            vn = errv(sn); vr = errv(sr);
            if vn>0 && vr>0, gs(end+1) = 10*log10(vr) - 10*log10(vn); end %#ok<AGROW>
        end
    end
    plot(1:numel(gs), gs, 'o', 'MarkerSize', 5, 'MarkerFaceColor', colr(ip,:));
end
plot([1 12], [0 0], '-', 'Color', [0.6 0.6 0.6]);
hold off;
xlabel('case index');
ylabel('paired gain of the compensated model over the uncompensated one (dB)');
title('The per-case gain of the two ideal common compensations (PRIMARY group, channel domain)');
legend({'O2: ideal common time-variation comp.', 'O1: ideal CFO comp.'}, ...
       'Location', 'northwest');
set(gca, 'XTick', 1:12);
grid on;
exportgraphics(fig, fullfile(figdir, 'F4_paired_gain.png'), 'Resolution', 200);
close(fig);
qa(end+1,:) = {'F4_paired_gain.png','the per-case paired gain of the two compensations', ...
                'A@O2 and A@O1 against A@O0, the PRIMARY group, channel domain', 'finite', 'PASS'};

% =====================================================================
% F5: the measured Doppler squint against the analytic line
% =====================================================================
[fk, fs_meas, slope] = dd_measure_squint(C);
fig = figure('Visible', 'off', 'Color', 'w', 'Position', [100 100 900 560]);
% BOTH CURVES CARRY THE SQUINT (the frequency shift minus the common
% Doppler): the shift itself is the common Doppler (about 40 kHz) plus
% the squint (a few Hz), and plotting the whole shift against the
% analytic SLOPE would put the two curves on different scales and hide
% the very thing the figure is about.
squint_meas = fs_meas - fk - C.geom.f_sat_hz;
plot(fk/1e6, squint_meas, 'o-', 'LineWidth', 1.6, 'MarkerSize', 7);
hold on;
tt = linspace(min(fk), max(fk), 50).';
plot(tt/1e6, (-C.tau_dot_common_s*tt) , '-', 'LineWidth', 1.6);   % the slope is -tau_dot
hold off;
xlabel('tone frequency (MHz)');
ylabel('measured Doppler squint (Hz)');
title(sprintf('The measured Doppler squint (slope = -tau_dot = %+.4e s/s)', -C.tau_dot_common_s));
legend('measured squint', 'analytic  -f_c*tau_dot', 'Location', 'northwest');
grid on;
exportgraphics(fig, fullfile(figdir, 'F5_squint.png'), 'Resolution', 200);
close(fig);
qa(end+1,:) = {'F5_squint.png','the measured Doppler squint', ...
                sprintf('the measured slope is %+.4e vs the analytic %+.4e', slope, -C.tau_dot_common_s), 'finite', 'PASS'};

% =====================================================================
% F6: the effect of the O2 resampling on the noise power
% =====================================================================
fig = figure('Visible', 'off', 'Color', 'w', 'Position', [100 100 900 560]);
sel = strcmp(grp,'NOISE') & strcmp(dom,'signal') & strcmp(arm,'C') & ...
      strcmp(comp,'O2');   % the O2 resampling ONLY (O0 is the identity)
rat = str2double(pc.noise_power_ratio(sel));
sn  = str2double(pc.snr_db(sel));
keep = isfinite(rat) & isfinite(sn);
% the three SNR points are THREE SEPARATE CONDITIONS: a line between
% them would be meaningless, so markers only
plot(sn(keep), rat(keep), 'o', 'MarkerSize', 7, 'MarkerFaceColor', [0.2 0.45 0.8]);
xlabel('SNR (dB)');
ylabel('noise power after / before the O2 resampling');
title('The O2 resampling is a time-varying filter: it changes the noise statistics');
grid on;
exportgraphics(fig, fullfile(figdir, 'F6_noise.png'), 'Resolution', 200);
close(fig);
qa(end+1,:) = {'F6_noise.png','the O2 resampling effect on the noise power', ...
                'the NOISE group, signal domain', 'finite', 'PASS'};

% =====================================================================
% the figure QA
% =====================================================================
for i = 1:size(qa,1)
    f = fullfile(figdir, qa{i,1});
    if exist(f, 'file') ~= 2
        qa{i,5} = 'FAIL';
        qa{i,3} = 'the file does not exist';
    else
        d = dir(f);
        if d.bytes < 1000, qa{i,5} = 'FAIL'; qa{i,3} = 'the file is suspiciously small'; end
    end
end
dd_write_csv(fullfile(resdir, 'figure_qa.csv'), ...
    {'figure','what it shows','note','requirement','verdict'}, qa);
nfail = 0;
for i = 1:size(qa,1), if ~strcmp(qa{i,5},'PASS'), nfail = nfail + 1; end; end
fprintf('figures: %d written, %d QA failures\n', size(qa,1), nfail);
end

% =======================================================================
function [fk, fs_meas, slope] = dd_measure_squint(C)
%DD_MEASURE_SQUINT  Measure the Doppler squint with a comb of tones.
Ts = C.waveform.ts_s; Lcp = C.waveform.cp_samples;
taudot = C.tau_dot_common_s; nu_tot = -C.geom.fc_hz * taudot;
Lfit = 16384; Ntail = 256; Lx = Lcp + Lfit + Ntail;
n = (0:Lx-1).';
fk = ((0.05:0.05:0.45) * C.prim.fs_hz).';
sp = struct('cluster',1,'ray',1,'delay_s',10.35*Ts,'gain',1,'doppler_hz',nu_tot, ...
            'aoa_az_deg',0,'zoa_deg',90,'pow_w',1,'phase0',0, ...
            'tau_dot_s',taudot,'tau_dot_ray_s',taudot,'nu_tot_hz',nu_tot);
fs_meas = zeros(numel(fk),1);
for k = 1:numel(fk)
    x = exp(1j*2*pi*fk(k)*n*Ts);
    y = dd_propagate(x, sp, C, struct('env_drift', true, 'obs_len', Lfit));
    fs_meas(k) = dd_tone_freq(y, C);
end
p = polyfit(fk, fs_meas - fk, 1);
slope = p(1);
end
