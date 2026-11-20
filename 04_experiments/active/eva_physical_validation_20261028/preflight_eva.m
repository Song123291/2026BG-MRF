function preflight_eva()
root=fileparts(mfilename('fullpath'));
cd(root); restoredefaultpath; addpath(root);
pkg=fullfile(fileparts(root),char([39033 30446 36801 31227]),'current_program_r2');
addpath(fullfile(root,'attached_patch','eva_pq_matlab_patch','eva_pq_new'));
addpath(fullfile(pkg,'config'),fullfile(pkg,'common'));
for folder={'gmd_gamp_sbl','pc_prior_uamp','hb_prior_uamp','nig_prior_uamp'}
    addpath(fullfile(pkg,'algorithms',folder{1}));
end
diary(fullfile(root,'preflight.log')); cleanup=onCleanup(@()diary('off'));
fprintf('MATLAB %s\n',version); disp(ver('comm'));
report=eva_pq_smoke();
C=eva_pq_config(); C.T=30; G=eva_pq_geom(C);
CASE=eva_pq_case(C,G,261028501,15,921028001);
cfg=uamp5_config_v1(); cfg.nD=numel(C.l_bins); cfg.nL=numel(C.l_bins);
names={'fun1_gmd_gamp_sbl_v2','fun3_pcprior_uamp_v2','fun4_hbprior_uamp_v2','fun5_nigprior_uamp_v2'};
probe=struct();
for j=1:numel(names)
    fprintf('PROBE_START %s %s\n',names{j},datestr(now,31)); drawnow;
    t=tic; out=feval(names{j},CASE.Y,G.A,CASE.sigma2,cfg);
    probe(j).name=names{j}; probe(j).seconds=toc(t);
    probe(j).nmse=norm(out.h_hat-CASE.truth.h)^2/CASE.truth.h2;
    probe(j).iters=out.iters; probe(j).stop_reason=out.stop_reason;
    fprintf('PROBE_END %s time=%.3fs NMSE=%.4fdB iters=%d\n',names{j},probe(j).seconds,10*log10(probe(j).nmse),out.iters);
end
save(fullfile(root,'preflight.mat'),'report','probe','C','cfg');
fprintf('PREFLIGHT_COMPLETE\n');
end
