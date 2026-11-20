function out = aud14_channel_figs(srcRoot, dstRoot)
% AUD14_CHANNEL_FIGS -- the CORRECTED channel figure set + the evidence.
%
% Defects found in the delivered figures (channel_full_dd_heatmap.*,
% channel_dd_structure.*) and fixed here:
%   D1  the red "pilot band" marker was a 2-point DIAGONAL line, not a
%       rectangle (aud9 line 62: plot(x,[c1 c2],[0.5 N+0.5])).
%   D2  the DD-template panel was the MODULATOR-ONLY round trip, labelled
%       "whole-chain response".  It is now the response that INCLUDES the
%       EVA channel, and the modulator-only identity is reported as a
%       measured number instead of as a (blank) picture.
%   D3  the statistic "100.0 % of the template inside the 9 pilot columns"
%       was tautological: the injected cell was at column 128, inside the
%       band by construction.
%   D4  "96.3 % inside |k|<=3" and "the |k|<=8 window keeps 100.00 %" were
%       computed on the CANDIDATE-GRID denominator, so the second is a
%       tautology.  Here the denominator is the FULL frame DFT.
%   D5  the DD-Doppler column axis was not tied to the candidate grid's k.
%       Measured: k = 128 - l, one column = 98.694 Hz, so the candidate
%       window |k|<=8 is columns 120..136, NOT the centre of the axis.
%   D6  the vertical striping was attributed to the EVA 9-path delay
%       structure; the figure now proves how much of it is the pilot's own.
%
% 2026-11-02
if nargin < 1 || isempty(srcRoot), srcRoot = '<WORKTREE>/eva_pq_audit_20261029'; end
if nargin < 2 || isempty(dstRoot), dstRoot = '<WORKTREE>/eva_pq_channel_figs_20261102'; end
if ~isfolder(dstRoot), mkdir(dstRoot); end
addpath(fullfile(srcRoot,'src'));
C = ep5_config(); geom = ep5_geom(C);
ns = C.ns; n = (0:ns-1).';

Xdd = ep5_pilot_band(C, C.pilot_seed, geom.pilot_band);
tx  = ep5_otfs_tx(Xdd, C);
L1  = ep5_link(C, Xdd, C.dev_chan_seeds(1));

%% ===================== EVIDENCE ==========================================
fprintf('=== E1  DD-Doppler column l vs the frame-DFT Doppler bin k ===\n');
Xc = complex(zeros(C.N,C.M)); Xc(64,128) = 1;
txc = ep5_otfs_tx(Xc, C);
for k = [-8 -4 -1 1 4 8]
    Y = ep5_otfs_rx(txc .* exp(1i*2*pi*k*n/ns), C);
    cp = sum(abs(Y).^2,1);
    cen = sum((1:C.M).*cp)/sum(cp);
    fprintf('  k = %+3d  ->  column centroid %7.2f   (128-k = %4d,  err %+0.4f)\n', ...
        k, cen, 128-k, cen-(128-k));
end
fprintf('  => the DD column l carries the Doppler bin k = 128 - l; one column = %.3f Hz.\n', C.dnu_bin);
fprintf('  => the candidate window |k| <= 8 is DD columns 120..136.\n');

fprintf('\n=== E2  a single path: where does a time delay / a Doppler land? ===\n');
for tau = [0 1 2 4 8]
    ch1 = comm.RayleighChannel('SampleRate',C.Fs, ...
        'PathDelays', tau/C.Fs, 'AveragePathGains', 0, 'NormalizePathGains', true, ...
        'MaximumDopplerShift', 0, 'DopplerSpectrum', doppler('Jakes'), ...
        'PathGainsOutputPort', true, 'RandomStream','mt19937ar with seed', ...
        'Seed', C.dev_chan_seeds(1));
    Y1 = ep5_otfs_rx(ch1(txc), C);
    A  = abs(Y1);
    rp = sum(A.^2,2);
    [rr, cc] = ind2sub([C.N C.M], find(A == max(A(:))));
    cenr = sum((1:C.N).*rp)/sum(rp);
    fprintf('  delay %d sample(s), no Doppler -> DD peak (row %3d, col %3d), row centroid %7.2f\n', ...
        tau, rr, cc, cenr);
end

fprintf('\n=== E3  the channel energy over the FULL frame DFT (20 DEV channels) ===\n');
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
prof = prof/nCh;
prof_db = 10*log10(prof/max(prof));
e3 = 100*p3/pT; e8 = 100*p8/pT;
fprintf('  |k| <= 3 (the Jakes support)  : %.2f %% of the FULL frame-DFT energy\n', e3);
fprintf('  |k| <= 8 (the candidate grid): %.2f %%\n', e8);
fprintf('  outside |k| <= 8              : %.2f %%  <- the model-closure residual\n', 100-e8);

fprintf('\n=== E4  the received grid: the Doppler spread and the striping source ===\n');
Y1 = abs(ep5_otfs_rx(L1.yPhys, C));
Yp = abs(ep5_otfs_rx(tx, C));
E  = Y1.^2; colp = sum(E,1);
rp1 = sum(E,2);  rp0 = sum(Yp.^2,2);
db1 = 10*log10(rp1/max(rp1)); db0 = 10*log10(rp0/max(rp0));
fprintf('  received |Y_clean|: band 124..132 = %.2f %%, cols 121..135 = %.2f %%, cols 120..136 = %.2f %%\n', ...
    100*sum(colp(geom.pilot_cols))/sum(colp), ...
    100*sum(colp(121:135))/sum(colp), 100*sum(colp(120:136))/sum(colp));
fprintf('  -> the spread is +-3 columns = +-%.1f Hz = the Jakes support (|k| <= %.3f bins)\n', ...
    3*C.dnu_bin, C.fd_bins);
fprintf('  row profile (dB): with channel std = %.2f, pilot-only std = %.2f, correlation = %.4f\n', ...
    std(db1), std(db0), corr(db0(:), db1(:)));
fprintf('  -> the vertical striping is dominated by the PILOT, not by the 9 EVA paths.\n');

fprintf('\n=== E5  the DD template: modulator only vs with the channel ===\n');
Yc0 = ep5_otfs_rx(ep5_otfs_tx(Xc, C), C);
nAbove = sum(sum(Yc0 > max(Yc0(:))*1e-3));
[tc_r, tc_c] = ind2sub([C.N C.M], find(Yc0 == max(Yc0(:))));
Yc  = abs(ep5_otfs_rx(L1.chan(txc), C));
Yc_db = 20*log10(max(Yc,1e-12)/max(Yc(:)));
tp = sum(Yc.^2,2); tq = sum(Yc.^2,1);
rspan = find(tp > max(tp)*1e-3); cspan = find(tq > max(tq)*1e-3);
fprintf('  modulator only : %d of %d cells above -60 dB, peak at (row %d, col %d) => the identity\n', ...
    nAbove, C.N*C.M, tc_r, tc_c);
fprintf('  with the channel: the response spans rows %d..%d and columns %d..%d\n', ...
    rspan(1), rspan(end), cspan(1), cspan(end));

%% ===================== FIGURE ============================================
h1 = ep5_truth(L1.pathGains, L1.coeff, geom.cand_k, ns);
assert(numel(h1) == geom.Q, 'EP5:H_LEN');
h1m = reshape(abs(h1), geom.K_grid, geom.L_grid);
h1_db = 20*log10(max(h1m,1e-12)/max(h1m(:)));
Y1_db = 20*log10(max(Y1,1e-12)/max(Y1(:)));
Yp_db = 20*log10(max(Yp,1e-12)/max(Yp(:)));

ink1 = [0.043 0.043 0.043]; ink2 = [0.322 0.318 0.306];
fig = figure('Color','w','Position',[40 40 1560 880]);

% ---- A: the channel's Doppler profile over the FULL frame DFT
axA = axes('Parent',fig,'Position',[0.055 0.575 0.245 0.33]);
hold(axA,'on');
patch(axA, [-8 -8 8 8], [-45 -45 0 0], [0.78 0.86 0.96], 'EdgeColor','none');
plot(axA, K, prof_db, '-', 'Color',[0.1059 0.6863 0.4784],'LineWidth',1.8);
plot(axA,[-3 -3],[-45 0],'r--','LineWidth',1.3);
plot(axA,[ 3  3],[-45 0],'r--','LineWidth',1.3);
plot(axA,[-8 -8],[-45 0],'--','Color',[0.1647 0.4706 0.8392],'LineWidth',1.3);
plot(axA,[ 8  8],[-45 0],'--','Color',[0.1647 0.4706 0.8392],'LineWidth',1.3);
ylim(axA,[-45 1]); grid(axA,'on'); set(axA,'GridLineStyle',':','XColor',ink2,'YColor',ink2);
xlabel(axA,'帧 DFT 频移 bin k（每 bin 98.694 Hz）','Color',ink1);
ylabel(axA,'dB（相对峰值）','Color',ink1);
title(axA,{'A  物理 EVA 信道的 Doppler 功率谱（20 个 DEV 信道平均）', ...
           sprintf('红虚线 = 物理支撑 |k|≤3；蓝框 = 候选窗 |k|≤8（含 %.2f %% 能量）',e8)}, ...
      'Color',ink1,'FontSize',11);
set(axA,'FontSize',9);

% ---- B: |h_true| on the candidate grid
axB = axes('Parent',fig,'Position',[0.365 0.575 0.185 0.33]);
imagesc(axB, h1_db.'); set(axB,'YDir','normal'); caxis(axB,[-50 0]);
colormap(axB, parula); hold(axB,'on');
hB = colorbar(axB); set(hB,'Position',[0.553 0.575 0.008 0.33]);
xlabel(axB,'Doppler bin k（−8..8）','Color',ink1); ylabel(axB,'lag l（样本，0..24）','Color',ink1);
title(axB,{'B  |h_true|（DEV 信道 261029001）','估计器要恢复的 425 个系数'},'Color',ink1,'FontSize',11);
set(axB,'FontSize',9,'XColor',ink2,'YColor',ink2);

% ---- C: the DD template WITH the channel
axC = axes('Parent',fig,'Position',[0.615 0.575 0.20 0.33]);
imagesc(axC, Yc_db); set(axC,'YDir','normal'); caxis(axC,[-30 0]);
colormap(axC, parula); hold(axC,'on');
c1 = geom.pilot_cols(1)-0.5; c2 = geom.pilot_cols(end)+0.5;
plot(axC,[c1 c2 c2 c1 c1],[0.5 0.5 C.N+0.5 C.N+0.5 0.5],'r--','LineWidth',1.2);
hC = colorbar(axC); set(hC,'Position',[0.819 0.575 0.008 0.33]);
xlabel(axC,'DD-Doppler 列 l（1..256）','Color',ink1);
ylabel(axC,'DD-Delay 行（1..128）','Color',ink1);
title(axC,{'C  DD 模板：单位 DD 格 → EVA 信道 → 接收','含信道的真实响应'},'Color',ink1,'FontSize',11);
set(axC,'FontSize',9,'XColor',ink2,'YColor',ink2);

% ---- D: the observation design
axD = axes('Parent',fig,'Position',[0.875 0.575 0.10 0.33]);
obsMap = zeros(C.N,C.M); obsMap(geom.obsIndex) = 1;
imagesc(axD, obsMap); set(axD,'YDir','normal'); caxis(axD,[0 1.2]);
colormap(axD, [1 1 1; 0.1647 0.4706 0.8392]); hold(axD,'on');
plot(axD,[c1 c2 c2 c1 c1],[0.5 0.5 C.N+0.5 C.N+0.5 0.5],'r--','LineWidth',1.2);
xlim(axD,[c1-16 c2+16]); ylim(axD,[0.5 C.N+0.5]);
xlabel(axD,'DD-Doppler 列','Color',ink1); ylabel(axD,'DD-Delay 行','Color',ink1);
title(axD,{'D  观测设计：256 格','pilot 带 9 列（红框）'},'Color',ink1,'FontSize',11);
set(axD,'FontSize',9,'XColor',ink2,'YColor',ink2);

% ---- E: the received grid of one DEV channel
axE = axes('Parent',fig,'Position',[0.055 0.075 0.60 0.32]);
imagesc(axE, Y1_db); set(axE,'YDir','normal'); caxis(axE,[-50 0]);
colormap(axE, parula); hold(axE,'on');
plot(axE,[c1 c2 c2 c1 c1],[0.5 0.5 C.N+0.5 C.N+0.5 0.5],'r--','LineWidth',1.3);
[rr, cc] = ind2sub([C.N C.M], find(Y1 == max(Y1(:))));
plot(axE, cc, rr, 'w+','MarkerSize',12,'LineWidth',1.5);
hE = colorbar(axE); set(hE,'Position',[0.663 0.075 0.008 0.32]);
xlabel(axE,'DD-Doppler 列 l（1..256）','Color',ink1);
ylabel(axE,'DD-Delay 行（1..128）','Color',ink1);
title(axE,{'E  单个 DEV 信道的无噪接收 DD 栅格 |Y_clean|（pilot × 信道的乘积，不是信道本身）', ...
           sprintf('白色 + = 峰值格（行 %d，列 %d）；红色矩形 = 9 个 pilot 列 %s', rr, cc, mat2str(geom.pilot_cols))}, ...
      'Color',ink1,'FontSize',11);
set(axE,'FontSize',9,'XColor',ink2,'YColor',ink2);

% ---- F: the pilot-only control
axF = axes('Parent',fig,'Position',[0.70 0.075 0.27 0.32]);
imagesc(axF, Yp_db); set(axF,'YDir','normal'); caxis(axF,[-50 0]);
colormap(axF, parula); hold(axF,'on');
plot(axF,[c1 c2 c2 c1 c1],[0.5 0.5 C.N+0.5 C.N+0.5 0.5],'r--','LineWidth',1.3);
hF = colorbar(axF); set(hF,'Position',[0.977 0.075 0.008 0.32]);
xlabel(axF,'DD-Doppler 列 l','Color',ink1); ylabel(axF,'DD-Delay 行','Color',ink1);
title(axF,{'F  同一 pilot、不经过信道（仅调制器往返）', ...
           '对照：E 的竖向条纹有多少来自 pilot'},'Color',ink1,'FontSize',11);
set(axF,'FontSize',9,'XColor',ink2,'YColor',ink2);

% ---- the caption
axT = axes('Parent',fig,'Position',[0.055 0.005 0.92 0.062]); axis(axT,'off');
txt = {sprintf(['轴向映射（实测，E1）：DD-Doppler 列 l ↔ 帧 DFT 频移 bin k，k = 128 − l；每列 %.3f Hz。' ...
    '因此候选窗 |k|≤8 = DD 列 120..136，而 pilot 带是列 %s。'], C.dnu_bin, mat2str(geom.pilot_cols));
    sprintf(['物理支撑 |k|≤3 覆盖 %.2f %% 的信道能量（Jakes 支撑 ±%.3f bin = ±%.1f Hz）；候选窗 |k|≤8 覆盖 %.2f %%；' ...
    '窗外 %.2f %% 就是模型闭合残差的来源。'], e3, C.fd_bins, C.fd, e8, 100-e8);
    sprintf(['DD 模板（Panel C，含信道）：能量集中在行 %d..%d、列 %d..%d。' ...
    '仅调制器往返（不含信道）是严格恒等映射：32768 格中只有 %d 格高于 −60 dB，峰值在 (行 %d, 列 %d)。'], ...
    rspan(1), rspan(end), cspan(1), cspan(end), nAbove, tc_r, tc_c);
    sprintf(['Panel E 是 pilot 与信道的乘积，不是信道本身：能量 %.2f %% 在 9 个 pilot 列内、%.2f %% 在列 121..135 内' ...
    '（即 ±3 列 = 物理 Doppler 支撑）。Panel F 证明 E 的竖向条纹主要来自 pilot 的逐行随机相位' ...
    '（行剖面标准差：仅 pilot %.2f dB、含信道 %.2f dB，相关系数 %.4f）——不能读成信道的时延结构。'], ...
    100*sum(colp(geom.pilot_cols))/sum(colp), 100*sum(colp(121:135))/sum(colp), std(db0), std(db1), corr(db0(:),db1(:)));
    '物理参数（任务指定，未改动）：N=128、M=256、CP=24、Fs=3.84 MHz、fd=296.501 Hz、帧长 10.1333 ms、帧 DFT bin 98.694 Hz。'};
text(axT, 0.0, 1.0, txt, 'Units','normalized','VerticalAlignment','top', ...
     'HorizontalAlignment','left','FontSize',9.5,'Color',ink2,'Interpreter','none');

set(fig,'PaperUnits','inches','PaperPosition',[0 0 13 7.3],'PaperPositionMode','manual');
exportgraphics(fig, fullfile(dstRoot,'channel_dd_truth.png'), 'Resolution',200);
exportgraphics(fig, fullfile(dstRoot,'channel_dd_truth.pdf'), 'ContentType','vector');
savefig(fig, fullfile(dstRoot,'channel_dd_truth.fig'));
out = struct('prof_db',prof_db,'K',K,'h1_db',h1_db,'Yc_db',Yc_db,'Y1_db',Y1_db, ...
    'Yp_db',Yp_db,'e3',e3,'e8',e8,'nAbove',nAbove,'rspan',rspan,'cspan',cspan, ...
    'std_chan',std(db1),'std_pilot',std(db0),'corr',corr(db0(:),db1(:)), ...
    'peak_rc',[rr cc],'pilot_cols',geom.pilot_cols,'seeds',C.dev_chan_seeds(1:nCh), ...
    'colp',colp);
save(fullfile(dstRoot,'channel_dd_truth.mat'),'out');
fprintf('\ncorrected channel figures written to %s\n', dstRoot);
end
