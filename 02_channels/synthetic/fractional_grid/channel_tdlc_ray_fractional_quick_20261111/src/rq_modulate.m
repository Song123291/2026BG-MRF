function s=rq_modulate(X)
% RQ_MODULATE -- unitary DD -> time-domain serial frame.
%
% COPIED VERBATIM from the previously verified round
%   <WORKTREE>/channel_tdlc_fractional_heatmap_20261111/src/hm_modulate.m
% (itself a verbatim copy of the read-only waveform round's wv_modulate.m).
% X is 64 x 128 (row = Doppler cell, column = delay cell).  The chain is
% unitary ISFFT, then rectangular-pulse OFDM modulation (unitary IFFT over
% the delay dimension), then serialisation.  Energy of the useful frame is
% preserved exactly.
[N,M]=size(X);
Xtf=fft(ifft(X,[],1)*sqrt(N),[],2)/sqrt(M);
blocks=ifft(Xtf,[],2)*sqrt(M);
s=reshape(blocks.',[],1);
assert(numel(s)==N*M,'RQ:MOD_DIM','Wrong serialised length');
end
