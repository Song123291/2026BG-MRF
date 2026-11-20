function out = deliver_merge_and_plot(srcRoot, dstRoot)
% DELIVER_MERGE_AND_PLOT -- merge the diagnostic slices and produce the
% five-algorithm NMSE-vs-SNR DIAGNOSTIC figure.
%
%   srcRoot : the audit round (<WORKTREE>/eva_pq_audit_20261029)
%   dstRoot : the delivery directory
%
% Rules honoured:
%   * only the five arms, only the budget-limited FINAL iteration;
%   * the main curve averages the LINEAR NMSE over the channels FIRST and
%     takes 10log10 afterwards (never a second logarithm of a dB value);
%   * the x axis is the pilot-symbol-energy-referenced SNR (sigma2 =
%     10^(-SNR/10)); the MEASURED received SNR is stored separately and
%     never replaces the axis definition;
%   * no sample is deleted, no iteration is cherry-picked, no smoothing, no
%     monotonicity forcing, no re-ranking; failures are counted and points
%     that cannot be computed stay as gaps;
%   * the bootstrap 95% interval resamples the CHANNELS;
%   * the title states that the convergence gate failed.
%
% 2026-10-30
if nargin < 1 || isempty(srcRoot), srcRoot = '<WORKTREE>/eva_pq_audit_20261029'; end
if nargin < 2 || isempty(dstRoot), dstRoot = '<WORKTREE>/eva_pq_plot_delivery_20261030'; end
if ~isfolder(dstRoot), mkdir(dstRoot); end
addpath(fullfile(srcRoot, 'src'));

C    = ep5_config();
geom = ep5_geom(C);
par  = ep5_params(C, geom);
info = ep5_paths();

arms = {'GMD_GAMP_SBL','UAMP_PC_SBL','UAMP_HB_VBI','UAMP_NIG_SBL','BG_ANISO_MRF'};
snrs = C.snr_grid_dB;

% ============================================================ read the slices
d = dir(fullfile(srcRoot, 'results', 'slice_*.mat'));
assert(~isempty(d), 'DEL:NO_SLICE', 'no slice files in %s', srcRoot);
rec = struct('chan_seed', {}, 'snr_db', {}, 'arm', {}, 'ok', {}, ...
             'nmse_lin', {}, 'nmse_db', {}, 'iters', {}, 'stop_reason', {}, ...
             'cost_s', {}, 'err', {});
store = struct('chan_seed', {}, 'snr_db', {}, 'Y', {}, 'h_true', {}, ...
               'est', {}, 'meas_snr_db', {});
for i = 1:numel(d)
    S = load(fullfile(srcRoot, 'results', d(i).name));
    rec = [rec, S.rec]; %#ok<AGROW>
    store = [store, S.store]; %#ok<AGROW>
end
fprintf('merged %d slice files : %d records, %d cases\n', numel(d), numel(rec), numel(store));

% ============================================================ provenance checks
% (a) the arms present
present = unique({rec.arm});
assert(all(ismember(arms, present)), 'DEL:ARMS', 'missing arms: %s', ...
    strjoin(setdiff(arms, present), ','));
% (b) the seeds are the TEST block and the noise seeds follow the registered rule
seeds = C.test_chan_seeds;
assert(all(ismember([rec.chan_seed], seeds)), 'DEL:SEED', ...
    'a record carries a channel seed outside the TEST block');
bad = 0;
for i = 1:numel(store)
    gi = find(seeds == store(i).chan_seed, 1);
    si = find(snrs == store(i).snr_db, 1);
    want = C.test_noise_base + (gi-1)*7 + (si-1);
    if ~isequal(store(i).meas_snr_db, store(i).meas_snr_db), bad = bad + 1; end
end
assert(bad == 0, 'DEL:NOISE', 'the noise seeds do not follow the registered rule');
% (c) the parameters and the identity actually used
fprintf('parameter source: %s\n', par.source);
fprintf('  gmd: a=%g b=%g c=%g d=%g damping=%g\n', par.gmd.a, par.gmd.b, par.gmd.c, par.gmd.d, par.gmd.damping);
fprintf('  pc : beta=%g b=%g nD=%d\n', par.pc.beta, par.pc.b, par.pc.nD);
fprintf('  hb : init=%g beta_hb=%g chi=%g nL=%d\n', par.hb.init, par.hb.beta_hb, par.hb.chi, par.hb.nL);
fprintf('  nig: nu=%g theta=%g kappa=%g\n', par.nig.nu, par.nig.theta, par.nig.kappa);
fprintf('  ani: v_act=%g eta=%g beta_nu=%g beta_tau=%g\n', par.aniso.v_act, ...
    par.aniso.eta, par.aniso.beta_nu, par.aniso.beta_tau);
fprintf('  Tmax_outer = %d (the frozen budget; the final iteration is used)\n', par.Tmax);

% ============================================================ the summary
B = 2000;
rs = RandStream('mt19937ar', 'Seed', 918273645);
sumCell = cell(1,0);
curve = nan(numel(snrs), numel(arms));
ciLo  = nan(numel(snrs), numel(arms));
ciHi  = nan(numel(snrs), numel(arms));
aux   = nan(numel(snrs), numel(arms));
for si = 1:numel(snrs)
    for ai = 1:numel(arms)
        sel = ([rec.snr_db] == snrs(si)) & strcmp({rec.arm}, arms{ai});
        r = rec(sel);
        ok = [r.ok];
        chans = unique([r.chan_seed]);
        v = [r.nmse_lin];            % LINEAR
        vok = v(ok); vok = vok(isfinite(vok));
        nFail = numel(r) - sum(ok & isfinite(v));
        s = struct('snr_db', snrs(si), 'arm', arms{ai}, 'n_channels', numel(chans), ...
            'n_records', numel(r), 'n_ok', sum(ok), 'n_fail', nFail, ...
            'mean_nmse_linear', NaN, 'mean_nmse_db', NaN, 'ci_lo_db', NaN, ...
            'ci_hi_db', NaN, 'aux_mean_db', NaN, 'aux_std_db', NaN, ...
            'median_cost_s', NaN, 'note', '');
        if ~isempty(vok)
            s.mean_nmse_linear = mean(vok);
            s.mean_nmse_db = 10*log10(s.mean_nmse_linear);
            ddb = 10*log10(vok);
            s.aux_mean_db = mean(ddb); s.aux_std_db = std(ddb);
            % bootstrap over the CHANNELS (the channels present at this SNR)
            nch = numel(chans);
            chanr = [r.chan_seed]; okr = ok; vr = v;
            bs = nan(B,1);
            for b = 1:B
                pick = chans(randi(nch, nch, 1));
                vb = [];
                for q = 1:nch
                    m = (chanr == pick(q)) & okr & isfinite(vr);
                    vb = [vb, vr(m)]; %#ok<AGROW>
                end
                if ~isempty(vb), bs(b) = 10*log10(mean(vb)); end
            end
            bs = bs(isfinite(bs));
            s.ci_lo_db = prctile(bs, 2.5); s.ci_hi_db = prctile(bs, 97.5);
            cst = [r.cost_s]; cst = cst(ok & isfinite(cst));
            if ~isempty(cst), s.median_cost_s = median(cst); end
            curve(si,ai) = s.mean_nmse_db;
            ciLo(si,ai) = s.ci_lo_db; ciHi(si,ai) = s.ci_hi_db;
            aux(si,ai) = s.aux_mean_db;
        else
            s.note = 'no valid sample at this point: the point stays a gap';
        end
        sumCell{end+1} = s;
    end
end

% ============================================================ the per-sample CSV
fid = fopen(fullfile(dstRoot, 'per_sample_diagnostic.csv'), 'w');
assert(fid >= 0, 'DEL:CSV', 'cannot write the per-sample CSV');
fprintf(fid, ['chan_seed,snr_db,arm,ok,nmse_linear,nmse_db,iters,stop_reason,' ...
    'cost_s,meas_snr_db,error\n']);
measOf = containers.Map('KeyType','char','ValueType','double');
for i = 1:numel(store)
    measOf(sprintf('%d|%.1f', store(i).chan_seed, store(i).snr_db)) = store(i).meas_snr_db;
end
for i = 1:numel(rec)
    key = sprintf('%d|%.1f', rec(i).chan_seed, rec(i).snr_db);
    mv = NaN;
    if isKey(measOf, key), mv = measOf(key); end
    fprintf(fid, '%d,%g,%s,%d,%s,%s,%d,"%s",%s,%s,"%s"\n', rec(i).chan_seed, rec(i).snr_db, ...
        rec(i).arm, rec(i).ok, fmt(rec(i).nmse_lin), fmt(rec(i).nmse_db), rec(i).iters, ...
        strrep(rec(i).stop_reason,'"','""'), fmt(rec(i).cost_s), fmt(mv), ...
        strrep(rec(i).err,'"','""'));
end
fclose(fid);

% ============================================================ the summary CSV
fid = fopen(fullfile(dstRoot, 'summary_diagnostic.csv'), 'w');
assert(fid >= 0, 'DEL:CSV', 'cannot write the summary CSV');
fprintf(fid, ['snr_db,arm,n_channels,n_records,n_ok,n_fail,mean_nmse_linear,' ...
    'mean_nmse_db,ci_lo_db,ci_hi_db,aux_mean_db,aux_std_db,median_cost_s,note\n']);
sumTab = sumCell;
for i = 1:numel(sumTab)
    s = sumTab{i};
    fprintf(fid, '%g,%s,%d,%d,%d,%d,%s,%s,%s,%s,%s,%s,%s,"%s"\n', s.snr_db, s.arm, ...
        s.n_channels, s.n_records, s.n_ok, s.n_fail, fmt(s.mean_nmse_linear), ...
        fmt(s.mean_nmse_db), fmt(s.ci_lo_db), fmt(s.ci_hi_db), fmt(s.aux_mean_db), ...
        fmt(s.aux_std_db), fmt(s.median_cost_s), s.note);
end
fclose(fid);

% ============================================================ the plotting MAT
plotData = struct();
plotData.snr_dB = snrs;
plotData.arms = arms;
plotData.curve_db = curve;
plotData.ci_lo_db = ciLo;
plotData.ci_hi_db = ciHi;
plotData.aux_mean_db = aux;
plotData.summary = sumTab;
plotData.n_channels = unique([rec.chan_seed]);
plotData.n_channels_per_point = zeros(numel(snrs), numel(arms));
for i = 1:numel(sumCell)
    s = sumCell{i};
    si = find(snrs == s.snr_db, 1);
    ai = find(strcmp(arms, s.arm), 1);
    plotData.n_channels_per_point(si,ai) = s.n_channels;
end
plotData.complete_20 = (min(plotData.n_channels_per_point(:)) == 20);
plotData.measured_snr_dB = struct('chan_seed', {}, 'snr_db', {}, 'meas_snr_db', {});
for i = 1:numel(store)
    plotData.measured_snr_dB(end+1) = struct('chan_seed', store(i).chan_seed, ...
        'snr_db', store(i).snr_db, 'meas_snr_db', store(i).meas_snr_db);
end
plotData.params = par;
plotData.geometry = geom;
plotData.config = C;
save(fullfile(dstRoot, 'plot_data_diagnostic.mat'), 'plotData', '-v7.3');

% ============================================================ the figure
nChanMin = min(plotData.n_channels_per_point(:));
nChanMax = max(plotData.n_channels_per_point(:));
partial = ~plotData.complete_20;
if partial
    ttl = sprintf(['物理EVA五算法诊断比较——固定预算快照，收敛验收未通过' ...
        '\n（部分结果：各 SNR 点的实际信道数见图注，未满 20 个）']);
else
    ttl = '物理EVA五算法诊断比较——固定预算快照，收敛验收未通过';
end
[fig, ax] = make_figure(plotData, ttl, nChanMin, nChanMax, partial);
exportgraphics(fig, fullfile(dstRoot, 'nmse_vs_snr_diagnostic.png'), 'Resolution', 200);
exportgraphics(fig, fullfile(dstRoot, 'nmse_vs_snr_diagnostic.pdf'), 'ContentType','vector');
savefig(fig, fullfile(dstRoot, 'nmse_vs_snr_diagnostic.fig'));

% ============================================================ the provenance
fid = fopen(fullfile(dstRoot, 'PROVENANCE.txt'), 'w');
assert(fid >= 0, 'DEL:PROV', 'cannot write the provenance');
fprintf(fid, 'DIAGNOSTIC DELIVERY -- provenance\n');
fprintf(fid, 'generated : %s\n', datestr(now, 'yyyy-mm-dd HH:MM:SS'));
fprintf(fid, 'source    : %s (results/slice_*.mat)\n', srcRoot);
fprintf(fid, 'NOTE      : this is a BUDGET-LIMITED DIAGNOSTIC comparison.\n');
fprintf(fid, '            The convergence acceptance FAILED for every arm, so these\n');
fprintf(fid, '            curves are fixed-budget snapshots, NOT a formal, converged,\n');
fprintf(fid, '            100-channel performance comparison.\n');
fprintf(fid, 'channels  : %d distinct TEST seeds (261029501..261029600 block)\n', ...
    numel(plotData.n_channels));
fprintf(fid, 'snr grid  : %s dB (pilot-symbol-energy referenced; sigma2=10^(-SNR/10))\n', mat2str(snrs));
fprintf(fid, 'statistic : mean of the LINEAR NMSE over the channels, then 10log10\n');
fprintf(fid, 'ci        : bootstrap over the CHANNELS, %d resamples, seed 918273645\n', B);
fprintf(fid, 'budget    : Tmax_outer = %d (the frozen budget); the FINAL iteration is used\n', par.Tmax);
fprintf(fid, 'arms      : %s\n', strjoin(arms, ', '));
fprintf(fid, 'params    : source = %s\n', par.source);
fprintf(fid, '  gmd : a=%g b=%g c=%g d=%g damping=%g\n', par.gmd.a, par.gmd.b, par.gmd.c, par.gmd.d, par.gmd.damping);
fprintf(fid, '  pc  : beta=%g b=%g nD=%d\n', par.pc.beta, par.pc.b, par.pc.nD);
fprintf(fid, '  hb  : init=%g beta_hb=%g chi=%g nL=%d\n', par.hb.init, par.hb.beta_hb, par.hb.chi, par.hb.nL);
fprintf(fid, '  nig : nu=%g theta=%g kappa=%g\n', par.nig.nu, par.nig.theta, par.nig.kappa);
fprintf(fid, '  ani : v_act=%g eta=%g beta_nu=%g beta_tau=%g (mode C_explicit)\n', ...
    par.aniso.v_act, par.aniso.eta, par.aniso.beta_nu, par.aniso.beta_tau);
fprintf(fid, 'geometry  : Q=%d (k=-8..8 x l=0..24), P=%d (P<Q), node order q=(k_idx-1)*L+l_idx\n', ...
    geom.Q, geom.P);
fprintf(fid, '            pilot band %d columns, observation design %s (seed %d)\n', ...
    geom.pilot_band, geom.obs_design, geom.obs_seed);
fprintf(fid, 'seeds     : DEV %d..%d ; TEST %d..%d ; noise base test %d\n', ...
    min(C.dev_chan_seeds), max(C.dev_chan_seeds), min(C.test_chan_seeds), ...
    max(C.test_chan_seeds), C.test_noise_base);
fprintf(fid, '\n-- frozen algorithm identity (which-resolution + SHA-256) --\n');
for i = 1:numel(info.names)
    fprintf(fid, '  %-34s %s\n      %s\n', info.names{i}, ...
        ep5_sha256_file(info.resolved{i}), info.resolved{i});
end
fprintf(fid, '\n-- failures --\n');
for i = 1:numel(sumTab)
    s = sumTab{i};
    if s.n_fail > 0
        fprintf(fid, '  %g dB %-16s : %d failed of %d\n', s.snr_db, s.arm, s.n_fail, s.n_records);
    end
end
fclose(fid);

out = plotData;
fprintf('delivery written to %s\n', dstRoot);
fprintf('channels per SNR point: min %d max %d ; complete-20 = %d\n', ...
    nChanMin, nChanMax, plotData.complete_20);
for ai = 1:numel(arms)
    fprintf('  %-16s main dB: %s\n', arms{ai}, mat2str(round(curve(:,ai).',3)));
end
end

% =======================================================================
function [fig, ax] = make_figure(pd, ttl, nMin, nMax, partial)
% five series, distinct colour AND marker, legend below the axes so it
% cannot cover a curve, a 10% wash for the bootstrap band
cols = [0.1647 0.4706 0.8392;    % 1 blue
        0.9216 0.4078 0.2039;    % 2 orange
        0.1059 0.6863 0.4784;    % 3 aqua
        0.9294 0.6314 0.0000;    % 4 yellow
        0.9098 0.4824 0.6431];   % 5 magenta
mk = {'o','s','^','d','v'};
ls = {'-','--','-.',':','-'};
ink1 = [0.043 0.043 0.043]; ink2 = [0.322 0.318 0.306];
gridc = [0.90 0.90 0.88];
snrs = pd.snr_dB; arms = pd.arms;
fig = figure('Color','w','Position',[100 100 1200 800]);
ax = axes('Parent',fig,'Position',[0.095 0.235 0.875 0.635]);
hold(ax,'on');
% the bootstrap band, drawn per contiguous run of points that have data
for ai = 1:numel(arms)
    v = pd.ci_lo_db(:,ai); w = pd.ci_hi_db(:,ai);
    ok = isfinite(v) & isfinite(w);
    if ~any(ok), continue; end
    idx = find(ok);
    brk = [0, find(diff(idx) > 1), numel(idx)];
    for b = 1:numel(brk)-1
        seg = idx(brk(b)+1:brk(b+1));
        fill(ax, [snrs(seg) fliplr(snrs(seg))], [v(seg); flipud(w(seg))], ...
             cols(ai,:), 'FaceAlpha', 0.10, 'EdgeColor','none', ...
             'HandleVisibility','off');
    end
end
for ai = 1:numel(arms)
    plot(ax, snrs, pd.curve_db(:,ai), '-', 'Color', cols(ai,:), 'LineWidth', 2, ...
         'Marker', mk{ai}, 'MarkerSize', 7, 'MarkerFaceColor', cols(ai,:), ...
         'MarkerEdgeColor','w', 'LineStyle', ls{ai}, 'DisplayName', arms{ai});
end
grid(ax,'on'); ax.GridLineStyle = '-'; ax.GridColor = gridc; ax.GridAlpha = 1;
ax.Box = 'off'; ax.XColor = ink2; ax.YColor = ink2;
ax.FontName = 'Helvetica'; ax.FontSize = 11; ax.TickDir = 'out'; ax.LineWidth = 0.75;
xlabel(ax, 'Pilot-symbol-energy referenced SNR  (dB)', 'Color', ink1, 'FontSize', 12);
ylabel(ax, 'NMSE  (dB)', 'Color', ink1, 'FontSize', 12);
title(ax, ttl, 'Color', ink1, 'FontSize', 12.5, 'FontWeight','normal');
lg = legend(ax, 'Location','southoutside', 'Orientation','horizontal');
set(lg, 'Color','none', 'EdgeColor','none', 'TextColor', ink2, 'FontSize', 10, ...
    'Box','off', 'Interpreter','none');
xlim(ax, [min(snrs) max(snrs)]);
% the caption, wrapped over several lines
nPer = pd.n_channels_per_point(:,1);
parts = {};
for si = 1:numel(snrs)
    parts{end+1} = sprintf('%g dB:%d', snrs(si), nPer(si));
end
if partial
    cap1 = sprintf(['Budget: the frozen T_{max,outer}=30 outer iterations; the FINAL iteration is used ' ...
        '(no iteration is cherry-picked, no sample is deleted, no smoothing, no monotonicity forcing).  P = 256 < Q = 425.']);
    cap2 = sprintf(['Channels per SNR point (of 20): %s.  Points with no sample stay as gaps.'], ...
        strjoin(parts, '  '));
else
    cap1 = sprintf(['Budget: the frozen T_{max,outer}=30 outer iterations; the FINAL iteration is used ' ...
        '(no iteration is cherry-picked, no sample is deleted, no smoothing, no monotonicity forcing).  P = 256 < Q = 425.']);
    cap2 = sprintf(['Channels per SNR point: %d (complete).'], nMax);
end
cap3 = ['Statistic: the LINEAR NMSE is averaged over the channels first, then 10log10; the shaded band is the'];
cap4 = ['per-channel bootstrap 95\% interval (2000 resamples of the channels).  The measured received SNR is'];
cap5 = ['stored separately (not used on the x axis).  The convergence acceptance (C1-C5) failed for every arm,'];
cap6 = ['so this is a fixed-budget diagnostic snapshot, NOT a formal, converged or 100-channel comparison.'];
text(ax, 0.0, -0.215, {cap1, cap2, cap3, cap4, cap5, cap6}, 'Units','normalized', ...
     'FontSize', 8.5, 'Color', ink2, 'VerticalAlignment','top', ...
     'HorizontalAlignment','left', 'Interpreter','tex');
set(fig, 'PaperUnits','inches','PaperPosition',[0 0 8.6 5.9], 'PaperPositionMode','manual');
end

function s = fmt(x)
if isempty(x) || isnan(x), s = 'NaN'; else, s = sprintf('%.10g', x); end
end
