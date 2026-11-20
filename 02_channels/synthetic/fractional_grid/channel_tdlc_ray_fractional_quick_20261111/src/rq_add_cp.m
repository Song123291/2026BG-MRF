function tx=rq_add_cp(s,cp)
% RQ_ADD_CP -- one cyclic prefix per serialised frame.
%
% COPIED VERBATIM from the previously verified round
%   .../channel_tdlc_fractional_heatmap_20261111/src/hm_add_cp.m
% The prefix is the last cp samples of the serialised useful frame, so the
% transmitted stream is the J-periodic extension of s.
J=numel(s);
assert(cp>=0 && cp<=J,'RQ:CP','CP length out of range');
if cp==0
    tx=s;
else
    tx=[s(end-cp+1:end); s];
end
assert(numel(tx)==J+cp,'RQ:CP','Wrong transmitted length');
end
