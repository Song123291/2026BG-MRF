function generate_full_tdlc_figures(showFigures)
% MATLAB-native full 64-by-128 TDL-C channel figures.
% Run generate_full_tdlc_figures to display both figures in MATLAB.
% Batch generation: generate_full_tdlc_figures(false).
if nargin<1, showFigures=true; end
dst=fileparts(mfilename('fullpath'));
root=fileparts(fileparts(dst));
truthFile=fullfile(root,'项目迁移','experiments', ...
    'BGMRF_TDLC_OTFS_INTEGER_CP_PAPER_CONFIRM_20261101', ...
    'truth','TEST_c111.mat');
dataFile=fullfile(dst,'TDLC_full_channel_data.mat');
if isfile(truthFile)
    T=load(truthFile);
    H=T.H; meta=T.meta; seed=T.seed;
    source=truthFile;
else
    T=load(dataFile);
    H=T.H; meta=T.meta; seed=T.seed; source=T.source;
end
assert(isequal(size(H),[64 128]),'Expected the complete 64 x 128 channel');
assert(all(isfinite(H(:))));
Hsigned=fftshift(H,1);
power=abs(Hsigned).^2;
assert(nnz(power)==221);
assert(abs(sum(power(:))-1)<1e-12);
delay_us=(0:127)*meta.delta_tau_s*1e6;
doppler_Hz=(-32:31)*meta.delta_nu_hz;
[Delay,Doppler]=meshgrid(delay_us,doppler_Hz);
power_dB=10*log10(power);
save(dataFile,'H','Hsigned','power','power_dB','delay_us','doppler_Hz', ...
    'meta','seed','source');
if showFigures, vis='on'; else, vis='off'; end

f1=figure('Visible',vis,'Color','w','Units','centimeters', ...
    'Position',[2 2 19 13.5],'Name','TDL-C 完整信道热力图','NumberTitle','off');
ax1=axes(f1,'Position',[0.14 0.16 0.64 0.70], ...
    'FontName','Microsoft YaHei','FontSize',12,'LineWidth',0.8);
im=imagesc(ax1,delay_us,doppler_Hz,power_dB);
im.AlphaData=double(power>0);
ax1.Color=[0.94 0.95 0.96]; ax1.YDir='normal';
dx=meta.delta_tau_s*1e6; dy=meta.delta_nu_hz;
xlim(ax1,[delay_us(1)-dx/2 delay_us(end)+dx/2]);
ylim(ax1,[doppler_Hz(1)-dy/2 doppler_Hz(end)+dy/2]);
xticks(ax1,0:10:60); yticks(ax1,-6000:2000:6000);
colormap(ax1,parula(256)); clim(ax1,[-60 -10]);
label_axes(ax1,false);
title(ax1,'TDL-C 完整信道热力图','FontName','Microsoft YaHei', ...
    'FontSize',16,'FontWeight','normal');
cb=colorbar(ax1,'Position',[0.82 0.16 0.025 0.70]);
cb.Label.String='功率 |H|² (dB)';
cb.Label.FontName='Microsoft YaHei'; cb.Label.FontSize=12;
box(ax1,'on');
export_fig(f1,dst,'TDLC_完整信道热力图');

f2=figure('Visible',vis,'Color','w','Units','centimeters', ...
    'Position',[2 2 20 15],'Name','TDL-C 完整信道三维图','NumberTitle','off');
ax2=axes(f2,'Position',[0.11 0.20 0.79 0.67], ...
    'FontName','Microsoft YaHei','FontSize',12,'LineWidth',0.8);
surf(ax2,Delay,Doppler,power,'FaceColor','flat','EdgeColor','none');
colormap(ax2,parula(256)); clim(ax2,[0 max(power(:))]);
xlim(ax2,[delay_us(1) delay_us(end)]);
ylim(ax2,[doppler_Hz(1) doppler_Hz(end)]);
zlim(ax2,[0 1.08*max(power(:))]);
xticks(ax2,0:20:60); yticks(ax2,[-7500 -3750 0 3750 7500]);
ax2.XAxis.TickLabelRotation=0; ax2.YAxis.TickLabelRotation=0;
label_axes(ax2,true);
title(ax2,'TDL-C 完整信道三维图','FontName','Microsoft YaHei', ...
    'FontSize',16,'FontWeight','normal');
view(ax2,-42,28); grid(ax2,'on'); box(ax2,'on'); ax2.GridAlpha=0.16;
export_fig(f2,dst,'TDLC_完整信道三维图');

% Verify the native FIG files, not just an exported raster image.
q1=openfig(fullfile(dst,'TDLC_完整信道热力图.fig'),'new','invisible');
qi=findobj(q1,'Type','image');
assert(isequal(size(qi.CData),[64 128]));
assert(isequaln(qi.CData,power_dB));
assert(isequal(qi.AlphaData,double(power>0))); close(q1);
q2=openfig(fullfile(dst,'TDLC_完整信道三维图.fig'),'new','invisible');
qs=findobj(q2,'Type','surface');
assert(isequal(size(qs.ZData),[64 128]));
assert(isequal(qs.ZData,power));
assert(isequal(qs.XData,Delay) && isequal(qs.YData,Doppler)); close(q2);
fid=fopen(fullfile(dst,'MATLAB_verification.txt'),'w','n','UTF-8');
fprintf(fid,'Generated with MATLAB %s\n',version);
fprintf(fid,'Source: %s\n',source);
fprintf(fid,'ci=111, channel seed=%.0f\n',seed);
fprintf(fid,'Heatmap FIG image CData: 64 x 128, exact source equality PASS\n');
fprintf(fid,'3D FIG surface ZData: 64 x 128, exact source equality PASS\n');
fprintf(fid,'3D FIG XData/YData: full delay/Doppler grid, exact equality PASS\n');
fprintf(fid,'8192 coefficients displayed; 221 nonzeros; energy %.16g\n',sum(power(:)));
fprintf(fid,'No crop, no coefficient interpolation, no peak normalisation.\n');
fclose(fid);
if ~showFigures, close(f1); close(f2); end
fprintf('MATLAB full-channel figures generated and FIG data verified.\n');
end

function label_axes(ax,is3d)
xlabel(ax,'时延 (μs)','FontName','Microsoft YaHei','FontSize',13);
ylabel(ax,'多普勒频移 (Hz)','FontName','Microsoft YaHei','FontSize',13);
if is3d
    zlabel(ax,'功率 |H|²','FontName','Microsoft YaHei','FontSize',13);
end
end

function export_fig(f,dst,name)
savefig(f,fullfile(dst,[name '.fig']));
exportgraphics(f,fullfile(dst,[name '.png']),'Resolution',600);
exportgraphics(f,fullfile(dst,[name '_preview.png']),'Resolution',130);
print(f,fullfile(dst,[name '.svg']),'-dsvg');
end
