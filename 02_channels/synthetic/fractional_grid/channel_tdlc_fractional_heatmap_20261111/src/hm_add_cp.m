function tx=hm_add_cp(s,cp)
% HM_ADD_CP -- one cyclic prefix per serialised frame.
%
% COPIED VERBATIM (logic and constants) from the read-only waveform round
%   .../BGMRF_TDLC_OTFS_WAVEFORM_FRACTIONAL_V2_20261106/src/wv_add_cp.m
% The prefix is the last cp samples of the serialised useful frame.  The
% transmitted stream is therefore the J-periodic extension of s.
J=numel(s);
assert(cp>=0 && cp<=J,'HM:CP','CP length out of range');
if cp==0
    tx=s;
else
    tx=[s(end-cp+1:end); s];
end
assert(numel(tx)==J+cp,'HM:CP','Wrong transmitted length');
end
