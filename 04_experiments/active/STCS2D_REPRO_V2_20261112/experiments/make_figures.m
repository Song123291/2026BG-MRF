function make_figures(root, outdir)
%MAKE_FIGURES  The comparison figures and the pointwise error tables of the
% V2 reproduction.
%
%   The reference points of the paper's figures were READ OFF the rendered
%   page (2000 dpi, <TMP>\png\paper_p5.png, cropped and zoomed
%   2.5x).  The reading uncertainty is +/- 0.5 dB and the ALIGNMENT TOLERANCE
%   of +/- 3 dB were PRE-REGISTERED in CONFIG_PROVENANCE.md.
if nargin < 2
    outdir = fullfile(fileparts(fileparts(mfilename('fullpath'))),'results');
end
figdir = fullfile(fileparts(outdir),'figures');
if ~exist(figdir,'dir'), mkdir(figdir); end

% ---- the published Fig.5 (read off the figure) -----------------------------
ref_snr = 4:2:20;
ref = struct();
ref.MRF_Turbo_CS = [-17.3 -21.8 -26.4 -31.1 -35.1 -38.3 -40.8 -43.2 -45.7];
ref.Turbo_CS     = [-10.0 -12.2 -15.7 -20.3 -26.2 -32.0 -36.7 -40.1 -43.0];
ref.OMP          = [-15.0 -19.6 -24.0 -28.2 -31.2 -34.7 -37.5 -40.2 -42.8];
ref.CoSaMP       = [ -8.0 -12.0 -16.5 -21.0 -25.0 -29.0 -32.5 -36.5 -39.2];
ref.DSAMP        = [-11.5 -15.0 -20.0 -24.5 -28.0 -31.5 -33.0 -37.8 -40.8];
ref.AMP          = [ -5.0  -8.2 -11.7 -15.7 -20.0 -24.8 -29.3 -33.4 -37.6];
READ_ERR = 0.5;          % the reading uncertainty of the published points
TOL     = 3.0;          % the PRE-REGISTERED alignment tolerance (dB)
% the map from the published curve to this work's algorithm name
mapname = struct('MRF_Turbo_CS','STCS_MRF', 'Turbo_CS','TURBOCS', ...
                 'OMP','OMP', 'CoSaMP','COSAMP', 'DSAMP','DSAMP', 'AMP','AMP');

% ---- my results ------------------------------------------------------------
D = readtable(fullfile(outdir,'fig5_dev_samples.csv'));
V = readtable(fullfile(outdir,'fig5_val_samples.csv'));
alg = unique(D.alg,'stable');
MVAL = nan(numel(alg), numel(ref_snr));   % the validation set
MDEV = nan(numel(alg), numel(ref_snr));   % the development set
for a = 1:numel(alg)
    for s = 1:numel(ref_snr)
        sel = strcmp(V.alg, alg{a}) & V.snr_paper == ref_snr(s);
        if any(sel), MVAL(a,s) = 10*log10(mean(V.nmse_linear(sel))); end
        sel = strcmp(D.alg, alg{a}) & D.snr_paper == ref_snr(s);
        if any(sel), MDEV(a,s) = 10*log10(mean(D.nmse_linear(sel))); end
    end
end
ia_of = @(name) find(strcmp(alg, name), 1);

% ---- the pointwise error table (against the published figure) --------------
fid = fopen(fullfile(outdir,'fig5_pointwise_error.csv'),'w');
fprintf(fid, ['alg,snr_paper,snr_standard,published_db,repro_dev_db,' ...
    'repro_val_db,dev_db,within_tol_3db,within_reading_0p5db\n']);
maxdev = 0; nfail = 0; ncmp = 0;
for f = fieldnames(ref)'
    fn = f{1};
    if ~isfield(mapname, fn), continue; end
    a = ia_of(mapname.(fn));
    if isempty(a), continue; end
    for s = 1:numel(ref_snr)
        dev = MVAL(a,s) - ref.(fn)(s);
        if isnan(dev), continue; end
        ncmp = ncmp + 1;
        maxdev = max(maxdev, abs(dev));
        if abs(dev) > TOL, nfail = nfail + 1; end
        fprintf(fid,'%s,%g,%g,%.2f,%.2f,%.2f,%.2f,%d,%d\n', mapname.(fn), ...
            ref_snr(s), 2*ref_snr(s), ref.(fn)(s), MDEV(a,s), MVAL(a,s), dev, ...
            abs(dev)<=TOL, abs(dev)<=READ_ERR);
    end
end
fclose(fid);

% ---- the ordering check (the paper's central claim) ------------------------
order_ok = true;
im = ia_of('STCS_MRF'); it_ = ia_of('TURBOCS');
fid = fopen(fullfile(outdir,'fig5_ordering_check.csv'),'w');
fprintf(fid,'snr_paper,snr_standard,MRF_dB,TurboCS_dB,gap_dB,MRF_better\n');
if ~isempty(im) && ~isempty(it_)
    for s = 1:numel(ref_snr)
        fprintf(fid,'%g,%g,%.3f,%.3f,%.3f,%d\n', ref_snr(s), 2*ref_snr(s), ...
            MVAL(im,s), MVAL(it_,s), MVAL(im,s)-MVAL(it_,s), MVAL(im,s) <= MVAL(it_,s));
        order_ok = order_ok && (MVAL(im,s) <= MVAL(it_,s));
    end
end
fclose(fid);

fprintf('\n=== the pointwise alignment against the published Fig.5 ===\n');
fprintf('the PRE-REGISTERED tolerance is +/- %.1f dB; the reading uncertainty is +/- %.1f dB\n', TOL, READ_ERR);
fprintf('the compared points = %d; the ones outside the tolerance = %d\n', ncmp, nfail);
fprintf('the largest |deviation| = %.2f dB\n', maxdev);
fprintf('the ORDERING claim (MRF-Turbo-CS below Turbo-CS at every point) holds: %d\n', order_ok);

% ---- the figures ------------------------------------------------------------
figure('Color','w','Position',[80 80 1150 620]);
subplot(1,2,1); hold on; grid on;
plot(ref_snr, ref.MRF_Turbo_CS,'-o','Color',[0 0.45 0.74],'LineWidth',1.6);
plot(ref_snr, ref.Turbo_CS,'-d','Color',[0.47 0.67 0.19],'LineWidth',1.6);
plot(ref_snr, ref.OMP,'-^','Color',[0.6 0.6 0.6],'LineWidth',1.2);
im = ia_of('STCS_MRF'); it_ = ia_of('TURBOCS'); io_ = ia_of('OMP'); ik = ia_of('KNOWNSUP');
if ~isempty(im),  plot(ref_snr, MVAL(im,:),'--s','Color',[0.85 0.33 0.10],'LineWidth',1.5); end
if ~isempty(it_), plot(ref_snr, MVAL(it_,:),'--v','Color',[0.49 0.18 0.56],'LineWidth',1.5); end
if ~isempty(io_), plot(ref_snr, MVAL(io_,:),':','Color',[0.4 0.6 0.9],'LineWidth',1.5); end
if ~isempty(ik),  plot(ref_snr, MVAL(ik,:),'-.','Color',[0.2 0.5 0.2],'LineWidth',1.5); end
xlabel('SNR/dB  (the paper''s definition 10log_{10}||D||_F/\sigma_V)');
ylabel('NMSE/dB'); xlim([4 20]); ylim([-50 10]);
legend({'published MRF-Turbo-CS','published Turbo-CS','published OMP', ...
    'this work: 2D-STCS (MRF)','this work: Turbo-CS','this work: OMP', ...
    'this work: support known'},'Location','southwest');
title('Fig.5 rebuild (validation set) vs the published figure');

subplot(1,2,2); hold on; grid on;
for f = fieldnames(ref)'
    fn = f{1};
    a = ia_of(mapname.(fn));
    if isempty(a), continue; end
    dev = MVAL(a,:) - ref.(fn);
    plot(ref_snr, dev, '-o','LineWidth',1.4,'DisplayName',mapname.(fn)); hold on;
end
yline(0,'k-','HandleVisibility','off'); yline(TOL,'--','HandleVisibility','off'); yline(-TOL,'--','HandleVisibility','off');
xlabel('SNR/dB (the paper''s definition)'); ylabel('deviation /dB  (this work - published)');
legend('Location','best'); title('the pointwise deviation (no curve was shifted)');
exportgraphics(gcf, fullfile(figdir,'fig_E_fig5_rebuild.png'),'Resolution',200);
close all;

% ---- the Fig.4 figure ------------------------------------------------------
F4 = fullfile(outdir,'fig4_val_traj.csv');
if exist(F4,'file')==2
    T = readtable(F4);
    figure('Color','w','Position',[80 80 1000 600]); hold on; grid on;
    names = unique(T.alg,'stable');
    cols = [0 0.45 0.74; 0.47 0.67 0.19; 0.85 0.33 0.10; 0.49 0.18 0.56; 0.4 0.4 0.4];
    for a = 1:numel(names)
        sel = strcmp(T.alg, names{a});
        plot(T.iter(sel), T.nmse_mean_db(sel), '-o','Color',cols(a,:), ...
            'MarkerSize',3,'LineWidth',1.5); hold on;
    end
    yline(-11.5,':','published LowerBound (-11.5)');
    yline(-11.4,':','published MRF-Turbo-CS (-11.4)');
    yline(-7.8,':','published Turbo-CS (-7.8)');
    yline(-6.2,':','published AMP (-6.2)');
    xlabel('iterations'); ylabel('NMSE/dB'); xlim([1 30]);
    legend('Location','southeast'); title('Fig.4 rebuild: trajectories and the independent SE');
    exportgraphics(gcf, fullfile(figdir,'fig_F_fig4_rebuild.png'),'Resolution',200);
    close all;
end
fprintf('figures written to %s\n', figdir);
end
