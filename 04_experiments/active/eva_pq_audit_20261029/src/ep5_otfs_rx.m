function Ydd = ep5_otfs_rx(rx, C)
% EP5_OTFS_RX -- matching CP-OTFS receiver (inverse chain).
%
%   rx  : M*(N+cp) samples, symbol-major
%   Ydd : N x M delay-Doppler grid (dim1 = delay, dim2 = doppler)
%
%   remove per-symbol CP -> FFT (dim1) -> inverse Doppler-DFT (dim2)
%   -> undo Heisenberg.
%
% 2026-10-29
assert(numel(rx) == C.M*(C.N+C.cp), 'EP5:RX_LEN');
% tx is symbol-major: sample (s,n) of symbol n sits at index (n-1)*(N+cp)+s.
% reshape MUST therefore put the symbol length FIRST (fast index = s).
r = reshape(rx, C.N+C.cp, C.M);     % (N+cp) x M
rdt = r(C.cp+1:end, :);             % N x M : dim1 = sample in symbol, dim2 = symbol

Xr = fft(rdt, [], 1)/sqrt(C.N);
Xh2 = ifft(Xr, [], 2)*sqrt(C.M);

k = (0:C.N-1);
l = (0:C.M-1);
K = repmat(k(:), 1, C.M);
L = repmat(l, C.N, 1);
Ydd = Xh2 .* exp(1i*2*pi*L.*K/C.N);
end
