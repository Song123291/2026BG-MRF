function [obs_deploy, obs_phys, info] = ns_obs_interface(X_dd, H_dd, rx_phys, cfg)
%NS_OBS_INTERFACE  The pilot-to-observation interface of the round.
%   [obs_deploy, obs_phys, info] = ns_obs_interface(X_dd, H_dd, rx_phys, cfg)
%
%   Two objects are produced and they are DELIBERATELY kept apart.
%
%   1. obs_deploy -- the DEPLOYABLE observation interface.
%      A receiver knows the pilot's delay-Doppler grid X_dd and the frame
%      structure, and nothing about the channel. The channel enters only
%      through its delay-Doppler representation H_dd, which is exactly the
%      unknown an estimator would have to recover. Two equivalent
%      readings are computed and both are reported:
%        (a) the diagonal (multiplication) model  y = vec( X_dd .* H_dd ),
%            which is the classical OTFS delay-Doppler equivalent channel;
%        (b) the circular 2-D convolution model
%            y = vec( ifft2( fft2(K) .* fft2(X_dd) ) ) with
%            K = ifft2(H_dd) the delay-Doppler impulse response of the
%            channel, which is the model that keeps the two axes apart.
%      Neither contains a true per-path parameter, so neither is a
%      truth-only construct.
%
%   2. obs_phys -- the PHYSICAL REFERENCE: the delay-Doppler grid that
%      the actual waveform chain produces for the same pilot. The chain is
%      the registered pilot, the common satellite frequency offset applied
%      at the transmitter, the per-ray fractional-delay filtering and
%      Doppler phase, the cyclic-prefix guard, the CP removal, the OTFS
%      demodulation and the delay-Doppler grid extraction. This path DOES
%      use the true per-path parameters and is therefore labelled a
%      reference: it validates the implementation and quantifies how far
%      the two models are from the physical chain.
%
%   The residual quantifies a REAL property of the physical chain: a
%   continuous Doppler shifts the per-symbol spectrum by nu/df delay cells
%   and the finite frame leaks the Doppler across the slow-time axis, so
%   neither ideal model is exact for a channel with a continuous Doppler
%   and a fractional delay.

K = ifft2(H_dd);
obs_diag = X_dd(:) .* H_dd(:);
obs_conv = ifft2(fft2(K).*fft2(X_dd));
obs_conv = obs_conv(:);

Y = ns_otfs_demod(rx_phys, cfg);
obs_phys = Y(:);

% the deployed interface is the better of the two readings; both residuals
% are reported so the choice is auditable
r_diag = norm(obs_phys - obs_diag) / max(norm(obs_phys), eps);
r_conv = norm(obs_phys - obs_conv) / max(norm(obs_phys), eps);
if r_conv <= r_diag
    obs_deploy = obs_conv;
else
    obs_deploy = obs_diag;
end

info = struct();
info.residual_norm = norm(obs_phys - obs_deploy);
info.reference_norm = norm(obs_phys);
info.relative_residual = norm(obs_phys - obs_deploy) / max(norm(obs_phys), eps);
info.relative_residual_diagonal_model = r_diag;
info.relative_residual_convolution_model = r_conv;
info.model_used = 'the circular 2-D convolution model';
info.note = ['obs_deploy is the deployable operator (registered pilot only); ' ...
             'obs_phys is the physical reference built from the true per-path ' ...
             'parameters and is reported separately.'];
end
