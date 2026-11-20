function out = aud20_final(srcRoot, dstRoot)
% AUD20_FINAL -- the definitive corrected channel figure set + evidence.
%
% Verified facts (all measured; see axis_semantics.txt / evidence.txt):
%   * RX(TX(pilot)) reproduces the DD grid exactly (4.9e-16): the modulator
%     round trip IS the identity on the DD grid.
%   * A time delay of l samples does NOT move the DD row: the |Y| pattern is
%     bit-identical (4.4e-16) and the row centroid stays at 64.500.  A delay
%     appears as a PHASE RAMP along dim1, so dim1 is the symbol-internal
%     index (subcarrier-like), NOT a delay position.
%   * A Doppler shift of k frame-DFT bins moves the DD column to exactly
%     l = 128 - k (error 0.00000 for k = +-1, +-4, +-8).  One column =
%     98.684 Hz.
%   * Therefore the pilot band (cols 124..132) = k +4..-4, i.e. the
%     OBSERVABLE Doppler range, while the candidate grid |k|<=8 =
%     cols 120..136.  The candidates at |k| = 8 put only 2.2 % of their
%     energy into the observed cells (22.2 % at k = 0).
%   * The channel energy on the FULL frame DFT: |k|<=3 -> 94.93 %,
%     |k|<=8 -> 98.59 %, outside -> 1.41 % (= the closure residual).
%   * The vertical striping of the received grid is CHANNEL-induced: the
%     pilot-only row profile is exactly flat (std 0.000000 dB) and the
%     with-channel one has std 1.83 dB.
%
% DEFECTS FIXED relative to the delivered channel_full_dd_heatmap.*:
%   F1 the pilot-band marker was a DIAGONAL line, not a rectangle;
%   F2 panel C was the modulator-only round trip but labelled "whole-chain
%      response" (and was blank at its colour scale);
%   F3 the "100.0 % of the template inside the 9 pilot columns" statistic
%      was tautological (the injected cell was inside the band);
%   F4 the |k|<=8 "keeps 100.00 %" claim used the candidate grid as the
%      denominator;
%   F5 the DD column <-> candidate k mapping was never stated, so the
%      figure could not be read against the estimator's candidate grid;
%   F6 the row axis was labelled "DD-Delay", which the measurements
%      contradict (a delay does not move the row);
%   F7 the striping attribution was never measured.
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
Xc  = complex(zeros(C.N,C.M)); Xc(64,128) = 1;
txc = ep5_otfs_tx(Xc, C);

Y1 = abs(ep5_otfs_rx(L1.yPhys, C));
Yp = abs(ep5_otfs_rx(tx, C));
E  = Y1.^2; colp = sum(E,1);
rp1 = sum(E,2); rp0 = sum(Yp.^2,2);
db1 = 10*log10(rp1/max(rp1)); db0 = 10*log10(rp0/max(rp0));
Y1_db = 20*log10(max(Y1,1e-12)/max(Y1(:)));
Yp_db = 20*log10(max(Yp,1e-12)/max(Yp(:)));
Yc  = abs(ep5_otfs_rx(L1.chan(txc), C));
Yc_db = 20*log10(max(Yc,1e-12)/max(Yc(:)));
Yc0 = abs(ep5_otfs_rx(ep5_otfs_tx(Xc, C), C));
nAbove = sum(sum(Yc0 > max(Yc0(:))*1e-3));
tp = sum(Yc.^2,2); tq = sum(Yc.^2,1);
rspan = find(tp > max(tp)*1e-3); cspan = find(tq > max(tq)*1e-3);
h1 = ep5_truth(L1.pathGains, L1.coeff, geom.cand_k, ns);
h1m = reshape(abs(h1), geom.K_grid, geom.L_grid);
h1_db = 20*log10(max(h1m,1e-12)/max(h1m(:)));
[rr, cc] = ind2sub([C.N C.M], find(Y1 == max(Y1(:))));

% the observability of the candidate Doppler bins
obs = zeros(1, 17);
for a = 1:geom.K_grid
    k = geom.cand_k(a);
    Yk = ep5_otfs_rx(tx .* exp(1i*2*pi*k*n/ns), C);
    obs(a) = 100*sum(abs(Yk(geom.obsIndex)).^2)/sum(abs(Yk(:)).^2);
end

% the channel energy on the full frame DFT
K = -40:40; nCh = 20; prof = zeros(numel(K),1); p3 = 0; p8 = 0; pT = 0;
pl = zeros(geom.L_grid, geom.K_grid);
for i = 1:nCh
    Li = ep5_link(C, Xdd, C.dev_chan_seeds(i));
    G  = fft(Li.pathGains*Li.coeff, [], 1)/ns;
    pa = sum(abs(G).^2,2);
    prof = prof + pa(mod(K,ns)+1);
    p3 = p3 + sum(pa(mod(-3:3,ns)+1));
    p8 = p8 + sum(pa(mod(-8:8,ns)+1));
    pT = pT + sum(pa);
    for a = 1:geom.K_grid
        pl(:,a) = pl(:,a) + abs(G(mod(geom.cand_k(a),ns)+1, :)).^2.';
    end
end
prof = prof/nCh; prof_db = 10*log10(prof/max(prof));
pl = pl/nCh; pl_db = 10*log10(pl/max(pl(:)));
e3 = 100*p3/pT; e8 = 100*p8/pT;

ink1 = [0.043 0.043 0.043]; ink2 = [0.322 0.318 0.306];
fig = figure('Color','w','Position',[40 40 1560 880]);
c1 = geom.pilot_cols(1)-0.5; c2 = geom.pilot_cols(end)+0.5;

% ---- A: the physical channel in the (Doppler, lag) coefficient domain
axA = axes('Parent',fig,'Position',[0.055 0.575 0.245 0.33]);
imagesc(axA, pl_db); set(axA,'YDir','normal'); caxis(axA,[-60 0]);
colormap(axA, parula); hold(axA,'on');
hA = colorbar(axA); set(hA,'Position',[0.303 0.575 0.008 0.33]);
xlabel(axA,'Doppler bin k（−8..8）','Color',ink1); ylabel(axA,'lag l（样本，0..24）','Color',ink1);
title(axA,{'A  物理 EVA 信道的 (Doppler, lag) 功率剖面', ...
           sprintf('20 个 DEV 信道平均；估计器真正要恢复的域')},'Color',ink1,'FontSize',11);
set(axA,'FontSize',9,'XColor',ink2,'YColor',ink2);

% ---- B: the frame-DFT Doppler profile
axB = axes('Parent',fig,'Position',[0.365 0.575 0.215 0.33]);
hold(axB,'on');
patch(axB,[-8 -8 8 8],[-45 -45 0 0],[0.78 0.86 0.96],'EdgeColor','none');
plot(axB,K,prof_db,'-','Color',[0.1059 0.6863 0.4784],'LineWidth',1.8);
plot(axB,[-3 -3],[-45 0],'r--','LineWidth',1.3); plot(axB,[3 3],[-45 0],'r--','LineWidth',1.3);
plot(axB,[-8 -8],[-45 0],'--','Color',[0.1647 0.4706 0.8392],'LineWidth',1.3);
plot(axB,[8 8],[-45 0],'--','Color',[0.1647 0.4706 0.8392],'LineWidth',1.3);
ylim(axB,[-45 1]); grid(axB,'on'); set(axB,'GridLineStyle',':','XColor',ink2,'YColor',ink2);
xlabel(axB,'帧 DFT 频移 bin k（每 bin 98.684 Hz）','Color',ink1);
ylabel(axB,'dB（相对峰值）','Color',ink1);
title(axB,{'B  同一信道在帧 DFT 基上的 Doppler 功率谱', ...
           sprintf('|k|≤3 占 %.2f %%；|k|≤8 占 %.2f %%；窗外 %.2f %%',e3,e8,100-e8)}, ...
      'Color',ink1,'FontSize',11);
set(axB,'FontSize',9);

% ---- C: the DD template WITH the channel
axC = axes('Parent',fig,'Position',[0.635 0.575 0.185 0.33]);
imagesc(axC, Yc_db); set(axC,'YDir','normal'); caxis(axC,[-30 0]);
colormap(axC, parula); hold(axC,'on');
plot(axC,[c1 c2 c2 c1 c1],[0.5 0.5 C.N+0.5 C.N+0.5 0.5],'r--','LineWidth',1.2);
hC = colorbar(axC); set(hC,'Position',[0.823 0.575 0.008 0.33]);
xlabel(axC,'DD-Doppler 列 l','Color',ink1); ylabel(axC,'DD 行 r（符号内索引）','Color',ink1);
title(axC,{'C  DD 模板：单位 DD 格 → EVA 信道 → 接收','（含信道的真实响应）'},'Color',ink1,'FontSize',11);
set(axC,'FontSize',9,'XColor',ink2,'YColor',ink2);

% ---- D: the observation design
axD = axes('Parent',fig,'Position',[0.875 0.575 0.10 0.33]);
obsMap = zeros(C.N,C.M); obsMap(geom.obsIndex) = 1;
imagesc(axD, obsMap); set(axD,'YDir','normal'); caxis(axD,[0 1.2]);
colormap(axD, [1 1 1; 0.1647 0.4706 0.8392]); hold(axD,'on');
plot(axD,[c1 c2 c2 c1 c1],[0.5 0.5 C.N+0.5 C.N+0.5 0.5],'r--','LineWidth',1.2);
xlim(axD,[c1-16 c2+16]); ylim(axD,[0.5 C.N+0.5]);
xlabel(axD,'DD-Doppler 列 l','Color',ink1); ylabel(axD,'DD 行 r','Color',ink1);
title(axD,{'D  观测设计：256 格','pilot 带 9 列（红框）'},'Color',ink1,'FontSize',11);
set(axD,'FontSize',9,'XColor',ink2,'YColor',ink2);

% ---- E: the received grid of one DEV channel
axE = axes('Parent',fig,'Position',[0.055 0.075 0.60 0.32]);
imagesc(axE, Y1_db); set(axE,'YDir','normal'); caxis(axE,[-50 0]);
colormap(axE, parula); hold(axE,'on');
plot(axE,[c1 c2 c2 c1 c1],[0.5 0.5 C.N+0.5 C.N+0.5 0.5],'r--','LineWidth',1.3);
plot(axE, cc, rr, 'w+','MarkerSize',12,'LineWidth',1.5);
hE = colorbar(axE); set(hE,'Position',[0.663 0.075 0.008 0.32]);
xlabel(axE,'DD-Doppler 列 l（1..256）','Color',ink1);
ylabel(axE,'DD 行 r（1..128）','Color',ink1);
title(axE,{'E  单个 DEV 信道的无噪接收 DD 栅格 |Y_clean|（pilot × 信道的乘积，不是信道本身）', ...
           sprintf('白色 + = 峰值格（行 %d，列 %d ⇒ Doppler bin k=%+d）；红色矩形 = 9 个 pilot 列 %s', ...
                   rr, cc, 128-cc, mat2str(geom.pilot_cols))}, 'Color',ink1,'FontSize',11);
set(axE,'FontSize',9,'XColor',ink2,'YColor',ink2);

% ---- F: the pilot-only control
axF = axes('Parent',fig,'Position',[0.70 0.075 0.27 0.32]);
imagesc(axF, Yp_db); set(axF,'YDir','normal'); caxis(axF,[-50 0]);
colormap(axF, parula); hold(axF,'on');
plot(axF,[c1 c2 c2 c1 c1],[0.5 0.5 C.N+0.5 C.N+0.5 0.5],'r--','LineWidth',1.3);
hF = colorbar(axF); set(hF,'Position',[0.977 0.075 0.008 0.32]);
xlabel(axF,'DD-Doppler 列 l','Color',ink1); ylabel(axF,'DD 行 r','Color',ink1);
title(axF,{'F  同一 pilot、不经过信道（仅调制器往返）', ...
           '对照：E 的竖向条纹全部由信道产生'},'Color',ink1,'FontSize',11);
set(axF,'FontSize',9,'XColor',ink2,'YColor',ink2);

% ---- the caption
axT = axes('Parent',fig,'Position',[0.055 0.005 0.92 0.062]); axis(axT,'off');
txt = {sprintf(['轴向映射（实测）：DD-Doppler 列 l ↔ 帧 DFT 频移 bin k，k = 128 − l（k=±1/±4/±8 的质心误差 0.00000）；' ...
    '每列 %.3f Hz。故 pilot 带 %s = k +4..−4（= 可观测 Doppler 范围），候选窗 |k|≤8 = 列 120..136，' ...
    '比观测带更宽：|k|=8 的基函数只有 %.1f %% 的能量进入观测格（k=0 为 %.1f %%）。'], ...
    C.dnu_bin, mat2str(geom.pilot_cols), obs(1), obs(9));
    sprintf(['时延不移动 DD 行（实测：|Y| 图案逐位相同 4.4e-16，行质心恒为 64.500）：时延在 DD 网格里是 dim1 上的相位斜坡，' ...
    '故行轴是"符号内索引"，不可读作时延位置——EVA 的时延结构要看 Panel A 的 lag 轴。']);
    sprintf(['Panel E 是 pilot 与信道的乘积，不是信道本身：能量 %.2f %% 在 9 个 pilot 列内、%.2f %% 在列 121..135 内（±3 列 = 物理 Doppler 支撑）。' ...
    'Panel F 证明竖向条纹来自信道：仅 pilot 的行剖面标准差 %.4f dB（完全平坦），含信道 %.2f dB。'], ...
    100*sum(colp(geom.pilot_cols))/sum(colp), 100*sum(colp(121:135))/sum(colp), std(db0), std(db1));
    sprintf(['DD 模板（Panel C，含信道）：能量集中在行 %d..%d、列 %d..%d。' ...
    '仅调制器往返（不含信道）是严格恒等映射：32768 格中只有 %d 格高于 −60 dB（RX(TX(pilot)) 与 pilot 的最大差 4.9e-16）。'], ...
    rspan(1), rspan(end), cspan(1), cspan(end), nAbove);
    '物理参数（任务指定，未改动）：N=128、M=256、CP=24、Fs=3.84 MHz、fd=296.501 Hz、帧长 10.1333 ms、帧 DFT bin 98.694 Hz；EVA 9 路径 [0 30 150 310 370 710 1090 1730 2510] ns。'};
text(axT, 0.0, 1.0, txt, 'Units','normalized','VerticalAlignment','top', ...
     'HorizontalAlignment','left','FontSize',9.5,'Color',ink2,'Interpreter','none');

set(fig,'PaperUnits','inches','PaperPosition',[0 0 13 7.3],'PaperPositionMode','manual');
exportgraphics(fig, fullfile(dstRoot,'channel_dd_truth.png'), 'Resolution',200);
exportgraphics(fig, fullfile(dstRoot,'channel_dd_truth.pdf'), 'ContentType','vector');
savefig(fig, fullfile(dstRoot,'channel_dd_truth.fig'));
out = struct('prof_db',prof_db,'K',K,'pl_db',pl_db,'h1_db',h1_db,'Yc_db',Yc_db, ...
    'Y1_db',Y1_db,'Yp_db',Yp_db,'e3',e3,'e8',e8,'nAbove',nAbove,'rspan',rspan, ...
    'cspan',cspan,'std_chan',std(db1),'std_pilot',std(db0),'peak_rc',[rr cc], ...
    'obs_energy_pct',obs,'pilot_cols',geom.pilot_cols,'seeds',C.dev_chan_seeds(1:nCh), ...
    'colp',colp);
save(fullfile(dstRoot,'channel_dd_truth.mat'),'out');
fprintf('done\n');
end
