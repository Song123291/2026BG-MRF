function [E, hidx] = stcs_lattice_edges(N, M)
%STCS_LATTICE_EDGES  The 4-neighbour lattice of an N x M delay-Doppler grid.
%
%   NODE NUMBERING: the MATLAB linear index of the cell (k,l) of the N x M
%   matrix, i.e. id = (l-1)*N + k.  With this convention
%   reshape(pi_out, N, M) aligns with the grid implementation, so the two
%   can be compared pointwise.
%
%   Neighbours: (k,l+1) -> id+N,  (k+1,l) -> id+1.
%   Each undirected edge is stored once as n<m.
E = [];
for l = 1:M
    for k = 1:N
        id = (l-1)*N + k;
        if k < N, E(end+1,:) = [id, id+1]; end   %#ok<AGROW>
        if l < M, E(end+1,:) = [id, id+N]; end   %#ok<AGROW>
    end
end
E = sortrows(E);
hidx = [];
end
