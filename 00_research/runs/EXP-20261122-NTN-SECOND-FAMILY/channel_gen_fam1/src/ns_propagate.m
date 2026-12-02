% identity_group: EST

function [y, info] = ns_propagate(x, paths, cfg)
%NS_PROPAGATE  Waveform propagation through the per-ray physical channel.
%   [y, info] = ns_propagate(x, paths, cfg)
%
%   x      : transmitted sequence, physical index 0..numel(x)-1. It MUST
%           already contain the cyclic prefix, because the CP supplies the
%           "past" samples that the bulk-delay compensation reads.
%   paths  : struct array with fields
%              delay_s   : total path delay (s), relative to the start of
%                          the USEFUL part of the frame
%              gain      : complex path gain
%              doppler_hz: per-ray Doppler (Hz)
%   cfg    : config struct (cfg.waveform.ts_s, cfg.waveform.cp_samples,
%           cfg.chan.F, cfg.chan.beta)
%
%   Per path:
%       delta = delay_s/Ts,  n_int = round(delta),  eps = delta - n_int
%       k     = fractional-delay FIR, group delay c + eps  (c = (F-1)/2)
%       v     = filter(k, 1, x_ext)
%       out_p[u] = v[Lcp + u + c - n_int]      (0-based index)
%   Reading v c-n_int samples earlier removes the kernel's bulk delay c,
%   so the realised path delay is delta samples. The earliest sample read
%   is inside the CP (real data, no start transient); the last samples
%   read wrap to the first c samples of the useful part, matching the
%   circular delay-Doppler model of the OTFS frame.
%
%   The Doppler phase uses the same absolute physical sample index for
%   every path, so nothing is re-referenced per frame.

Lcp = cfg.waveform.cp_samples;
Ts  = cfg.waveform.ts_s;
F   = cfg.chan.F;
c   = (F-1)/2;

Lx = numel(x);
L  = Lx - Lcp;
if L <= 0
    error('NS:PROP:LEN', 'The sequence is shorter than the CP.');
end

% circular wrap: the last c samples read would fall past the end of the
% frame, so they are taken from the start of the useful part.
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

y = complex(zeros(Lx,1));

info = struct();
info.n_int = zeros(numel(paths),1);
info.eps_requested = zeros(numel(paths),1);
info.eps_used = zeros(numel(paths),1);
info.delay_residual_s = zeros(numel(paths),1);
info.read_start = zeros(numel(paths),1);

idx_use = (Lcp : Lx-1).';      % 0-based absolute index of the useful samples

for p = 1:numel(paths)
    delta = paths(p).delay_s / Ts;
    n_int = floor(delta + 0.5);
    eps   = delta - n_int;
    if eps < -0.5
        eps = eps + 1;  n_int = n_int - 1;
    end
    [k, kinfo] = ns_frac_delay(F, cfg.chan.beta, eps);

    v = filter(k, 1, x_ext);
    start0 = Lcp + c - n_int;            % 0-based index into v
    if start0 < 0
        error('NS:PROP:RANGE', ...
            'Fractional-delay slice out of range (start=%d); the CP is too short for this path.', start0);
    end
    out = v(start0 + 1 + (0:L-1));   % v is 1-based, start0 is 0-based

    ph = exp(1j*2*pi*paths(p).doppler_hz*idx_use*Ts);
    y(Lcp+1:end) = y(Lcp+1:end) + paths(p).gain * ph .* out;

    info.n_int(p)          = n_int;
    info.eps_requested(p)  = eps;
    info.eps_used(p)       = kinfo.eps_used;
    info.delay_residual_s(p) = kinfo.delay_residual_samples * Ts;
    info.read_start(p)     = start0;
end

info.channel_length_samples = (max([paths.delay_s])/Ts) + (F-1)/2;
info.bulk_delay_samples = c;
info.n_paths = numel(paths);
info.max_abs_delay_residual_s = max(abs(info.delay_residual_s));
end
