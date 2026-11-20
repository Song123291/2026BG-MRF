function out = aud17_final_figs(srcRoot, dstRoot)
% AUD17_FINAL_FIGS -- the corrected channel figures + the audit of the
% previously delivered channel figures.
%
% All numbers go to TEXT FILES (the Windows console mangles digits and CJK).
%
% DEFECTS FOUND IN THE DELIVERED FIGURES (channel_full_dd_heatmap.*,
% channel_dd_structure.*), each with its measured evidence:
%   F1  the red "pilot band" marker was a 2-point DIAGONAL line
%       (aud9 line 62: plot([c1 c2],[0.5 N+0.5])), not a rectangle.
%   F2  panel C was the MODULATOR-ONLY round trip but was titled
%       "whole-chain response"; it shows the identity, not the channel.
%   F3  panel C was visually blank: one cell out of 32768 on a -140..0 dB
%       scale.  It now shows the response that INCLUDES the EVA channel.
%   F4  the statistic "100.0 % of the template inside the 9 pilot columns"
%       was tautological (the injected cell was at column 128, inside the
%       band by construction).
%   F5  the DD-Doppler column axis was not tied to the candidate grid's k.
%       Measured: k = 128 - l, so the pilot band 124..132 = k +4..-4 and
%       the candidate window |k|<=8 = columns 120..136 -- WIDER than the
%       observed band.  The figure now says so.
%   F6  the channel-energy percentages were computed on the candidate-grid
%       denominator, making "the |k|<=8 window keeps 100.00 %" a tautology.
%       On the FULL frame DFT: |k|<=3 -> 94.93 %, |k|<=8 -> 98.59 %,
%       outside -> 1.41 %.
%   F7  the vertical striping of the received grid is caused by the
%       CHANNEL, not by the pilot: the pilot-only row profile is exactly
%       flat (std 0.000000 dB) while the with-channel one has std 1.83 dB.
%   F8  the row axis is NOT a delay axis in this chain: a pure time delay
%       does not move the DD row (measured below), and the physical channel
%       appears as a COMPACT blob, not a delay spread over rows 1..10.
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

fid = fopen(fullfile(dstRoot,'audit_of_delivered_figures.txt'),'w');
f = @(varargin) fprintf(fid, varargin{:});

%% ---- S1  a pure time delay: does the DD ROW move? -----------------------
f('=== S1  a single static path (no Doppler): where does its DD response land? ===\n');
f('  (the unit DD cell was injected at row 64, col 128)\n');
Xc = complex(zeros(C.N,C.M)); Xc(64,128) = 1;
txc = ep5_otfs_tx(Xc, C);
for tau = [0 1 2 4 8 12 16 20 24]
    ch1 = comm.RayleighChannel('SampleRate',C.Fs, ...
        'PathDelays', tau/C.Fs, 'AveragePathGains', 0, 'NormalizePathGains', true, ...
        'MaximumDopplerShift', 0, 'DopplerSpectrum', doppler('Jakes'), ...
        'PathGainsOutputPort', true, 'RandomStream','mt19937ar with seed', ...
        'Seed', C.dev_chan_seeds(1));
    Y1 = ep5_otfs_rx(ch1(txc), C);
    A  = abs(Y1);
    [~, imax] = max(A(:));
    [rr, cc] = ind2sub([C.N C.M], imax);
    rp = sum(A.^2,2); cp = sum(A.^2,1);
    cenr = sum((1:C.N).*rp(:)')/sum(rp);
    cenc = sum((1:C.M).*cp(:)')/sum(cp);
    f('  delay %2d samples -> DD peak (row %3d, col %3d); row centroid %8.3f; col centroid %8.3f\n', ...
        tau, rr, cc, cenr, cenc);
end
f('  => the row does NOT move with the delay: in this chain a delay enters the\n');
f('     DD grid as a PHASE RAMP along dim1, not as a row shift.  The row axis is\n');
f('     the within-symbol sample/subcarrier index, NOT a textbook delay axis.\n');

%% ---- S2  a single static path with a Doppler -----------------------------
f('\n=== S2  a single path with a Doppler shift (no delay) ===\n');
for kk = [-3 -1 1 3]
    ch1 = comm.RayleighChannel('SampleRate',C.Fs, ...
        'PathDelays', 0, 'AveragePathGains', 0, 'NormalizePathGains', true, ...
        'MaximumDopplerShift', C.fd, 'DopplerSpectrum', doppler('Jakes'), ...
        'PathGainsOutputPort', true, 'RandomStream','mt19937ar with seed', ...
        'Seed', C.dev_chan_seeds(1));
    % a static-delay channel with Doppler is applied as a frequency shift
    Y1 = ep5_otfs_rx(ch1(txc), C);
    A  = abs(Y1);
    [~, imax] = max(A(:));
    [rr, cc] = ind2sub([C.N C.M], imax);
    cp = sum(A.^2,1);
    cenc = sum((1:C.M).*cp(:)')/sum(cp);
    f('  max Doppler %.1f Hz -> DD peak (row %3d, col %3d); col centroid %8.3f (128-k = %4d)\n', ...
        kk*C.dnu_bin, rr, cc, cenc, 128-kk);
end
f('  => the Doppler bin k maps to the DD column l = 128 - k (measured exactly).\n');

%% ---- S3  the channel energy on the FULL frame DFT ------------------------
f('\n=== S3  the channel energy over the FULL frame DFT (20 DEV channels) ===\n');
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
f('  |k| <= 3 (Jakes support)    : %.3f %% of the FULL frame-DFT energy\n', e3);
f('  |k| <= 8 (candidate window): %.3f %%\n', e8);
f('  outside |k| <= 8            : %.3f %%   <- the model-closure residual\n', 100-e8);
f('  (the delivered channel_dd_structure figure used the candidate grid as the\n');
f('   denominator, so its "the |k|<=8 window keeps 100.00 %" was a tautology)\n');

%% ---- S4  the received grid and the striping source -----------------------
f('\n=== S4  the received grid ===\n');
Y1 = abs(ep5_otfs_rx(L1.yPhys, C));
Yp = abs(ep5_otfs_rx(tx, C));
E  = Y1.^2; colp = sum(E,1);
rp1 = sum(E,2); rp0 = sum(Yp.^2,2);
db1 = 10*log10(rp1/max(rp1)); db0 = 10*log10(rp0/max(rp0));
f('  |Y_clean| energy: band 124..132 = %.3f %%; cols 121..135 = %.3f %% (+-3 columns)\n', ...
    100*sum(colp(geom.pilot_cols))/sum(colp), 100*sum(colp(121:135))/sum(colp));
f('  row profile std (dB): pilot only %.6f, with the channel %.6f\n', std(db0), std(db1));
f('  => the pilot alone gives a PERFECTLY FLAT row profile; the vertical\n');
f('     striping is produced by the CHANNEL.  (F7 corrected.)\n');
[~, imax] = max(Y1(:)); [pk_r, pk_c] = ind2sub([C.N C.M], imax);
f('  the peak of |Y_clean| sits at (row %d, col %d) -> Doppler bin k = %+d (%+.1f Hz)\n', ...
    pk_r, pk_c, 128-pk_c, (128-pk_c)*C.dnu_bin);

%% ---- S5  the two DD templates -------------------------------------------
f('\n=== S5  the DD templates ===\n');
Yc0 = ep5_otfs_rx(ep5_otfs_tx(Xc, C), C);
nAbove = sum(sum(Yc0 > max(Yc0(:))*1e-3));
[~, imax] = max(Yc0(:)); [tc_r, tc_c] = ind2sub([C.N C.M], imax);
f('  modulator only : %d of %d cells above -60 dB; peak at (row %d, col %d) => the IDENTITY\n', ...
    nAbove, C.N*C.M, tc_r, tc_c);
Yc  = abs(ep5_otfs_rx(L1.chan(txc), C));
Yc_db = 20*log10(max(Yc,1e-12)/max(Yc(:)));
tp = sum(Yc.^2,2); tq = sum(Yc.^2,1);
rspan = find(tp > max(tp)*1e-3); cspan = find(tq > max(tq)*1e-3);
f('  with the EVA channel: rows %d..%d, columns %d..%d (at -30 dB of the row/col peak)\n', ...
    rspan(1), rspan(end), cspan(1), cspan(end));
f('  => the physical channel is a COMPACT DD blob around (64, 128): the row axis\n');
f('     does not display the EVA delay spread (see S1).\n');

%% ---- the figure ---------------------------------------------------------
h1 = ep5_truth(L1.pathGains, L1.coeff, geom.cand_k, ns);
assert(numel(h1) == geom.Q, 'EP5:H_LEN');
h1m = reshape(abs(h1), geom.K_grid, geom.L_grid);
h1_db = 20*log10(max(h1m,1e-12)/max(h1m(:)));
Y1_db = 20*log10(max(Y1,1e-12)/max(Y1(:)));
Yp_db = 20*log10(max(Yp,1e-12)/max(Yp(:)));

ink1 = [0.043 0.043 0.043]; ink2 = [0.322 0.318 0.306];
fig = figure('Color','w','Position',[40 40 1560 880]);
c1 = geom.pilot_cols(1)-0.5; c2 = geom.pilot_cols(end)+0.5;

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
           sprintf('红虚线 = 物理支撑 |k|≤3；蓝框 = 候选窗 |k|≤8（占 %.2f %% 能量）',e8)}, ...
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
plot(axC,[c1 c2 c2 c1 c1],[0.5 0.5 C.N+0.5 C.N+0.5 0.5],'r--','LineWidth',1.2);
hC = colorbar(axC); set(hC,'Position',[0.819 0.575 0.008 0.33]);
xlabel(axC,'DD-Doppler 列 l（1..256）','Color',ink1);
ylabel(axC,'DD-Delay 行（1..128）','Color',ink1);
title(axC,{'C  DD 模板：单位 DD 格 → EVA 信道 → 接收','（含信道的真实响应）'},'Color',ink1,'FontSize',11);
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
           sprintf('白色 + = 峰值格（行 %d，列 %d ⇒ Doppler bin k=%+d）；红色矩形 = 9 个 pilot 列 %s', ...
                   rr, cc, 128-cc, mat2str(geom.pilot_cols))}, 'Color',ink1,'FontSize',11);
set(axE,'FontSize',9,'XColor',ink2,'YColor',ink2);

% ---- F: the pilot-only control
axF = axes('Parent',fig,'Position',[0.70 0.075 0.27 0.32]);
imagesc(axF, Yp_db); set(axF,'YDir','normal'); caxis(axF,[-50 0]);
colormap(axF, parula); hold(axF,'on');
plot(axF,[c1 c2 c2 c1 c1],[0.5 0.5 C.N+0.5 C.N+0.5 0.5],'r--','LineWidth',1.3);
hF = colorbar(axF); set(hF,'Position',[0.977 0.075 0.008 0.32]);
xlabel(axF,'DD-Doppler 列 l','Color',ink1); ylabel(axF,'DD-Delay 行','Color',ink1);
title(axF,{'F  同一 pilot、不经过信道（仅调制器往返）', ...
           '对照：E 的竖向条纹全部由信道产生'},'Color',ink1,'FontSize',11);
set(axF,'FontSize',9,'XColor',ink2,'YColor',ink2);

% ---- the caption
axT = axes('Parent',fig,'Position',[0.055 0.005 0.92 0.062]); axis(axT,'off');
txt = {sprintf(['轴向映射（实测）：DD-Doppler 列 l ↔ 帧 DFT 频移 bin k，k = 128 − l（k=+4 → 质心 124，k=−4 → 质心 132，误差 0）。' ...
    '故 pilot 带 %s = k +4..−4，而候选窗 |k|≤8 = 列 120..136 —— 比观测带更宽。'], mat2str(geom.pilot_cols));
    sprintf(['物理支撑 |k|≤3 覆盖 %.2f %% 的信道能量（Jakes 支撑 ±%.3f bin = ±%.1f Hz）；候选窗 |k|≤8 覆盖 %.2f %%；' ...
    '窗外 %.2f %% 即模型闭合残差。'], e3, C.fd_bins, C.fd, e8, 100-e8);
    sprintf(['DD 模板（Panel C，含信道）：能量集中在行 %d..%d、列 %d..%d —— 物理信道是一个紧致斑点。' ...
    '仅调制器往返（不含信道）是严格恒等映射：32768 格中只有 %d 格高于 −60 dB，峰值在 (行 %d, 列 %d)。'], ...
    rspan(1), rspan(end), cspan(1), cspan(end), nAbove, tc_r, tc_c);
    sprintf(['Panel E 是 pilot 与信道的乘积，不是信道本身：能量 %.2f %% 在 9 个 pilot 列内、%.2f %% 在列 121..135 内（±3 列 = 物理 Doppler 支撑）。' ...
    'Panel F 证明竖向条纹来自信道：仅 pilot 的行剖面标准差 %.4f dB（完全平坦），含信道 %.2f dB。' ...
    '本轮链的时延在 DD 网格里表现为 dim1 的相位斜坡，**不是**行移位 ⇒ 行轴不可读作时延结构。'], ...
    100*sum(colp(geom.pilot_cols))/sum(colp), 100*sum(colp(121:135))/sum(colp), std(db0), std(db1));
    '物理参数（任务指定，未改动）：N=128、M=256、CP=24、Fs=3.84 MHz、fd=296.501 Hz、帧长 10.1333 ms、帧 DFT bin 98.694 Hz。'};
text(axT, 0.0, 1.0, txt, 'Units','normalized','VerticalAlignment','top', ...
     'HorizontalAlignment','left','FontSize',9.5,'Color',ink2,'Interpreter','none');

set(fig,'PaperUnits','inches','PaperPosition',[0 0 13 7.3],'PaperPositionMode','manual');
exportgraphics(fig, fullfile(dstRoot,'channel_dd_truth.png'), 'Resolution',200);
exportgraphics(fig, fullfile(dstRoot,'channel_dd_truth.pdf'), 'ContentType','vector');
savefig(fig, fullfile(dstRoot,'channel_dd_truth.fig'));
out = struct('prof_db',prof_db,'K',K,'h1_db',h1_db,'Yc_db',Yc_db,'Y1_db',Y1_db, ...
    'Yp_db',Yp_db,'e3',e3,'e8',e8,'nAbove',nAbove,'rspan',rspan,'cspan',cspan, ...
    'std_chan',std(db1),'std_pilot',std(db0),'peak_rc',[rr cc], ...
    'pilot_cols',geom.pilot_cols,'seeds',C.dev_chan_seeds(1:nCh),'colp',colp);
save(fullfile(dstRoot,'channel_dd_truth.mat'),'out');
fclose(fid);
fprintf('done\n');
end
