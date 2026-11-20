function out = aud9_channel_heatmap(srcRoot, dstRoot)
% AUD9_CHANNEL_HEATMAP -- the WHOLE channel in the delay-Doppler domain.
%
% Panel A : |Y_clean| for one DEV channel over the FULL receiver DD grid
%           (128 delay rows x 256 Doppler columns), in dB.
% Panel B : the same, averaged over the 20 DEV channels.
% Panel C : the DD template -- the response of the whole physical chain to a
%           unit DD pilot cell (the classic OTFS DD picture).
%
% The pilot band (9 columns) and the candidate Doppler window (|k| <= 8) are
% marked on every panel.
%
% 2026-11-02
if nargin < 1 || isempty(srcRoot), srcRoot = '<WORKTREE>/eva_pq_audit_20261029'; end
if nargin < 2 || isempty(dstRoot), dstRoot = '<WORKTREE>/eva_pq_audit_20261029/figures'; end
if ~isfolder(dstRoot), mkdir(dstRoot); end
addpath(fullfile(srcRoot, 'src'));
C = ep5_config(); geom = ep5_geom(C);

Xdd = ep5_pilot_band(C, C.pilot_seed, geom.pilot_band);
tx  = ep5_otfs_tx(Xdd, C);

% ---- Panel A: the clean received DD grid of one channel
L1 = ep5_link(C, Xdd, C.dev_chan_seeds(1));
Y1 = abs(ep5_otfs_rx(L1.yPhys, C));
Y1_db = 20*log10(max(Y1,1e-12)/max(Y1(:)));

% ---- Panel B: the average over the DEV channels
nCh = 20; Ysum = zeros(C.N, C.M);
for i = 1:nCh
    Li = ep5_link(C, Xdd, C.dev_chan_seeds(i));
    Yi = abs(ep5_otfs_rx(Li.yPhys, C));
    Ysum = Ysum + Yi.^2;
end
Yavg_db = 10*log10(max(Ysum/nCh,1e-24)/max(Ysum(:)/nCh));

% ---- Panel C: the DD template (the response to a unit DD cell)
Xc = complex(zeros(C.N, C.M)); Xc(64, 128) = 1;
Yc = abs(ep5_otfs_rx(ep5_otfs_tx(Xc, C), C));
Yc_db = 20*log10(max(Yc,1e-12)/max(Yc(:)));

% ---- the figure
ink1 = [0.043 0.043 0.043]; ink2 = [0.322 0.318 0.306];
fig = figure('Color','w','Position',[60 60 1560 480]);
for p = 1:3
    ax(p) = axes('Parent',fig,'Position',[0.045+ (p-1)*0.315, 0.50, 0.27, 0.42]);
end
data = {Y1_db, Yavg_db, Yc_db};
ttl = {'A  单个 DEV 信道的无噪接收 DD 栅格 |Y_clean|', ...
       'B  20 个 DEV 信道平均的 |Y|^2（dB）', ...
       'C  DD 模板：单位 DD 格激励的整链响应'};
for p = 1:3
    imagesc(ax(p), data{p});      % rows = delay (128), cols = Doppler (256)
    set(ax(p),'YDir','normal');
    if p < 3
        caxis(ax(p), [-60 0]);
    else
        caxis(ax(p), [-140 0]);   % the template is ONE cell; show the floor too
    end
    colormap(ax(p), parula);
    hold(ax(p),'on');
    plot(ax(p), [geom.pilot_cols(1)-0.5 geom.pilot_cols(end)+0.5], [0.5 C.N+0.5], ...
         'r--','LineWidth',1.2);
    xlabel(ax(p),'DD-Doppler 列（符号，1..256）','Color',ink1);
    ylabel(ax(p),'DD-Delay 行（1..128）','Color',ink1);
    title(ax(p), ttl{p}, 'Color', ink1, 'FontSize', 11);
    set(ax(p),'FontSize',9,'XColor',ink2,'YColor',ink2);
    xlim(ax(p), [1 C.M]);
end
for p = 1:3
    h = colorbar(ax(p));
    set(h,'Position',[0.045+(p-1)*0.315+0.276 0.50 0.008 0.42]);
end
axT = axes('Parent',fig,'Position',[0.045 0.02 0.93 0.30]); axis(axT,'off');
text(axT, 0.0, 1.0, sprintf(['红虚线 = 9 个 pilot Doppler 列（124..132，本轮全部观测格都在其中）。' ...
    'A/B 色标 -60..0 dB（相对各自峰值）；C 是单位 DD 格的整链响应，色标 -140..0 dB —— ' ...
    '除主格外全在 -60 dB 以下 ⇒ 本轮链的往返是恒等映射（教科书 CP-OTFS 会把模板摊开）。\n' ...
    '物理参数：N=128、M=256、CP=24、Fs=3.84 MHz、fd=296.50 Hz、帧长 10.133 ms、' ...
    'EVA 9 路径 [0 30 150 310 370 710 1090 1730 2510] ns。']), ...
    'Units','normalized','FontSize',10,'Color',ink2,'VerticalAlignment','top', ...
    'HorizontalAlignment','left');
set(fig,'PaperUnits','inches','PaperPosition',[0 0 12 3.8],'PaperPositionMode','manual');
exportgraphics(fig, fullfile(dstRoot,'channel_full_dd_heatmap.png'), 'Resolution', 200);
exportgraphics(fig, fullfile(dstRoot,'channel_full_dd_heatmap.pdf'), 'ContentType','vector');
savefig(fig, fullfile(dstRoot,'channel_full_dd_heatmap.fig'));

out = struct('Y1_db', Y1_db, 'Yavg_db', Yavg_db, 'Yc_db', Yc_db, 'seeds', C.dev_chan_seeds(1:nCh));
save(fullfile(dstRoot,'channel_full_dd_heatmap.mat'),'out');
fprintf('full-DD channel heatmap written to %s\n', dstRoot);
[pk_r, pk_c] = ind2sub([C.N C.M], find(Y1==max(Y1(:))));
fprintf('  the peak of the single-channel |Y_clean| is at delay row %d, Doppler col %d\n', ...
    pk_r, pk_c);
fprintf('  the DD template: %.1f%% of its energy is inside the 9 pilot columns\n', ...
    100*sum(sum(Yc(:,geom.pilot_cols).^2))/sum(sum(Yc.^2)));
end
