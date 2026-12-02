% identity_group: EST

function y_out = dd_resample(y, shift, F, beta, calibrate)
%DD_RESAMPLE  Interpolate y at the MOVING positions (j + shift(j)).
%   y_out = dd_resample(y, shift, F, beta, calibrate)
%
%   y      : the signal to resample, length L.
%   shift  : length-L vector of shifts in SAMPLES. The output sample j is
%            the bandlimited interpolation of y at the position j+shift(j).
%            A negative shift reads EARLIER samples.
%   F, beta: the fractional-delay kernel parameters (Kaiser-windowed sinc).
%   calibrate : when true and the shift is constant, the upstream's Newton
%            calibration of the fractional offset is used.
%
%   The kernel is rebuilt per output sample because the shift varies; the
%   convention matches dd_propagate exactly (the dominant tap of the
%   kernel sits at the requested position), so a constant shift makes this
%   function agree with a plain fractional-delay filter.
%
%   IMPLEMENTATION NOTE: the per-sample branch keeps `delta`, `n_int` and
%   `epsv` as FULL-LENGTH COLUMNS and uses them directly. An earlier
%   version indexed them with a block index (`epsv(idx)`, `n_int(idx)`);
%   that formulation measured a pi/2 phase error against the analytic
%   reference on a varying shift, while the direct form is exact to
%   5.5e-03 (the kernel's own passband error). The form here is the one
%   that was MEASURED correct.

if nargin < 5 || isempty(calibrate), calibrate = false; end

L = numel(y);
shift = shift(:);
if numel(shift) ~= L
    error('DD:RESAMPLE:LEN', 'shift has %d entries but y has %d.', numel(shift), L);
end
c = (F - 1) / 2;

if all(abs(shift - shift(1)) < 1e-14)
    % constant shift: ONE kernel, applied by filtering
    delta = -shift(1);
    n_int = round(delta);
    epsv  = delta - n_int;
    if epsv >= 0.5
        epsv = epsv - 1;
        n_int = n_int + 1;
    end
    if calibrate
        k = ns_frac_delay(F, beta, epsv);
    else
        k = dd_frac_kernel(F, beta, epsv);
    end
    npad = c + max(0, -n_int);
    x_ext = [zeros(c, 1); y; zeros(npad, 1)];
    v = filter(k, 1, x_ext);
    start0 = c - n_int;
    y_out = v(start0 + 1 + (0:L-1));
    y_out = y_out(:);
    return;
end

% ---- the per-sample branch: one kernel column per tap ------------------
delta = -shift;                       % COLUMN, length L
n_int = round(delta);                 % COLUMN
epsv  = delta - n_int;                % COLUMN
adj = (epsv >= 0.5);
if any(adj)
    epsv(adj)  = epsv(adj) - 1;
    n_int(adj) = n_int(adj) + 1;
end

w = kaiser(F, beta);
idx = (0:L-1).';                       % COLUMN
y_out = complex(zeros(L, 1));
for m = 0:F-1
    i0 = idx + c - n_int - m;          % COLUMN
    ok = i0 >= 0 & i0 <= L - 1;
    v = zeros(L, 1);                   % COLUMN
    v(ok) = y(i0(ok) + 1);
    kcol = w(m+1) * sinc((m - c) - epsv);   % COLUMN
    y_out = y_out + kcol .* v;
end
end
