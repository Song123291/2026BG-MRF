function make_surface_views()
% Replot the saved current BASE channel, using the same data in every panel.
out = fileparts(mfilename('fullpath'));
root = fileparts(out);
src = fullfile(root,char([39033 30446 36801 31227]),'experiments', ...
    'BGMRF_BG_GEM_NATIVE_CRB_20261023','figures','DEV','channel_raw_seed001.mat');
S = load(src,'RAW'); R = S.RAW;
assert(isequal(size(R.Hh),[64 128]));
assert(numel(R.h1)==168 && numel(R.ck1)==168 && numel(R.cl1)==168);
for q=1:168
    assert(R.h1(q)==R.Hh(mod(R.ck1(q),64)+1,R.cl1(q)+1));
end
peak = max(abs(R.Hh(:)));
assert(peak>0 && all(isfinite(R.Hh(:))));
amplitude_full = fftshift(abs(R.Hh),1)/peak;
amplitude_window = amplitude_full(23:43,1:8);
check_window = zeros(21,8);
for q=1:168
    check_window(R.ck1(q)+11,R.cl1(q)+1)=abs(R.h1(q))/peak;
end
assert(isequal(check_window,amplitude_window));
outside = true(64,128); outside(23:43,1:8)=false;
power = fftshift(abs(R.Hh).^2,1);
outside_energy=sum(power(outside));
coverage=sum(power(~outside))/sum(power(:));
set(groot,'defaultAxesFontSize',12,'defaultTextInterpreter','none', ...
    'defaultAxesTickLabelInterpreter','none');
names={'full_heatmap','window_heatmap','full_surface','window_surface'};
for j=1:4
    f=figure('Visible','off','Color','w','Position',[40 40 1150 850]);
    ax=axes(f);
    draw_panel(ax,j,amplitude_full,amplitude_window);
    sgtitle(sprintf('True BASE channel | seed %d',R.chan_seed),'FontSize',16);
    exportgraphics(f,fullfile(out,[names{j} '.png']),'Resolution',240);
    savefig(f,fullfile(out,[names{j} '.fig']));
    close(f);
end
f=figure('Visible','off','Color','w','Position',[40 40 1800 1250]);
t=tiledlayout(f,2,2,'TileSpacing','compact','Padding','compact');
for j=1:4
    ax=nexttile(t);
    draw_panel(ax,j,amplitude_full,amplitude_window);
    ax.FontSize=11;
end
sgtitle(sprintf('Current true BASE channel | seed %d | common amplitude scale: |H| / max(|H|)', ...
    R.chan_seed),'FontSize',18);
exportgraphics(f,fullfile(out,'channel_overview.png'),'Resolution',180);
close(f);
save(fullfile(out,'channel_plot_data.mat'),'amplitude_full','amplitude_window', ...
    'peak','src','outside_energy','coverage');
fid=fopen(fullfile(out,'source_and_checks.txt'),'w','n','UTF-8');
fprintf(fid,['Source: %s\nChannel seed: %d\nFull channel: 64x128\n' ...
    'W1 window: k=-10..10, l=0..7, 21x8\nFull nonzero cells: %d\n' ...
    'Window nonzero cells: %d\nWindow extraction: exact equality\n' ...
    'Outside-window power: %.17g\nEnergy coverage: %.17g\n' ...
    'Amplitude normalizer: %.17g\nCommon color and height limits: 0..1\n' ...
    'Surface: native sample grid, no resampling or smoothing\n' ...
    'Saved channel reused; no generation or estimation performed.\n'], ...
    src,R.chan_seed,nnz(amplitude_full),nnz(amplitude_window), ...
    outside_energy,coverage,peak);
fclose(fid);
fprintf('SURFACE_VIEWS_OK seed=%d nnz=%d outside_energy=%.17g coverage=%.17g\n', ...
    R.chan_seed,nnz(amplitude_full),outside_energy,coverage);
end

function draw_panel(ax,j,F,W)
full=mod(j,2)==1;
if full
    A=F; l=0:127; k=-32:31;
    label='Full channel: 64 x 128';
else
    A=W; l=0:7; k=-10:10;
    label='Observation region W1: 21 x 8';
end
if j<=2
    imagesc(ax,l,k,A);
    set(ax,'YDir','normal');
    xlim(ax,[l(1)-.5 l(end)+.5]); ylim(ax,[k(1)-.5 k(end)+.5]);
    if full
        hold(ax,'on');
        rectangle(ax,'Position',[-.5 -10.5 8 21], ...
            'EdgeColor',[1 .38 .05],'LineWidth',2);
        text(ax,12,13,'Orange box: observation region', ...
            'Color','w','FontSize',11);
    else
        xticks(ax,0:7); yticks(ax,-10:2:10);
    end
else
    [ll,kk]=meshgrid(l,k);
    surf(ax,ll,kk,A,'FaceColor','interp','EdgeColor',[.04 .10 .4], ...
        'LineWidth',.22);
    xlim(ax,[l(1) l(end)]); ylim(ax,[k(1) k(end)]); zlim(ax,[0 1]);
    zlabel(ax,'Normalized amplitude |H| / max(|H|)');
    view(ax,42,27); grid(ax,'on');
    pbaspect(ax,[1.2 1 .78]);
    if full
        hold(ax,'on');
        plot3(ax,[0 7 7 0 0],[-10 -10 10 10 -10],ones(1,5)*.002, ...
            'Color',[1 .38 .05],'LineWidth',1.8);
    else
        xticks(ax,0:7); yticks(ax,-10:5:10);
    end
end
colormap(ax,parula(256)); clim(ax,[0 1]);
cb=colorbar(ax); cb.Ticks=0:.2:1;
cb.Label.String='Normalized amplitude';
xlabel(ax,'Delay bin l'); ylabel(ax,'Signed Doppler bin k');
title(ax,label,'FontWeight','normal');
box(ax,'on');
end
