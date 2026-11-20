function out = aud12_channel_figs(srcRoot, dstRoot)
% AUD12_CHANNEL_FIGS -- the CORRECTED channel figure set.
%
% Fixes over aud8/aud9 (see REPORT_ZH.md section on the figures):
%  1. the pilot-band marker is a RECTANGLE (aud9 drew a 2-point diagonal);
%  2. the DD template INCLUDES the physical EVA channel (aud9's panel C was
%     the modulator-only round trip, so it showed the identity, not the
%     channel) and the modulator-only identity is reported as a number;
%  3. the "100 % of the template inside the 9 pilot columns" statistic is
%     dropped: the injected cell WAS in the band, so it was tautological;
%  4. the Doppler axis is annotated with the measured column<->frame-DFT-bin
%     mapping (k = 128 - l), which is what makes the picture readable;
%  5. the channel-energy percentages are computed over the FULL frame DFT,
%     not over the candidate grid (the old "the |k| <= 8 window keeps
%     100.00 %" was a tautology).
%
% 2026-11-02
if nargin < 1 || isempty(srcRoot), srcRoot = '<WORKTREE>/eva_pq_audit_20261029'; end
if nargin < 2 || isempty(dstRoot), dstRoot = '<WORKTREE>/eva_pq_channel_figs_20261102'; end
if ~isfolder(dstRoot), mkdir(dstRoot); end
addpath(fullfile(srcRoot,'src'));
C = ep5_config(); geom = ep5_geom(C);
ns = C.ns;

Xdd = ep5_pilot_band(C, C.pilot_seed, geom.pilot_band);
tx  = ep5_otfs_tx(Xdd, C);

% ---------------------------------------------------------------- data -----
% (A) the physical channel's Doppler profile over the FULL frame DFT
K = -40:40; nCh = 20; prof = zeros(numel(K),1);
p3 = 0; p8 = 0; pT = 0;
for i = 1:nCh
    Li = ep5_link(C, Xdd, C.dev_chan_seeds(i));
    G = fft(Li.pathGains*Li.coeff, [], 1)/ns;
    pa = sum(abs(G).^2, 2);
    prof = prof + pa(mod(K,ns)+1);
    p3 = p3 + sum(pa(mod(-3:3,ns)+1));
    p8 = p8 + sum(pa(mod(-8:8,ns)+1));
    pT = pT + sum(pa);
end
prof = prof/nCh;
prof_db = 10*log10(prof/max(prof));
e3 = 100*p3/pT; e8 = 100*p8/pT;

% (B) |h_true| on the candidate grid, one DEV channel
L1 = ep5_link(C, Xdd, C.dev_chan_seeds(1));
h1 = ep5_truth(L1.pathGains, L1.coeff, geom.cand_k, ns);
assert(numel(h1) == geom.Q, 'EP5:H_LEN');
h1m = reshape(abs(h1), geom.K_grid, geom.L_grid);
h1_db = 20*log10(max(h1m,1e-12)/max(h1m(:)));

% (C) the DD template WITH the physical channel (unit DD cell -> link -> RX)
Xc = complex(zeros(C.N,C.M)); Xc(64,128) = 1;
txc = ep5_otfs_tx(Xc, C);
chc = comm.RayleighChannel('SampleRate',C.Fs, 'PathDelays',C.path_delay_ns*1e-9, ...
    'AveragePathGains',C.path_power_db, 'NormalizePathGains',true, ...
    'MaximumDopplerShift',C.fd, 'DopplerSpectrum',doppler('Jakes'), ...
    'PathGainsOutputPort',true, 'RandomStream','mt19937ar with seed', ...
    'Seed',C.dev_chan_seeds(1));
Yc = abs(ep5_otfs_rx(chc(txc), C));
Yc_db = 20*log10(max(Yc,1e-12)/max(Yc(:)));
% the modulator-only round trip, for the number
Yc0 = abs(ep5_otfs_rx(ep5_otfs_tx(Xc,C), C));
nAbove = sum(Yc0 > max(Yc0(:))*1e-3);
[tc_r, tc_c] = ind2sub([C.N C.M], find(Yc0==max(Yc0(:))));
% where the channel-bearing template puts its energy
tp = sum(Yc.^2,2); tq = sum(Yc.^2,1);
rspan = find(tp > max(tp)*1e-3); cspan = find(tq > max(tq)*1e-3);

% (D) the received grid of one DEV channel + the observation cells
Y1 = abs(ep5_otfs_rx(L1.yPhys, C));
Y1_db = 20*log10(max(Y1,1e-12)/max(Y1(:)));
% the modulator-only received grid (pilot, no channel): is the striping the pilot's?
Yp = abs(ep5_otfs_rx(tx, C)); Yp_db = 20*log10(max(Yp,1e-12)/max(Yp(:)));
strip_pilot = std(sum(20*log10(max(Yp,1e-12)),1));
strip_chan  = std(sum(20*log10(max(Y1,1e-12)),1));

E = abs(Y1).^2; colp = sum(E,1);
inBand = 100*sum(colp(geom.pilot_cols))/sum(colp);
inWin  = 100*sum(colp(121:136))/sum(colp);

% ------------------------------------------------------------- the figure --
ink1 = [0.043 0.043 0.043]; ink2 = [0.322 0.318 0.306];
fig = figure('Color','w','Position',[40 40 1560 900]);
pos = { [0.055 0.575 0.245 0.33], [0.365 0.575 0.185 0.33], ...
        [0.615 0.575 0.20 0.33],  [0.875 0.575 0.10 0.33] };

% ---- Panel A: the channel's Doppler profile over the full frame DFT
axA = axes('Parent',fig,'Position',pos{1});
plot(axA, K, prof_db, '-', 'Color',[0.1059 0.6863 0.4784],'LineWidth',1.8);
hold(axA,'on');
plot(axA,[-3 -3],[min(prof_db)-6 0],'r--','LineWidth',1.2);
plot(axA,[ 3  3],[min(prof_db)-6 0],'r--','LineWidth',1.2);
plot(axA,[-8 -8],[min(prof_db)-6 0],'--','Color',[0.1647 0.4706 0.8392],'LineWidth',1.2);
plot(axA,[ 8  8],[min(prof_db)-6 0],'--','Color',[0.1647 0.4706 0.8392],'LineWidth',1.2);
plot(axA,[-8 8],[-20 -20],'-','Color',[0.1647 0.4706 0.8392],'LineWidth',3);
grid(axA,'on'); set(axA,'GridLineStyle',':','XColor',ink2,'YColor',ink2);
xlabel(axA,'帧 DFT 频移 bin k（每 bin 98.694 Hz）','Color',ink1);
ylabel(axA,'dB（相对峰值）','Color',ink1);
title(axA,{'A  物理 EVA 信道的 Doppler 功率谱（20 个 DEV 信道平均）', ...
           sprintf('红虚线 = 物理支撑 |k|≤3；蓝 = 候选窗 |k|≤8（%.2f %% 能量）',e8)}, ...
      'Color',ink1,'FontSize',11);
set(axA,'FontSize',9);

% ---- Panel B: |h_true| on the candidate grid
axB = axes('Parent',fig,'Position',pos{2});
imagesc(axB, h1_db.'); set(axB,'YDir','normal'); caxis(axB,[-50 0]);
colormap(axB, parula); hold(axB,'on');
hB = colorbar(axB); set(hB,'Position',[0.553 0.575 0.008 0.33]);
xlabel(axB,'Doppler bin k','Color',ink1); ylabel(axB,'lag l（样本）','Color',ink1);
title(axB,{'B  |h_true|（DEV 信道 261029001）','估计器要恢复的 425 个系数'},'Color',ink1,'FontSize',11);
set(axB,'FontSize',9,'XColor',ink2,'YColor',ink2);

% ---- Panel C: the DD template WITH the channel
axC = axes('Parent',fig,'Position',pos{3});
imagesc(axC, Yc_db); set(axC,'YDir','normal'); caxis(axC,[-40 0]);
colormap(axC, parula); hold(axC,'on');
c1 = geom.pilot_cols(1)-0.5; c2 = geom.pilot_cols(end)+0.5;
plot(axC,[c1 c2 c2 c1 c1],[0.5 0.5 C.N+0.5 C.N+0.5 0.5],'r--','LineWidth',1.2);
hC = colorbar(axC); set(hC,'Position',[0.819 0.575 0.008 0.33]);
xlabel(axC,'DD-Doppler 列 l（1..256，Δ=98.694 Hz）','Color',ink1);
ylabel(axC,'DD-Delay 行（1..128）','Color',ink1);
title(axC,{'C  DD 模板：单位 DD 格 → EVA 信道 → 接收','（含信道的真实响应）'},'Color',ink1,'FontSize',11);
set(axC,'FontSize',9,'XColor',ink2,'YColor',ink2);

% ---- Panel D: the observation design (as a separate small panel)
axD = axes('Parent',fig,'Position',pos{4});
obsMap = zeros(C.N,C.M); obsMap(geom.obsIndex) = 1;
imagesc(axD, obsMap); set(axD,'YDir','normal'); caxis(axD,[0 1.2]);
colormap(axD, [1 1 1; 0.1647 0.4706 0.8392]); hold(axD,'on');
plot(axD,[c1 c2 c2 c1 c1],[0.5 0.5 C.N+0.5 C.N+0.5 0.5],'r--','LineWidth',1.2);
xlim(axD,[c1-16 c2+16]); ylim(axD,[0.5 C.N+0.5]);
xlabel(axD,'DD-Doppler 列','Color',ink1); ylabel(axD,'DD-Delay 行','Color',ink1);
title(axD,{'D  观测设计：256 格','pilot 带 9 列（红框）'},'Color',ink1,'FontSize',11);
set(axD,'FontSize',9,'XColor',ink2,'YColor',ink2);

% ---- Panel E: the received grid (one DEV channel), full width
axE = axes('Parent',fig,'Position',[0.055 0.075 0.60 0.32]);
imagesc(axE, Y1_db); set(axE,'YDir','normal'); caxis(axE,[-50 0]);
colormap(axE, parula); hold(axE,'on');
plot(axE,[c1 c2 c2 c1 c1],[0.5 0.5 C.N+0.5 C.N+0.5 0.5],'r--','LineWidth',1.3);
[rr, cc] = ind2sub([C.N C.M], find(Y1==max(Y1(:))));
plot(axE, cc, rr, 'w+','MarkerSize',11,'LineWidth',1.4);
hE = colorbar(axE); set(hE,'Position',[0.663 0.075 0.008 0.32]);
xlabel(axE,'DD-Doppler 列 l（1..256）','Color',ink1);
ylabel(axE,'DD-Delay 行（1..128）','Color',ink1);
title(axE,{'E  单个 DEV 信道的无噪接收 DD 栅格 |Y_clean|（pilot × 信道的乘积，不是信道本身）', ...
           sprintf('白色 + = 峰值格（行 %d，列 %d）；红色矩形 = 9 个 pilot 列 %s', rr, cc, mat2str(geom.pilot_cols))}, ...
      'Color',ink1,'FontSize',11);
set(axE,'FontSize',9,'XColor',ink2,'YColor',ink2);

% ---- Panel F: the pilot-only received grid, for the attribution
axF = axes('Parent',fig,'Position',[0.70 0.075 0.27 0.32]);
imagesc(axF, Yp_db); set(axF,'YDir','normal'); caxis(axF,[-50 0]);
colormap(axF, parula); hold(axF,'on');
plot(axF,[c1 c2 c2 c1 c1],[0.5 0.5 C.N+0.5 C.N+0.5 0.5],'r--','LineWidth',1.3);
hF = colorbar(axF); set(hF,'Position',[0.977 0.075 0.008 0.32]);
xlabel(axF,'DD-Doppler 列 l','Color',ink1); ylabel(axF,'DD-Delay 行','Color',ink1);
title(axF,{'F  同一 pilot、不经过信道（调制器往返）', ...
           '对照：E 的竖向条纹有多少来自 pilot'},'Color',ink1,'FontSize',11);
set(axF,'FontSize',9,'XColor',ink2,'YColor',ink2);

% ---- the caption
axT = axes('Parent',fig,'Position',[0.055 0.005 0.92 0.062]); axis(axT,'off');
txt = {sprintf(['轴向映射（实测）：DD-Doppler 列 l ↔ 帧 DFT 频移 bin k，k = 128 − l（l=128 ↔ k=0）；' ...
    '每列 %.3f Hz。k=+4 → 峰值列 120、质心 124；k=−4 → 峰值列 135、质心 132（质心严格 = 128−k）。'], C.dnu_bin);
    sprintf(['物理支撑 |k|≤3 覆盖 %.2f %% 的信道能量（Jakes 支撑 ±%.3f bin）；候选窗 |k|≤8 覆盖 %.2f %%；' ...
    '窗外 %.2f %% 就是模型闭合残差的来源。'], e3, C.fd_bins, e8, 100-e8);
    sprintf(['DD 模板（Panel C，含信道）：能量集中在行 %d..%d、列 %d..%d。' ...
    '调制器单独往返（不含信道）是严格恒等映射：32768 格中只有 %d 格高于 −60 dB，峰值在 (行 %d, 列 %d)。'], ...
    rspan(1), rspan(end), cspan(1), cspan(end), nAbove, tc_r, tc_c);
    sprintf(['Panel E 是 pilot 与信道的乘积，不是信道本身：能量 %.2f %% 在 9 个 pilot 列内、%.2f %% 在列 121..136 内。' ...
    'Panel F 证明 Panel E 的竖向条纹主要来自 pilot 的逐行随机相位（F 的行剖面标准差 %.2f dB vs E 的 %.2f dB），' ...
    '不能读成信道的时延结构。'], inBand, inWin, strip_pilot, strip_chan);
    '物理参数（任务指定，未改动）：N=128、M=256、CP=24、Fs=3.84 MHz、fd=296.501 Hz、帧长 10.1333 ms、帧 DFT bin 98.694 Hz。'};
text(axT, 0.0, 1.0, txt, 'Units','normalized','VerticalAlignment','top', ...
     'HorizontalAlignment','left','FontSize',9.5,'Color',ink2,'Interpreter','none');

set(fig,'PaperUnits','inches','PaperPosition',[0 0 13 7.5],'PaperPositionMode','manual');
exportgraphics(fig, fullfile(dstRoot,'channel_dd_truth.png'), 'Resolution',200);
exportgraphics(fig, fullfile(dstRoot,'channel_dd_truth.pdf'), 'ContentType','vector');
savefig(fig, fullfile(dstRoot,'channel_dd_truth.fig'));
out = struct('prof_db',prof_db,'K',K,'h1_db',h1_db,'Yc_db',Yc_db,'Y1_db',Y1_db, ...
    'Yp_db',Yp_db,'e3',e3,'e8',e8,'inBand',inBand,'inWin',inWin,'nAbove',nAbove, ...
    'rspan',rspan,'cspan',cspan,'strip_pilot',strip_pilot,'strip_chan',strip_chan, ...
    'peak_rc',[rr cc],'pilot_cols',geom.pilot_cols,'seeds',C.dev_chan_seeds(1:nCh));
save(fullfile(dstRoot,'channel_dd_truth.mat'),'out');

fprintf('corrected channel figures written to %s\n', dstRoot);
fprintf('  A: |k|<=3 -> %.2f %% of the FULL frame-DFT channel energy; |k|<=8 -> %.2f %%; outside -> %.2f %%\n', ...
    e3, e8, 100-e8);
fprintf('  C: the channel-bearing template spans rows %d..%d, cols %d..%d\n', ...
    rspan(1), rspan(end), cspan(1), cspan(end));
fprintf('  the modulator-only round trip: %d of %d cells above -60 dB (peak at row %d, col %d)\n', ...
    nAbove, C.N*C.M, tc_r, tc_c);
fprintf('  E: %.2f %% of the received energy in the 9 pilot columns, %.2f %% in cols 121..136\n', inBand, inWin);
fprintf('  row-profile std: pilot-only %.2f dB vs with-channel %.2f dB\n', strip_pilot, strip_chan);
end
