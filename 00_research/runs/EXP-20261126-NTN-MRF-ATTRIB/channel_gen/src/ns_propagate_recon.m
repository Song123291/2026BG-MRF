% identity_group: EST

function [y, info] = ns_propagate_recon(x, paths, cfg)
%NS_PROPAGATE_RECON  Independent reconstruction of the received waveform.
%   [y, info] = ns_propagate_recon(x, paths, cfg)
%
%   A SECOND, ALGORITHMICALLY DIFFERENT realisation of the same physical
%   channel, used to validate ns_propagate. It shares the STANDARD
%   PARAMETERS and the RECORDED fractional-delay kernel coefficients with
%   the main implementation, but the convolution is carried out in the
%   FREQUENCY DOMAIN (zero-padded FFT) instead of with the time-domain
%   FIR recursion, and the Doppler phase is applied with an explicitly
%   reconstructed absolute time base.
%
%   The main implementation's received waveform is NEVER used as the
%   reference here: the reference is the per-path physics.

Lcp = cfg.waveform.cp_samples;
Ts  = cfg.waveform.ts_s;
F   = cfg.chan.F;
c   = (F-1)/2;

Lx = numel(x);
L  = Lx - Lcp;
x_use = x(Lcp+1:end);
% The fractional-delay filter's response reaches c samples beyond the end
% of the frame. Those samples are ZERO padded, not taken from the start of
% the frame: a circular wrap would carry the frame's first samples with
% the phase of the frame's start, which is inconsistent with the common
% frequency offset's absolute phase reference (the offset advances by
% 2*pi*f_sat*L*Ts over one frame, which is not a multiple of 2*pi).
% The cost is an end transient over the last c samples, which is
% registered in the results.
x_ext = [x; zeros(c,1)];
Nfft = 2^nextpow2(numel(x_ext) + F);
Xf = fft(x_ext, Nfft);

y = complex(zeros(Lx,1));
idx_use = (Lcp : Lx-1).';

for p = 1:numel(paths)
    delta = paths(p).delay_s / Ts;
    n_int = floor(delta + 0.5);
    eps   = delta - n_int;
    if eps < -0.5
        eps = eps + 1;  n_int = n_int - 1;
    end
    k = ns_frac_delay(F, cfg.chan.beta, eps);
    V = ifft(Xf .* fft(k, Nfft));
    start0 = Lcp + c - n_int;
    out = V(start0 + 1 + (0:L-1));   % V is 1-based, start0 is 0-based

    ph = exp(1j*2*pi*paths(p).doppler_hz*idx_use*Ts);
    y(Lcp+1:end) = y(Lcp+1:end) + paths(p).gain * ph .* out;
end

info = struct();
info.method = 'zero-padded FFT convolution per path + absolute-index Doppler phase';
info.nfft = Nfft;
info.n_paths = numel(paths);
end
