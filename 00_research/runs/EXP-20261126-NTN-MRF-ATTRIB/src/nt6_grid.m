function G = nt6_grid(N, M, k_min, k_max, l_min, l_max)
%NT6_GRID -- THE CANDIDATE GRID AND ITS NEIGHBOUR GRAPH.
%
% THE CONSTRUCTION IS THE ONE OF THE SOURCE FRAMEWORK (tud_grid): A
% RECTANGLE OF (SIGNED DOPPLER BINS) x (DELAY BINS), FLATTENED DELAY-FAST:
%
%   q = (k - k_min) * Lg + (l - l_min) + 1
%
% THE DOPPLER BIN k MAPS ONTO THE GRID ROW mod(k, N) + 1 (THE DOPPLER AXIS
% IS CIRCULAR), THE DELAY BIN l MAPS ONTO THE COLUMN l + 1.
%
% THE NEIGHBOUR GRAPH (THE MRF ARM's STRUCTURE):
%   doppler_edges : q <-> q + Lg   (the consecutive Doppler bins)
%   delay_edges   : q <-> q + 1    (the consecutive delay bins)
%
% THE TWO EDGE SETS ARE SEPARATE (AS IN THE SOURCE): THE SIGNED DOPPLER
% AXIS IS LINEAR, SO ITS TWO ENDS (k_min AND k_max) ARE **NOT** NEIGHBOURS
% EVEN THOUGH THE GRID ROWS WRAP AROUND.
%
% THIS FUNCTION IS INDEPENDENT OF THE SOURCE (IT IS NOT A COPY OF
% tud_grid): THE D1 GATE COMPARES THE TWO ON THE TDL-C GRID.
K = k_max - k_min + 1;
Lg = l_max - l_min + 1;
Q = K * Lg;

[l_arr, k_arr] = ndgrid(l_min:l_max, k_min:k_max);
G.k = k_arr(:);
G.l = l_arr(:);
G.hidx = sub2ind([N M], mod(G.k,N)+1, G.l+1);

assert(numel(unique(G.hidx))==Q, 'NT6:GRID', ...
    'the candidate cells are not unique (%d of %d)',numel(unique(G.hidx)),Q);
assert(numel(G.hidx)==Q, 'NT6:GRID','the index map has the wrong length');

% the ordering must be delay-fast: q = (k-k_min)*Lg + (l-l_min) + 1
q_expect = (G.k - k_min)*Lg + (G.l - l_min) + 1;
assert(isequal(q_expect,(1:Q)'), 'NT6:GRID','the delay-fast order is broken');

nd = (K-1)*Lg;      % the Doppler edges: one per (k < K, l) pair
nl = K*(Lg-1);      % the delay edges:   one per (k, l < Lg) pair
ed = zeros(nd,2);
el = zeros(nl,2);
id = 0; il = 0;
for k = 1:K
    for l = 1:Lg
        q = (k-1)*Lg + l;
        if k < K
            id = id+1; ed(id,:) = [q q+Lg];
        end
        if l < Lg
            il = il+1; el(il,:) = [q q+1];
        end
    end
end
G.doppler_edges = ed;
G.delay_edges   = el;
G.n_doppler = nd;
G.n_delay   = nl;
G.K = K; G.Lg = Lg; G.Q = Q;
G.N = N; G.M = M;
G.k_min = k_min; G.k_max = k_max; G.l_min = l_min; G.l_max = l_max;
end
