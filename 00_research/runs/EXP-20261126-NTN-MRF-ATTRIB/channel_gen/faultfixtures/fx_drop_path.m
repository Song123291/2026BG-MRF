function y = fx_drop_path(x, paths, cfg)
%FX_DROP_PATH  FAULT FIXTURE: one propagation path is silently dropped.
%   Deliberately broken copy of src/ns_propagate.m: the last path of the
%   list is not added to the output.
%   NOT part of the frozen identity.

Lcp = cfg.waveform.cp_samples;
Ts  = cfg.waveform.ts_s;
F   = cfg.chan.F;
c   = (F-1)/2;

Lx = numel(x);
L  = Lx - Lcp;
x_use = x(Lcp+1:end);
x_ext = [x; x_use(1:c)];

y = complex(zeros(Lx,1));
idx_use = (Lcp : Lx-1).';

nkeep = max(numel(paths)-1, 0);          % FAULT: the last path is dropped
for p = 1:nkeep
    delta = paths(p).delay_s / Ts;
    n_int = floor(delta + 0.5);
    eps   = delta - n_int;
    if eps < -0.5
        eps = eps + 1;  n_int = n_int - 1;
    end
    k = ns_frac_delay(F, cfg.chan.beta, eps);
    v = filter(k, 1, x_ext);
    start0 = Lcp + c - n_int;
    out = v(start0 + (0:L-1));
    ph = exp(1j*2*pi*paths(p).doppler_hz*idx_use*Ts);
    y(Lcp+1:end) = y(Lcp+1:end) + paths(p).gain * ph .* out;
end
end
