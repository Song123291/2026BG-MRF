function preview_rich_dd()
% A declared ray-derived research stress model, NOT a standard NTN profile.
out=fileparts(mfilename('fullpath'));
N=128; M=256; df=15000; dtau=1/(M*df); dnu=df/N;
k=-20:20; l=0:39; Q=numel(k)*numel(l);
seed=202611101; nr=64; ds=1e-6; fc=2e9; speed=1200/3.6;
rs=RandStream('mt19937ar','Seed',seed);
base_delay=[0 .2099 .2219 .2329 .2176 .6366 .6448 .6560 .6584 ...
    .7935 .8213 .9336 1.2285 1.3083 2.1704 2.7105 4.2589 ...
    4.6003 5.4902 5.6077 6.3065 6.6374 7.0427 8.6523].';
pdb=[-4.4 -1.2 -3.5 -5.2 -2.5 0 -2.2 -3.9 -7.4 -7.1 -10.7 ...
    -11.1 -5.1 -6.8 -8.7 -13.2 -13.9 -13.9 -15.8 -17.1 ...
    -16 -15.7 -21.6 -22.8].';
p=10.^(pdb/10); p=p/sum(p); nc=numel(p);
base_delay=base_delay/sqrt(sum(p.*(base_delay-sum(p.*base_delay)).^2))*ds;
ray_power=repmat(p/nr,1,nr);
% Truncated exponential excess delay, inverse CDF; declared research choice.
mean_excess=300e-9; max_excess=900e-9;
u=rand(rs,nc,nr);
extra=-mean_excess*log(1-u*(1-exp(-max_excess/mean_excess)));
tau=base_delay+extra;
mean_tau=sum(ray_power(:).*tau(:));
raw_ds=sqrt(sum(ray_power(:).*(tau(:)-mean_tau).^2));
tau=tau/raw_ds*ds;
% Cluster centres are not copied from a different standard CDL table.
centres=-180+360*rand(rs,nc,1);
uu=rand(rs,nc,nr)-.5;
az_offset=-(15/sqrt(2))*sign(uu).*log(1-2*abs(uu));
vv=rand(rs,nc,nr)-.5;
ze_offset=-(7/sqrt(2))*sign(vv).*log(1-2*abs(vv));
aoa=centres+az_offset;
zoa=mod(90+ze_offset,360); above=zoa>180; zoa(above)=360-zoa(above);
nu=speed*fc/299792458*sind(zoa).*cosd(aoa); % horizontal velocity, heading 0
a=sqrt(ray_power).*exp(2i*pi*rand(rs,nc,nr));
kb=round(nu/dnu); lb=round(tau/dtau);
assert(all(kb(:)>=k(1) & kb(:)<=k(end)) && all(lb(:)>=l(1) & lb(:)<=l(end)), ...
    'Preview window too small: do not clip or discard rays');
ind=sub2ind([N M],kb(:)+N/2+1,lb(:)+1);
H=reshape(accumarray(ind,real(a(:)),[N*M 1],@sum,0) ...
    +1i*accumarray(ind,imag(a(:)),[N*M 1],@sum,0),N,M);
Hraw=H; H=H/norm(H(:));
W=H(k+N/2+1,l+1);
h=reshape(W.',[],1);
perm=randperm(rs,Q); h_shuffled=h(perm);
W_shuffled=reshape(h_shuffled,numel(l),numel(k)).';
assert(isequal(sort(abs(h).^2),sort(abs(h_shuffled).^2)));
assert(nnz(h)==nnz(h_shuffled));
T=table();
names={'ray_clustered','position_shuffled'}; windows={W,W_shuffled};
for j=1:2
    B=windows{j}; mask=abs(B)>0; pow=abs(B(:)).^2; sorted=sort(pow,'descend');
    row=table(string(names{j}),nnz(mask),nnz(mask)/Q, ...
        nnz(any(mask,1)),nnz(any(mask,2)),find(cumsum(sorted)>=.9,1), ...
        find(cumsum(sorted)>=.99,1),1/sum(pow.^2), ...
        nnz(mask(:,1:end-1)&mask(:,2:end))/max(nnz(mask(:,1:end-1)),1), ...
        nnz(mask(1:end-1,:)&mask(2:end,:))/max(nnz(mask(1:end-1,:)),1), ...
        'VariableNames',{'model','K','density','occupied_delay_cols','occupied_doppler_rows', ...
        'K90','K99','effective_K_IPR','P_active_next_delay','P_active_next_doppler'});
    T=[T;row]; %#ok<AGROW>
end
writetable(T,fullfile(out,'structure_metrics.csv'));
save(fullfile(out,'preview_truth.mat'),'H','Hraw','W','W_shuffled','h','h_shuffled', ...
    'perm','tau','nu','a','kb','lb','ray_power','seed','N','M','df','dtau','dnu', ...
    'k','l','Q','nr','ds','mean_excess','max_excess');
f=figure('Visible','off','Color','w','Position',[40 40 1280 660]);
tl=tiledlayout(f,1,2,'TileSpacing','compact','Padding','compact');
pref=max(abs(h).^2);
for j=1:2
    ax=nexttile(tl); B=windows{j}; D=10*log10(abs(B).^2/pref); D=max(D,-60);
    imagesc(ax,l,k,D); axis(ax,'xy'); axis(ax,'image'); clim(ax,[-60 0]);
    colormap(ax,parula(256));
    title(ax,strrep(names{j},'_',' '),'FontWeight','normal');
    xlabel(ax,'Delay bin l'); ylabel(ax,'Doppler bin k');
    set(ax,'FontName','Arial','FontSize',12,'TickDir','out');
    cb=colorbar(ax); cb.Label.String='Relative power (dB)';
end
title(tl,sprintf('Research stress model: 24 clusters x 64 rays | K=%d / Q=%d',nnz(h),Q), ...
    'FontName','Arial','FontSize',17);
subtitle(tl,'Recovery window 41 x 40; same coefficients and energy; synthetic extension, not standard NTN');
savefig(f,fullfile(out,'clustered_vs_shuffled.fig'));
exportgraphics(f,fullfile(out,'clustered_vs_shuffled.png'),'Resolution',180);
close(f);
disp(T);
fprintf('Preview only: no estimator fitting; no changes to the running NTN experiment.\n');
end
