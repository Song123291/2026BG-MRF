function eva_pq_plot(C,channelSeed)
% Visualize one physical EVA instance; not an estimator result.
if nargin<1, C=eva_pq_config(); end
if nargin<2, channelSeed=C.channel_seeds(1); end
G=eva_pq_geom(C);
Z=eva_pq_case(C,G,channelSeed,20,C.noise_seed_base);
H=reshape(Z.truth.h,numel(C.l_bins),numel(C.k_bins)).';
figure('Name','Physical EVA true DD response');
subplot(1,2,1);
imagesc(C.l_bins,C.k_bins,abs(H)); axis xy; colorbar;
xlabel('Delay bin l'); ylabel('Signed Doppler bin k');
title('True |h_{DD}| in candidate window');
subplot(1,2,2);
S=abs(H)>0.01*max(abs(H(:)));
imagesc(C.l_bins,C.k_bins,S); axis xy; colorbar;
xlabel('Delay bin l'); ylabel('Signed Doppler bin k');
title('Effective support >1% of max amplitude');
% Don't interpret this thresholded numerical support as 9 physical paths.
fprintf('Seed %d: window energy %.4f, model resid %.4f, sparse fraction %.4f\n', ...
    channelSeed,Z.diag.window_energy,Z.diag.model_resid,mean(S(:)));
end
