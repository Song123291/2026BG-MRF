% identity_group: EST

function [s, tx] = ns_otfs_mod(X, cfg)
%NS_OTFS_MOD  OTFS modulator, reduced CP, rectangular pulse.
%   [s, tx] = ns_otfs_mod(X, cfg)
%
%   CONVENTIONS (declared once, used everywhere in this round):
%
%   Delay-Doppler grid: X is N-by-M, row l = Doppler bin (0..N-1),
%   column k = delay bin (0..M-1).
%       Doppler of bin l : nu_l = l*dnu, wrapped, i.e. nu_l = (l-N)*dnu
%                           for l >= N/2  (dnu = df/N = 117.1875 Hz)
%       Delay   of bin k : tau_k = k*dtau, wrapped, i.e. tau_k = (k-M)*dtau
%                           for k >= M/2  (dtau = 1/(M*df) = 65.104 ns)
%
%   Modulator chain:
%     1. ISFFT along the Doppler axis (N-point IDFT, 1/sqrt(N)):
%          xtilde[m,k] = (1/sqrt(N)) * sum_l X[l,k] * exp(+1j*2*pi*l*m/N)
%        the Doppler index l becomes the OFDM symbol index m.
%     2. M-point IDFT along the delay axis per OFDM symbol (1/sqrt(M)):
%          z[m,n] = (1/sqrt(M)) * sum_k xtilde[m,k] * exp(+1j*2*pi*k*n/M)
%     3. N-yquist carrier exp(+1j*2*pi*n/M) per sample, and the frame is
%        serialised symbol by symbol: s[m*M+n+1] = z[m,n]*exp(1j*2*pi*n/M)
%     4. Reduced cyclic prefix: tx = [s(end-Lcp+1:end); s] (Lcp samples
%        taken from the end of the same frame).
%
%   s  : useful part, length N*M
%   tx : transmitted sequence including the CP, length N*M + Lcp

M = cfg.waveform.M;
N = cfg.waveform.N;
Lcp = cfg.waveform.cp_samples;

if ~isequal(size(X), [N M])
    error('NS:OTFS:MODSHAPE', 'X must be %d-by-%d (Doppler-by-delay).', N, M);
end

% 1. ISFFT along the Doppler axis (rows): IDFT with the positive exponent.
W = exp(1j*2*pi*(0:N-1).'*(0:N-1)/N) / sqrt(N);
xtilde = W * X;                       % N-by-M, row index is now the symbol index

% 2. M-point IDFT along the delay axis (columns).
Wm = exp(1j*2*pi*(0:M-1).'*(0:M-1)/M) / sqrt(M);
z = xtilde * Wm.';                    % N-by-M, column index is the sample index

% 3. N-yquist carrier and serialisation.
nyq = exp(1j*2*pi*(0:M-1)/M);
s = zeros(N*M, 1);
for m = 0:N-1
    s(m*M + (1:M)) = z(m+1, :).' .* nyq(:);
end

% 4. Reduced cyclic prefix from the end of the same frame.
tx = [s(end-Lcp+1:end); s];
end
