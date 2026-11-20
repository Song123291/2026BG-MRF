function [a,b]=rq_min_window(e,frac)
% RQ_MIN_WINDOW -- the shortest contiguous interval [a,b] of e whose sum
% reaches frac of the total sum.
%
% COPIED from the previously verified round
%   .../channel_tdlc_fractional_heatmap_20261111/src/hm_min_window.m
e=e(:); tot=sum(e);
if tot<=0, a=1; b=numel(e); return; end
cs=[0;cumsum(e)];
best_a=1; best_b=numel(e); bestlen=Inf;
for a1=1:numel(e)
    need=cs(a1)+frac*tot;
    b1=find(cs>=need,1,'first');
    if isempty(b1), continue; end      % no window starting at a1 can reach the target
    b=b1-1;                            % cs(b1) = sum(e(1:b1-1)), so the window ends at b1-1
    if b<a1, continue; end
    if b-a1+1<bestlen
        bestlen=b-a1+1; best_a=a1; best_b=b;
    end
end
a=best_a; b=best_b;
end
