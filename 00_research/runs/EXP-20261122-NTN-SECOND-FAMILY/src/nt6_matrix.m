function A = nt6_matrix(Q, P, seed, rng_algorithm)
%NT6_MATRIX -- THE MEASUREMENT OPERATOR (THE SOURCE FRAMEWORK's DESIGN).
%
% A IS A RANDOM SUBSAMPLE OF THE ROWS OF THE Q-POINT DFT, SCALED BY
% sqrt(Q/P):
%
%   F = exp(-2i*pi*mod((0:Q-1)'*(0:Q-1),Q)/Q)/sqrt(Q)
%   A = sqrt(Q/P) * F(perm(1:P),:)      perm = randperm(rng, Q)
%
% THE CONSTRUCTION IS THE ONE OF THE SOURCE ROUNDS (tpe_matrix AND THE
% CONFIRM ROUND's build_matrix), SO THE PRIOR CALIBRATION OF THE ARMS
% (WHICH WAS DONE ON OPERATORS OF THIS SHAPE) REMAINS APPLICABLE.
%
% THE DFT IS ONE-DIMENSIONAL OVER THE FLATTENED, DELAY-FAST CANDIDATE
% VECTOR -- EXACTLY AS IN THE SOURCE FRAMEWORK. THIS IS A RESEARCH
% APPROXIMATION OF A SENSING OPERATOR, NOT AN NR AIR INTERFACE.
assert(P<=Q,'NT6:MATRIX','P must not exceed Q');
F = exp(-2i*pi*mod((0:Q-1)'*(0:Q-1),Q)/Q)/sqrt(Q);
rs = RandStream(rng_algorithm,'Seed',seed);
perm = randperm(rs,Q);
A = sqrt(Q/P)*F(perm(1:P),:);
assert(max(abs(sum(abs(A).^2,1)-1))<1e-11,'NT6:MATRIX','bad column energy');
assert(max(abs(A*A'-(Q/P)*eye(P)),[],'all')<1e-11,'NT6:MATRIX','bad row orthogonality');
end
