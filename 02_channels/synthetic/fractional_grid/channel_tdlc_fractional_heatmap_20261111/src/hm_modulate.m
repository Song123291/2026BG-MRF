function s=hm_modulate(X)
% HM_MODULATE -- unitary DD -> time-domain serial frame.
%
% COPIED VERBATIM (logic and constants) from the read-only waveform round
%   .../BGMRF_TDLC_OTFS_WAVEFORM_FRACTIONAL_V2_20261106/src/wv_modulate.m
% X is 64 x 128 (row = Doppler cell, column = delay cell).  The chain is
% unitary ISFFT, then rectangular-pulse OFDM modulation (unitary IFFT over
% the delay dimension), then serialisation.  Energy of the useful frame is
% preserved exactly.
[N,M]=size(X);
Xtf=fft(ifft(X,[],1)*sqrt(N),[],2)/sqrt(M);
blocks=ifft(Xtf,[],2)*sqrt(M);
s=reshape(blocks.',[],1);
assert(numel(s)==N*M,'HM:MOD_DIM','Wrong serialised length');
end
