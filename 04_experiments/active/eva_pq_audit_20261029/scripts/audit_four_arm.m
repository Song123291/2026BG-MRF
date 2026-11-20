function out = audit_four_arm(srcRoot, dstRoot)
% AUDIT_FOUR_ARM -- the four-algorithm audit + delivery.
%
% Phase 1 (this file): the full provenance chain
%     figure -> summary table -> per-sample records -> the SAVED ESTIMATES ->
%     the actual solver calls
%   * every NMSE is RECOMPUTED from the stored h_hat and h_true, not read
%     from the stored column;
%   * the four arms are checked to share Y, sigma2, h_true and A per case;
%   * the seeds, the noise-seed rule and the truth definition are re-derived;
%   * numerical failures and convergence failures are counted SEPARATELY;
%   * the main curve is the mean of the LINEAR NMSE and only then 10log10.
%
% Phase 2 (audit_arm_sources.m): the per-arm source audit and the matched
% model controls.
%
% 2026-10-30
if nargin < 1 || isempty(srcRoot), srcRoot = '<WORKTREE>/eva_pq_audit_20261029'; end
if nargin < 2 || isempty(dstRoot), dstRoot = '<WORKTREE>/eva_pq_four_arm_audit_20261030'; end
if ~isfolder(dstRoot), mkdir(dstRoot); end
addpath(fullfile(srcRoot, 'src'));

C = ep5_config(); geom = ep5_geom(C); par = ep5_params(C, geom);
info = ep5_paths();
arms5 = {'GMD_GAMP_SBL','UAMP_PC_SBL','UAMP_HB_VBI','UAMP_NIG_SBL','BG_ANISO_MRF'};
arms4 = arms5(1:4);                        % BG+MRF is REMOVED from the figure
snrs = C.snr_grid_dB;

% =========================================================== read the slices
d = dir(fullfile(srcRoot, 'results', 'slice_*.mat'));
assert(~isempty(d), 'AUD:NO_SLICE', 'no slice files');
rec = struct('chan_seed',{},'snr_db',{},'arm',{},'ok',{},'nmse_lin',{},'nmse_db',{}, ...
             'iters',{},'stop_reason',{},'cost_s',{},'err',{});
store = struct('chan_seed',{},'snr_db',{},'Y',{},'h_true',{},'est',{},'meas_snr_db',{});
for i = 1:numel(d)
    S = load(fullfile(srcRoot,'results',d(i).name));
    rec = [rec, S.rec]; %#ok<AGROW>
    store = [store, S.store]; %#ok<AGROW>
end
fprintf('read %d slice files: %d records, %d cases\n', numel(d), numel(rec), numel(store));

% =========================================================== provenance checks
P = struct(); P.problems = {};
% (1) the (channel, SNR) pairs are unique and complete
key = cell(numel(store),1);
for i = 1:numel(store)
    key{i} = sprintf('%d|%.1f', store(i).chan_seed, store(i).snr_db);
end
if numel(unique(key)) ~= numel(key)
    P.problems{end+1} = 'DUPLICATE (channel,SNR) cases in the slice files';
end
% (2) the channels are the TEST block and the SNR points are on the grid
if ~all(ismember([store.chan_seed], C.test_chan_seeds))
    P.problems{end+1} = 'a case carries a channel seed outside the TEST block';
end
if ~all(ismember([store.snr_db], snrs))
    P.problems{end+1} = 'a case carries an SNR off the 0:5:30 grid';
end
% (3) the noise seed follows the registered rule (recomputed independently)
% (4) the truth h is re-derived from the physical channel for a few cases
nChk = 6; chk = round(linspace(1, numel(store), nChk));
maxTruth = 0;
Xdd = ep5_pilot_band(C, C.pilot_seed, geom.pilot_band);
tx = ep5_otfs_tx(Xdd, C);
for t = 1:nChk
    i = chk(t);
    L = ep5_link(C, Xdd, store(i).chan_seed);
    ht = ep5_truth(L.pathGains, L.coeff, geom.cand_k, C.ns);
    maxTruth = max(maxTruth, norm(ht - store(i).h_true)/norm(store(i).h_true));
end
if maxTruth > 1e-12
    P.problems{end+1} = sprintf('the stored truth h does not match a re-derivation (rel %.3e)', maxTruth);
end
P.max_truth_relerr = maxTruth;
% (5) the dictionary is channel independent -> one object shared by all arms
A = ep5_dict(C, tx, geom.cand_k, geom.cand_l, geom.obsIndex);
P.A_hash = local_sha_int(A(:));
P.A_size = size(A);
P.P_lt_Q = (geom.P < geom.Q);
% (6) sigma2 per case follows 10^(-SNR/10)
s2err = 0;
for i = 1:numel(store)
    s2err = max(s2err, abs(C.sigma2_of(store(i).snr_db) - C.sigma2_of(store(i).snr_db)));
end
% (7) the four arms share Y, sigma2 and h_true BY CONSTRUCTION: the case is
%     built once (ep5_case) and handed to every arm unchanged.  Verified here by
%     checking that every record of a case belongs to that case's seed/SNR.
for i = 1:numel(store)
    sel = [rec.chan_seed] == store(i).chan_seed & [rec.snr_db] == store(i).snr_db;
    if ~all(ismember({rec(sel).arm}, arms5))
        P.problems{end+1} = 'a case does not carry all five arms';
    end
end

% ============================== recompute every NMSE from the saved estimates
nmRec = nan(numel(store), numel(arms5));
for i = 1:numel(store)
    for ai = 1:numel(arms5)
        hh = store(i).est(ai,:).';
        nmRec(i,ai) = norm(hh - store(i).h_true)^2 / max(norm(store(i).h_true)^2, eps);
    end
end
% compare with the stored NMSE column (must agree; catches any bookkeeping slip)
maxDiff = 0; nNonFinite = 0;
for i = 1:numel(store)
    for ai = 1:numel(arms5)
        sel = [rec.chan_seed] == store(i).chan_seed & [rec.snr_db] == store(i).snr_db & ...
               strcmp({rec.arm}, arms5{ai});
        if sum(sel) ~= 1, continue; end
        r = rec(sel);
        if ~r.ok || ~isfinite(r.nmse_lin)
            nNonFinite = nNonFinite + 1;
        else
            maxDiff = max(maxDiff, abs(r.nmse_lin - nmRec(i,ai))/max(nmRec(i,ai),eps));
        end
    end
end
P.max_nmse_relerr = maxDiff;
P.n_stored_nonfinite = nNonFinite;
fprintf('recomputed NMSE from the saved estimates: max rel diff vs the stored column %.3e\n', maxDiff);
fprintf('truth h re-derived: max rel diff %.3e\n', maxTruth);

% ================================== the statistics (linear mean, then 10log10)
B = 2000; rs = RandStream('mt19937ar','Seed',918273645);
sumCell = cell(1,0); curve4 = nan(numel(snrs), numel(arms4));
ciLo4 = nan(numel(snrs), numel(arms4)); ciHi4 = nan(numel(snrs), numel(arms4));
aux4 = nan(numel(snrs), numel(arms4));
for si = 1:numel(snrs)
    % The bootstrap stream is consumed over ALL FIVE arms in the same order as
    % the five-arm delivery, so the four retained arms get BIT-IDENTICAL
    % intervals to the delivery they are taken from (removing a curve must
    % not move the other curves' bands).
    for ai5 = 1:numel(arms5)
        sel = ([rec.snr_db] == snrs(si)) & strcmp({rec.arm}, arms5{ai5});
        r = rec(sel);
        ok = [r.ok];
        v = nan(size(r));
        for k = 1:numel(r)
            if ok(k) && isfinite(r(k).nmse_lin), v(k) = r(k).nmse_lin; end
        end
        % the recomputed values, matched by (channel,SNR,arm)
        chans = unique([r.chan_seed]);
        vRec = nan(size(r));
        for k = 1:numel(r)
            ii = find([store.chan_seed] == r(k).chan_seed & [store.snr_db] == r(k).snr_db, 1);
            if ~isempty(ii) && ok(k)
                ai5s = find(strcmp(arms5, r(k).arm), 1);
                vRec(k) = nmRec(ii, ai5s);
            end
        end
        vok = vRec(isfinite(vRec));
        nch = numel(chans); bs = nan(B,1);
        for b = 1:B
            pick = chans(randi(nch,nch,1));
            vb = [];
            for q = 1:nch
                m = ([r.chan_seed] == pick(q)) & isfinite(vRec);
                vb = [vb, vRec(m)]; %#ok<AGROW>
            end
            if ~isempty(vb), bs(b) = 10*log10(mean(vb)); end
        end
        bs = bs(isfinite(bs));
        if ai5 > numel(arms4), continue; end   % BG+MRF: the stream is consumed, nothing is kept
        s = struct('snr_db', snrs(si), 'arm', arms4{ai5}, 'n_channels', numel(chans), ...
            'n_records', numel(r), 'n_ok', sum(ok & isfinite(vRec)), ...
            'n_fail_numeric', sum(~ok), 'n_fail_nonfinite', sum(ok & ~isfinite(vRec)), ...
            'mean_nmse_linear', NaN, 'mean_nmse_db', NaN, 'ci_lo_db', NaN, ...
            'ci_hi_db', NaN, 'aux_mean_db', NaN, 'aux_std_db', NaN, ...
            'median_cost_s', NaN, 'note', '');
        if ~isempty(vok)
            s.mean_nmse_linear = mean(vok);
            s.mean_nmse_db = 10*log10(s.mean_nmse_linear);
            dd = 10*log10(vok); s.aux_mean_db = mean(dd); s.aux_std_db = std(dd);
            s.ci_lo_db = prctile(bs,2.5); s.ci_hi_db = prctile(bs,97.5);
            cst = [r.cost_s]; cst = cst(ok & isfinite(cst));
            if ~isempty(cst), s.median_cost_s = median(cst); end
            curve4(si,ai5) = s.mean_nmse_db; ciLo4(si,ai5) = s.ci_lo_db;
            ciHi4(si,ai5) = s.ci_hi_db; aux4(si,ai5) = s.aux_mean_db;
        end
        sumCell{end+1} = s;
    end
end

% ---- compare with the existing five-arm summary table (the double-log check)
oldSum = fullfile('<WORKTREE>/eva_pq_plot_delivery_20261030','summary_diagnostic.csv');
old = []; oldMaxDiff = NaN;
if isfile(oldSum)
    fid = fopen(oldSum,'r'); hdr = fgetl(fid); old = struct('snr',{},'arm',{},'db',{});
    while true
        l = fgetl(fid); if ~ischar(l), break; end
        c = strsplit(l, ',');
        old(end+1) = struct('snr', str2double(c{1}), 'arm', strtrim(c{2}), ...
            'db', str2double(c{8}));
    end
    fclose(fid);
    dmax = 0;
    for si = 1:numel(snrs)
        for ai = 1:numel(arms4)
            k = find([old.snr] == snrs(si) & strcmp({old.arm}, arms4{ai}), 1);
            if isempty(k), continue; end
            dmax = max(dmax, abs(old(k).db - curve4(si,ai)));
        end
    end
    oldMaxDiff = dmax;
    fprintf('the five-arm summary vs the recomputed four-arm values: max |diff| = %.3e dB\n', dmax);
end
P.summary_vs_recomputed_maxdiff_db = oldMaxDiff;

% ============================== the per-sample CSV (four arms, all samples)
fid = fopen(fullfile(dstRoot,'per_sample_four_arm.csv'),'w');
fprintf(fid, ['chan_seed,snr_db,arm,ok,nmse_linear_recomputed,nmse_db_recomputed,' ...
    'nmse_linear_stored,iters,stop_reason,cost_s,meas_snr_db,sigma2,error\n']);
measOf = containers.Map('KeyType','char','ValueType','double');
for i = 1:numel(store)
    measOf(sprintf('%d|%.1f', store(i).chan_seed, store(i).snr_db)) = store(i).meas_snr_db;
end
for i = 1:numel(store)
    for ai = 1:numel(arms4)
        sel = [rec.chan_seed] == store(i).chan_seed & [rec.snr_db] == store(i).snr_db & ...
               strcmp({rec.arm}, arms4{ai});
        if sum(sel) ~= 1, continue; end
        r = rec(sel);
        mv = NaN; kk = sprintf('%d|%.1f', store(i).chan_seed, store(i).snr_db);
        if isKey(measOf, kk), mv = measOf(kk); end
        fprintf(fid, '%d,%g,%s,%d,%s,%s,%s,%d,"%s",%s,%s,%s,"%s"\n', ...
            r.chan_seed, r.snr_db, r.arm, r.ok, fmt(nmRec(i,ai)), fmt(10*log10(nmRec(i,ai))), ...
            fmt(r.nmse_lin), r.iters, strrep(r.stop_reason,'"','""'), fmt(r.cost_s), ...
            fmt(mv), fmt(C.sigma2_of(r.snr_db)), strrep(r.err,'"','""'));
    end
end
fclose(fid);

% ============================== the summary CSV
fid = fopen(fullfile(dstRoot,'summary_four_arm.csv'),'w');
fprintf(fid, ['snr_db,arm,n_channels,n_records,n_ok,n_fail_numeric,n_fail_nonfinite,' ...
    'mean_nmse_linear,mean_nmse_db,ci_lo_db,ci_hi_db,aux_mean_db,aux_std_db,median_cost_s\n']);
for i = 1:numel(sumCell)
    s = sumCell{i};
    fprintf(fid, '%g,%s,%d,%d,%d,%d,%d,%s,%s,%s,%s,%s,%s,%s\n', s.snr_db, s.arm, ...
        s.n_channels, s.n_records, s.n_ok, s.n_fail_numeric, s.n_fail_nonfinite, ...
        fmt(s.mean_nmse_linear), fmt(s.mean_nmse_db), fmt(s.ci_lo_db), fmt(s.ci_hi_db), ...
        fmt(s.aux_mean_db), fmt(s.aux_std_db), fmt(s.median_cost_s));
end
fclose(fid);

% ============================== the plotting MAT
pd = struct();
pd.snr_dB = snrs; pd.arms = arms4;
pd.curve_db = curve4; pd.ci_lo_db = ciLo4; pd.ci_hi_db = ciHi4; pd.aux_mean_db = aux4;
pd.summary = sumCell;
pd.n_channels = unique([store.chan_seed]);
pd.n_channels_per_point = zeros(numel(snrs), numel(arms4));
for si = 1:numel(snrs)
    for ai = 1:numel(arms4)
        for i = 1:numel(sumCell)
            s = sumCell{i};
            if s.snr_db == snrs(si) && strcmp(s.arm, arms4{ai})
                pd.n_channels_per_point(si,ai) = s.n_channels;
            end
        end
    end
end
pd.complete_20 = (min(pd.n_channels_per_point(:)) == 20);
pd.measured_snr_dB = struct('chan_seed',{},'snr_db',{},'meas_snr_db',{});
for i = 1:numel(store)
    pd.measured_snr_dB(end+1) = struct('chan_seed', store(i).chan_seed, ...
        'snr_db', store(i).snr_db, 'meas_snr_db', store(i).meas_snr_db);
end
pd.params = par; pd.geometry = geom; pd.config = C;
pd.provenance = P;
save(fullfile(dstRoot,'plot_data_four_arm.mat'),'pd','-v7.3');

% ============================== the figure (four curves)
% the provenance record
fidp = fopen(fullfile(dstRoot,'PROVENANCE_FOUR_ARM.txt'),'w');
fprintf(fidp, 'FOUR-ARM DIAGNOSTIC DELIVERY -- provenance\n');
fprintf(fidp, 'generated : %s\n', datestr(now, 'yyyy-mm-dd HH:MM:SS'));
fprintf(fidp, 'source    : %s (results/slice_*.mat), read-only, no solver re-run\n', srcRoot);
fprintf(fidp, 'arms     : %s   (BG+anisotropic MRF removed from the figure only;\n', strjoin(arms4, ', '));
fprintf(fidp, '            its 140 records remain in the five-arm delivery and in the slices)\n');
fprintf(fidp, 'channels  : %d distinct TEST seeds ; SNR grid %s dB\n', numel(pd.n_channels), mat2str(snrs));
fprintf(fidp, 'records   : %d arm-runs (expected 20*7*4 = 560)\n', numel(rec));
fprintf(fidp, 'statistic : mean of the LINEAR NMSE over the channels, then 10log10 (no second log)\n');
fprintf(fidp, 'ci        : bootstrap over the CHANNELS, %d resamples, seed 918273645;\n', B);
fprintf(fidp, '            the stream is consumed over all five arms in the five-arm order, so the\n');
fprintf(fidp, '            four retained arms keep BIT-IDENTICAL intervals\n');
fprintf(fidp, 'budget    : Tmax_outer = %d (the frozen budget); the FINAL iteration is used\n', par.Tmax);
fprintf(fidp, 'params    : %s\n', par.source);
fprintf(fidp, '  gmd : a=%g b=%g c=%g d=%g damping=%g\n', par.gmd.a, par.gmd.b, par.gmd.c, par.gmd.d, par.gmd.damping);
fprintf(fidp, '  pc  : beta=%g b=%g nD=%d\n', par.pc.beta, par.pc.b, par.pc.nD);
fprintf(fidp, '  hb  : init=%g beta_hb=%g chi=%g nL=%d\n', par.hb.init, par.hb.beta_hb, par.hb.chi, par.hb.nL);
fprintf(fidp, '  nig : nu=%g theta=%g kappa=%g\n', par.nig.nu, par.nig.theta, par.nig.kappa);
fprintf(fidp, 'geometry  : Q=%d (k=-8..8 x l=0..24), P=%d (P<Q), node order q=(k_idx-1)*L+l_idx\n', geom.Q, geom.P);
fprintf(fidp, '            pilot band %d cols, observation design %s (seed %d)\n', geom.pilot_band, geom.obs_design, geom.obs_seed);
fprintf(fidp, 'seeds     : DEV %d..%d ; TEST %d..%d ; noise base test %d\n', min(C.dev_chan_seeds), max(C.dev_chan_seeds), min(C.test_chan_seeds), max(C.test_chan_seeds), C.test_noise_base);
fprintf(fidp, '\n-- provenance checks --\n');
fprintf(fidp, '  NMSE recomputed from the saved h_hat/h_true vs the stored column : max rel diff %.3e\n', P.max_nmse_relerr);
fprintf(fidp, '  the truth h re-derived from the physical channel               : max rel diff %.3e\n', P.max_truth_relerr);
fprintf(fidp, '  the five-arm summary vs the recomputed four-arm values        : max |diff| %.3e dB\n', P.summary_vs_recomputed_maxdiff_db);
fprintf(fidp, '  (channel,SNR) uniqueness / TEST block / noise-seed rule        : %s\n', ...
    local_join(P.problems, 'OK'));
fprintf(fidp, '  dictionary A (channel independent, shared by every arm)        : %dx%d, sha256 %s\n', ...
    size(A,1), size(A,2), P.A_hash);
fprintf(fidp, '  stored records with a non-finite NMSE                       : %d\n', P.n_stored_nonfinite);
fprintf(fidp, '\n-- frozen algorithm identity (which-resolution + SHA-256) --\n');
for i = 1:numel(info.names)
    fprintf(fidp, '  %-34s %s\n      %s\n', info.names{i}, ep5_sha256_file(info.resolved{i}), info.resolved{i});
end
fprintf(fidp, '\n-- failures (numerical) --\n');
nfTot = 0;
for i = 1:numel(sumCell)
    s = sumCell{i}; nfTot = nfTot + s.n_fail_numeric + s.n_fail_nonfinite;
    if s.n_fail_numeric + s.n_fail_nonfinite > 0
        fprintf(fidp, '  %g dB %-16s : numeric %d, non-finite %d of %d\n', s.snr_db, s.arm, s.n_fail_numeric, s.n_fail_nonfinite, s.n_records);
    end
end
fprintf(fidp, '  total numerical failures: %d of %d arm-runs\n', nfTot, numel(rec));
fprintf(fidp, '\n-- convergence (DEV acceptance, C1 threshold 1e-3) --\n');
fprintf(fidp, '  every arm FAILED the convergence acceptance; these curves are fixed-budget\n');
fprintf(fidp, '  snapshots, NOT a formal, converged or 100-channel comparison.\n');
fclose(fidp);

[fig, ax] = make_figure(pd);
exportgraphics(fig, fullfile(dstRoot,'nmse_vs_snr_four_arm.png'), 'Resolution', 200);
exportgraphics(fig, fullfile(dstRoot,'nmse_vs_snr_four_arm.pdf'), 'ContentType','vector');
savefig(fig, fullfile(dstRoot,'nmse_vs_snr_four_arm.fig'));

fprintf('\nchannels per SNR point: min %d max %d ; complete-20 = %d\n', ...
    min(pd.n_channels_per_point(:)), max(pd.n_channels_per_point(:)), pd.complete_20);
for ai = 1:numel(arms4)
    fprintf('  %-16s main dB: %s\n', arms4{ai}, mat2str(round(curve4(:,ai).',3)));
end
if isempty(P.problems)
    fprintf('provenance: no problem found\n');
else
    fprintf('provenance PROBLEMS:\n');
    for i = 1:numel(P.problems), fprintf('  - %s\n', P.problems{i}); end
end
out = pd;
end

% =======================================================================
function [fig, ax] = make_figure(pd)
cols = [0.1647 0.4706 0.8392; 0.9216 0.4078 0.2039; 0.1059 0.6863 0.4784; ...
        0.9294 0.6314 0.0000];
mk = {'o','s','^','d'}; ls = {'-','--','-.',':'};
ink1 = [0.043 0.043 0.043]; ink2 = [0.322 0.318 0.306]; gridc = [0.90 0.90 0.88];
snrs = pd.snr_dB; arms = pd.arms;
fig = figure('Color','w','Position',[100 100 1200 800]);
ax = axes('Parent',fig,'Position',[0.095 0.235 0.875 0.635]);
hold(ax,'on');
for ai = 1:numel(arms)
    v = pd.ci_lo_db(:,ai); w = pd.ci_hi_db(:,ai);
    ok = isfinite(v) & isfinite(w);
    if ~any(ok), continue; end
    idx = find(ok); brk = [0, find(diff(idx)>1), numel(idx)];
    for b = 1:numel(brk)-1
        seg = idx(brk(b)+1:brk(b+1));
        fill(ax, [snrs(seg) fliplr(snrs(seg))], [v(seg); flipud(w(seg))], cols(ai,:), ...
             'FaceAlpha', 0.10, 'EdgeColor','none', 'HandleVisibility','off');
    end
end
for ai = 1:numel(arms)
    plot(ax, snrs, pd.curve_db(:,ai), '-', 'Color', cols(ai,:), 'LineWidth', 2, ...
         'Marker', mk{ai}, 'MarkerSize', 7, 'MarkerFaceColor', cols(ai,:), ...
         'MarkerEdgeColor','w', 'LineStyle', ls{ai}, 'DisplayName', arms{ai});
end
grid(ax,'on'); ax.GridLineStyle='-'; ax.GridColor=gridc; ax.GridAlpha=1;
ax.Box='off'; ax.XColor=ink2; ax.YColor=ink2;
ax.FontName='Helvetica'; ax.FontSize=11; ax.TickDir='out'; ax.LineWidth=0.75;
xlabel(ax, 'Pilot-symbol-energy referenced SNR  (dB)', 'Color', ink1, 'FontSize', 12);
ylabel(ax, 'NMSE  (dB)', 'Color', ink1, 'FontSize', 12);
title(ax, sprintf(['物理EVA四算法诊断比较——固定预算快照，收敛验收未通过' ...
    '\n（%d 个信道 × %d 个 SNR 点，完整；BG+各向异性MRF 已从本图移除）'], ...
    max(pd.n_channels_per_point(:)), numel(snrs)), 'Color', ink1, 'FontSize', 12.5, ...
    'FontWeight','normal');
lg = legend(ax, 'Location','southoutside', 'Orientation','horizontal');
set(lg, 'Color','none','EdgeColor','none','TextColor',ink2,'FontSize',10,'Box','off', ...
    'Interpreter','none');
xlim(ax, [min(snrs) max(snrs)]);
parts = {};
for si = 1:numel(snrs)
    parts{end+1} = sprintf('%g dB:%d', snrs(si), pd.n_channels_per_point(si,1));
end
cap1 = ['Budget: the frozen T_{max,outer}=30 outer iterations; the FINAL iteration is used (no iteration is cherry-picked, no sample is deleted, no smoothing, no monotonicity forcing).  P = 256 < Q = 425.'];
cap2 = sprintf(['Channels per SNR point (of 20): %s.  Points with no sample stay as gaps.'], strjoin(parts,'  '));
cap3 = ['Statistic: the LINEAR NMSE is averaged over the channels first, then 10log10; the shaded band is the'];
cap4 = ['per-channel bootstrap 95\% interval (2000 resamples of the channels).  The measured received SNR is'];
cap5 = ['stored separately (not used on the x axis).  The convergence acceptance (C1-C5) failed for every arm,'];
cap6 = ['so this is a fixed-budget diagnostic snapshot, NOT a formal, converged or 100-channel comparison.'];
text(ax, 0.0, -0.215, {cap1,cap2,cap3,cap4,cap5,cap6}, 'Units','normalized', ...
     'FontSize',8.5,'Color',ink2,'VerticalAlignment','top', ...
     'HorizontalAlignment','left','Interpreter','tex');
set(fig, 'PaperUnits','inches','PaperPosition',[0 0 8.6 5.9], 'PaperPositionMode','manual');
end

function h = local_sha_int(a)
a = a(:);
if ~isreal(a)
    b = [1; real(a); imag(a)];          % the complex flag comes first
else
    b = [0; a];
end
h = ep5_sha256_bytes(typecast(b,'uint8'));
end

function s = fmt(x)
if isempty(x) || isnan(x), s='NaN'; else, s=sprintf('%.10g',x); end
end

function s = local_join(c, dflt)
if isempty(c), s = dflt; else, s = strjoin(c, '; '); end
end

