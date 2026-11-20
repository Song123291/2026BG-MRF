function results = eva_pq_run(C)
% Running entry: results = eva_pq_run();  Requires Communications Toolbox.
if nargin<1, C=eva_pq_config(); end
assert(exist('comm.RayleighChannel','class')==8, ...
    'EVA:TOOLBOX','MATLAB Communications Toolbox is required.');
fprintf('=== Physical EVA / P<Q experiment ===\n');
G=eva_pq_geom(C);
fprintf('N=%d M=%d CP=%d, fd=%.3f Hz; P=%d Q=%d, cond(Phi)=%.3g\n', ...
   C.N,C.M,C.cp,C.fd,G.P,G.Q,G.condition);
fprintf('Known pilot cells=%d; outside frame is zero (pilot-only experiment).\n',G.n_pilot);
modeNames={'BG','IsoMRF','AniMRF'};
rows=cell(numel(C.channel_seeds)*numel(C.snrs_dB)*3,13);
r=0;
for ic=1:numel(C.channel_seeds)
    channelSeed=C.channel_seeds(ic);
    for is=1:numel(C.snrs_dB)
        snr_dB=C.snrs_dB(is);
        noiseSeed=C.noise_seed_base+1000*ic+is;
        CASE=eva_pq_case(C,G,channelSeed,snr_dB,noiseSeed);
        if CASE.diag.window_energy<C.min_window_energy
            warning('EVA:WINDOW', 'Only %.2f%% of DD energy within Q window', ...
                100*CASE.diag.window_energy);
        end
        if CASE.diag.model_resid>C.max_model_resid
            warning('EVA:MODEL', 'Noiseless relative model error %.2f%%', ...
                100*CASE.diag.model_resid);
        end
        for im=1:numel(modeNames)
            t0=tic;
            est=eva_pq_estimate(CASE.Y,CASE.sigma2,G,C,modeNames{im});
            runtime=toc(t0);
            nmse=norm(est.h_hat-CASE.truth.h)^2/max(CASE.truth.h2,eps);
            assert(isfinite(nmse) && nmse >= 0, ...
                'EVA:NONFINITE_NMSE','Estimator returned invalid NMSE');
            r=r+1;
            rows(r,:)={channelSeed,snr_dB,modeNames{im},G.P,G.Q,nmse, ...
                10*log10(nmse),runtime,CASE.diag.window_energy, ...
                CASE.diag.model_resid,CASE.diag.physical_reconstruction_error, ...
                est.posterior_mean_sparsity,CASE.diag.measured_obs_snr_dB};
            fprintf('seed=%d SNR=%4.1f %-7s NMSE=%7.2f dB window=%6.2f%% model=%6.2f%%\n', ...
                channelSeed,snr_dB,modeNames{im},10*log10(nmse), ...
                100*CASE.diag.window_energy,100*CASE.diag.model_resid);
        end
    end
end
results=cell2table(rows,'VariableNames', ...
    {'seed','obs_snr_dB','algorithm','P','Q','NMSE','NMSE_dB', ...
    'runtime_s','window_energy','model_resid','physical_recon_resid', ...
    'mean_rho','measured_obs_snr_dB'});
results.Properties.UserData=struct('config',C,'matrix_cond',G.condition);
outfile=fullfile(fileparts(mfilename('fullpath')),'eva_pq_results.csv');
writetable(results,outfile);
fprintf('Saved: %s\n',outfile);
end
