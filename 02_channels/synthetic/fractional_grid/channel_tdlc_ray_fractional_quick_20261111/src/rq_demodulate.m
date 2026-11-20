function Y=rq_demodulate(r,N,M)
% RQ_DEMODULATE -- time-domain serial frame -> unitary DD grid.
%
% COPIED VERBATIM from the previously verified round
%   .../channel_tdlc_fractional_heatmap_20261111/src/hm_demodulate.m
% Inverse of rq_modulate.  The chain is unitary.
blocks=reshape(r,M,N).';
Ytf=fft(blocks,[],2)/sqrt(M);
Y=fft(ifft(Ytf,[],2)*sqrt(M),[],1)/sqrt(N);
assert(isequal(size(Y),[N M]),'RQ:DEMOD_DIM','Wrong DD grid size');
end
