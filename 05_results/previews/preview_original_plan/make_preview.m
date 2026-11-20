function make_preview()
base = fullfile('<WORKTREE>',char([39033 30446 36801 31227]),'experiments','BGMRF_BG_GEM_NATIVE_CRB_20261023');
out = fileparts(mfilename('fullpath'));
T = readtable(fullfile(base,'figures','TEST','curves_test_main.csv'));
D = readtable(fullfile(base,'results','DEV','SCORE_AGG_DEV.csv'));
s = T.snrp_db; gain = T.BG_EM_ALL_nmse_db-T.BG_MRF_GEM_ALL_nmse_db;
vd = zeros(size(s));
for j=1:numel(s)
 a = strcmp(D.arm,'BG_EM_ALL') & D.snrp_db==s(j);
 b = strcmp(D.arm,'BG_EM_FIXED_V') & D.snrp_db==s(j);
 assert(sum(a)==1 && sum(b)==1);
 vd(j)=D.nmse_db(a)-D.nmse_db(b);
end
set(groot,'defaultAxesFontSize',12,'defaultTextInterpreter','none','defaultLegendInterpreter','none');
f=figure('Visible','off','Color','w','Position',[40 40 1500 850]);
tiledlayout(2,2,'TileSpacing','compact','Padding','compact');
nexttile(1,[2 1]);
plot(s,T.BG_MRF_GEM_ALL_nmse_db,'-o','LineWidth',1.8,'Color',[.85 .24 .12]); hold on;
plot(s,T.BG_EM_ALL_nmse_db,'--s','LineWidth',1.8,'Color',[0 .36 .7]);
plot(s,T.oracle_crb_db,':^','LineWidth',1.8,'Color',[.1 .55 .25]);
grid on; xlim([0 30]); xticks(s); xlabel('SNRp (dB)'); ylabel('NMSE (dB), lower is better');
title({'Original TEST: 100 channels x 7 SNR','15 M-step cap / 16 E-step cap'});
legend('BG+MRF GEM','Independent BG EM','Oracle CRB: known support, unbiased reference','Location','southwest');
nexttile(2); bar(s,gain,.6,'FaceColor',[.85 .24 .12]); grid on; yline(0,'k-');
xticks(s); xlim([-3 33]); ylim([0 .115]); xlabel('SNRp (dB)'); ylabel('BG minus MRF (dB)');
title('TEST: positive means MRF has lower NMSE');
for j=1:numel(s), text(s(j),gain(j)+.003,sprintf('%.3f',gain(j)),'HorizontalAlignment','center','FontSize',10); end
nexttile(4); bar(s,vd,.6,'FaceColor',[0 .45 .7]); grid on; yline(0,'k-');
xticks(s); xlim([-3 33]); ylim([-.023 .085]); xlabel('SNRp (dB)'); ylabel('Learned v minus fixed v (dB)');
title({'Original DEV: 20 channels','Positive means learning v has higher NMSE'});
for j=1:numel(s)
 if vd(j)>=0, off=.004; else, off=-.005; end
 text(s(j),vd(j)+off,sprintf('%+.3f',vd(j)),'HorizontalAlignment','center','FontSize',10);
end
sgtitle('Original-plan results | saved outputs only | no new inference');
exportgraphics(f,fullfile(out,'original_performance_overview.png'),'Resolution',150);
exportgraphics(f,fullfile(out,'original_performance_overview.pdf'),'ContentType','vector'); close(f);
writetable(table(s,gain,vd,'VariableNames',{'snrp_db','BG_minus_MRF_db','learned_minus_fixed_v_db'}),fullfile(out,'difference_curves.csv'));
S=load(fullfile(base,'figures','DEV','channel_raw_seed001.mat'),'RAW'); R=S.RAW;
assert(isequal(size(R.Hh),[64 128]) && numel(R.h1)==168);
P=zeros(21,8);
for q=1:168
 assert(R.h1(q)==R.Hh(mod(R.ck1(q),64)+1,R.cl1(q)+1));
 P(R.ck1(q)+11,R.cl1(q)+1)=abs(R.h1(q))^2;
end
f=figure('Visible','off','Color','w','Position',[30 30 1500 900]);
tiledlayout(2,2,'TileSpacing','compact','Padding','compact');
nexttile(1); imagesc(0:127,-32:31,10*log10(max(fftshift(abs(R.Hh).^2,1),1e-8))); axis xy; caxis([-80 0]); colorbar;
xlabel('Delay bin l'); ylabel('Signed Doppler bin k'); title('Full true Hh: 64 x 128, power (dB)');
nexttile(3); imagesc(0:7,-10:10,10*log10(max(P,1e-8))); axis xy; caxis([-80 0]); colorbar;
xlabel('Delay bin l'); ylabel('Doppler bin k'); title('W1 window: 21 x 8, power (dB)');
nexttile(2,[2 1]); [ll,kk]=meshgrid(0:7,-10:10);
h=stem3(ll(:),kk(:),P(:),'filled','MarkerSize',3,'LineWidth',1); h.BaseValue=0;
xlabel('Delay bin l'); ylabel('Doppler bin k'); zlabel('Linear power |h|^2');
xlim([-.5 7.5]); ylim([-10.5 10.5]); zlim([0 max(P(:))*1.12]); view(40,28); grid on;
title({'True W1 channel: linear power','All 168 grid nodes, exact zero baseline; no interpolation'});
colormap(parula);
sgtitle(sprintf('True BASE channel | first preselected DEV seed %d | extracted from saved Hh/h',R.chan_seed));
exportgraphics(f,fullfile(out,'true_channel_overview.png'),'Resolution',150);
exportgraphics(f,fullfile(out,'true_channel_overview.pdf'),'ContentType','vector'); close(f);
fprintf('PREVIEW_COMPLETE: saved CSV/MAT only; solver/prior/posterior/generator = 0\n');
end
