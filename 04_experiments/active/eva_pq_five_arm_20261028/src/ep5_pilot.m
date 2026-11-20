function Xdd = ep5_pilot(C, seed)
% EP5_PILOT -- fixed pilot pattern on the DD grid (unit modulus QPSK).
%
%   Xdd : N x M complex DD grid, every cell is a pilot of unit energy.
%
% The pattern is generated from a seeded stream so that it is reproducible
% and hashable; it is IDENTICAL for every channel, every SNR and every arm.
%
% 2026-10-29
rs = RandStream('mt19937ar', 'Seed', seed);
n  = C.N*C.M;
ph = floor(4*rand(rs, n, 1))/2;        % QPSK: 0, 1/2, 1, 3/2
Xdd = reshape(exp(1i*2*pi*ph), C.N, C.M);
assert(all(abs(abs(Xdd(:))-1) < 1e-12), 'EP5:PILOT_MOD');
end
