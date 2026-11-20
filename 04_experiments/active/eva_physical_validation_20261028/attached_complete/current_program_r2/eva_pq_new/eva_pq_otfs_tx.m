function tx = eva_pq_otfs_tx(Xdd, C)
% Unitary inverse Zak / rectangular-pulse CP-OTFS; Xdd size N x M.
assert(isequal(size(Xdd), [C.N C.M]));
dt = sqrt(C.N) * ifft(Xdd, [], 1); % N time symbols x M samples
x = dt.';                         % M x N, MATLAB .': nonconjugate
withcp = [x(end-C.cp+1:end, :); x];
tx = withcp(:);
end
