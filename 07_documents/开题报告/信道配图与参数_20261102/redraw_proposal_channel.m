function redraw_proposal_channel()
% Reproduce the existing physical EVA channel and draw report figures.
% No estimation solver or production configuration is changed.
dst = fileparts(mfilename('fullpath'));
root = fileparts(fileparts(dst));
src = fullfile(root,'eva_pq_audit_20261029','src');
addpath(src);
C = ep5_config(); geom = ep5_geom(C);
X = ep5_pilot_band(C,C.pilot_seed,geom.pilot_band);
seeds = C.dev_chan_seeds(1:20);
Pmean = zeros(geom.L_grid,geom.K_grid);
full_energy = 0; window_energy = 0;
for j = 1:numel(seeds)
    L = ep5_link(C,X,seeds(j));
    G = fft(L.pathGains*L.coeff,[],1)/C.ns;
    H = reshape(ep5_truth(L.pathGains,L.coeff,geom.cand_k,C.ns), ...
        geom.L_grid,geom.K_grid); % lag fastest: 25 rows x 17 columns
    Hd = G(mod(geom.cand_k,C.ns)+1,:).';
    assert(max(abs(H(:)-Hd(:))) < 1e-12,'Incorrect axis mapping');
    Pmean = Pmean + abs(H).^2/numel(seeds);
    full_energy = full_energy + sum(abs(G(:)).^2);
    window_energy = window_energy + sum(abs(H(:)).^2);
    if j == 1
        Hsingle = H;
        channel_filter_coefficients = L.coeff;
        channel_filter_info = info(L.chan);
    end
end
Psingle = abs(Hsingle).^2;
Psingle_normalized = Psingle/max(Psingle(:));
Pmean_normalized = Pmean/max(Pmean(:));
single_db = 10*log10(max(Psingle_normalized,realmin));
mean_db = 10*log10(max(Pmean_normalized,realmin));

% Check against the previously corrected average, independent of its layout.
old = load(fullfile(root,'eva_pq_channel_figs_20261102','channel_dd_truth.mat'));
average_reproduction_error = max(abs(mean_db(:)-old.out.pl_db(:)));
assert(average_reproduction_error < 1e-9,'Mean channel differs from audited data');

set(groot,'defaultAxesFontName','Microsoft YaHei');
set(groot,'defaultTextFontName','Microsoft YaHei');
set(groot,'defaultAxesFontSize',12);
nu_hz = geom.cand_k*C.dnu_bin;
lag = geom.cand_l;
make_heat(single_db,'EVA 信道时延–多普勒热力图','EVA_信道热力图',dst,nu_hz,lag);
make_heat(mean_db,'EVA 信道平均功率热力图','EVA_平均功率热力图',dst,nu_hz,lag);

fig = figure('Visible','off','Color','w','Units','centimeters', ...
    'Position',[2 2 19 14]);
ax = axes(fig,'Position',[0.10 0.21 0.80 0.66]);
[xx,yy] = meshgrid(nu_hz,lag);
surf(ax,xx,yy,Psingle_normalized,'FaceColor','interp', ...
    'EdgeColor',[0.2 0.3 0.4],'EdgeAlpha',0.20,'LineWidth',0.35);
colormap(ax,parula(256)); clim(ax,[0 1]);
xlim(ax,[min(nu_hz) max(nu_hz)]); ylim(ax,[0 24]); zlim(ax,[0 1.03]);
xticks(ax,[-600 -300 0 300 600]); yticks(ax,0:6:24);
zticks(ax,0:0.25:1);
xlabel(ax,'多普勒频移 (Hz)','FontSize',12);
ylabel(ax,'时延抽头 l','FontSize',12);
zlabel(ax,'归一化功率','FontSize',12);
title(ax,'EVA 信道时延–多普勒三维图','FontSize',16,'FontWeight','normal');
view(ax,-42,28); grid(ax,'on'); box(ax,'on');
ax.XAxis.TickLabelRotation = 0; ax.YAxis.TickLabelRotation = 0;
ax.GridAlpha = 0.16; ax.LineWidth = 0.8;
write_figure(fig,dst,'EVA_信道三维图');

source = struct('channel_seed',seeds(1),'average_seeds',seeds, ...
    'config_source',fullfile(src,'ep5_config.m'), ...
    'truth_source',fullfile(src,'ep5_truth.m'), ...
    'coordinate_order','rows = lag 0:24; columns = Doppler k -8:8', ...
    'power_convention','abs(H).^2; each plot divided by its own peak', ...
    'heatmap_display_range_db',[-45 0]);
params = struct('N',C.N,'M',C.M,'cp_samples',C.cp,'Fs_Hz',C.Fs, ...
    'configured_df_Hz',C.df,'implemented_Fs_over_N_Hz',C.Fs/C.N, ...
    'carrier_Hz',C.fc,'speed_kmh',C.speed_kmh,'fd_Hz',C.fd, ...
    'frame_samples',C.ns,'frame_ms',C.frame_s*1000, ...
    'doppler_bin_Hz',C.dnu_bin,'sample_interval_ns',1e9/C.Fs, ...
    'cp_us',C.cp/C.Fs*1e6,'useful_symbol_us',C.N/C.Fs*1e6, ...
    'symbol_with_cp_us',(C.N+C.cp)/C.Fs*1e6, ...
    'pilot_cells',nnz(X),'pilot_power',C.pilot_symbol_power, ...
    'pilot_cols',geom.pilot_cols,'P',geom.P,'Q',geom.Q, ...
    'P_over_Q',geom.P/geom.Q,'snr_db',C.snr_grid_dB, ...
    'path_delay_ns',C.path_delay_ns,'path_power_db',C.path_power_db, ...
    'filter_length',size(channel_filter_coefficients,2), ...
    'channel_seed',seeds(1),'average_channel_count',numel(seeds), ...
    'window_energy_percent',100*window_energy/full_energy, ...
    'mean_reproduction_error_db',average_reproduction_error);
save(fullfile(dst,'channel_plot_data.mat'),'Hsingle','Psingle','Pmean', ...
    'single_db','mean_db','nu_hz','lag','source','params', ...
    'channel_filter_coefficients','channel_filter_info');
fid = fopen(fullfile(dst,'parameters.json'),'w','n','UTF-8');
fprintf(fid,'%s',jsonencode(params,PrettyPrint=true)); fclose(fid);
[ll,kk] = ndgrid(lag,geom.cand_k);
T = table(ll(:),kk(:),kk(:)*C.dnu_bin,real(Hsingle(:)),imag(Hsingle(:)), ...
    Psingle(:),single_db(:),Pmean(:),mean_db(:), ...
    'VariableNames',{'lag_samples','doppler_bin','doppler_Hz', ...
    'H_real','H_imag','single_power','single_power_relative_dB', ...
    'mean_power','mean_power_relative_dB'});
writetable(T,fullfile(dst,'channel_coefficients.csv'),'Encoding','UTF-8');
fid = fopen(fullfile(dst,'verification.txt'),'w','n','UTF-8');
fprintf(fid,'Grid: %d lags x %d Doppler bins\n',size(Hsingle));
fprintf(fid,'Direct FFT / truth reshape: PASS (<1e-12)\n');
fprintf(fid,'Average matches audited pl_db: %.3e dB\n',average_reproduction_error);
fprintf(fid,'Finite complex channel: %d\n',all(isfinite(Hsingle(:))));
fprintf(fid,'Heatmap and 3D use the same single-channel power: YES\n');
fprintf(fid,'No interpolation of the numerical grid; surface faces only are shaded.\n');
fprintf(fid,'Pilot imaginary max: %.3e; real levels: %s\n', ...
    max(abs(imag(X(:)))),mat2str(unique(round(real(X(X~=0))))'));
fprintf(fid,'Channel seed: %d\n',seeds(1));
fprintf(fid,'Frame ms: %.12g; Doppler bin Hz: %.12g\n', ...
    C.frame_s*1000,C.dnu_bin);
fclose(fid);
disp(jsonencode(params,PrettyPrint=true));
end

function make_heat(db,tit,stem,dst,nu_hz,lag)
fig = figure('Visible','off','Color','w','Units','centimeters', ...
    'Position',[2 2 18 13]);
ax = axes(fig,'Position',[0.13 0.16 0.67 0.70]);
imagesc(ax,nu_hz,lag,db); axis(ax,'xy');
colormap(ax,parula(256)); clim(ax,[-45 0]);
xticks(ax,[-750 -500 -250 0 250 500 750]); yticks(ax,0:4:24);
xlabel(ax,'多普勒频移 (Hz)','FontSize',13);
ylabel(ax,'时延抽头 l','FontSize',13);
title(ax,tit,'FontSize',16,'FontWeight','normal');
cb = colorbar(ax,'Position',[0.83 0.16 0.025 0.70]);
cb.Ticks = -40:10:0;
cb.Label.String = '归一化功率 (dB)'; cb.Label.FontSize = 12;
ax.LineWidth = 0.8; box(ax,'on');
write_figure(fig,dst,stem);
end

function write_figure(fig,dst,stem)
exportgraphics(fig,fullfile(dst,[stem '.png']),'Resolution',600);
exportgraphics(fig,fullfile(dst,[stem '_preview.png']),'Resolution',130);
print(fig,fullfile(dst,[stem '.svg']),'-dsvg');
savefig(fig,fullfile(dst,[stem '.fig']));
close(fig);
end
