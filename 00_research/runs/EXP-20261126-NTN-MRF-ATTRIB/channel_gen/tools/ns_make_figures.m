function ns_make_figures(round_dir)
%NS_MAKE_FIGURES  Stage E: the delivered figures.
%   ns_make_figures(round_dir)
%
%   FIG1  the full delay-Doppler response of the main case (expected power
%         and one pre-registered realisation) plus the two exact marginal
%         profiles (the power summed over the other axis).
%   FIG2  the local zoom of FIG1 around the occupied region.
%   FIG3  the paired 120 / 300 / 500 km/h comparison.
%   FIG4  the DS median / 10 % / 90 % comparison.
%   FIG5  the common frequency offset diagnostics.
%   FIG6  the average power delay profile and the delay-spread re-check.
%
%   WHY THE MARGINALS: the delay-Doppler response of this channel occupies
%   only a few cells out of 128 x 1024, so a heat map alone shows almost
%   nothing (that emptiness IS the result). The marginal profiles are exact
%   sums over the other axis - no smoothing, no interpolation - and they
%   show the narrow stripes quantitatively.
%
%   ORIENTATION SELF-TEST: the peak of the real delay-Doppler response
%   must lie on a path in the (delay cell, Doppler cell) plane, measured
%   against the path parameters. A symmetric reference cannot tell the
%   two axes apart, so the check uses the actual path parameters.
%
%   All heat maps use the SAME colour scale and are NOT individually
%   normalised; the numeric display floor is stated on each figure.
%
%   identity_group: PRES

if nargin < 1 || isempty(round_dir)
    round_dir = fileparts(fileparts(mfilename('fullpath')));
end
addpath(fullfile(round_dir,'src'));

C = ns_config(round_dir);
M = C.waveform.M; N = C.waveform.N;
dtau = C.waveform.ts_s; dnu = C.waveform.dnu_hz;
figDir = fullfile(round_dir,'figures');
if exist(figDir,'dir') <= 0
    mkdir(figDir);
end

% ---- the axis vectors (the DD axes are periodic, so the cells are
% ---- sorted by their SIGNED value to make the axes monotonic) -----------
delay_cell_us = (0:M-1)*dtau*1e6;
delay_ctr = delay_cell_us + 0.5*dtau*1e6;
delay_ctr(M/2+1:end) = delay_ctr(M/2+1:end) - M*dtau*1e6;
[~, kperm] = sort(delay_ctr);
delay_signed = delay_ctr(kperm);

dop_cell = (0:N-1)*dnu;
dop_ctr = dop_cell + 0.5*dnu;
dop_ctr(N/2+1:end) = dop_ctr(N/2+1:end) - N*dnu;
[~, lperm] = sort(dop_ctr);
dop_signed = dop_ctr(lperm);

% ---- the orientation self-test -------------------------------------------
d0 = load_delay_probe(round_dir);
if d0.ok
    m1 = 'PASS';
else
    m1 = 'FAIL';
end
fprintf('figure orientation self-test: %s (the DD peak is %.3f cells from the nearest path)\n', ...
    m1, d0.dist);

% ---- load the main case -------------------------------------------------
d = load(fullfile(round_dir,'data','cases','MAIN01.mat'));
h_coh = d.h_dd_coherent;
h_inc = d.h_dd_incoherent;
[ray_du, ray_dh] = rayvec(d.paths);

floor_db = -60;
floor_lin = 10^(floor_db/10);
p_exp = abs(h_inc).^2;
p_real = abs(h_coh).^2;
gmax = max(p_exp(:));
p_exp = p_exp/gmax;
p_real = p_real/gmax;
cmax = 1;

% ---- FIG1: the full response and its marginals --------------------------
fig1 = figure('Visible','off','Position',[100 100 1500 950]);
subplot(2,2,1);
draw_map(delay_signed, dop_signed, p_exp(lperm, kperm), floor_lin, cmax, ...
    'Expected power (incoherent sum over the rays), full grid', 'excess delay (us)', floor_db);
hold on; plot(ray_du, ray_dh, 'o', 'MarkerSize',2, 'MarkerFaceColor','none', ...
    'MarkerEdgeColor',[1 1 0],'LineStyle','none'); hold off;
subplot(2,2,2);
draw_map(delay_signed, dop_signed, p_real(lperm, kperm), floor_lin, cmax, ...
    'One pre-registered realisation (MAIN01), full grid', 'excess delay (us)', floor_db);
hold on; plot(ray_du, ray_dh, 'o', 'MarkerSize',2, 'MarkerFaceColor','none', ...
    'MarkerEdgeColor',[1 1 0],'LineStyle','none'); hold off;
subplot(2,2,3);
marg_delay(delay_signed, dop_signed, p_exp(lperm,kperm), p_real(lperm,kperm), ...
    floor_lin, 'Power versus excess delay (summed over the Doppler axis)');
subplot(2,2,4);
marg_doppler(delay_signed, dop_signed, p_exp(lperm,kperm), p_real(lperm,kperm), ...
    floor_lin, 'Power versus signed Doppler (summed over the delay axis)');
export_fig(fig1, figDir, 'FIG1_dd_response_full');

% ---- FIG2: the local zoom and its marginals -----------------------------
k1 = 10;
kl = 0:k1;
% kpos: the positions (in the SORTED delay order) of the selected cells;
% kperm(kpos): the same cells in the NATURAL order of the DD grid. The
% columns of the plotted array must be in the SORTED order so that they
% match the x axis.
kpos = find(ismember(kperm, kl+1));
lrows = find(abs(dop_signed) < 800);
dl = delay_signed(kpos);
pe = p_exp(lperm, kperm(kpos));
pr = p_real(lperm, kperm(kpos));
fig2 = figure('Visible','off','Position',[100 100 1500 520]);
subplot(1,3,1);
draw_map(dl, dop_signed(lrows), pe, floor_lin, cmax, ...
    'Expected power, zoom on the occupied delay cells', 'excess delay (us)', floor_db);
hold on; plot(ray_du, ray_dh, 'o', 'MarkerSize',3, 'MarkerFaceColor','none', ...
    'MarkerEdgeColor',[1 1 0],'LineStyle','none'); hold off;
subplot(1,3,2);
marg_delay(dl, dop_signed(lrows), pe, pr, floor_lin, ...
    'Power versus excess delay (zoom)');
subplot(1,3,3);
marg_doppler(dl, dop_signed(lrows), pe(lrows,:), pr(lrows,:), floor_lin, ...
    'Power versus signed Doppler (zoom)');
export_fig(fig2, figDir, 'FIG2_dd_response_zoom');

% ---- FIG3: the speed comparison -----------------------------------------
speeds = [120 300 500];
caseids = {'SPEED01_120','MAIN01','SPEED01_500'};
fig3 = figure('Visible','off','Position',[100 100 1500 520]);
for s = 1:3
    dd = load(fullfile(round_dir,'data','cases', caseids{s}));
    subplot(1,3,s);
    pp = abs(dd.h_dd_coherent).^2;
    draw_map(delay_signed, dop_signed, pp(lperm,kperm), floor_lin, cmax, ...
        sprintf('%d km/h (seed %d, one realisation)', speeds(s), dd.case_info.seed), ...
        'excess delay (us)', floor_db);
    hold on;
    [rdu, rdh] = rayvec(dd.paths);
    plot(rdu, rdh, 'o', 'MarkerSize',2, 'MarkerFaceColor','none', ...
        'MarkerEdgeColor',[1 1 0],'LineStyle','none');
    hold off;
end
export_fig(fig3, figDir, 'FIG3_speed_comparison');

% ---- FIG4: the DS comparison -------------------------------------------
dsids = {'DS01_10','MAIN01','DS01_20'};
dslab = {'DS 10 % quantile', 'DS median', 'DS 90 % quantile'};
fig4 = figure('Visible','off','Position',[100 100 1500 520]);
for s = 1:3
    dd = load(fullfile(round_dir,'data','cases', dsids{s}));
    subplot(1,3,s);
    pp = abs(dd.h_dd_coherent).^2;
    draw_map(delay_signed, dop_signed, pp(lperm,kperm), floor_lin, cmax, ...
        sprintf('%s (DS = %.4f ns)', dslab{s}, dd.case_info.ds_s*1e9), ...
        'excess delay (us)', floor_db);
    hold on;
    [rdu, rdh] = rayvec(dd.paths);
    plot(rdu, rdh, 'o', 'MarkerSize',2, 'MarkerFaceColor','none', ...
        'MarkerEdgeColor',[1 1 0],'LineStyle','none');
    hold off;
end
export_fig(fig4, figDir, 'FIG4_ds_comparison');

% ---- FIG5: the CFO diagnostics -----------------------------------------
% The branches span six decades, so the magnitudes are drawn on a log
% axis; an exactly zero residual is drawn at a stated floor and
% annotated (the floor is a display limit, not a measured value).
res = ns_read_csv(fullfile(round_dir,'results','per_case_checks.csv'));
main = strcmp(res.case_id, 'MAIN01');
fig5 = figure('Visible','off','Position',[100 100 1400 560]);
subplot(1,2,1);
vals = [res.raw_residual_hz(main), res.ideal_residual_hz(main), res.res0_hz(main), ...
        res.res_p05_hz(main), res.res_n05_hz(main), res.res_p10_hz(main), res.res_n10_hz(main)];
labs = {'RAW','IDEAL','RES0','+0.05','-0.05','+0.10','-0.10'};
FL = 1e-3;                    % the display floor of the log axis
vplot = max(abs(vals), FL);
bar(1:numel(vplot), vplot);
set(gca,'YScale','log');
ylim([1e-4 1e6]);
grid on;
xlabel('receiver condition');
ylabel('|residual offset| (Hz, log scale)');
title('Common offset residual, MAIN01');
set(gca,'XTickLabel',labs);
for i = 1:numel(vals)
    if vals(i) == 0
        text(i, FL*1.6, 'exactly 0', 'HorizontalAlignment','center','FontSize',8);
    end
end
text(0.02, 0.97, 'the exactly zero residual is drawn at the 1e-3 Hz floor (a display limit)', ...
    'Units','normalized','FontSize',8,'VerticalAlignment','top');
subplot(1,2,2);
FL2 = 1e-16;
barh(max([res.recon_rel_err(main), res.obs_residual_rel(main)]*100, FL2));
set(gca,'XScale','log');
grid on;
set(gca,'YTickLabel',{'waveform reconstruction','deployable vs physical'});
xlabel('relative difference (%, log scale)');
title('MAIN01: independent reconstruction and observation-interface residual');
export_fig(fig5, figDir, 'FIG5_cfo_and_reconstruction');

% ---- FIG6: the average PDP ---------------------------------------------
pl = load(fullfile(round_dir,'data','pdp_mean_512.mat'));
guard = pl.guard; Lp = pl.Lp;
seg = pl.pdp_mean(:);
fig6 = figure('Visible','off','Position',[100 100 1300 520]);
subplot(1,2,1);
% the full record shows a single spike, so the window is zoomed on the
% impulse: the filter spread and the cluster structure are visible there
[pk, ipk] = max(seg);
i0 = max(1, ipk-60); i1 = min(numel(seg), ipk+120);
tt = ((i0-1):(i1-1))*C.waveform.ts_s*1e9 - (ipk-1)*C.waveform.ts_s*1e9;
plot(tt, 10*log10(seg(i0:i1)/pk + 1e-30), 'LineWidth', 1.2);
grid on;
ax = gca; ax.XAxis.Exponent = 0;
xlabel('delay relative to the impulse peak (ns)');
ylabel('power (dB, relative to the peak)');
title(sprintf('Average PDP over %d short records (zoom on the peak; guard %d samples each side)', pl.n_records, guard));
subplot(1,2,2);
dsvals = zeros(4,1);
for g = 1:4
    dsg = load(fullfile(round_dir,'data','cases',sprintf('MAIN%02d',g)));
    dsvals(g) = dsg.scaled.ds_recomputed_s*1e9;
end
bar(dsvals);
hold on;
plot([0.4 numel(dsvals)+0.6], [C.scenario.ds_target_s*1e9 C.scenario.ds_target_s*1e9], ...
    'k--', 'LineWidth', 1.1);
hold off;
grid on;
xlabel('main case index'); ylabel('RMS delay spread (ns)');
ylim([0 max(dsvals)*1.25]);
legend('recomputed per realisation','the registered target','Location','northwest');
title('Delay-spread re-check per realisation (target 45.7088 ns)');
export_fig(fig6, figDir, 'FIG6_pdp_and_ds');

fprintf('figures written to %s\n', figDir);
end

% =======================================================================
function draw_map(x, y, C, floor_lin, cmax, ttl, xlabel_txt, floor_db)
C = max(C, floor_lin);
image('XData', x, 'YData', y, 'CData', C);
set(gca,'YDir','normal');
xlim([x(1) x(end)]);
ylim([y(1) y(end)]);
colormap(jet);
caxis([floor_lin cmax]);
h = colorbar;
h.Limits = [floor_lin cmax];
h.Label.String = 'power (linear; the colour scale is shared by both panels)';
xlabel(xlabel_txt);
ylabel('signed Doppler (Hz)');
title(ttl);
text(0.02, 0.02, sprintf('display floor %d dB (not a physical zero)', floor_db), ...
    'Units','normalized','FontSize',8,'Color','w');
end

function marg_delay(x, y, Pe, Pr, floor_lin, ttl)
md = sum(Pe,1); mr = sum(Pr,1); 
plot(x, 10*log10(max(md,floor_lin)/max(md)), '-', 'LineWidth',1.3);
hold on;
plot(x, 10*log10(max(mr,floor_lin)/max(md)), '--', 'LineWidth',1.1);
hold off;
grid on;
xlabel('excess delay (us)');
ylabel('power (dB, relative to the expected peak)');
title(ttl);
legend('expected (incoherent)','one realisation','Location','north');
ylim([-60 3]);
end

function marg_doppler(x, y, Pe, Pr, floor_lin, ttl)
md = sum(Pe,2); mr = sum(Pr,2);
plot(y, 10*log10(max(md,floor_lin)/max(md)), '-', 'LineWidth',1.3);
hold on;
plot(y, 10*log10(max(mr,floor_lin)/max(md)), '--', 'LineWidth',1.1);
hold off;
grid on;
xlabel('signed Doppler (Hz)');
ylabel('power (dB, relative to the expected peak)');
title(ttl);
legend('expected (incoherent)','one realisation','Location','north');
ylim([-60 3]);
end

function export_fig(f, figDir, name)
set(f,'PaperPositionMode','auto');
print(f, '-dpng', '-r150', fullfile(figDir, [name '.png']));
print(f, '-dpdf', fullfile(figDir, [name '.pdf']));
savefig(f, fullfile(figDir, [name '.fig']));
close(f);
end

function [du, dh] = rayvec(p)
%RAYVEC  The per-ray excess delay (us) and Doppler (Hz) as column vectors.
a = zeros(numel(p),1);
b = zeros(numel(p),1);
for i = 1:numel(p)
    a(i) = p(i).delay_s*1e6;
    b(i) = p(i).doppler_hz;
end
du = a;
dh = b;
end

% =======================================================================
function r = load_delay_probe(round_dir)
%LOAD_DELAY_PROBE  The data-level orientation check of the figures.
%   It takes the real delay-Doppler response of the main case, finds its
%   peak cell, and measures the distance from that cell to the closest
%   path in the (delay cell, Doppler cell) plane. A correct orientation
%   puts the peak on a path; a transposed grid does not.
C = ns_config(round_dir);
d = load(fullfile(round_dir,'data','cases','MAIN01.mat'));
[h_c, ~, ~] = ns_dd_analytic(d.paths, C);
A = abs(h_c);
[~, i] = max(A(:));
[l, k] = ind2sub(size(A), i);
N = C.waveform.N;

dd = (k-1) - [d.paths.delay_s]/C.waveform.ts_s;
dh = (l-1) - [d.paths.doppler_hz]/C.waveform.dnu_hz;
dh = mod(dh + N/2, N) - N/2;
r.dist = min(sqrt(dd.^2 + dh.^2));
r.delay_meas = k-1;
r.dop_meas = mod(l-1 + N/2, N) - N/2;
r.ok = (r.dist <= 1.5);
end
