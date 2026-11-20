function verify_eva_validation()
root=fileparts(mfilename('fullpath')); cd(root); addpath(root);
maxNumCompThreads(1);
addpath(fullfile(root,'attached_patch','eva_pq_matlab_patch','eva_pq_new'));
D=load(fullfile(root,'checkpoint.mat'));
P=load(fullfile(root,'protocol.mat'));
assert(all(D.done) && isequal(size(D.nmse),[100 7 7]));
assert(numel(unique(D.C.channel_seeds))==100);
assert(all(isfinite(D.estimates(:))) && all(isfinite(D.nmse(:))));
max_score_error=0;
for ic=1:100
 for is=1:7
  for ia=1:7
   eh=D.estimates(:,ic,is,ia)-D.truth(:,ic);
   independent_score=sum(real(eh).^2+imag(eh).^2)/sum(real(D.truth(:,ic)).^2+imag(D.truth(:,ic)).^2);
   max_score_error=max(max_score_error,abs(independent_score-D.nmse(ic,is,ia)));
  end
 end
end
assert(max_score_error<1e-12);
R=readtable(fullfile(root,'persample.csv'));
assert(height(R)==4900 && all(isfinite(R.NMSE)) && all(R.NMSE>=0));
assert(height(unique(R(:,{'channel_seed','pilot_snr_dB','algorithm'})))==4900);
assert(all(R.iterations<=30) && all(R.iterations>=1));
assert(P.cache_error==0 && P.recon<=P.cfg.gmd_phi_recon_tol);
G=eva_pq_geom(D.C);
ic=49; is=4; noise_seed=D.C.noise_seed_base+100*ic+is;
CASE=eva_pq_case(D.C,G,D.C.channel_seeds(ic),D.C.snrs_dB(is),noise_seed);
assert(isequal(CASE.Y,D.Y(:,ic,is)) && isequal(CASE.truth.h,D.truth(:,ic)));
assert(all(D.physical<1e-7));
row=readtable(fullfile(root,'curve.csv'));
for is=1:7
 for ia=1:7
  target=row.pilot_snr_dB==D.C.snrs_dB(is) & strcmp(row.algorithm,D.names{ia});
  assert(nnz(target)==1);
  assert(abs(row.NMSE_linear_mean_dB(target)-10*log10(mean(D.nmse(:,is,ia))))<1e-10);
 end
end
checks=struct('all_4900_estimates_finite',true,'independent_NMSE_max_abs_error',max_score_error, ...
 'cached_GMD_equals_frozen_wrapper_bitwise',P.cache_error==0, ...
 'physical_case_replay_bitwise',true,'all_4900_rows_present',true, ...
 'all_curve_values_match_persample',true,'physical_reconstruction_max',max(D.physical), ...
 'plot_aggregation','10*log10(mean(linear_NMSE))','model_residual_threshold_failures',nnz(D.model>.15), ...
 'window_energy_threshold_failures',nnz(D.window<.95));
fid=fopen(fullfile(root,'verification.json'),'w'); fprintf(fid,'%s',jsonencode(checks)); fclose(fid);
disp(checks); fprintf('VERIFY_COMPLETE\n');
end
