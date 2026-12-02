function Y = fx_no_cp_removal(y, cfg)
%FX_NO_CP_REMOVAL  FAULT FIXTURE: the cyclic prefix is not removed before
%   the delay-Doppler demodulation, so the demodulator starts on the
%   guard samples instead of the useful part.
%   Deliberately broken copy of src/ns_otfs_demod.m.
%   NOT part of the frozen identity.

M = cfg.waveform.M;
N = cfg.waveform.N;
L = N*M;

r = y(1 : L);                      % FAULT: the CP is not discarded
rm = reshape(r, M, N).';
nyq = exp(-1j*2*pi*(0:M-1)/M);
rm = rm .* nyq(:).';
Wm = exp(-1j*2*pi*(0:M-1).'*(0:M-1)/M) / sqrt(M);
R = rm * Wm.';
Wn = exp(-1j*2*pi*(0:N-1).'*(0:N-1)/N) / sqrt(N);
Y = Wn * R;
end
