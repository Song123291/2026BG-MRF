function I = int_wrapped_normal(a, b, phic, sig, nphi)
% INT_WRAPPED_NORMAL  THE INTEGRAL OF THE WRAPPED GAUSSIAN OVER [a,b].
%
% THE DENSITY IS THE WRAPPED GAUSSIAN ABOUT THE CLUSTER AZIMUTH phic, WITH
% THE STANDARD DEVIATION sig, IN DEGREES:
%     p(u) = (1/(sig*sqrt(2*pi))) * sum_j exp(-((u+360j)^2)/(2 sig^2))
% AND IT IS NORMALISED BY THE 1/(sig*sqrt(2*pi)) FACTOR BECAUSE THE
% MIRRORED SUM COVERS THE WHOLE CIRCLE EXACTLY ONCE.
%
% THE INTERVAL IS SPLIT AT FIXED OFFSETS FROM THE PEAK, BECAUSE A NARROW
% PEAK INSIDE A WIDE INTERVAL IS MISSED BY A COARSE QUADRATURE; EVERY
% PIECE IS THEN QUADRATURED WITH GAUSS-LEGENDRE.
%
% a, b  the interval bounds in DEGREES, a <= b.
%
% THE FUNCTION IS PURELY SCALAR AND SELF-CONTAINED ON PURPOSE.

if b <= a
    I = 0;
    return;
end
off = [-3 -1 0 1 3];
cuts = [a b];
for q = 1:numel(off)
    c = phic + off(q)*sig;
    if c > a && c < b
        cuts(end+1) = c; %#ok<AGROW>
    end
end
cuts = sort(cuts);
[xg,wg] = gauss_legendre(nphi,-1,1);
normc = 1/(sig*sqrt(2*pi));
I = 0;
for s = 1:numel(cuts)-1
    s0 = cuts(s);  s1 = cuts(s+1);
    if s1 <= s0, continue; end
    mid = (s0+s1)/2;  wid = (s1-s0)/2;
    for j = 1:numel(xg)
        u = mid + wid*xg(j) - phic;
        acc = 0;
        for jj = -8:8
            acc = acc + exp(-((u + 360*jj)^2)/(2*sig^2));
        end
        I = I + wid*wg(j)*normc*acc;
    end
end
end
