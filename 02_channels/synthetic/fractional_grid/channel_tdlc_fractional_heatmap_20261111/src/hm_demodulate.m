function Y=hm_demodulate(r,N,M)
% HM_DEMODULATE -- time-domain serial frame -> unitary DD grid.
%
% COPIED VERBATIM (logic and constants) from the read-only waveform round
%   .../BGMRF_TDLC_OTFS_WAVEFORM_FRACTIONAL_V2_20261106/src/wv_demodulate.m
% Inverse of hm_modulate.  The chain is unitary.
blocks=reshape(r,M,N).';
Ytf=fft(blocks,[],2)/sqrt(M);
Y=fft(ifft(Ytf,[],2)*sqrt(M),[],1)/sqrt(N);
assert(isequal(size(Y),[N M]),'HM:DEMOD_DIM','Wrong DD grid size');
end
