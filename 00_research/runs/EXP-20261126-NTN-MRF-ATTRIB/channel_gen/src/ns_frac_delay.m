% identity_group: EST

function [k, info] = ns_frac_delay(F, beta, eps_samples)
%NS_FRAC_DELAY  Kaiser-windowed sinc fractional-delay FIR kernel.
%   [k, info] = ns_frac_delay(F, beta, eps_samples)
%
%   F           : odd number of taps
%   beta        : Kaiser shape parameter
%   eps_samples : fractional delay in samples, nominally in [-0.5, 0.5)
%
%   The kernel is k[m] = w[m]*sinc(m - c - eps), m = 0..F-1, with
%   c = (F-1)/2 and w = kaiser(F, beta). The sinc centre sits at c+eps, so
%   the kernel's group delay is c+eps: the (F-1)/2 bulk delay is common to
%   every path and is removed by the caller, leaving a total path delay of
%   n + eps samples.
%
%   The Kaiser window is centred at c while the sinc is centred at c+eps,
%   so the kernel is not exactly symmetric and its group delay differs
%   from c+eps by a small amount. Up to three Newton steps calibrate eps
%   against the measured group delay at DC. The calibrated eps may leave
%   [-0.5,0.5) by a few 1e-3 samples (the window/sinc asymmetry is
%   O((eps/(F-1))^2)); info.eps_used and info.delay_residual_samples
%   record the realised value so the caller can report it.
%
%   info.c          : bulk delay in samples (integer, (F-1)/2)
%   info.centre     : sinc centre index (c + eps_used)
%   info.gd_dc      : measured group delay at DC (samples)
%   info.gd_error_dc: gd_dc - (c + eps_used), the residual delay error
%   info.eps_used   : the calibrated fractional offset actually realised
%   info.sum_k      : sum of the taps (DC gain)

if mod(F,2) ~= 1
    error('NS:FRAC:FODD', 'F must be odd so that the bulk delay is an integer.');
end
if eps_samples < -0.5 || eps_samples >= 0.5
    error('NS:FRAC:EPS', 'eps_samples must lie in [-0.5, 0.5).');
end

c = (F-1)/2;
w = kaiser(F, beta);
m = (0:F-1).';

eps_used = eps_samples;
k = zeros(F,1);
gd = 0;
for it = 1:4
    k = w .* sinc(m - c - eps_used);
    gd = ns_group_delay(k, 1e-4);
    err = gd - (c + eps_used);
    if abs(err) < 1e-13
        break;
    end
    eps_used = eps_used - err;
end
if eps_used < -0.55 || eps_used >= 0.55
    error('NS:FRAC:EPSDRIFT', ...
        'Calibrated fractional offset %g left the admissible range.', eps_used);
end

info = struct();
info.c = c;
info.centre = c + eps_used;
info.sum_k = sum(k);
info.gd_dc = gd;
info.gd_error_dc = gd - (c + eps_used);
info.eps_used = eps_used;
info.eps_requested = eps_samples;
info.delay_residual_samples = (c + eps_used) - (c + eps_samples);
end

% =======================================================================
function gd = ns_group_delay(k, dw)
%NS_GROUP_DELAY  Group delay of a real FIR at w = dw (rad/sample).
w = dw;
n = (0:numel(k)-1).';
H  = sum(k .* exp(-1j*w*n));
Hp = sum(k .* exp(-1j*(w+dw)*n));
Hm = sum(k .* exp(-1j*(w-dw)*n));
phase = angle(Hp) - angle(Hm);
if phase > pi,  phase = phase - 2*pi;  end
if phase < -pi, phase = phase + 2*pi; end
gd = -phase/(2*dw);
end
