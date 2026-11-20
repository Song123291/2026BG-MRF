function make_integer_heatmaps()
% Review figures only: no estimator calls and no changes to existing models.
% Left: finite-ray NTN-CDL-B-derived scalar integer-grid approximation.
% Right: the same model plus 1% mean-power diffuse scattering (research choice).
out=fileparts(mfilename('fullpath'));
C=struct('M',256,'N',256,'df',15000,'fc',2e9,'c',299792458, ...
    'DS',10^(-7.34+.51*1.2815515655446004),'diffuse_fraction',.01, ...
    'seed',20261110,'heading_deg',35,'epsilon_hz',0);
C.dtau=1/(C.M*C.df); C.dnu=C.df/C.N;
d=[0 .7249 .7410 5.7392]; pd=[0 -1.973 -4.332 -11.914];
pc=10.^(pd/10); pc=pc/sum(pc);
mu=sum(pc.*d); d=d/sqrt(sum(pc.*(d-mu).^2));
tau=d*C.DS; ell=round(tau/C.dtau);
aoa=[-174.6 144.9 -119.8 -88.8]; zoa=[42.2 63.4 89.7 174.1];
b=[.0447 .1413 .2492 .3715 .5129 .6797 .8844 1.1481 1.5195 2.1551];
offset=reshape([b;-b],1,[]);
rs=RandStream('mt19937ar','Seed',C.seed);
phi=zeros(4,20); theta=phi; coeff=complex(phi);
for j=1:4
    phi(j,:)=aoa(j)+15*offset(randperm(rs,20));
    theta(j,:)=zoa(j)+7*offset(randperm(rs,20));
    theta(j,:)=mod(theta(j,:),360);
    flip=theta(j,:)>180;
    theta(j,flip)=360-theta(j,flip); phi(j,flip)=phi(j,flip)+180;
    phi(j,:)=mod(phi(j,:)+180,360)-180;
    coeff(j,:)=sqrt(pc(j)/20)*exp(2j*pi*rand(rs,1,20));
end
k=(-C.N/2:C.N/2-1).'; l=0:C.M-1;
delay_power=accumarray(ell(:)+1,pc(:),[C.M 1]).';
speeds=[500 1200]; records=cell(2,1); stats=zeros(2,9);
set(groot,'defaultAxesFontName','Arial','defaultTextFontName','Arial');
for si=1:numel(speeds)
    speed=speeds(si); fd=(speed/3.6)*C.fc/C.c;
    nu=fd*sind(theta).*cosd(phi-C.heading_deg);
    kp=round(nu/C.dnu);
    Hmain=complex(zeros(C.N,C.M));
    for j=1:4
        for m=1:20
            row=kp(j,m)+C.N/2+1;
            Hmain(row,ell(j)+1)=Hmain(row,ell(j)+1)+coeff(j,m);
        end
    end
    % Integrate an isotropic diffuse Doppler PSD over integer-bin cells.
    % This is an explicit added scattering component, not a plotting floor.
    lo=max(-1,min(1,(k-.5)*C.dnu/fd));
    hi=max(-1,min(1,(k+.5)*C.dnu/fd));
    wk=(asin(hi)-asin(lo))/pi;
    diffuse_variance=wk*delay_power;
    rsd=RandStream('mt19937ar','Seed',C.seed+100+si);
    Hdiff=sqrt(diffuse_variance/2).*(randn(rsd,C.N,C.M)+1j*randn(rsd,C.N,C.M));
    Hmixed=sqrt(1-C.diffuse_fraction)*Hmain+sqrt(C.diffuse_fraction)*Hdiff;
    inband=wk>0;
    occupied_main=sum(abs(Hmain).^2,2)>0;
    occupied_mix=sum(abs(Hmixed).^2,2)>0;
    assert(all(occupied_mix(inband)),'Diffuse model has an empty in-band row');
    assert(all(kp(:)==fix(kp(:))));
    assert(abs(sum(wk)-1)<1e-12 && abs(sum(delay_power)-1)<1e-12);
    assert(nnz(Hmain(~inband,:))==0 && nnz(Hmixed(~inband,:))==0);
    actual_diffuse_ratio=C.diffuse_fraction*sum(abs(Hdiff(:)).^2) / ...
        ((1-C.diffuse_fraction)*sum(abs(Hmain(:)).^2));
    stats(si,:)=[speed fd nnz(inband) nnz(inband & ~occupied_main) ...
        nnz(inband & ~occupied_mix) nnz(Hmain) nnz(Hmixed) ...
        actual_diffuse_ratio min(sum(abs(Hmixed(inband,:)).^2,2))];
    R=struct('speed_kmh',speed,'fd_hz',fd,'H_finite',Hmain,'H_diffuse',Hdiff, ...
        'H_extended',Hmixed,'nu_continuous_hz',nu,'integer_k',kp, ...
        'k',k,'l',l,'ray_coeff',coeff,'aoa_deg',phi,'zoa_deg',theta, ...
        'delay_s',tau,'integer_delay_l',ell,'cluster_power',pc, ...
        'inband',inband,'config',C,'display_floor_db',-50);
    records{si}=R;
    ref=max([abs(Hmain(:)).^2;abs(Hmixed(:)).^2]);
    fig=figure('Visible','off','Color','w','Units','pixels','Position',[50 50 1680 790]);
    tl=tiledlayout(fig,1,2,'TileSpacing','compact','Padding','compact');
    ax1=nexttile(tl); panel(ax1,Hmain,ref,C,k,ell,speed,fd);
    title(ax1,{'(a) Finite-ray integer model','80 rays; gaps retained'}, ...
        'FontWeight','normal','FontSize',17);
    ax2=nexttile(tl); panel(ax2,Hmixed,ref,C,k,ell,speed,fd);
    title(ax2,{'(b) Integer model with weak diffuse scattering', ...
        '99% ray power + 1% diffuse power (ensemble mean)'}, ...
        'FontWeight','normal','FontSize',17);
    cb=colorbar(ax2); cb.Layout.Tile='east'; cb.Label.String='Relative power (dB)';
    cb.FontSize=14; cb.Ticks=-50:10:0;
    title(tl,sprintf('NTN-CDL-B-derived channel | %d km/h | Target DS = %.1f ns',speed,C.DS*1e9), ...
        'FontSize',22,'FontWeight','bold');
    subtitle(tl,sprintf('Integer Doppler: %.2f Hz/bin  |  Integer delay: %.2f ns/bin  |  Common satellite Doppler compensated', ...
        C.dnu,C.dtau*1e9),'FontSize',14);
    base=fullfile(out,sprintf('comparison_%dkmh',speed));
    exportgraphics(fig,[base '.png'],'Resolution',220);
    exportgraphics(fig,[base '.pdf'],'ContentType','vector'); savefig(fig,[base '.fig']); close(fig);
    fig=figure('Visible','off','Color','w','Position',[50 50 1180 810]);
    ax=axes(fig,'Position',[.11 .23 .72 .59]);
    panel(ax,Hmixed,max(abs(Hmixed(:)).^2),C,k,ell,speed,fd);
    title(ax,{sprintf('Integer-Doppler channel with weak diffuse scattering'), ...
        sprintf('%d km/h  |  Target DS = %.1f ns  |  Diffuse mean power = 1%%',speed,C.DS*1e9)}, ...
        'FontSize',19,'FontWeight','normal');
    cb=colorbar(ax); cb.Label.String='Relative power (dB)'; cb.FontSize=14; cb.Ticks=-50:10:0;
    annotation(fig,'textbox',[.11 .035 .8 .07],'String', ...
        {'NTN-CDL-B-derived SISO integer-grid research model; added diffuse scattering.', ...
         'Exact zeros are light grey; nonzero power below -50 dB is clipped only for display.'}, ...
        'EdgeColor','none','FontSize',11,'Color',[.3 .34 .4],'FitBoxToText','off');
    base=fullfile(out,sprintf('report_%dkmh',speed));
    exportgraphics(fig,[base '.png'],'Resolution',300);
    exportgraphics(fig,[base '.pdf'],'ContentType','vector'); savefig(fig,[base '.fig']); close(fig);
end
save(fullfile(out,'channel_data.mat'),'records','C','stats','-v7');
T=array2table(stats,'VariableNames',{'speed_kmh','max_ue_doppler_hz','inband_rows', ...
    'empty_rows_finite','empty_rows_extended','nonzeros_finite','nonzeros_extended', ...
    'realized_diffuse_to_ray_power_ratio','minimum_inband_row_power'});
writetable(T,fullfile(out,'validation.csv')); disp(T);
Ptable=table((1:4).',tau(:)*1e9,ell(:),ell(:)*C.dtau*1e9,pc(:), ...
    'VariableNames',{'cluster','physical_delay_ns','integer_delay_bin','quantized_delay_ns','power'});
writetable(Ptable,fullfile(out,'parameters.csv'));
disp('INTEGER_HEATMAP_REVIEW_OK: no fractional Doppler, no interpolation, no estimator calls.');
end

function panel(ax,H,ref,C,k,ell,speed,fd)
view_k=ceil(fd/C.dnu)+2;
rows=abs(k)<=view_k; cols=1:(max(ell)+2);
P=abs(H(rows,cols)).^2; D=-50*ones(size(P));
nz=P>0; D(nz)=max(-50,10*log10(P(nz)/ref));
im=imagesc(ax,(cols-1)*C.dtau*1e6,k(rows)*C.dnu/1000,D);
im.AlphaData=double(nz); im.Interpolation='nearest';
set(ax,'YDir','normal','Color',[.94 .95 .97],'FontSize',15,'TickDir','out', ...
    'Box','on','LineWidth',1,'Layer','top','XColor',[.18 .21 .26],'YColor',[.18 .21 .26]);
colormap(ax,parula(256)); clim(ax,[-50 0]);
xlim(ax,[-.5 max(ell)+1.5]*C.dtau*1e6);
ylim(ax,[-view_k-.5 view_k+.5]*C.dnu/1000);
xlabel(ax,'Delay (\mus)','FontSize',17,'Interpreter','tex');
ylabel(ax,'Doppler shift (kHz)','FontSize',17);
xticks(ax,0:.5:2); yticks(ax,-2.5:.5:2.5);
hold(ax,'on'); yline(ax,fd/1000,'--','Color',[.35 .35 .35],'LineWidth',1);
yline(ax,-fd/1000,'--','Color',[.35 .35 .35],'LineWidth',1);
end
