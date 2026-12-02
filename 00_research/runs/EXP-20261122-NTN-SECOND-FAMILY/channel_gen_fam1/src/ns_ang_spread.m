% identity_group: EST

function [AS_rad, AS_deg, mu_deg, lin_rms_deg] = ns_ang_spread(ang_deg, w)
%NS_ANG_SPREAD  Angular spread and mean angle, TR 38.901 V14.0.0 Annex A.
%   [AS_rad, AS_deg, mu_deg, lin_rms_deg] = ns_ang_spread(ang_deg, w)
%
%   Annex A, eq. (A-1) (printed p87):
%       AS = sqrt( -2 log | ( sum_n sum_m exp(j*phi_{n,m}) * P_{n,m} )
%                              / ( sum_n sum_m P_{n,m} ) | )
%   with P_{n,m} the power of the m-th subpath of the n-th path and
%   phi_{n,m} the subpath angle in radians. The mean angle is the circular
%   (vector) mean, arg of the same weighted resultant.
%
%   lin_rms_deg is the plain linear RMS of the wrapped deviations about the
%   circular mean; it is returned as a DIAGNOSTIC only, because (7.7-5)
%   explicitly requires the Annex A definition.

ang_rad = ang_deg(:) * pi/180;
w = w(:);
num = sum(w .* exp(1j*ang_rad));
den = sum(w);
r = abs(num) / den;
if r >= 1
    r = min(r, 1 - 1e-16);
end
AS_rad = sqrt(-2*log(r));
AS_deg = AS_rad * 180/pi;
mu_deg = mod(angle(num) * 180/pi, 360);

dev = mod(ang_deg(:) - mu_deg + 180, 360) - 180;
lin_rms_deg = sqrt(sum(w .* dev.^2) / sum(w));
end
