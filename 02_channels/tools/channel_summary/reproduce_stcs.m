% Replot the existing eight-path research implementation; no estimator calls.
here=fileparts(mfilename('fullpath')); root=fileparts(here);
addpath(fullfile(root,'STCS2D_REPRO_20261111','matlab'));
N=42; M=128; T=1e-3; df=15e3; fd=300; seed=20262112;
opt=struct('model','ongrid');
H=etu_dd_channel(N,M,T,df,fd,seed,opt);
save(fullfile(here,'stcs_reproduced.mat'),'H','N','M','T','df','fd','seed','opt','-v7');
fprintf('SUMMARY_STCS_ONLY: %dx%d, nnz=%d, energy=%.15g\n',N,M,nnz(H),sum(abs(H(:)).^2));
