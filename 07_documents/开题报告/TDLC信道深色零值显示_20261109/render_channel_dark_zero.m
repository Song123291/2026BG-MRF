function render_channel_dark_zero()
% Clip display power to one colormap, including exact zeros. Keep truth intact.
out=fileparts(mfilename('fullpath'));
source=fullfile(fileparts(out),'本轮仿真图与信道零值核查_20261106');
S=load(fullfile(source,'data','channel_source.mat'));
H=S.H; meta=S.meta;
assert(isequal(size(H),[64 128]) && all(isfinite(H(:))));
Hs=fftshift(H,1); power=abs(Hs).^2;
assert(nnz(power)==221 && nnz(power==0)==7971);
assert(abs(sum(power(:))-1)<1e-12);
x=(0:127)*meta.delta_tau_s*1e6;
y=(-32:31)*meta.delta_nu_hz;
cmap=parula(256); limits=[-60 -10];
zeroRGB=cmap(1,:);
power_db=-inf(size(power)); pos=power>0;
power_db(pos)=10*log10(power(pos));
display_db=min(limits(2),max(limits(1),power_db));
save(fullfile(out,'channel_plot_source.mat'),'H','Hs','power','x','y', ...
    'meta','zeroRGB','cmap','limits','power_db','display_db');
[delayBin,signedK]=meshgrid(0:127,-32:31);
db=-inf(size(power)); pos=power>0; db(pos)=10*log10(power(pos));
delay_us=repmat(x,64,1); doppler_hz=repmat(y(:),1,128);
gridSource=table(delayBin(:),signedK(:),delay_us(:),doppler_hz(:), ...
    real(Hs(:)),imag(Hs(:)),power(:),db(:),~pos(:), ...
    'VariableNames',{'delay_bin','signed_doppler_bin','delay_us', ...
    'doppler_hz','H_real','H_imag','power_linear','power_dB','is_exact_zero'});
writetable(gridSource,fullfile(out,'channel_grid.csv'));
fid=fopen(fullfile(out,'verification.txt'),'w','n','UTF-8');
assert(fid>=0); guard=onCleanup(@()fclose(fid));
fprintf(fid,'MATLAB %s\n',version);
fprintf(fid,'Source: %s\n',fullfile(source,'data','channel_source.mat'));
fprintf(fid,'Shape 64x128; nonzero %d; exact zero %d; total power %.17g\n', ...
    nnz(pos),nnz(~pos),sum(power(:)));
fprintf(fid,'Nonzero dB range [%.17g, %.17g]; display limits [-60,-10]\n', ...
    min(db(pos)),max(db(pos)));
fprintf(fid,'All power <= -60 dB (including zeros) uses cmap(1,:) = [%.17g %.17g %.17g]\n',zeroRGB);
assert(all(display_db(power_db<=limits(1))==limits(1)));
fprintf(fid,'Original power_db retains -Inf at exact zeros; only display_db is clipped PASS\n');
draw_one(out,source,'01_TDLC_channel_local',power,x,y,abs(y/meta.delta_nu_hz)<=10,0:20, ...
    zeroRGB,cmap,limits,false,fid);
draw_one(out,source,'02_TDLC_channel_full',power,x,y,true(size(y)),0:127, ...
    zeroRGB,cmap,limits,true,fid);
assert(isequal(H,S.H),'The saved truth must remain bitwise unchanged');
saved=load(fullfile(out,'channel_plot_source.mat'));
assert(isequal(saved.H,S.H) && isequal(saved.power,power));
assert(isequal(saved.zeroRGB,saved.cmap(1,:)));
fprintf(fid,'Both FIGs reopened: RGB, opacity, physical coordinates and limits PASS\n');
fprintf(fid,'No channel generation, renormalisation, coefficient deletion or fitting\n');
fprintf('UNIFIED_FLOOR_PASS: 2 plots; truth unchanged; all <= -60 dB uses colormap minimum.\n');
end

function draw_one(out,source,name,power,x,y,rk,ls,zeroRGB,cmap,limits,isFull,fid)
p=power(rk,ls+1); pos=p>0;
db=-inf(size(p)); db(pos)=10*log10(p(pos));
ix=1+round(255*(min(limits(2),max(limits(1),db))-limits(1))/diff(limits));
rgb=zeros([size(p) 3]);
for c=1:3
    rgb(:,:,c)=reshape(cmap(ix(:),c),size(p));
end
% Verify the change against the actual previous editable figure.
old=openfig(fullfile(source,'figures',[name '.fig']),'new','invisible');
oldImage=findall(old,'Type','image','Tag','truth_rgb');
assert(numel(oldImage)==1 && isequal(size(oldImage.CData),size(rgb)));
oldRGB=oldImage.CData;
for c=1:3
    plane=rgb(:,:,c); previous=oldRGB(:,:,c);
    assert(isequal(plane(pos),previous(pos)),'Nonzero colours must stay unchanged');
    assert(all(plane(db<=limits(1))==cmap(1,c)), ...
        'All cells at or below the floor must equal the colormap minimum');
end
close(old);
f=figure('Visible','off','Color','w','Position',[60 60 1120 730]);
ax=axes(f,'Position',[.11 .19 .70 .65]);
im=imagesc(ax,x(ls+1),y(rk),rgb); im.Tag='truth_rgb'; im.AlphaData=1;
axis(ax,'xy');
set(ax,'FontName','Microsoft YaHei','FontSize',12,'LineWidth',.8, ...
    'TickDir','out','Layer','top','Box','on');
dx=x(2)-x(1); dy=y(2)-y(1); yy=y(rk);
xlim(ax,[x(ls(1)+1)-dx/2,x(ls(end)+1)+dx/2]);
ylim(ax,[yy(1)-dy/2,yy(end)+dy/2]);
xlabel(ax,'时延 (μs)'); ylabel(ax,'多普勒频移 (Hz)');
if isFull
    title(ax,{'TDL-C 整数栅格近似信道（完整网格）','64 × 128'});
else
    xticks(ax,0:2:10); yticks(ax,-2000:1000:2000);
    title(ax,{'TDL-C 整数栅格近似信道（局部视图）', ...
        'ci=111'});
end
colormap(ax,cmap); clim(ax,limits);
cb=colorbar(ax,'Position',[.85 .19 .022 .65]);
cb.Label.String='系数功率 |H|² (dB)'; cb.Label.FontName='Microsoft YaHei';
cb.Ticks=-60:10:-10;
cb.TickLabels={'≤−60','−50','−40','−30','−20','−10'};
annotation(f,'textbox',[.12 .005 .78 .045], ...
    'String','保留原信道系数及真实时延间距；无透明单元、无插值、无补值', ...
    'FontName','Microsoft YaHei','FontSize',10,'EdgeColor','none');
figFile=fullfile(out,[name '.fig']); savefig(f,figFile);
exportgraphics(f,fullfile(out,[name '.png']),'Resolution',300);
exportgraphics(f,fullfile(out,[name '_preview.png']),'Resolution',130);
close(f);
q=openfig(figFile,'new','invisible');
qi=findall(q,'Type','image','Tag','truth_rgb'); assert(numel(qi)==1);
assert(isequal(qi.CData,rgb) && isequal(qi.AlphaData,1));
xx=x(ls+1); xStored=qi.XData; yStored=qi.YData;
assert(isequal(xStored(:),xx(:)) || isequal(xStored(:),[xx(1);xx(end)]));
assert(isequal(yStored(:),yy(:)) || isequal(yStored(:),[yy(1);yy(end)]));
assert(isequal(qi.Parent.CLim,limits) && strcmp(qi.Parent.YDir,'normal'));
assert(isequal(colormap(qi.Parent),cmap));
close(q);
fprintf(fid,'%s: size %dx%d; zero %d; nonzero %d; nonzero RGB unchanged; floor RGB equals colorbar minimum PASS\n', ...
    name,size(p,1),size(p,2),nnz(~pos),nnz(pos));
end
