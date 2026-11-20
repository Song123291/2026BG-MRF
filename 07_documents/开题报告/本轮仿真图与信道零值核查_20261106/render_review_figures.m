function render_review_figures()
% Replot saved V2 results and the unchanged channel truth. No estimator runs.
out=fileparts(mfilename('fullpath'));
data=fullfile(out,'data'); dst=fullfile(out,'figures');
addpath(data);
if ~isfolder(dst), mkdir(dst); end
T=load(fullfile(data,'channel_source.mat'));
H=T.H; meta=T.meta;
assert(isequal(size(H),[64 128]) && all(isfinite(H(:))));
spec=struct('pdp',meta.pdp,'ds_ns',meta.ds_requested_ns, ...
    'n_taps',meta.n_taps,'tau_decay_s',meta.tau_decay_s,'fd_hz',meta.fd_hz);
[Hcheck,~]=tud_build_dd_channel(spec,T.seed,true);
assert(isequal(H,Hcheck),'The bundled channel must exactly reproduce the truth');
power=abs(fftshift(H,1)).^2;
assert(nnz(power)==221 && abs(sum(power(:))-1)<1e-12);
assert(isequal(power>0,meta.expected_power_signed>0));
assert(isequal(unique(round(meta.tap_delay_s/meta.delta_tau_s)),meta.active_l));
assert(isequal(find(any(power>0,1))-1,meta.active_l));
assert(~any(isnan(power(:))) && ~any(isinf(power(:))));
x=(0:127)*meta.delta_tau_s*1e6;
y=(-32:31)*meta.delta_nu_hz;
expected=sum(meta.expected_power_signed,1);
actual=sum(power,1);
bins=(0:127)';
audit=table(bins,x',ismember(bins,meta.active_l),sum(power>0,1)', ...
    actual',expected','VariableNames',{'delay_bin','delay_us','model_occupied', ...
    'nonzero_coefficients','realisation_power','expected_power'});
writetable(audit,fullfile(out,'channel_delay_audit.csv'));
save(fullfile(data,'channel_verified.mat'),'H','power','x','y','meta');

f=new_figure([1080 730]);
draw_channel(f,power,x,y,abs(y/meta.delta_nu_hz)<=10,0:20,false);
export_figure(f,dst,'01_TDLC_channel_local');
f=new_figure([1120 730]);
draw_channel(f,power,x,y,true(size(y)),0:127,true);
export_figure(f,dst,'02_TDLC_channel_full');

f=new_figure([1180 600]);
tl=tiledlayout(f,1,2,'TileSpacing','compact','Padding','compact');
ax=nexttile(tl); hold(ax,'on');
stem(ax,x(1:21),expected(1:21),'o','LineWidth',1.4,'DisplayName','模型平均功率');
stem(ax,x(1:21),actual(1:21),'x','LineWidth',1.4,'DisplayName','ci=111 实现功率');
xlabel(ax,'时延 (μs)'); ylabel(ax,'按多普勒求和的线性功率');
title(ax,'功率时延分布：未占用列严格为零');
legend(ax,'Location','northeast'); style_axes(ax); xlim(ax,[-.3 10.7]);
ax=nexttile(tl); hold(ax,'on');
scatter(ax,meta.tap_delay_s*1e6,1:24,55,meta.tap_delay_bins,'filled');
for i=1:24
    plot(ax,[meta.tap_delay_s(i)*1e6 meta.tap_delay_bins(i)*meta.delta_tau_s*1e6], ...
        [i i],'-','Color',[.6 .6 .6],'HandleVisibility','off');
end
scatter(ax,meta.tap_delay_bins*meta.delta_tau_s*1e6,1:24,40,'ks');
xlabel(ax,'时延 (μs)'); ylabel(ax,'原始路径编号');
title(ax,'24 条路径量化到 13 个不同的时延列');
style_axes(ax); ylim(ax,[0 25]);
title(tl,'信道零值核查：路径映射、支撑及原始真值一致','FontName','Microsoft YaHei');
export_figure(f,dst,'03_TDLC_delay_audit');

V=readtable(fullfile(data,'sr_local_candidates.csv'),'TextType','string');
C=readtable(fullfile(data,'sr_local_compare_per_snr.csv'),'TextType','string');
arms=["HB" "HB" "PC" "PC"]; candidates=["native" "cand1" "native" "cand1"];
names={'HB 原版','HB 候选（V2）','PC 原版','PC 候选（b=10^{-4}）'};
snrs=unique(V.SNR_eq_dB); means=zeros(numel(snrs),4);
for a=1:4
    for i=1:numel(snrs)
        use=V.the_arm==arms(a) & V.the_candidate==candidates(a) & V.SNR_eq_dB==snrs(i);
        assert(nnz(use)==70 && isequal(sort(V.ci(use)),(111:180)'));
        assert(all(V.the_failed(use)==0) && all(isfinite(V.the_nmse(use))));
        means(i,a)=10*log10(mean(V.the_nmse(use)));
        ref=C(C.the_arm==arms(a) & C.the_SNR_eq_dB==snrs(i),:);
        assert(height(ref)==1);
        if candidates(a)=="native", z=ref.the_native_mean_dB;
        else, z=ref.the_candidate_mean_dB; end
        assert(abs(means(i,a)-z)<1e-11,'Curve must match the independent aggregate table');
    end
end
M=array2table([snrs means],'VariableNames',{'SNR_eq_dB','HB_native','HB_V2','PC_native','PC_candidate'});
writetable(M,fullfile(out,'hbpc_mean_curve.csv'));
f=new_figure([1100 720]);
tl=tiledlayout(f,1,1,'Padding','compact'); ax=nexttile(tl); hold(ax,'on');
colors=[.45 .45 .45;.58 .15 .72;.88 .30 .08;0 .55 .28];
for a=1:4
    plot(ax,snrs,means(:,a),'-o','Color',colors(a,:),'LineWidth',2, ...
        'MarkerSize',6,'DisplayName',names{a},'Tag',sprintf('mean_%d',a));
end
yline(ax,0,':','NMSE=1','HandleVisibility','off');
style_axes(ax); xticks(ax,0:5:30); xlim(ax,[0 30]); ylim(ax,[-25 10]);
xlabel(ax,'等效观测 SNR (dB)'); ylabel(ax,'NMSE (dB)');
title(ax,{'HB/PC：原版与 V2 候选对比', ...
    '矩阵 1，P=588，70 个已曝光信道，30 轮预算；线性均值后转 dB'});
lg=legend(ax,'Location','southoutside','NumColumns',2); lg.Layout.Tile='south';
subtitle(tl,sprintf('HB 参数化仍待核验；PC 为先验常数变更，0 dB 退化 %.3f dB', ...
    means(1,4)-means(1,3)),'FontName','Microsoft YaHei','FontSize',11);
export_figure(f,dst,'04_HBPC_V2_mean');

S=readtable(fullfile(data,'sr_local_means_recomputed.csv'),'TextType','string');
keys=["BG_FIXED" "BG_ACTIVITY" "MRF_FIXED" "V3_LEARNED_BETA" "MRF_ETA_ONLY" "MRF_FULL"];
% Keys are checked against the actual saved table rather than inferred by row.
allkeys=unique(S.method,'stable');
if ~all(ismember(keys,allkeys))
    assert(numel(allkeys)==6); keys=allkeys';
end
labels=cellstr(keys);
for i=1:6
    switch keys(i)
        case "BG_FIXED", labels{i}='BG（固定活动率）';
        case "BG_ACTIVITY", labels{i}='BG（学习活动率）';
        case "MRF_FIXED", labels{i}='MRF（固定参数）';
        case {"MRF_V3","V3","V3_LEARNED_BETA"}, labels{i}='MRF（仅学习耦合）';
        case {"MRF_ETA","MRF_ETA_ONLY"}, labels{i}='MRF（仅学习活动率）';
        case "MRF_FULL", labels{i}='MRF（全参数自适应）';
    end
end
f=new_figure([1100 700]); tl=tiledlayout(f,1,1,'Padding','compact');
ax=nexttile(tl); hold(ax,'on'); colors=lines(6);
for a=1:6
    U=sortrows(S(S.method==keys(a),:),'SNR_eq_dB');
    assert(height(U)==7 && all(U.the_channels==70));
    plot(ax,U.SNR_eq_dB,U.the_recomputed_mean_dB,'-o','LineWidth',1.8, ...
        'Color',colors(a,:),'DisplayName',labels{a});
end
style_axes(ax); xlabel(ax,'等效观测 SNR (dB)'); ylabel(ax,'NMSE (dB)');
title(ax,{'BG/MRF 六种配置的局部对比', ...
    '矩阵 1，P=588，70 个已曝光信道，30 轮预算；复用已保存估计'});
xlim(ax,[0 30]); ylim(ax,[-35 0]); xticks(ax,0:5:30);
lg=legend(ax,'NumColumns',2); lg.Layout.Tile='south';
export_figure(f,dst,'05_BG_MRF_local');

R=readtable(fullfile(data,'fig_mrf_branch_curves.csv'),'TextType','string');
K=readtable(fullfile(data,'sr_mrf_convergence_cases.csv'),'TextType','string');
branches=unique(R.the_branch,'stable');
labels={'冻结 v','冻结活动率与耦合','第 30 轮暂停学习','达到判据后冻结'};
f=new_figure([1260 640]); tl=tiledlayout(f,1,2,'TileSpacing','compact','Padding','compact');
ax=nexttile(tl); hold(ax,'on');
for a=1:numel(branches)
    U=sortrows(R(R.the_branch==branches(a),:),'the_round');
    semilogy(ax,U.the_round,U.the_relative_change,'LineWidth',1.5,'DisplayName',labels{a});
end
set(ax,'YScale','log');
yline(ax,1e-4,'k--','稳定阈值 10^{-4}','HandleVisibility','off');
style_axes(ax); xlabel(ax,'迭代轮数'); ylabel(ax,'h 的逐轮相对变化');
title(ax,{'15 dB 案例：持续振荡','矩阵 1，ci=111，P=588'});
ylim(ax,[3e-5 1.5]); legend(ax,'Location','southwest','FontSize',10);
ax=nexttile(tl); cls=["CONVERGED" "LIMIT_CYCLE" "SLOW"];
counts=arrayfun(@(v)sum(K.the_classification==v),cls);
assert(isequal(counts,[12 22 2]) && height(K)==36);
b=bar(ax,1:3,counts,.6,'FaceColor','flat'); b.CData=[.13 .57 .34;.85 .28 .15;.91 .65 .16];
xticks(ax,1:3); xticklabels(ax,{'达到 h 稳定判据','标记为极限环','仍缓慢变化'});
text(ax,1:3,counts+1,string(counts),'HorizontalAlignment','center','FontSize',14);
ylabel(ax,'分支案例数'); ylim(ax,[0 27]); style_axes(ax);
title(ax,{'36 条分支案例的判定','4 个分支 × 9 个条件；非 36 个独立信道'});
title(tl,'MRF 稳定性诊断：高 SNR 问题仍未解决','FontName','Microsoft YaHei');
export_figure(f,dst,'06_MRF_stability');

fid=fopen(fullfile(out,'verification.txt'),'w','n','UTF-8');
fprintf(fid,'MATLAB %s\n',version);
fprintf(fid,'Channel exactly regenerated from original seed: PASS\n');
fprintf(fid,'64x128 truth: 221 nonzero coefficients; energy %.17g\n',sum(power(:)));
fprintf(fid,'13 active delay bins; 17 active Doppler bins; no NaN/Inf in H\n');
fprintf(fid,'Local zero delay bins: 6 7 10 15 16 18 19 20\n');
fprintf(fid,'Channel power/support equals original model support: PASS\n');
fprintf(fid,'Zero cells use opaque grey RGB; no interpolation or synthetic coefficients\n');
fprintf(fid,'28 HB/PC points: each averages 70 linear NMSEs, matching aggregate CSV: PASS\n');
fprintf(fid,'MRF cases: 12 CONVERGED, 22 LIMIT_CYCLE, 2 SLOW\n');
fprintf(fid,'6 FIG files reopened and all image/curve arrays compared exactly: PASS\n');
fprintf(fid,'No fitting, no statistical recalculation, no changes to channel or estimators\n');
fclose(fid);
fprintf('REVIEW_FIGURES_PASS: 6 groups generated and reopened.\n');
end

function f=new_figure(sz)
f=figure('Visible','off','Color','w','Position',[60 60 sz]);
set(f,'DefaultAxesFontName','Microsoft YaHei','DefaultTextFontName','Microsoft YaHei', ...
    'DefaultAxesFontSize',12,'DefaultTextFontSize',12);
end

function style_axes(ax)
set(ax,'FontName','Microsoft YaHei','FontSize',12,'LineWidth',.8, ...
    'TickDir','out','GridAlpha',.12,'Box','on'); grid(ax,'on');
end

function draw_channel(f,power,x,y,rk,ls,full)
ax=axes(f,'Position',[.11 .19 .70 .65]);
p=power(rk,ls+1); zeroColor=[.84 .86 .89]; cmap=parula(256);
db=-Inf(size(p)); pos=p>0; db(pos)=10*log10(p(pos));
ix=1+round(255*(min(-10,max(-60,db))+60)/50);
rgb=zeros([size(p) 3]);
for c=1:3
    z=repmat(zeroColor(c),size(p)); z(pos)=cmap(ix(pos),c); rgb(:,:,c)=z;
end
im=imagesc(ax,x(ls+1),y(rk),rgb); im.Tag='truth_rgb';
set(im,'AlphaData',1); axis(ax,'xy');
set(ax,'FontName','Microsoft YaHei','FontSize',12,'LineWidth',.8, ...
    'TickDir','out','Layer','top','Box','on');
dx=x(2)-x(1); dy=y(2)-y(1); yy=y(rk);
xlim(ax,[x(ls(1)+1)-dx/2 x(ls(end)+1)+dx/2]);
ylim(ax,[yy(1)-dy/2 yy(end)+dy/2]);
xlabel(ax,'时延 (μs)'); ylabel(ax,'多普勒频移 (Hz)');
if full
    title(ax,{'TDL-C 整数栅格近似信道（完整网格）','64 × 128；灰色表示精确为零'});
else
    xticks(ax,0:2:10); yticks(ax,-2000:1000:2000);
    title(ax,{'TDL-C 整数栅格近似信道（局部视图）', ...
        'ci=111；13 个时延列 × 17 个多普勒格 = 221 个非零系数'});
end
colormap(ax,cmap); clim(ax,[-60 -10]);
cb=colorbar(ax,'Position',[.85 .19 .022 .65]);
cb.Label.String='非零系数功率 |H|² (dB)'; cb.Label.FontName='Microsoft YaHei';
cb.Ticks=-60:10:-10;
annotation(f,'rectangle',[.12 .07 .025 .027],'FaceColor',zeroColor,'EdgeColor',[.5 .5 .5]);
annotation(f,'textbox',[.155 .052 .75 .055], ...
    'String','灰色：功率精确为 0（−∞ dB），并非数据缺失；色标仅适用于非零系数', ...
    'FontName','Microsoft YaHei','FontSize',11,'EdgeColor','none');
annotation(f,'textbox',[.12 .005 .78 .045], ...
    'String','保留真实时延间距；无插值、无补值；非零功率色标下限为 −60 dB', ...
    'FontName','Microsoft YaHei','FontSize',10,'EdgeColor','none');
end

function export_figure(f,dst,name)
fn=fullfile(dst,[name '.fig']);
objs=findall(f,'Type','line'); xy=cell(numel(objs),2);
for j=1:numel(objs), xy{j,1}=objs(j).XData; xy{j,2}=objs(j).YData; end
ims=findall(f,'Type','image'); rgb=cell(numel(ims),1);
for j=1:numel(ims), rgb{j}=ims(j).CData; end
savefig(f,fn);
exportgraphics(f,fullfile(dst,[name '.png']),'Resolution',300);
exportgraphics(f,fullfile(dst,[name '_preview.png']),'Resolution',130);
q=openfig(fn,'new','invisible'); lines=findall(q,'Type','line');
assert(numel(lines)==numel(objs));
for j=1:numel(lines)
    assert(isequaln(lines(j).XData,xy{j,1}) && isequaln(lines(j).YData,xy{j,2}));
end
ii=findall(q,'Type','image'); assert(numel(ii)==numel(ims));
for j=1:numel(ii)
    assert(isequaln(ii(j).CData,rgb{j}) && isequal(ii(j).AlphaData,1));
end
close(q); close(f);
end
