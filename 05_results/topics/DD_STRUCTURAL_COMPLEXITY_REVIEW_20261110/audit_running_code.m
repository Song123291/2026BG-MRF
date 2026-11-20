function audit_running_code()
% Read-only numerical examples of defects in the current experiment.
src='<WORKTREE>/项目迁移/experiments/NTN_DD_FIVE_ARM_20261110/src';
addpath(src);
C=ntn5_config(); sc=C.scenario(4);
[H,I]=ntn5_channel(C,sc,9001,1);
fprintf('Current S4 ci9001: nonzeros=%d, rows=%d, delay columns=%d, zenith=180 deg rays=%d/%d\n', ...
    nnz(H),nnz(any(H,2)),nnz(any(H,1)),nnz(I.zoa==180),numel(I.zoa));
rs=RandStream('mt19937ar','Seed',I.seed); off=[-C.ntn.offset C.ntn.offset];
ph=zeros(4,20); th=ph;
for j=1:4
    pa=randperm(rs,20); pz=randperm(rs,20);
    ph(j,:)=C.ntn.cl_aoa(j)+C.ntn.cASA*off(pa);
    th(j,:)=C.ntn.cl_zoa(j)+C.ntn.cZSA*off(pz);
end
th=mod(th,360); flip=th>180; th(flip)=360-th(flip);
nu=(sc.speed_kmh/3.6)/C.lambda*sind(th).*cosd(ph-C.heading_deg);
kb=round(nu/C.grid(1).dnu); lb=repmat(I.cluster_delay_bin,1,20);
cells=unique([kb(:) lb(:)],'rows');
fprintf('Receive-angle-only, folded zenith, horizontal velocity: occupied cells=%d, rows=%d\n', ...
    size(cells,1),numel(unique(kb(:))));

Cs=C; G=Cs.grid(1); G.N=8; G.M=8; G.kmin=-1; G.kmax=1; G.lmin=0; G.lmax=3; G.Q=12; G.P=7;
Cs.grid(1)=G;
W=reshape(1:12,3,4)+1i*reshape(13:24,3,4);
Hs=zeros(8,8); Hs(4:6,1:4)=W;
Mcache=struct('A',eye(7,12));
o=ntn5_obs_from_matrix(Cs,sc,9001,1,Hs,Mcache,15);
h_expected=reshape(W.',[],1);
fprintf('Noise array size: %dx%d, observation length %d\n',size(o.meta.noise),numel(o.obs.ybar));
res=o.obs.ybar-o.obs.A*o.meta.h;
fprintf('Spread of noise across observation entries: %.17g (a single shared sample)\n',max(abs(res-res(1))));
fprintf('Registered delay-fast vector vs returned vector maximum difference: %.17g\n', ...
    max(abs(h_expected-o.meta.h)));

Q=12; P=7; F=exp(-2i*pi*(0:Q-1)'*(0:Q-1)/Q)/sqrt(Q); A=sqrt(Q/P)*F(1:P,:);
fprintf('Normalized DFT example: maximum column energy error from 1 = %.3g\n', ...
    max(abs(sum(abs(A).^2,1)-1)));
fprintf('Same example: row Gram error from (Q/P)*I = %.3g\n', ...
    norm(A*A'-(Q/P)*eye(P),'fro'));
fprintf('No running process, source file, or saved experiment result was changed.\n');
end
