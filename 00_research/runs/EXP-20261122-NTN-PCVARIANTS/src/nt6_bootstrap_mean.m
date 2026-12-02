function [lo, hi] = nt6_bootstrap_mean(C, v, scale)
%NT6_BOOTSTRAP_MEAN -- THE 95 % PERCENTILE INTERVAL.
%
% THE **CHANNEL** IS THE RESAMPLING UNIT: THE VECTOR IS RESAMPLED WITH
% REPLACEMENT, THE STATISTIC IS RECOMPUTED, AND THE 2.5 % / 97.5 %
% PERCENTILES ARE TAKEN. THE NUMBER OF REPLICATES AND THE SEED ARE THE
% PROJECT's REGISTERED ONES (9999 / 391028001).
%
% THE INTERVAL IS **POINTWISE**: NO FAMILY-WISE CORRECTION.
%
% SCALE:
%   'mean'         THE INPUT IS ALREADY IN THE STATISTIC's UNIT (THE GAINS
%                  ARE PER-CHANNEL dB DIFFERENCES) => THE REPLICATE IS THE
%                  MEAN OF THE RESAMPLED VALUES;
%   'linear_to_db' THE INPUT IS THE **LINEAR** NMSE AND THE STATISTIC IS
%                  THE AGGREGATE (THE LINEAR NMSE OVER THE COMMON VALID
%                  SET FIRST, THEN 10log10) => EVERY REPLICATE IS
%                  10log10(MEAN(RESAMPLED LINEAR VALUES)), EXACTLY AS THE
%                  SOURCE ROUND DID (tsr_stats.m: Db = 10*log10(mm)).
%                  (GETTING THIS SCALE WRONG CHANGES THE NUMBERS: THE
%                  dB OF A MEAN IS NOT THE MEAN OF THE dB.)
if nargin < 3 || isempty(scale), scale = 'mean'; end
v = v(:);
n = numel(v);
if n == 0
    lo = NaN; hi = NaN; return;
end
if n == 1
    if strcmp(scale,'linear_to_db')
        lo = 10*log10(max(v(1),realmin)); hi = lo;
    else
        lo = v(1); hi = v(1);
    end
    return;
end
rs = RandStream('mt19937ar','Seed',C.seed_bootstrap);
B = C.bootstrap_B;
M = zeros(B,1);
for b = 1:B
    ix = randi(rs,n,n,1);
    m = mean(v(ix));
    if strcmp(scale,'linear_to_db')
        if ~isfinite(m) || m <= 0
            M(b) = NaN;
        else
            M(b) = 10*log10(m);
        end
    else
        M(b) = m;
    end
end
M = sort(M(isfinite(M)));
if isempty(M)
    lo = NaN; hi = NaN; return;
end
lo = M(max(1,round(0.025*numel(M))));
hi = M(min(numel(M),round(0.975*numel(M))));
end
