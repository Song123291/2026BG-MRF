function [y, info] = ns_propagate_chunked(x, paths, cfg, chunk)
%NS_PROPAGATE_CHUNKED  Block-wise propagation with carried filter state.
%   [y, info] = ns_propagate_chunked(x, paths, cfg, chunk)
%
%   The same physical channel as ns_propagate, realised block by block:
%   the fractional-delay FIR state is carried from one block to the next
%   and the Doppler phase is applied with the ABSOLUTE sample index of
%   the block. Nothing is re-referenced per block, so the result must be
%   identical to the whole-signal propagation; the equality is the
%   continuity check of the round.
%
%   identity_group: EST

if nargin < 4 || isempty(chunk)
    chunk = 4096;
end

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

y = complex(zeros(Lx,1));
idx_use = (Lcp : Lx-1).';

info = struct();
info.chunk = chunk;
info.n_paths = numel(paths);

for p = 1:numel(paths)
    delta = paths(p).delay_s / Ts;
    n_int = floor(delta + 0.5);
    eps   = delta - n_int;
    if eps < -0.5
        eps = eps + 1;  n_int = n_int - 1;
    end
    k = ns_frac_delay(F, cfg.chan.beta, eps);

    % block-wise filtering with the state carried across the blocks
    zi = zeros(F-1, 1);
    v = complex(zeros(numel(x_ext),1));
    pos = 0;
    while pos < numel(x_ext)
        n = min(chunk, numel(x_ext)-pos);
        seg = x_ext(pos+1 : pos+n);
        [ys, zi] = filter(k, 1, seg, zi);
        v(pos+1 : pos+n) = ys;
        pos = pos + n;
    end

    start0 = Lcp + c - n_int;
    if start0 < 0
        error('NS:PROPCHUNK:RANGE', 'Slice out of range (start=%d).', start0);
    end
    out = v(start0 + 1 + (0:L-1));   % v is 1-based, start0 is 0-based
    ph = exp(1j*2*pi*paths(p).doppler_hz*idx_use*Ts);
    y(Lcp+1:end) = y(Lcp+1:end) + paths(p).gain * ph .* out;
end
end
