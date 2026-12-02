% identity_group: EST

function Y = ns_otfs_demod(y, cfg)
%NS_OTFS_DEMOD  OTFS demodulator (inverse of ns_otfs_mod).
%   Y = ns_otfs_demod(y, cfg)
%
%   y : received sequence, CP first: y(1..Lcp) is the cyclic prefix and
%       y(Lcp+1..Lcp+N*M) is the useful part.
%   Y : N-by-M delay-Doppler grid, row = Doppler bin, column = delay bin.
%
%   Demodulator chain (exact inverse of the modulator, so that
%   modulate -> demodulate is the identity up to round-off):
%     1. discard the CP
%     2. reshape to N symbols by M samples
%     3. remove the N-yquist carrier exp(-1j*2*pi*n/M)
%     4. M-point DFT along the sample axis (1/sqrt(M))
%     5. SFFT along the symbol axis: N-point DFT (1/sqrt(N))

M = cfg.waveform.M;
N = cfg.waveform.N;
Lcp = cfg.waveform.cp_samples;
L = N*M;

if numel(y) < Lcp + L
    error('NS:OTFS:DEMODLEN', 'Received sequence too short: %d < %d.', numel(y), Lcp+L);
end

r = y(Lcp+1 : Lcp+L);
rm = reshape(r, M, N).';              % N-by-M, row = symbol, col = sample

% 3. remove the N-yquist carrier
nyq = exp(-1j*2*pi*(0:M-1)/M);
rm = rm .* nyq(:).';

% 4. M-point DFT along the sample axis. The modulator uses the inverse DFT
%    (Wm.'), so the demodulator must use the FORWARD DFT (Wm) for the
%    two to be inverses; using Wm.' in both places flips the sign of the
%    delay axis.
Wm = exp(-1j*2*pi*(0:M-1).'*(0:M-1)/M) / sqrt(M);
R = rm * Wm;                           % N-by-M, column = delay bin

% 5. SFFT along the symbol axis (forward DFT over the symbol index)
Wn = exp(-1j*2*pi*(0:N-1).'*(0:N-1)/N) / sqrt(N);
Y = Wn * R;                            % N-by-M, row = Doppler bin
end
