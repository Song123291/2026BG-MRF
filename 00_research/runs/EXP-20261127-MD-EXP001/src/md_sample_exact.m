function [Pq, idx] = md_sample_exact(P, N, seed)
%MD_SAMPLE_EXACT  Draw N samples from the EXACT pmf P (no MCMC).
%
% The cumulative distribution of the exact 65536-state pmf is searched with
% a uniform deviate, so the sampler carries NO Markov-chain error: the only
% randomness is the uniform deviate.  This is what makes the E4 bias and
% variance decomposition meaningful -- a Metropolis sampler would add a
% second, uncontrolled error term.
%
% The search is a VECTORISED BINARY SEARCH (a lower_bound over the
% cumulative distribution).  MATLAB's searchsorted only works on tables, and
% a sort-and-match would add an O(N log N) sort; the binary search is 16
% passes over N elements whatever N is.
%
% The RNG is the Mersenne Twister with an EXPLICIT seed, so every repetition
% is reproducible from protocol/SEEDS.csv alone.

n = numel(P);
assert(isvector(P) && n >= 2 && n == 2 ^ round(log2(n)), 'MD_SAMPLE_EXACT:PSIZE', ...
    'P must have 2^Q entries for some Q (it has %d)', n);
assert(all(isfinite(P)) && all(P >= 0), 'MD_SAMPLE_EXACT:PVAL', 'P is not a valid pmf');
assert(seed >= 0 && seed < 2 ^ 32 && seed == fix(seed), 'MD_SAMPLE_EXACT:SEED', ...
    'the seed must be a non-negative integer below 2^32');
cs = cumsum(P);
cs(end) = 1;
rng(seed, 'twister');
U = rand(N, 1);

n = numel(cs);
lo = ones(N, 1);
hi = ones(N, 1) * n;
active = lo < hi;
niter = 0;
while any(active)
    % THE MIDPOINT MUST BE floor, NOT ceil: with ceil, the interval
    % [lo, hi] = [1, 2] picks mid = 2 = hi, and when cs(2) >= U the upper
    % bound does not move -- the search then never terminates.  floor gives
    % mid in [lo, hi-1], so every active element shrinks every pass.
    mid = floor((lo + hi) / 2);
    isge = cs(mid) >= U;
    hi(isge & active) = mid(isge & active);
    lo(~isge & active) = mid(~isge & active) + 1;
    active = lo < hi;
    niter = niter + 1;
    assert(niter <= 40, 'MD_SAMPLE_EXACT:LOOP', ...
        'the binary search did not terminate in 40 passes');
end
idx = min(max(lo, 1), n);
Pq = accumarray(idx, 1, [numel(P), 1]) / N;
end
