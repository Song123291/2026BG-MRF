% identity_group: STAT

function [lo, hi] = attr_bootstrap_mean(C, v, scale, seed_tag)
%ATTR_BOOTSTRAP_MEAN -- THE 95 % PERCENTILE INTERVAL (PER-CONDITION SEED).
%
% IDENTITY: EXP-20261126-NTN-MRF-ATTRIB
%
% THE **CHANNEL** IS THE RESAMPLING UNIT: THE VECTOR IS RESAMPLED WITH
% REPLACEMENT, THE STATISTIC IS RECOMPUTED, AND THE 2.5 % / 97.5 %
% PERCENTILES ARE TAKEN. THE NUMBER OF REPLICATES IS C.bootstrap_B.
%
% **THE RESAMPLING INDICES ARE PER CONDITION.** THE SEED OF A CONDITION IS
% DERIVED FROM (C.seed_bootstrap, seed_tag), WHERE seed_tag NAMES THE
% CONDITION (THE ARM PAIR, THE SNR, THE WORLD). THE PRECEDENT ROUND RESET THE
% SAME RandStream FOR EVERY CONDITION, SO ALL OF ITS INTERVALS SHARED THE
% SAME RESAMPLING INDICES AND WERE MUTUALLY CORRELATED; THAT IS NOT REPEATED
% HERE.
%
% THE INTERVAL IS **POINTWISE**: NO FAMILY-WISE CORRECTION.
%
% SCALE:
%   'mean'         THE INPUT IS ALREADY IN THE STATISTIC's UNIT (THE GAINS
%                  ARE PER-CHANNEL dB DIFFERENCES) => THE REPLICATE IS THE
%                  MEAN OF THE RESAMPLED VALUES;
%   'linear_to_db' THE INPUT IS THE **LINEAR** NMSE AND THE STATISTIC IS
%                  THE AGGREGATE (THE LINEAR NMSE OVER THE COMMON VALID SET
%                  FIRST, THEN 10log10).
if nargin < 3 || isempty(scale), scale = 'mean'; end
if nargin < 4 || isempty(seed_tag), seed_tag = 'default'; end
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
rs = RandStream('mt19937ar','Seed',attr_seed(C.seed_bootstrap,seed_tag));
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
% ------------------------------------------------------------------------
function s = attr_seed(base, tag)
% A DETERMINISTIC 31-BIT SEED DERIVED FROM (base, tag).
h = nt6_sha_num(double([base, double(tag(:)')]));
s = mod(hex2dec(h(1:8)), 2^31-2) + 1;
end
