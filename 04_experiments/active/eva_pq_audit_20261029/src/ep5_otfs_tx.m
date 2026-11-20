function tx = ep5_otfs_tx(Xdd, C)
% EP5_OTFS_TX -- standard CP-OTFS modulator (unitary).
%
%   Xdd : N x M delay-Doppler grid
%         dim 1 (N points) = DELAY axis,  resolution 1/Fs   (260.42 ns)
%         dim 2 (M points) = DOPPLER axis, resolution 1/frame (98.69 Hz)
%   tx  : M*(N+cp) samples, symbol-major, PER-SYMBOL CP (cp samples
%         preceding the useful part of every symbol).
%
% Chain (standard OTFS):
%   Xdd --Heisenberg e^{-j2pi l k / N}--> --Doppler-DFT (dim2)--> --IFFT (dim1)-->
%   time-domain OFDM symbols --per-symbol CP--> serialised frame.
%
% 2026-10-29
assert(isequal(size(Xdd), [C.N C.M]), 'EP5:XDD_DIM');

k = (0:C.N-1);
l = (0:C.M-1);
K = repmat(k(:), 1, C.M);          % delay index  (dim 1)
L = repmat(l, C.N, 1);            % doppler index (dim 2)

Xh = Xdd .* exp(-1i*2*pi*L.*K/C.N); % Heisenberg transform (unit modulus)
Xt = fft(Xh, [], 2)/sqrt(C.M);     % Doppler-DFT
dt = ifft(Xt, [], 1)*sqrt(C.N);    % OFDM IFFT along the delay axis

x  = dt.';                         % M x N, symbol-major (non-conjugate)
cp = x(:, end-C.cp+1:end);         % per-symbol CP: tail of the same symbol
F  = [cp, x];                      % M x (N+cp)
Ft = F.';                          % (N+cp) x M
tx = Ft(:);                        % symbol-major serialisation
end
