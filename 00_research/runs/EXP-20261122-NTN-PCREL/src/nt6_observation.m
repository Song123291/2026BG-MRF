function [y, tau, info] = nt6_observation(A, h, P, Q, snr_dB, seed, rng_algorithm)
%NT6_OBSERVATION -- THE OBSERVATION AND THE KNOWN NOISE VARIANCE.
%
% THE PROTOCOL IS THE ONE OF THE SOURCE ROUND (es_generate), VERBATIM:
%
%   mu             = A*h                                   (P x 1)
%   signal_energy = real(mu'*mu)
%   tau            = signal_energy/P * 10^(-SNR_eq_dB/10)  (KNOWN variance)
%   epsilon_P      = sqrt(P/Q)*(A*z_Q),  z_Q ~ CN(0,I_Q)
%   y              = mu + sqrt(tau)*epsilon_P
%
% AND SNR_eq = 10*log10(norm(A*h)^2/(P*tau)) = SNR_eq_dB EXACTLY.
%
% NOTE (REGISTERED, CARD RISK R6): tau IS DERIVED FROM THE TRUE h's ENERGY,
% SO THE RECEIVER IS ASSUMED TO KNOW THE SIGNAL ENERGY EXACTLY. THIS IS
% INHERITED FROM THE SOURCE ROUND AND IS DECLARED, NOT FIXED.
%
% z_Q IS DRAWN ONCE PER (CASE, SNR) OUTSIDE THE MATRIX / P / ARM LOOPS, SO
% THE NOISE IS DELIBERATELY CORRELATED ACROSS THE MATRICES AND THE P
% VALUES OF THE SAME CASE.
assert(size(A,1)==P,'NT6:OBS','the operator has %d rows, expected %d',size(A,1),P);
assert(size(A,2)==Q,'NT6:OBS','the operator has %d columns, expected %d',size(A,2),Q);
h = h(:);
assert(numel(h)==Q,'NT6:OBS','the truth has %d entries, expected %d',numel(h),Q);
mu = A*h;
signal_energy = real(mu'*mu);
tau = signal_energy/P*10^(-snr_dB/10);
rs = RandStream(rng_algorithm,'Seed',seed);
z_Q = (randn(rs,Q,1)+1i*randn(rs,Q,1))/sqrt(2);
epsilon_P = sqrt(P/Q)*(A*z_Q);
w = sqrt(tau)*epsilon_P;
y = mu + w;
info.signal_energy = signal_energy;
info.expected_noise_energy = P*tau;
info.realized_noise_energy = real(w'*w);
info.reconstructed_SNR_dB = 10*log10(signal_energy/(P*tau));
info.realized_SNR_dB = 10*log10(signal_energy/real(w'*w));
info.tau_expected = tau;
info.seed = seed;
end
