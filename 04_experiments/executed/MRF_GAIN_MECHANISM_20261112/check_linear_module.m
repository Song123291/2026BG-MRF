function check_linear_module()
% Independent dense-Gaussian and full-pilot checks of the common Turbo module.
here=fileparts(mfilename('fullpath')); addpath(fullfile(here,'src'));
N=7; M=9; Q=N*M; tau=.02; va=.07;
F=@(x)fft(ifft(x,[],1),[],2)*sqrt(N/M);
FH=@(x)ifft(fft(x,[],1),[],2)*sqrt(M/N);
U=zeros(Q,Q);
for j=1:Q
    d=zeros(N,M); d(j)=1; h=F(d); U(:,j)=h(:);
end
rng(2011,'twister'); X=double(rand(N,M)<.5); mask=find(X);
Y=(randn(N,M)+1i*randn(N,M))*.05;
prior=(randn(N,M)+1i*randn(N,M))*.01;
A=U(mask,:); y=Y(mask);
covD=inv(eye(Q)/va+A'*A/tau);
mdense=prior(:)+covD*A'*(y-A*prior(:))/tau;
hp=F(prior); hpost=hp+(va*X./(tau+va*X.^2)).*(Y-X.*hp);
post=FH(hpost); vscalar=mean(va*tau./(tau+va*X(:).^2));
dm=max(abs(post(:)-mdense)); dv=abs(vscalar-real(trace(covD))/Q);
assert(dm<1e-12 && dv<1e-12);
a=struct('kind','MRF','alpha',.4,'beta',.4,'sd2',.1, ...
    'pin',[],'perm',[],'bp_steps',30);
direct=focus_denoise(FH(Y),tau,a);
o=focus_turbo(Y,ones(N,M),tau,a);
df=max(abs(direct(:)-o.hat(:)));
assert(df<1e-10 && ~o.failed);
res=fullfile(here,'equivalence'); if ~exist(res,'dir'), mkdir(res); end
T=table(dm,dv,df,'VariableNames',{'dense_mean_max_error','dense_tracevar_error','fullpilot_vs_denoiser'});
writetable(T,fullfile(res,'linear_module_check.csv')); disp(T);
end
