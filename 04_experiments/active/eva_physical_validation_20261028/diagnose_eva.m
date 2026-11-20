function diagnose_eva()
root=fileparts(mfilename('fullpath')); cd(root); restoredefaultpath; addpath(root);
addpath(fullfile(root,'attached_patch','eva_pq_matlab_patch','eva_pq_new'));
maxNumCompThreads(1);
outdir=fullfile(root,'diagnosis'); if ~isfolder(outdir), mkdir(outdir); end
diary(fullfile(outdir,'diagnosis.log')); cleaner=onCleanup(@()diary('off'));
D=load(fullfile(root,'checkpoint.mat')); C=D.C; G=eva_pq_geom(C);
% Diagnostic changes only: same seeds/priors, no production result overwrite.
variants=[30 .25;60 .25;300 .25;300 0;300 .75;300 .95];
ics=1:10; iss=[1 4 7]; modes={'BG','AniMRF'}; models={'physical','matched'};
rows=cell(numel(ics)*numel(iss)*2*2*size(variants,1),12); rr=0;
for ic=ics
 for is=iss
  sigma2=10^(-C.snrs_dB(is)/10); seed=C.noise_seed_base+100*ic+is;
  rs=RandStream('mt19937ar','Seed',seed); ntime=numel(G.tx);
  w=sqrt(sigma2/2)*(randn(rs,ntime,1)+1i*randn(rs,ntime,1));
  W=eva_pq_otfs_rx(w,C); noise=W(G.obsIndex);
  h=D.truth(:,ic); ym=G.A*h+noise; yp=D.Y(:,ic,is);
  clean=yp-noise; e=clean-G.A*h;
  for model=1:2
   if model==1, y=yp; else, y=ym; end
   for mode=1:2
    for iv=1:size(variants,1)
     CC=C; CC.T=variants(iv,1); CC.posterior_damping=variants(iv,2);
     est=eva_pq_estimate(y,sigma2,G,CC,modes{mode});
     nmse=norm(est.h_hat-h)^2/norm(h)^2;
     rr=rr+1;
     rows(rr,:)={ic,C.snrs_dB(is),models{model},modes{mode},CC.T,CC.posterior_damping, ...
       nmse,10*log10(nmse),est.rel(end),mean(est.rel(max(1,end-19):end)), ...
       norm(e)^2/numel(e)/sigma2,norm(y-G.A*est.h_hat)/norm(y)};
    end
   end
  end
 end
 fprintf('DIAG %d/%d\n',ic,numel(ics));
end
T=cell2table(rows,'VariableNames',{'channel_index','snr_dB','model','algorithm','T','damping','NMSE','NMSE_dB','final_rel','tail_mean_rel','mismatch_to_noise_power','fit_residual'});
writetable(T,fullfile(outdir,'persample.csv'));
summary=cell(3*2*2*size(variants,1),9); rr=0;
for is=iss
 for model=1:2
  for mode=1:2
   for iv=1:size(variants,1)
    sel=T.snr_dB==C.snrs_dB(is) & strcmp(T.model,models{model}) & strcmp(T.algorithm,modes{mode}) & T.T==variants(iv,1) & T.damping==variants(iv,2);
    rr=rr+1;
    summary(rr,:)={C.snrs_dB(is),models{model},modes{mode},variants(iv,1),variants(iv,2),10*log10(mean(T.NMSE(sel))),mean(T.final_rel(sel)),max(T.final_rel(sel)),mean(T.mismatch_to_noise_power(sel))};
   end
  end
 end
end
S=cell2table(summary,'VariableNames',{'snr_dB','model','algorithm','T','damping','mean_NMSE_dB','mean_final_rel','max_final_rel','mismatch_to_noise_power'});
writetable(S,fullfile(outdir,'summary.csv'));
% Preserve full trajectories for a predetermined channel at 30 dB.
is=7; ic=1; sigma2=10^(-C.snrs_dB(is)/10);
seed=C.noise_seed_base+100*ic+is; rs=RandStream('mt19937ar','Seed',seed);
w=sqrt(sigma2/2)*(randn(rs,numel(G.tx),1)+1i*randn(rs,numel(G.tx),1));
W=eva_pq_otfs_rx(w,C); h=D.truth(:,ic); yp=D.Y(:,ic,is); ym=G.A*h+W(G.obsIndex);
H=struct();
for model=1:2
 if model==1, y=yp; else, y=ym; end
 for mode=1:2
  for iv=[3 4 5 6]
   CC=C; CC.T=300; CC.posterior_damping=variants(iv,2);
   est=eva_pq_estimate(y,sigma2,G,CC,modes{mode});
   H.(sprintf('%s_%s_d%02d',models{model},modes{mode},round(100*CC.posterior_damping)))=est;
  end
 end
end
save(fullfile(outdir,'diagnosis.mat'),'S','H','variants','ics','iss','C');
fprintf('DIAGNOSIS_COMPLETE\n');
end
