function run_eva_validation()
root=fileparts(mfilename('fullpath')); cd(root); restoredefaultpath; addpath(root);
maxNumCompThreads(1);
pkg=fullfile(fileparts(root),char([39033 30446 36801 31227]),'current_program_r2');
addpath(fullfile(root,'attached_patch','eva_pq_matlab_patch','eva_pq_new'));
addpath(fullfile(pkg,'config'),fullfile(pkg,'common'));
for folder={'gmd_gamp_sbl','pc_prior_uamp','hb_prior_uamp','nig_prior_uamp'}
    addpath(fullfile(pkg,'algorithms',folder{1}));
end
diary(fullfile(root,'validation.log')); cleaner=onCleanup(@()diary('off'));
C=eva_pq_config(); C.T=30; C.channel_seeds=261028501:261028600;
C.noise_seed_base=921028000;
cfg=uamp5_config_v1(); cfg.nD=numel(C.l_bins); cfg.nL=numel(C.l_bins);
% Only grid dimensions and the new-arm budget change. All other frozen
% comparison hyperparameters and attached BG/MRF parameters are unaltered.
G=eva_pq_geom(C);
names={'BG','BG+anisotropic MRF','BG+isotropic MRF', ...
       'GMD-GAMP-SBL','UAMP-PC-SBL','UAMP-HB-VBI','UAMP-NIG-SBL'};
symbols={'eva_pq_case','eva_pq_estimate','fun1_gmd_gamp_sbl_v2', ...
 'fun3_pcprior_uamp_v2','fun4_hbprior_uamp_v2','fun5_nigprior_uamp_v2', ...
 'gmd_decomp_v5361','gmd_two_module_v5361','uamp_likelihood_paper_local'};
fid=fopen(fullfile(root,'resolved_sources.txt'),'w');
for i=1:numel(symbols), fprintf(fid,'%s: %s\n',symbols{i},which(symbols{i})); end
fclose(fid);
prm=struct('Tmax',cfg.gmd_Tmax,'TA',cfg.gmd_TA,'TB',cfg.gmd_TB, ...
 'tol',cfg.gmd_tol,'damping',cfg.gmd_damping,'a',cfg.gmd_a,'b',cfg.gmd_b, ...
 'c',cfg.gmd_c,'d',cfg.gmd_d,'fixed_prior',logical(cfg.gmd_fixed_prior), ...
 'fixed_noise',logical(cfg.gmd_fixed_noise));
factorfile=fullfile(root,'gmd_factor.mat');
if isfile(factorfile)
    F=load(factorfile); gPh=F.gPh; factor_seconds=F.factor_seconds;
else
    fprintf('GMD_FACTOR_START %s\n',datestr(now,31)); t=tic;
    gPh=gmd_decomp_v5361(G.A,cfg.gmd_tol_diag,cfg.gmd_max_sweeps);
    factor_seconds=toc(t);
    save(factorfile,'gPh','factor_seconds');
end
recon=norm(G.A-gPh.G*gPh.F,'fro')/norm(G.A,'fro');
assert(recon<=cfg.gmd_phi_recon_tol);
fprintf('GMD_FACTOR_COMPLETE time=%.2fs sweeps=%d recon=%.3g\n',factor_seconds,gPh.sweeps,recon);
% Cache only the observation-independent factorization. Verify against the
% unmodified production wrapper on one exact common physical observation.
probe=eva_pq_case(C,G,C.channel_seeds(1),15,C.noise_seed_base+100+4);
direct=fun1_gmd_gamp_sbl_v2(probe.Y,G.A,probe.sigma2,cfg);
prm.alpha1_0=1/probe.sigma2;
cached=gmd_two_module_v5361(probe.Y,gPh.G,gPh.F,[],1/probe.sigma2,prm);
cache_error=norm(direct.h_hat-cached.mu_h);
assert(isequal(direct.h_hat,cached.mu_h),'EVA:CACHE_IDENTITY');
fprintf('CACHE_IDENTITY_PASS max_error=%.3g\n',cache_error);
save(fullfile(root,'protocol.mat'),'C','cfg','names','prm','cache_error','factor_seconds','recon');
fid=fopen(fullfile(root,'config.json'),'w'); fprintf(fid,'%s',jsonencode(struct('physical',C,'comparison',cfg,'names',{names}))); fclose(fid);
nc=numel(C.channel_seeds); ns=numel(C.snrs_dB); na=numel(names);
nmse=nan(nc,ns,na); runtime=nmse; iters=nmse; rel_final=nmse;
estimates=complex(nan(G.Q,nc,ns,na));
Y=complex(nan(G.P,nc,ns)); truth=complex(nan(G.Q,nc));
window=nan(nc,1); model=window; physical=window; actual_snr=nan(nc,ns);
stop_reason=cell(nc,ns,na); done=false(nc,1);
checkpoint=fullfile(root,'checkpoint.mat');
if isfile(checkpoint)
 load(checkpoint,'nmse','runtime','iters','rel_final','estimates','Y','truth','window','model','physical','actual_snr','stop_reason','done');
end
tall=tic;
for ic=1:nc
 if done(ic), continue; end
 for is=1:ns
  seed=C.noise_seed_base+100*ic+is;
  CASE=eva_pq_case(C,G,C.channel_seeds(ic),C.snrs_dB(is),seed);
  truth(:,ic)=CASE.truth.h; Y(:,ic,is)=CASE.Y;
  window(ic)=CASE.diag.window_energy; model(ic)=CASE.diag.model_resid;
  physical(ic)=CASE.diag.physical_reconstruction_error;
  actual_snr(ic,is)=CASE.diag.measured_obs_snr_dB;
  for ia=1:na
   t=tic;
   if ia<=3
    modes={'BG','AniMRF','IsoMRF'};
    out=eva_pq_estimate(CASE.Y,CASE.sigma2,G,C,modes{ia});
    h=out.h_hat; niter=out.iters; reason='fixed-budget-end';
    rel_final(ic,is,ia)=out.rel(end);
   elseif ia==4
    prm.alpha1_0=1/CASE.sigma2;
    out=gmd_two_module_v5361(CASE.Y,gPh.G,gPh.F,[],1/CASE.sigma2,prm);
    h=out.mu_h; niter=out.outer_iters; reason=out.stop_reason;
   else
    fun={'fun3_pcprior_uamp_v2','fun4_hbprior_uamp_v2','fun5_nigprior_uamp_v2'};
    out=feval(fun{ia-4},CASE.Y,G.A,CASE.sigma2,cfg);
    h=out.h_hat; niter=out.iters; reason=out.stop_reason;
   end
   runtime(ic,is,ia)=toc(t); iters(ic,is,ia)=niter;
   stop_reason{ic,is,ia}=reason;
   assert(all(isfinite(h)) && isequal(size(h),[G.Q,1]));
   estimates(:,ic,is,ia)=h;
   nmse(ic,is,ia)=norm(h-CASE.truth.h)^2/CASE.truth.h2;
  end
 end
 done(ic)=true;
 save(checkpoint,'nmse','runtime','iters','rel_final','estimates','Y','truth','window','model','physical','actual_snr','stop_reason','done','C','cfg','names','-v7');
 fprintf('CHANNEL %d/%d seed=%d window=%.2f%% model=%.2f%% elapsed=%.1fs\n',ic,nc,C.channel_seeds(ic),100*window(ic),100*model(ic),toc(tall));
end
assert(all(done) && all(isfinite(nmse(:))));
rows=cell(nc*ns*na,14); n=0;
for ic=1:nc
 for is=1:ns
  for ia=1:na
   n=n+1; rows(n,:)={C.channel_seeds(ic),C.noise_seed_base+100*ic+is,C.snrs_dB(is),names{ia}, ...
    nmse(ic,is,ia),10*log10(nmse(ic,is,ia)),runtime(ic,is,ia),iters(ic,is,ia),stop_reason{ic,is,ia}, ...
    window(ic),model(ic),physical(ic),actual_snr(ic,is),rel_final(ic,is,ia)};
  end
 end
end
results=cell2table(rows,'VariableNames',{'channel_seed','noise_seed','pilot_snr_dB','algorithm','NMSE','NMSE_dB','runtime_s','iterations','stop_reason','window_energy','model_residual','physical_recon_error','measured_snr_dB','final_relative_update'});
writetable(results,fullfile(root,'persample.csv'));
stats_eva_validation(root);
fprintf('VALIDATION_COMPLETE %d channels %d SNR %d algorithms\n',nc,ns,na);
end
