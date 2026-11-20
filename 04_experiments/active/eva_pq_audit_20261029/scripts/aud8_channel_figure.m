function out = aud8_channel_figure(srcRoot, dstRoot)
% AUD8_CHANNEL_FIGURE -- the channel pictures of this round.
%
% Panel A : the physical EVA channel's delay-Doppler power profile, averaged
%           over the DEV channels, on the candidate grid (k = -8..8,
%           l = 0..24).  This is the structure the estimators must cope with.
% Panel B : |h_true| for one DEV channel (the exact vector the arms receive).
% Panel C : the observation design on the full DD grid: the 9 pilot columns,
%           the 256 observed cells and the candidate grid.
%
% 2026-11-02
if nargin < 1 || isempty(srcRoot), srcRoot = '<WORKTREE>/eva_pq_audit_20261029'; end
if nargin < 2 || isempty(dstRoot), dstRoot = '<WORKTREE>/eva_pq_audit_20261029/figures'; end
if ~isfolder(dstRoot), mkdir(dstRoot); end
addpath(fullfile(srcRoot, 'src'));
C = ep5_config(); geom = ep5_geom(C);

Xdd = ep5_pilot_band(C, C.pilot_seed, geom.pilot_band);
tx  = ep5_otfs_tx(Xdd, C);

% ---- Panel A: the averaged delay-Doppler power profile
nCh = 20; seeds = C.dev_chan_seeds(1:nCh);
prof = zeros(geom.K_grid, geom.L_grid);
for i = 1:nCh
    L = ep5_link(C, Xdd, seeds(i));
    g = L.pathGains * L.coeff;               % ns x nf : the per-lag gains
    G = fft(g, [], 1)/C.ns;                  % the exact frame DFT
    for a = 1:geom.K_grid
        prof(a,:) = prof(a,:) + abs(G(mod(geom.cand_k(a),C.ns)+1, :)).^2;
    end
end
prof = prof/nCh;
prof_db = 10*log10(prof/max(prof(:)));

% ---- Panel B: |h_true| for one channel
L1 = ep5_link(C, Xdd, seeds(1));
h1 = ep5_truth(L1.pathGains, L1.coeff, geom.cand_k, C.ns);
h1m = reshape(abs(h1), geom.K_grid, geom.L_grid);
h1_db = 20*log10(max(h1m, 1e-12)/max(h1m(:)));

% ---- Panel C: the observation design on the full DD grid
obsMap = zeros(C.N, C.M);
obsMap(geom.obsIndex) = 1;
pilotMask = zeros(C.N, C.M);
pilotMask(:, geom.pilot_cols) = 1;

% ---- the figure
cols = [0.1647 0.4706 0.8392; 0.9216 0.4078 0.2039; 0.1059 0.6863 0.4784];
ink1 = [0.043 0.043 0.043]; ink2 = [0.322 0.318 0.306];
fig = figure('Color','w','Position',[60 60 1500 520]);

% Panel A
axA = axes('Parent',fig,'Position',[0.055 0.60 0.26 0.31]);
imagesc(axA, prof_db.');                 % rows = lag, cols = Doppler
set(axA,'YDir','normal');
hA = colorbar(axA); set(hA,'Position',[0.325 0.60 0.010 0.31]);
caxis(axA, [-60 0]);
xlabel(axA,'Doppler index k','Color',ink1); ylabel(axA,'lag l (samples)','Color',ink1);
title(axA,{'A  物理EVA信道 DD 功率剖面（20个DEV信道平均）','候选栅格 k=-8..8, l=0..24'},'Color',ink1,'FontSize',11);
set(axA,'FontSize',9,'XColor',ink2,'YColor',ink2,'YDir','normal');
hold(axA,'on'); plot(axA,[0.5 0.5],[0.5 geom.L_grid+0.5],'w--','LineWidth',1);

% Panel B
axB = axes('Parent',fig,'Position',[0.395 0.60 0.26 0.31]);
imagesc(axB, h1_db.');
set(axB,'YDir','normal');
hB = colorbar(axB); set(hB,'Position',[0.665 0.60 0.010 0.31]);
caxis(axB, [-60 0]);
xlabel(axB,'Doppler index k','Color',ink1); ylabel(axB,'lag l (samples)','Color',ink1);
title(axB,{'B  |h_true|（DEV信道 261029001，dB，相对峰值）','估计器真正拿到的真值向量'},'Color',ink1,'FontSize',11);
set(axB,'FontSize',9,'XColor',ink2,'YColor',ink2,'YDir','normal');

% Panel C
axC = axes('Parent',fig,'Position',[0.735 0.60 0.235 0.31]);
imagesc(axC, obsMap);                 % rows = DD-Delay, cols = DD-Doppler
set(axC,'YDir','normal');
caxis(axC, [0 1.2]);
colormap(axC, [1 1 1; cols(1,:)]);
hold(axC,'on');
c1 = geom.pilot_cols(1)-0.5; c2 = geom.pilot_cols(end)+0.5;
plot(axC, [c1 c2 c2 c1 c1], [0.5 0.5 C.N+0.5 C.N+0.5 0.5], 'r--','LineWidth',1.2);
xlim(axC, [c1-14 c2+14]);   % show the pilot band
ylim(axC, [0.5 C.N+0.5]);
xlabel(axC,'DD-Doppler 列（符号）','Color',ink1); ylabel(axC,'DD-Delay 行','Color',ink1);
title(axC,{'C  观测设计：256 个观测格（蓝）','pilot 9 列（红框），横轴已放大'},'Color',ink1,'FontSize',11);
set(axC,'FontSize',9,'XColor',ink2,'YColor',ink2,'YDir','normal');

% ---- the path table
axT = axes('Parent',fig,'Position',[0.055 0.055 0.915 0.44]); axis(axT,'off');
txt = {sprintf('物理参数（任务指定，未改动）：N=%d, M=%d, CP=%d（每符号）, 子载波间隔 %.0f kHz, fc=%.4g Hz, v=%.0f km/h, Fs=%.6g Hz, fd=%.4f Hz', ...
        C.N, C.M, C.cp, C.df/1e3, C.fc, C.speed_kmh, C.Fs, C.fd);
    sprintf('帧长 %d 样本 = %.4f ms；帧内 Doppler 栅格 %.4f Hz；帧内 delay 栅格 %.2f ns；Jakes 分数多普勒支撑 ±%.3f bin', ...
        C.ns, 1000*C.frame_s, C.dnu_bin, C.dtau_bin*1e9, C.fd_bins);
    sprintf('EVA 路径时延 [ns]：%s', mat2str(C.path_delay_ns));
    sprintf('EVA 路径功率 [dB]：%s', mat2str(C.path_power_db));
    sprintf('候选栅格：k = %d..%d（%d）× l = 0..%d（%d），Q = %d；观测 P = %d（P<Q），pilot 带 %d 列 %s', ...
        min(geom.cand_k), max(geom.cand_k), geom.K_grid, min(geom.cand_l), max(geom.cand_l), ...
        geom.Q, geom.P, geom.pilot_band, mat2str(geom.pilot_cols));
    sprintf('噪声：时域加噪 sigma2 = 10^(-SNR/10)，每帧 1 快照；导频符号功率 1；不做逐信道能量归一化');
    ' '};
text(axT, 0.0, 1.0, txt, 'Units','normalized','VerticalAlignment','top', ...
     'HorizontalAlignment','left','FontSize',10,'Color',ink2,'Interpreter','none');

set(fig,'PaperUnits','inches','PaperPosition',[0 0 11.5 4.0],'PaperPositionMode','manual');
exportgraphics(fig, fullfile(dstRoot,'channel_dd_structure.png'), 'Resolution', 200);
exportgraphics(fig, fullfile(dstRoot,'channel_dd_structure.pdf'), 'ContentType','vector');
savefig(fig, fullfile(dstRoot,'channel_dd_structure.fig'));

% the numbers behind the figure
out = struct('profile_db', prof_db, 'h1_db', h1_db, 'seeds', seeds, ...
    'obs_cells', numel(geom.obsIndex), 'pilot_cols', geom.pilot_cols);
save(fullfile(dstRoot,'channel_dd_structure.mat'),'out');
% the energy concentration of the physical channel on the candidate grid
Etot = sum(prof(:));
Eband = sum(sum(prof(abs(geom.cand_k) <= 3, :)));
fprintf('channel figure written to %s\n', dstRoot);
fprintf('  the DD power: %.1f%% of the channel energy is inside |k| <= 3 (the Jakes support)\n', ...
    100*Eband/Etot);
fprintf('  the candidate window |k| <= 8 keeps %.2f%% of the channel energy\n', ...
    100*sum(sum(prof(abs(geom.cand_k) <= 8, :)))/Etot);
end
