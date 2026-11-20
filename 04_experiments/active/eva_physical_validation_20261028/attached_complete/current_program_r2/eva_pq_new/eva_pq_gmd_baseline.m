function result=eva_pq_gmd_baseline(CASE)
% OPTIONAL original R2 GMD-GAMP-SBL implementation on the SAME P<Q data.
% Not included in 3-prior main loop. Run only after smoke/model checks.
% This old solver is hard-capped at 30 outer loops; compare budgets explicitly.
pkgRoot=fileparts(fileparts(mfilename('fullpath')));
addpath(fullfile(pkgRoot,'algorithms','gmd_gamp_sbl'));
addpath(fullfile(pkgRoot,'config'));
assert(exist('fun1_gmd_gamp_sbl_v2','file')==2, ...
    'EVA:GMD_DEP','Original R2 GMD-GAMP-SBL files not found.');
oldCfg=uamp5_config_v1();
result=fun1_gmd_gamp_sbl_v2(CASE.Y,CASE.A,CASE.sigma2,oldCfg);
end
