% identity_group: EST

function [K, info] = dd_frac_kernel(F, beta, eps_vec)
%DD_FRAC_KERNEL  Kaiser-windowed sinc fractional-delay kernel for a VECTOR of offsets.
%   [K, info] = dd_frac_kernel(F, beta, eps_vec)
%
%   F        : odd number of taps
%   beta     : Kaiser shape parameter
%   eps_vec  : 1-by-N vector of fractional offsets in samples, each in [-0.5, 0.5)
%
%   K        : F-by-N matrix; K(m+1, u) is the tap m applied at output u.
%              The tap set is k[m] = w[m]*sinc(m - c - eps), c = (F-1)/2,
%              so the sinc centre sits at c+eps and the kernel's group
%              delay is c+eps: the (F-1)/2 bulk delay is common to every
%              path and is removed by the caller, leaving a total path
%              delay of n + eps samples.
%
%   This is the SAME kernel family as the upstream ns_frac_delay, but
%   evaluated for a whole vector of offsets at once. The upstream applies
%   a Newton calibration of eps against the measured DC group delay; this
%   function does NOT calibrate (the caller can, for a constant offset,
%   by using ns_frac_delay directly). The resulting difference is
%   registered in the round's protocol and quantified in the
%   zero-drift compatibility check.

if mod(F, 2) ~= 1
    error('DD:FRAC:FODD', 'F must be odd so that the bulk delay is an integer.');
end
eps_vec = eps_vec(:).';
if any(eps_vec < -0.5) || any(eps_vec >= 0.5)
    error('DD:FRAC:EPSRANGE', 'eps_vec must lie in [-0.5, 0.5).');
end

c = (F - 1) / 2;
w = kaiser(F, beta);
m = (0:F-1).';

A = m - c - eps_vec;              % F-by-N
K = w .* ones(1, numel(eps_vec)) .* sinc(A);

info = struct();
info.c = c;
info.taps = F;
info.beta = beta;
info.sum_k = sum(K, 1);           % DC gain for each offset
info.max_abs_sum_k_dev = max(abs(info.sum_k - 1));
end
