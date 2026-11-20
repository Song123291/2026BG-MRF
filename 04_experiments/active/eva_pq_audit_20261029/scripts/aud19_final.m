function out = aud19_final(srcRoot, dstRoot)
% AUD19_FINAL -- settle the axis semantics and write the corrected deliverables.
%
% (a) is the receiver DD ROW index a delay axis?  (decisive test)
% (b) this round's convention vs the textbook convention: where does the
%     physical channel put a unit DD cell?
% (c) the corrected channel-structure figure, with the channel-energy
%     percentages re-derived on the FULL frame-DFT denominator.
% (d) the Chinese audit note for the corrected channel figure set.
%
% 2026-11-02
if nargin < 1 || isempty(srcRoot), srcRoot = '<WORKTREE>/eva_pq_audit_20261029'; end
if nargin < 2 || isempty(dstRoot), dstRoot = '<WORKTREE>/eva_pq_channel_figs_20261102'; end
if ~isfolder(dstRoot), mkdir(dstRoot); end
addpath(fullfile(srcRoot,'src'));
C = ep5_config(); geom = ep5_geom(C);
ns = C.ns; n = (0:ns-1).';
fid = fopen(fullfile(dstRoot,'axis_semantics.txt'),'w');
f = @(varargin) fprintf(fid, varargin{:});

Xdd = ep5_pilot_band(C, C.pilot_seed, geom.pilot_band);
tx  = ep5_otfs_tx(Xdd, C);
L1  = ep5_link(C, Xdd, C.dev_chan_seeds(1));
Xc  = complex(zeros(C.N,C.M)); Xc(64,128) = 1;
txc = ep5_otfs_tx(Xc, C);

%% (a) is the DD row a delay axis? -------------------------------------------
f('=== A1  the round trip is the identity on the DD grid ===\n');
Y0 = ep5_otfs_rx(tx, C);
f('  max|RX(TX(pilot)) - pilot| = %.3e (the DD grid is reproduced exactly)\n', ...
    max(abs(Y0(:)-Xdd(:))));
f('\n=== A2  a time delay: does it move the DD row? ===\n');
for l = [1 4 12 24]
    d = [zeros(l,1); tx(1:end-l)];
    Y = ep5_otfs_rx(d, C);
    M0 = abs(Y0); M = abs(Y);
    dM = abs(M-M0); dM = max(dM(:));
    rp = sum(M.^2,2); cen = sum((1:C.N).*rp(:)')/sum(rp);
    f('  l = %2d : max||Y|-|Y0|| / max|Y0| = %.3e ; row centroid %8.3f (no shift)\n', ...
        l, dM/max(M0(:)), cen);
end
f('\n=== A3  is the delay a pure phase ramp exp(-j2pi*l*r/N) along the row? ===\n');
for l = [1 4 12 24]
    d = [zeros(l,1); tx(1:end-l)];
    Y = ep5_otfs_rx(d, C);
    ramp = exp(-1i*2*pi*l*(1:C.N)'/C.N);
    pred = Y0 .* ramp;
    f('  l = %2d : max|Y - Y0.*ramp| / max|Y0| = %.3e\n', l, max(abs(Y(:)-pred(:)))/max(abs(Y0(:))));
end
f('  (a small number => the delay is exactly a phase ramp along dim1, i.e. the\n');
f('   row index is the SUBCARRIER index, not a delay position)\n');

%% (b) this round vs the textbook convention --------------------------------
f('\n=== B1  the physical channel on a unit DD cell: THIS ROUND ===\n');
Ythis = abs(ep5_otfs_rx(L1.chan(txc), C));
f('  row profile (dB), rows 56..72 : ');
drt = 10*log10(sum(Ythis.^2,2)/max(sum(Ythis.^2,2)));
for r = 56:72, f('%6.1f', drt(r)); end
f('\n  col profile (dB), cols 118..138: ');
dct = 10*log10(sum(Ythis.^2,1)/max(sum(Ythis.^2,1)));
for c = 118:138, f('%6.1f', dct(c)); end
f('\n');
f('  -> the channel keeps the response in ONE row and spreads it over the\n');
f('     Doppler columns (the per-path FIR taps shift the Jakes spectrum by\n');
f('     tap*98.68 Hz in the frame-DFT basis).\n');

f('\n=== B2  the same with the TEXTBOOK demodulator ===\n');
Ybook = abs(textbook_rx(L1.chan(txc), C));
f('  row profile (dB), rows 56..72 : ');
drb = 10*log10(sum(Ybook.^2,2)/max(sum(Ybook.^2,2)));
for r = 56:72, f('%6.1f', drb(r)); end
f('\n  col profile (dB), cols 118..138: ');
dcb = 10*log10(sum(Ybook.^2,1)/max(sum(Ybook.^2,1)));
for c = 118:138, f('%6.1f', dcb(c)); end
f('\n');
f('  (the textbook round trip is NOT the identity: the symbol-axis transform\n');
f('   sits at the receiver, so a transmitted DD cell is spread over Doppler)\n');

%% (c) the corrected channel-structure figure -------------------------------
f('\n=== C1  the channel-energy percentages on the FULL frame DFT ===\n');
K = -40:40; nCh = 20; prof = zeros(numel(K),1); p3 = 0; p8 = 0; pT = 0;
for i = 1:nCh
    Li = ep5_link(C, Xdd, C.dev_chan_seeds(i));
    G  = fft(Li.pathGains*Li.coeff, [], 1)/ns;
    pa = sum(abs(G).^2,2);
    prof = prof + pa(mod(K,ns)+1);
    p3 = p3 + sum(pa(mod(-3:3,ns)+1));
    p8 = p8 + sum(pa(mod(-8:8,ns)+1));
    pT = pT + sum(pa);
end
prof = prof/nCh; prof_db = 10*log10(prof/max(prof));
e3 = 100*p3/pT; e8 = 100*p8/pT;
f('  |k| <= 3 : %.3f %%   |k| <= 8 : %.3f %%   outside : %.3f %%\n', e3, e8, 100-e8);
f('  (the delivered channel_dd_structure figure used the candidate grid as the\n');
f('   denominator, which made its "the |k|<=8 window keeps 100.00 %%%" a tautology)\n');

% the (k,l) picture of the physical channel
pl = zeros(geom.L_grid, geom.K_grid);
for i = 1:nCh
    Li = ep5_link(C, Xdd, C.dev_chan_seeds(i));
    G  = fft(Li.pathGains*Li.coeff, [], 1)/ns;
    for a = 1:geom.K_grid
        pl(:,a) = pl(:,a) + abs(G(mod(geom.cand_k(a),ns)+1, :)).^2.';
    end
end
pl = pl/nCh;
pl_db = 10*log10(pl/max(pl(:)));

ink1 = [0.043 0.043 0.043]; ink2 = [0.322 0.318 0.306];
fig = figure('Color','w','Position',[40 40 1500 560]);

% A: the (k,l) power profile of the physical channel
axA = axes('Parent',fig,'Position',[0.055 0.44 0.30 0.44]);
imagesc(axA, pl_db.'); set(axA,'YDir','normal'); caxis(axA,[-60 0]);
colormap(axA, parula); hold(axA,'on');
hA = colorbar(axA); set(hA,'Position',[0.363 0.44 0.010 0.44]);
xlabel(axA,'Doppler bin k（−8..8）','Color',ink1); ylabel(axA,'lag l（样本，0..24）','Color',ink1);
title(axA,{'A  物理 EVA 信道的 (Doppler, lag) 功率剖面（20 个 DEV 信道平均）', ...
           sprintf('|k|≤3 占 %.2f %%，|k|≤8 占 %.2f %%，窗外 %.2f %%（= 闭合残差来源）',e3,e8,100-e8)}, ...
      'Color',ink1,'FontSize',11);
set(axA,'FontSize',9,'XColor',ink2,'YColor',ink2);

% B: the frame-DFT profile around DC
axB = axes('Parent',fig,'Position',[0.445 0.44 0.245 0.44]);
hold(axB,'on');
patch(axB,[-8 -8 8 8],[-45 -45 0 0],[0.78 0.86 0.96],'EdgeColor','none');
plot(axB,K,prof_db,'-','Color',[0.1059 0.6863 0.4784],'LineWidth',1.8);
plot(axB,[-3 -3],[-45 0],'r--','LineWidth',1.3); plot(axB,[3 3],[-45 0],'r--','LineWidth',1.3);
plot(axB,[-8 -8],[-45 0],'--','Color',[0.1647 0.4706 0.8392],'LineWidth',1.3);
plot(axB,[8 8],[-45 0],'--','Color',[0.1647 0.4706 0.8392],'LineWidth',1.3);
ylim(axB,[-45 1]); grid(axB,'on'); set(axB,'GridLineStyle',':','XColor',ink2,'YColor',ink2);
xlabel(axB,'帧 DFT 频移 bin k（每 bin 98.694 Hz）','Color',ink1);
ylabel(axB,'dB（相对峰值）','Color',ink1);
title(axB,{'B  同一信道在帧 DFT 基上的 Doppler 功率谱', ...
           '（分母 = 整个帧 DFT，修正了旧图的循环论证）'},'Color',ink1,'FontSize',11);
set(axB,'FontSize',9);

% C: |h_true| on the candidate grid
axC = axes('Parent',fig,'Position',[0.745 0.44 0.185 0.44]);
h1 = ep5_truth(L1.pathGains, L1.coeff, geom.cand_k, ns);
h1m = reshape(abs(h1), geom.K_grid, geom.L_grid);
h1_db = 20*log10(max(h1m,1e-12)/max(h1m(:)));
imagesc(axC, h1_db.'); set(axC,'YDir','normal'); caxis(axC,[-50 0]);
colormap(axC, parula); hold(axC,'on');
hC = colorbar(axC); set(hC,'Position',[0.933 0.44 0.010 0.44]);
xlabel(axC,'Doppler bin k','Color',ink1); ylabel(axC,'lag l','Color',ink1);
title(axC,{'C  |h_true|（DEV 信道 261029001）','估计器要恢复的 425 个系数'},'Color',ink1,'FontSize',11);
set(axC,'FontSize',9,'XColor',ink2,'YColor',ink2);

axT = axes('Parent',fig,'Position',[0.055 0.02 0.90 0.30]); axis(axT,'off');
txt = {sprintf(['这三个面板是**信道本身**的正确画法（(Doppler, lag) 系数域），不是接收 DD 栅格。' ...
    '旧图 channel_dd_structure 的两个百分比用了候选栅格做分母："|k|≤8 覆盖 100.00 %%" 是循环论证。']);
    sprintf(['正确数值（分母 = 整个帧 DFT）：|k|≤3 覆盖 %.2f %%，|k|≤8 覆盖 %.2f %%，窗外 %.2f %%。' ...
    '窗外这 %.2f %% 正是模型闭合残差（实测 1.17e-05，门限 1e-04）的物理来源。'], e3, e8, 100-e8, 100-e8);
    '物理参数（任务指定，未改动）：N=128、M=256、CP=24、Fs=3.84 MHz、fd=296.501 Hz、帧长 10.1333 ms、帧 DFT bin 98.694 Hz；EVA 9 路径 [0 30 150 310 370 710 1090 1730 2510] ns。'};
text(axT, 0.0, 1.0, txt, 'Units','normalized','VerticalAlignment','top', ...
     'HorizontalAlignment','left','FontSize',10,'Color',ink2,'Interpreter','none');
set(fig,'PaperUnits','inches','PaperPosition',[0 0 12.5 4.4],'PaperPositionMode','manual');
exportgraphics(fig, fullfile(dstRoot,'channel_structure_corrected.png'), 'Resolution',200);
exportgraphics(fig, fullfile(dstRoot,'channel_structure_corrected.pdf'), 'ContentType','vector');
savefig(fig, fullfile(dstRoot,'channel_structure_corrected.fig'));
out = struct('prof_db',prof_db,'K',K,'pl_db',pl_db,'h1_db',h1_db,'e3',e3,'e8',e8, ...
    'drt_this',drt,'dct_this',dct,'drb_book',drb,'dcb_book',dcb);
save(fullfile(dstRoot,'channel_structure_corrected.mat'),'out');
fclose(fid);
fprintf('done\n');
end

% =======================================================================
function Ydd = textbook_rx(rx, C)
N = C.N; M = C.M;
r = reshape(rx, N+C.cp, M); rdt = r(C.cp+1:end, :);
Xr = fft(rdt, [], 1)/sqrt(N);
Xh2 = fft(Xr, [], 2)/sqrt(M);
k = (0:N-1); l = (0:M-1);
K = repmat(k(:), 1, M); L = repmat(l, N, 1);
Ydd = Xh2 .* exp(1i*2*pi*L.*K/N);
end
