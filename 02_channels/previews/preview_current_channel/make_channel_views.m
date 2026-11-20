function make_channel_views()
% Plot one saved native BASE channel; no simulation or inference is run.
out = fileparts(mfilename('fullpath'));
root = fileparts(out);
src = fullfile(root,char([39033 30446 36801 31227]),'experiments', ...
    'BGMRF_BG_GEM_NATIVE_CRB_20261023','figures','DEV','channel_raw_seed001.mat');
S = load(src,'RAW'); R = S.RAW;
assert(isequal(size(R.Hh),[64 128]) && numel(R.h1)==168);
P = fftshift(abs(R.Hh).^2,1);
W = zeros(21,8);
for q=1:168
    assert(R.h1(q)==R.Hh(mod(R.ck1(q),64)+1,R.cl1(q)+1));
    W(R.ck1(q)+11,R.cl1(q)+1)=abs(R.h1(q))^2;
end
assert(isequal(W,P(23:43,1:8)));
assert(sum(P(:))-sum(W(:)) < 1e-12);
set(groot,'defaultAxesFontSize',12,'defaultTextInterpreter','none');
f=figure('Visible','off','Color','w','Position',[40 40 1650 760]);
tiledlayout(1,2,'TileSpacing','compact','Padding','compact');
ax=nexttile;
imagesc(0:127,-32:31,10*log10(max(P,1e-6))); axis xy;
clim([-60 0]); cb=colorbar; cb.Label.String='Power 10 log10(|H|^2) (dB)';
hold on;
rectangle('Position',[-.5 -10.5 8 21],'EdgeColor',[1 .35 .1],'LineWidth',2);
text(12,12,'Orange box: observation window','Color',[.65 .15 0],'FontSize',11);
xlim([-.5 127.5]); ylim([-32.5 31.5]);
xlabel('Delay bin l'); ylabel('Signed Doppler bin k');
title('Full channel: 64 x 128');
nexttile;
imagesc(0:7,-10:10,10*log10(max(W,1e-6))); axis xy;
clim([-60 0]); cb=colorbar; cb.Label.String='Power 10 log10(|H|^2) (dB)';
xticks(0:7); yticks(-10:2:10);
xlabel('Delay bin l'); ylabel('Signed Doppler bin k');
title('Observation window W1: 21 x 8 = 168 cells');
colormap(parula);
sgtitle(sprintf('Saved true BASE channel | seed %d | heatmaps (floor: -60 dB)',R.chan_seed));
exportgraphics(f,fullfile(out,'channel_heatmaps.png'),'Resolution',180);
close(f);

f=figure('Visible','off','Color','w','Position',[40 40 1650 820]);
tiledlayout(1,2,'TileSpacing','compact','Padding','compact');
for j=1:2
    ax=nexttile;
    if j==1
        A=P; k=-32:31; l=0:127;
    else
        A=W; k=-10:10; l=0:7;
    end
    [ll,kk]=meshgrid(l,k); nz=A>0;
    h=stem3(ll(nz),kk(nz),A(nz),'filled','MarkerSize',4, ...
        'LineWidth',1.15,'Color',[.05 .4 .72]);
    h.BaseValue=0; hold on;
    if j==1
        plot3([-.5 7.5 7.5 -.5 -.5],[-10.5 -10.5 10.5 10.5 -10.5], ...
            zeros(1,5),'Color',[1 .35 .1],'LineWidth',2);
        title('Full channel: all 64 x 128 grid cells');
        xlim([-.5 127.5]); ylim([-32.5 31.5]);
    else
        title('Observation window: same channel, zoomed in');
        xlim([-.5 7.5]); ylim([-10.5 10.5]); xticks(0:7);
    end
    zlim([0 max(P(:))*1.12]);
    xlabel('Delay bin l'); ylabel('Signed Doppler bin k');
    zlabel('Linear power |H|^2');
    view(42,28); grid on;
end
sgtitle(sprintf('Saved true BASE channel | seed %d | %d nonzero cells | exact zero baseline', ...
    R.chan_seed,nnz(P)));
exportgraphics(f,fullfile(out,'channel_3d.png'),'Resolution',180);
close(f);
save(fullfile(out,'plotted_data.mat'),'P','W','src');
fid=fopen(fullfile(out,'source.txt'),'w');
fprintf(fid,'Source: %s\nSeed: %d\nFull: 64x128\nWindow: k=-10..10, l=0..7\nNonzero: %d\nPower outside window: %.17g\nNo new generator or inference calls.\n', ...
    src,R.chan_seed,nnz(P),sum(P(:))-sum(W(:)));
fclose(fid);
fprintf('CHANNEL_VIEWS_OK seed=%d nnz=%d window_equal=1 outside_power=%g\n', ...
    R.chan_seed,nnz(P),sum(P(:))-sum(W(:)));
end
