function export_requested_png()
% MATLAB-only presentation export; frozen truth and curve samples unchanged.
root='<WORKTREE>';
out=fullfile(root,'开题报告','TDLC热力图放大与六算法对比_PNG_20261104');
if ~isfolder(out), mkdir(out); end
ex=fullfile(root,'项目迁移','experiments');
truth=fullfile(ex,'BGMRF_TDLC_OTFS_INTEGER_CP_PAPER_CONFIRM_20261101','truth','TEST_c111.mat');
curve=fullfile(ex,'BGMRF_TDLC_OTFS_EQSNR_DUALMRF_REPAIR_20261103','plot_revision_no_btsgm_20261104','figures','six_algorithms_matrix1_0_30.fig');
truth_hash=sha_file(truth); curve_hash=sha_file(curve);
T=load(truth); H=fftshift(T.H,1); p=abs(H).^2;
ks=-32:31; ls=0:127; rk=abs(ks)<=10; cl=ls<=20;
assert(nnz(p(rk,cl))==221 && nnz(p)==221);
assert(abs(sum(p(:))-1)<1e-12);
f=figure('Visible','off','Color','w','Units','centimeters','Position',[2 2 18 13.4]);
ax=axes(f,'Position',[.13 .15 .68 .73]);
im=imagesc(ax,ls(cl)*(1e6/1.92e6),ks(rk)*234.375,10*log10(p(rk,cl)));
im.AlphaData=double(p(rk,cl)>0); axis(ax,'xy');
set(ax,'Color',[.94 .95 .96],'FontName','Times New Roman','FontSize',12,'LineWidth',.8,...
    'XTick',0:2:10,'YTick',-2000:1000:2000,'TickDir','out','Layer','top');
box(ax,'on'); colormap(ax,parula(256)); clim(ax,[-60 -10]);
xlabel(ax,'时延 (μs)','FontName','Microsoft YaHei','FontSize',13);
ylabel(ax,'多普勒频移 (Hz)','FontName','Microsoft YaHei','FontSize',13);
title(ax,'TDL-C整数多普勒信道热力图（局部放大）','FontName','Microsoft YaHei','FontSize',15,'FontWeight','normal');
cb=colorbar(ax,'Position',[.85 .15 .025 .73]); cb.FontName='Times New Roman'; cb.FontSize=11;
cb.Ticks=-60:10:-10; cb.Label.String='功率 |H|² (dB)'; cb.Label.Interpreter='none';
cb.Label.FontName='Microsoft YaHei'; cb.Label.FontSize=12;
exportgraphics(f,fullfile(out,'TDLC_整数多普勒信道热力图_放大版.png'),'Resolution',600);
close(f);

src=openfig(curve,'invisible'); aa=findall(src,'Type','axes');
keys=["ANISO_BETA_LEARN_V3","UAMP_BG_EMV","UAMP_HBPRIOR","UAMP_NIGPRIOR","UAMP_PCPRIOR","GMD_GAMP_SBL"];
names=["BG+MRF","BG","HB-VBI","E-SBL","PC-SBL","GMD-GAMP-SBL"];
colors=[.84 .19 .12;0 .32 .73;.35 .35 .35;.91 .58 .02;.56 .20 .72;.0 .52 .32];
sty={'-','--','-.',':','--','-.'}; marks={'o','s','^','d','p','h'};
pp=[420 588 756]; data=cell(3,6); audit={};
for ip=1:3
    ax0=aa(arrayfun(@(a) sscanf(string(a.Title.String),'P = %d')==pp(ip),aa));
    assert(numel(ax0)==1);
    for ia=1:6
        l=findall(ax0,'Type','line','Tag',keys(ia)); assert(numel(l)==1);
        keep=l.XData<=30; data{ip,ia}=[l.XData(keep);l.YData(keep)];
        assert(size(data{ip,ia},2)==7);
    end
end

% Main three-panel comparison. All panels share the same axes and legend.
f=figure('Visible','off','Color','w','Units','centimeters','Position',[2 2 33 13]);
tl=tiledlayout(f,1,3,'TileSpacing','compact','Padding','compact');
for ip=1:3
    ax=nexttile(tl,ip);
    hh=draw_panel(ax,data(ip,:),names,colors,sty,marks,ip,12);
end
title(tl,'不同观测比例下六种算法的NMSE性能对比',...
    'FontName','Microsoft YaHei','FontSize',17,'FontWeight','normal');
lg=legend(ax,hh,cellstr(names),'NumColumns',6,'FontName','Times New Roman','FontSize',12,'Box','off','Interpreter','none');
lg.Layout.Tile='south';
exportgraphics(f,fullfile(out,'不同观测比例下六种算法的NMSE性能对比.png'),'Resolution',600);
audit=check_figure(f,data,keys,pp,audit); close(f);

% Matching individual panels, suitable for Word insertion at full column width.
for ip=1:3
    f=figure('Visible','off','Color','w','Units','centimeters','Position',[2 2 17 12]);
    tl=tiledlayout(f,1,1,'Padding','compact'); ax=nexttile(tl);
    hh=draw_panel(ax,data(ip,:),names,colors,sty,marks,ip,13);
    lg=legend(ax,hh,cellstr(names),'NumColumns',3,'FontName','Times New Roman','FontSize',11,'Box','off','Interpreter','none');
    lg.Layout.Tile='south';
    exportgraphics(f,fullfile(out,sprintf('NMSE_%c_PQ_%s.png',char(96+ip),strrep(sprintf('%.1f',pp(ip)/840),'.',''))),'Resolution',600);
    audit=check_figure(f,data(ip,:),keys,pp(ip),audit); close(f);
end
close(src);
assert(strcmp(truth_hash,sha_file(truth))&&strcmp(curve_hash,sha_file(curve)));
writetable(cell2table(audit,'VariableNames',{'P','algorithm','max_error_dB','points'}),fullfile(out,'curve_verification.csv'));
S=struct('generated_by','MATLAB R2023b exportgraphics','resolution_dpi',600,'truth_file',truth,'truth_sha256',truth_hash,...
    'curve_source_fig',curve,'curve_sha256',curve_hash,'channel_ci',111,'heatmap_delay_l',[0 20],...
    'heatmap_doppler_k',[-10 10],'heatmap_retains_all_221_nonzero_cells',true,...
    'power_units','absolute channel coefficient power; per-realisation total energy=1; no peak renormalisation',...
    'heatmap_zero_cells','light grey','heatmap_color_limits_dB',[-60 -10],...
    'matrix_id',1,'channels_averaged',70,'outer_iteration_budget',30,...
    'BG_MRF_version','ANISO_BETA_LEARN_V3 + v-EM','algorithm_labels',names,...
    'P',pp,'Q',840,'SNR_dB',0:5:30,'max_curve_change_dB',0,'original_inputs_unchanged',true);
fid=fopen(fullfile(out,'export_verification.json'),'w','n','UTF-8'); fprintf(fid,'%s',jsonencode(S,'PrettyPrint',true)); fclose(fid);
copyfile([mfilename('fullpath') '.m'],fullfile(out,'export_requested_png.m'));
fprintf('PNG_EXPORT_PASS: 5 PNG images at 600 dpi; 36 curve bindings verified; 221 nonzeros retained.\n');
fprintf('OUTPUT: %s\n',out);
end

function hh=draw_panel(ax,data,names,colors,sty,marks,ip,fs)
hold(ax,'on'); hh=gobjects(6,1);
keys=["ANISO_BETA_LEARN_V3","UAMP_BG_EMV","UAMP_HBPRIOR","UAMP_NIGPRIOR","UAMP_PCPRIOR","GMD_GAMP_SBL"];
for ia=1:6
    xy=data{ia};
    hh(ia)=plot(ax,xy(1,:),xy(2,:),'DisplayName',names(ia),'Tag',keys(ia),'Color',colors(ia,:),...
        'LineStyle',sty{ia},'Marker',marks{ia},'LineWidth',1.6,'MarkerSize',5.5,...
        'MarkerFaceColor','w','MarkerEdgeColor',colors(ia,:));
end
set(ax,'FontName','Times New Roman','FontSize',fs,'LineWidth',.85,'XLim',[0 30],...
    'XTick',0:5:30,'YLim',[-35 25],'YTick',-35:5:25,'TickDir','out','GridAlpha',.14);
grid(ax,'on'); box(ax,'on');
xlabel(ax,'等效观测 SNR (dB)','FontName','Microsoft YaHei','FontSize',fs);
ylabel(ax,'NMSE (dB)','FontName','Times New Roman','FontSize',fs+1);
title(ax,sprintf('(%c) P/Q = %.1f',char(96+ip),[.5 .7 .9]*(1:3==ip)'),...
    'FontName','Times New Roman','FontSize',fs+2,'FontWeight','normal');
end

function audit=check_figure(f,data,keys,pp,audit)
aa=findall(f,'Type','axes'); assert(numel(aa)==numel(pp));
for ip=1:numel(pp)
    ratio=sprintf('%.1f',pp(ip)/840);
    ax=aa(arrayfun(@(a) contains(string(a.Title.String),"P/Q = "+ratio),aa)); assert(numel(ax)==1);
    for ia=1:6
        l=findall(ax,'Type','line','Tag',keys(ia)); assert(numel(l)==1);
        xy=data{ip,ia}; assert(isequal(l.XData,xy(1,:))&&isequal(l.YData,xy(2,:)));
        audit(end+1,:)={pp(ip),char(keys(ia)),0,numel(l.XData)}; %#ok<AGROW>
    end
end
end

function s=sha_file(f)
fid=fopen(f,'rb'); assert(fid>0); b=fread(fid,Inf,'*uint8'); fclose(fid);
md=java.security.MessageDigest.getInstance('SHA-256'); md.update(b);
s=lower(reshape(dec2hex(typecast(md.digest(),'uint8'),2).',1,[]));
end
