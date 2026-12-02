function nm = nt6_score(G, hhat, Htrue)
%NT6_SCORE -- THE FULL-GRID NMSE (INDEPENDENT OF EVERY ESTIMATOR).
%
% THE ESTIMATE LIVES ON THE CANDIDATE GRID; OUTSIDE IT THE ESTIMATE IS
% ZERO BY CONSTRUCTION. THE SCORE IS REBUILT HERE, SO IT DOES NOT USE ANY
% ESTIMATOR's CODE AND NOT THE FROZEN SCORING MODULE EITHER.
%
%   nm = ||HH(:) - Htrue(:)||^2 / ||Htrue(:)||^2
%
% THE TRUTH IS THE FULL GRID (THE CHANNEL ON EVERY CELL), SO ANY ENERGY
% OUTSIDE THE CANDIDATE CELLS IS AN IRREDUCIBLE ERROR FLOOR AND MUST BE
% QUANTIFIED BY THE CALLER.
hhat = hhat(:);
assert(numel(hhat)==numel(G.hidx),'NT6:SCORE', ...
    'the estimate has %d entries, expected %d',numel(hhat),numel(G.hidx));
HH = zeros(G.N,G.M);
HH(G.hidx) = hhat;
assert(isequal(size(Htrue),[G.N G.M]),'NT6:SCORE', ...
    'the truth must be the full %dx%d grid',G.N,G.M);
nm = norm(HH(:)-Htrue(:))^2/norm(Htrue(:))^2;
end
