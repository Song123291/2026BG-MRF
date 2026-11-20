function redraw_tdlc_channel()
% Use the unchanged truth employed by the current TDL-C EQSNR experiment.
dst=fileparts(mfilename('fullpath')); root=fileparts(fileparts(dst));
expdir=fullfile(root,'项目迁移','experiments');
src=fullfile(expdir,'BGMRF_TDLC_OTFS_EQSNR_PQ_KNOWNNOISE_L1_20261102','src');
addpath(src); C=es_config();
truth_file=fullfile(C.truth_dir,'TEST_c111.mat'); T=load(truth_file);
H=T.H; Hsigned=fftshift(H,1); power=abs(Hsigned).^2;
assert(isequal(size(H),[64 128]));
assert(abs(sum(power(:))-1)<1e-12);
assert(nnz(power)==221);
[ll,kk]=ndgrid(C.l_min:C.l_max,C.k_min:C.k_max);
idx=sub2ind(size(H),mod(kk(:),C.N)+1,ll(:)+1);
assert(max(abs(T.h(:)-H(idx)))==0);
assert(all(isfinite(H(:))));

set(groot,'defaultAxesFontName','Microsoft YaHei');
set(groot,'defaultTextFontName','Microsoft YaHei');
set(groot,'defaultAxesFontSize',12);
delay_us=(0:C.M-1)*C.dtau_s*1e6;
doppler_Hz=(-C.N/2:C.N/2-1)*C.dnu_Hz;
db=10*log10(power); db_limits=[floor(min(db(isfinite(db)))/5)*5, ...
    ceil(max(db(:))/5)*5];
local_cols=find((0:C.M-1)<=20);
local_rows=find(abs(-C.N/2:C.N/2-1)<=10);
draw_heat(delay_us(local_cols),doppler_Hz(local_rows), ...
    power(local_rows,local_cols),db_limits,'TDL-C 信道局部热力图', ...
    'TDLC_信道热力图_局部',dst);
draw_heat(delay_us,doppler_Hz,power,db_limits, ...
    'TDL-C 信道时延–多普勒热力图','TDLC_信道热力图_完整',dst);

f=figure('Visible','off','Color','w','Units','centimeters','Position',[2 2 19 14]);
ax=axes(f,'Position',[0.10 0.20 0.80 0.67]); hold(ax,'on');
[xx,yy]=meshgrid(delay_us(local_cols),doppler_Hz(local_rows));
pp=power(local_rows,local_cols); mask=pp>0;
stem3(ax,xx(mask),yy(mask),pp(mask),'Marker','none', ...
    'Color',[0.48 0.58 0.68],'LineWidth',0.8);
scatter3(ax,xx(mask),yy(mask),pp(mask),13,pp(mask),'filled');
colormap(ax,parula(256)); clim(ax,[0 max(power(:))]);
xlim(ax,[0 max(delay_us(local_cols))]);
ylim(ax,[min(doppler_Hz(local_rows)) max(doppler_Hz(local_rows))]);
zlim(ax,[0 max(power(:))*1.08]);
xlabel(ax,'时延 (μs)','FontSize',12); ylabel(ax,'多普勒频移 (Hz)','FontSize',12);
zlabel(ax,'功率 |H|²','FontSize',12);
title(ax,'TDL-C 信道局部三维图','FontSize',16,'FontWeight','normal');
xticks(ax,0:2:10); yticks(ax,[-2000 -1000 0 1000 2000]);
view(ax,-42,28); grid(ax,'on'); box(ax,'on'); ax.GridAlpha=0.16;
ax.XAxis.TickLabelRotation=0; ax.YAxis.TickLabelRotation=0;
write_fig(f,dst,'TDLC_信道三维图_局部');

meta=T.meta; seed=T.seed; h=T.h; source=truth_file;
save(fullfile(dst,'TDLC_channel_plot_data.mat'),'H','Hsigned','power','db', ...
    'delay_us','doppler_Hz','local_rows','local_cols','meta','seed','h','source');
[lg,kg]=meshgrid(0:127,-32:31);
out=table(lg(:),kg(:),lg(:)*C.dtau_s*1e6,kg(:)*C.dnu_Hz, ...
    real(Hsigned(:)),imag(Hsigned(:)),power(:),db(:), ...
    'VariableNames',{'delay_bin','doppler_bin','delay_us','doppler_Hz', ...
    'H_real','H_imag','power_linear','power_dB'});
writetable(out,fullfile(dst,'TDLC_channel_coefficients.csv'),'Encoding','UTF-8');
paths=table((1:numel(meta.tap_delay_s))',meta.tap_delay_s(:)*1e9, ...
    meta.tap_power_db(:),meta.tap_delay_bins(:), ...
    'VariableNames',{'path','original_delay_ns','relative_power_dB','quantized_delay_bin'});
writetable(paths,fullfile(dst,'TDLC_path_parameters.csv'),'Encoding','UTF-8');
params=struct('channel','TDL-C PDP + integer-grid Jakes approximation', ...
    'truth_file',truth_file,'ci',111,'seed',seed,'N_doppler',C.N,'M_delay',C.M, ...
    'subcarrier_spacing_Hz',C.df_Hz,'sample_rate_Hz',C.fs_Hz, ...
    'carrier_Hz',C.fc_Hz,'max_doppler_Hz',C.fd_Hz,'speed_kmh',C.speed_kmh, ...
    'delay_bin_us',C.dtau_s*1e6,'doppler_bin_Hz',C.dnu_Hz, ...
    'ds_requested_ns',meta.ds_requested_ns, ...
    'ds_quantized_ns',meta.rms_quantised_ns, ...
    'max_delay_original_ns',meta.max_delay_original_ns, ...
    'max_delay_quantized_ns',meta.max_delay_quantised_ns, ...
    'active_k',meta.active_k,'active_l',meta.active_l, ...
    'nonzero_count',nnz(power),'total_energy',sum(power(:)), ...
    'Q',C.Q,'P_grid',C.P_grid,'SNR_eq_dB',C.snr_grid, ...
    'known_noise_tau_rule',C.tau_rule,'L_obs',C.L_obs,'T_budget',C.T_budget, ...
    'channel_count',C.n_ci,'matrix_count',numel(C.matrix_ids), ...
    'local_delay_bin_range',[0 20],'local_doppler_bin_range',[-10 10], ...
    'heatmap_dB_limits',db_limits);
fid=fopen(fullfile(dst,'TDLC_parameters.json'),'w','n','UTF-8');
fprintf(fid,'%s',jsonencode(params,PrettyPrint=true)); fclose(fid);
fid=fopen(fullfile(dst,'verification.txt'),'w','n','UTF-8');
fprintf(fid,'Source: %s\n',truth_file);
fprintf(fid,'ci: 111; seed: %.0f\n',seed);
fprintf(fid,'Full grid: %d x %d; exact nonzeros: %d\n',size(H),nnz(power));
fprintf(fid,'Total energy: %.16g\n',sum(power(:)));
fprintf(fid,'Candidate-vector / full-grid mapping: PASS (exact equality)\n');
fprintf(fid,'Local view retains all nonzero cells: %d\n',nnz(pp)==nnz(power));
fprintf(fid,'Zero cells masked in heatmaps; no coefficient smoothing or regeneration.\n');
fprintf(fid,'Heatmap and 3D use the same saved channel and absolute power.\n');
fclose(fid);
disp(jsonencode(params,PrettyPrint=true));
end

function draw_heat(x,y,p,lims,tit,stem,dst)
f=figure('Visible','off','Color','w','Units','centimeters','Position',[2 2 18 13]);
ax=axes(f,'Position',[0.14 0.16 0.64 0.70]);
image=imagesc(ax,x,y,10*log10(p)); image.AlphaData=double(p>0);
ax.Color=[0.94 0.95 0.96]; axis(ax,'xy');
colormap(ax,parula(256)); clim(ax,lims);
xlabel(ax,'时延 (μs)','FontSize',13); ylabel(ax,'多普勒频移 (Hz)','FontSize',13);
title(ax,tit,'FontSize',16,'FontWeight','normal');
cb=colorbar(ax,'Position',[0.82 0.16 0.025 0.70]);
cb.Label.String='功率 |H|² (dB)'; cb.Label.FontSize=12;
box(ax,'on'); ax.LineWidth=0.8;
write_fig(f,dst,stem);
end

function write_fig(f,dst,stem)
exportgraphics(f,fullfile(dst,[stem '.png']),'Resolution',600);
exportgraphics(f,fullfile(dst,[stem '_preview.png']),'Resolution',130);
print(f,fullfile(dst,[stem '.svg']),'-dsvg');
savefig(f,fullfile(dst,[stem '.fig'])); close(f);
end
