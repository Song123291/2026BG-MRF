function [mom, info] = v3_hb_gig(p, a, b, opt)
% V3_HB_GIG -- THE TWO MOMENTS AND THE MODE OF THE GENERALISED INVERSE
% GAUSSIAN, BY TWO INDEPENDENT ALGORITHMS.
%
% IDENTITY: CONTINUOUS_REPAIR_V3_20261110 / HB
%
% =====================================================================
% THE DENSITY (THE STANDARD PARAMETRISATION, THE ONE THIS PROJECT USES)
% =====================================================================
%     f(x) propto x^(p-1) * exp(-(a*x + b/x)/2),   x > 0,  a > 0, b > 0.
% THE MOMENTS
%     E[x^r] = (b/a)^(r/2) * K_{p+r}(sqrt(a*b)) / K_p(sqrt(a*b)),
% HENCE (r = +1, r = -1)
%     E[x]   = sqrt(b/a) * K_{p+1}(sqrt(a*b)) / K_p(sqrt(a*b)),
%     E[1/x] = sqrt(a/b) * K_{p-1}(sqrt(a*b)) / K_p(sqrt(a*b)).
%
% =====================================================================
% TWO INDEPENDENT ROUTES (A DISAGREEMENT IS A FINDING)
% =====================================================================
%   ROUTE 1 (THE PRODUCTION ROUTE): THE CLOSED FORM, THE SCALED BESSEL
%     RATIO. NO QUADRATURE, NO INTEGRATION.
%   ROUTE 2 (THE INDEPENDENT ROUTE): A COMPOSITE GAUSS-LEGENDRE
%     QUADRATURE IN THE LOG COORDINATE t = log(x) - log(x0), WITH ITS
%     OWN MODE, ITS OWN WINDOW AND ITS OWN NODE/WEIGHT COMPUTATION (A
%     NEWTON ITERATION ON THE LEGENDRE POLYNOMIAL; NO TOOLBOX CALL).
%
% =====================================================================
% THE MODE: THREE DIFFERENT NUMBERS, AND THE DIFFERENCE MATTERS
% =====================================================================
%   THE MODE OF THE **DENSITY** (the stationary point of log f) IS
%       x_density = [(p-1) + sqrt((p-1)^2 + a*b)] / a.
%   THE MODE OF THE **p = 1** GIG (which is what the FROZEN CODE USES)
%       x_p1 = sqrt(b/a),
%   AND THEY ARE EQUAL **ONLY IF p = 1**. THE FROZEN CODE
%   fun4_hbprior_uamp_v2.m:65 USES x_p1 WHILE THE MODEL DECLARES
%   p = 1-nK, SO THE FROZEN VALUE IS NOT THE MODE OF THE DECLARED
%   CONDITIONAL. THE MODE OF THE **MEASURE-WEIGHTED** INTEGRAND (the
%   stationary point of the integrand AFTER THE CHANGE OF VARIABLE) IS A
%   THIRD NUMBER, x0 = [p + sqrt(p^2 + a*b)] / a; IT IS ONLY THE ORIGIN
%   OF THE QUADRATURE'S VARIABLE AND IS REPORTED SEPARATELY.
%   FOR THE RECORD, THE FORMULA sqrt(b/(a+2-2p)), WHICH THE PREVIOUS
%   ROUND CALLED "THE MODE OF THE DECLARED GIG", IS **NOT** THE MODE OF
%   THIS DENSITY (IT COINCIDES WITH x_density ONLY AT p = 1); IT IS
%   COMPUTED HERE AS 'the_v2_claim' SO THAT THE ERROR CAN BE QUANTIFIED
%   INSTEAD OF INHERITED.
%
% =====================================================================
% THE OUTPUT
% =====================================================================
%   mom  = [E[x^0]; E[x]; E[1/x]] = [1; E[x]; E[1/x]]  (ROUTE 1)
%   info: the closed form, the quadrature, their relative difference, the
%         three modes, and the RELATIVE GAP BETWEEN E[1/x] AND 1/E[x]
%         (JENSEN: E[1/x] >= 1/E[x]; THE GAP IS THE SIZE OF THE
%         "MUST USE E[1/gamma], NEVER 1/E[gamma]" ERROR).
if nargin < 4 || isempty(opt), opt = struct(); end
if ~isfield(opt,'delta'),    opt.delta = 60; end
if ~isfield(opt,'npanel'),  opt.npanel = 240; end
if ~isfield(opt,'nnode'),   opt.nnode = 10; end
if ~isfield(opt,'do_quad'), opt.do_quad = true; end
assert(isscalar(p) && isfinite(p), 'V3:HB_GIG_P', 'p must be a finite scalar');
assert(isscalar(a) && isfinite(a) && a > 0, 'V3:HB_GIG_A', 'a must be positive');
assert(isscalar(b) && isfinite(b) && b > 0, 'V3:HB_GIG_B', 'b must be positive');

ab = a*b;
% ---- ROUTE 1: THE CLOSED FORM (THE SCALED BESSEL RATIO) -------------------
z = sqrt(ab);
K0 = besselk(p,   z, 1);
K1 = besselk(p+1, z, 1);
Km = besselk(p-1, z, 1);
assert(isfinite(K0) && K0 > 0, 'V3:HB_GIG_NUM', ...
    'the Bessel ratio is not representable for p=%g a=%g b=%g', p, a, b);
closed = [1; (K1/K0)*sqrt(b/a); (Km/K0)*sqrt(a/b)];
assert(all(isfinite(closed)), 'V3:HB_GIG_NUM', ...
    'a closed-form moment is not finite for p=%g a=%g b=%g', p, a, b);

% ---- THE THREE MODES --------------------------------------------------------
% THE MODE OF THE **DENSITY** (THE STATIONARY POINT OF log f). THE FORM IS
% RATIONALISED FOR p < 1: THE DIRECT FORM (q+sqrt(q^2+ab))/a CANCELS TO
% ZERO WHEN |q| IS LARGE COMPARED WITH sqrt(a*b).
q_d = p-1;
disc_den = sqrt(q_d*q_d + ab);
if q_d >= 0
    x_density = (q_d + disc_den)/a;          % the mode of the density
else
    x_density = b/(disc_den - q_d);
end
x_p1      = sqrt(b/a);                     % the mode of the p = 1 GIG
disc_mw  = sqrt(p*p + ab);
if p < 0
    x_mw = b/(disc_mw - p);                % the mode of the measure-weighted integrand
else
    x_mw = (disc_mw + p)/a;
end
v2den = a + 2 - 2*p;
if v2den > 0
    x_v2claim = sqrt(b/v2den);
else
    x_v2claim = NaN;
end

% ---- ROUTE 2: THE INDEPENDENT QUADRATURE ------------------------------------
quad = [NaN; NaN; NaN]; relq = NaN; win = [NaN NaN];
if opt.do_quad
    A = a*x_mw; B = b/x_mw;
    g0 = @(t) v3_hb_expo(t, p, A, B);
    % THE WINDOW OF **EACH** MOMENT IS TAKEN AROUND **ITS OWN** MAXIMUM
    % (THE MAXIMUM OF g0(t)+r*t IS NOT AT t = 0 FOR r = +-1), AND THE
    % THREE WINDOWS ARE THEN MERGED, BECAUSE A COMMON DENOMINATOR IS WHAT
    % MAKES THE RATIO A MOMENT. **CUTTING THE r = +-1 MOMENTS AT THE
    % LEVEL OF THE r = 0 WINDOW BIASES THEM** (BY UP TO 17% IN THE
    % MODEL'S OWN REGION): THAT IS A DEFECT OF THE PREVIOUS ROUND'S
    % QUADRATURE, AND IT IS NOT REPEATED HERE.
    lo_all =  inf; hi_all = -inf;
    for r = [0 1 -1]
        tr = v3_hb_tpeak(p+r, a, ab, x_mw);
        gf = @(t) g0(t) + r*t;
        [lo,hi] = v3_hb_win(gf, tr, A, B, opt.delta);
        lo_all = min(lo_all,lo); hi_all = max(hi_all,hi);
    end
    lo = lo_all; hi = hi_all;
    [xg,wg] = v3_hb_legendre(opt.nnode);
    edges = linspace(lo,hi,opt.npanel+1);
    J = zeros(1,3); rs = [0 1 -1];
    for ir = 1:3
        r = rs(ir);
        acc = 0;
        for kk = 1:opt.npanel
            cc = 0.5*(edges(kk)+edges(kk+1));
            hh = 0.5*(edges(kk+1)-edges(kk));
            vv = exp(g0(cc + hh*xg) + r*(cc + hh*xg));
            vv(~isfinite(vv)) = 0;
            acc = acc + hh*sum(wg.*vv);
        end
        J(ir) = acc;
    end
    assert(all(J>0), 'V3:HB_GIG_J', 'a quadrature integral was not positive');
    lg = [0; log(x_mw) + log(J(2)) - log(J(1)); -log(x_mw) + log(J(3)) - log(J(1))];
    quad = exp(lg);
    relq = abs(quad-closed)./max(abs(closed),realmin);
    win = [lo hi];
end

% ---- THE JENSEN GAP: E[1/x] VERSUS 1/E[x] ----------------------------------
jensen_rel = (closed(3) - 1/closed(2)) / max(abs(closed(3)),realmin);

mom = closed;
info = struct('the_p',p,'the_a',a,'the_b',b,'the_z',z, ...
    'the_closed',closed,'the_quad',quad,'the_rel_quad_vs_closed',relq, ...
    'the_x_density',x_density,'the_x_p1',x_p1,'the_x_measure',x_mw, ...
    'the_x_v2claim',x_v2claim, ...
    'the_rel_p1_vs_density', abs(x_p1-x_density)/max(abs(x_density),realmin), ...
    'the_rel_v2claim_vs_density', abs(x_v2claim-x_density)/max(abs(x_density),realmin), ...
    'the_jensen_rel_gap',jensen_rel, ...
    'the_window',win, ...
    'the_method','the closed-form scaled Bessel ratio (route 1)');
end
% =========================================================================
function y = v3_hb_expo(t, p, A, B)
% THE EXPONENT OF THE MEASURE-WEIGHTED INTEGRAND IN THE LOG COORDINATE,
% IN THE CANCELLATION-FREE expm1 FORM:
%     g0(t) = p*t - ( A*expm1(t) + B*expm1(-t) ) / 2.
% THE cosh/sinh FORM WAS OBSERVED (IN AN EARLIER ROUND) TO RETURN A HUGE
% POSITIVE EXPONENT AT A LARGE t; THE expm1 FORM DOES NOT.
y = -Inf*ones(size(t));
m = abs(t) <= 700;
if any(m(:))
    s = t(m);
    y(m) = p*s - (A*expm1(s) + B*expm1(-s))/2;
end
y(~isfinite(y)) = -Inf;
end
% =========================================================================
function t = v3_hb_tpeak(q, a, ab, x_mw)
% THE POSITION t (IN THE LOG COORDINATE t = log(x/x_mw)) OF THE MAXIMUM OF
% THE MEASURE-WEIGHTED INTEGRAND OF THE MOMENT OF ORDER r, I.E. THE ROOT OF
%     d/dt [ p*t + r*t - (A e^t + B e^{-t})/2 ] = 0,
% WITH q = p+r:
%     A e^t - B e^{-t} = 2q   =>   A u^2 - 2q u - B = 0 (u = e^t, ABSOLUTE)
%     u = (q + sqrt(q^2+A*B))/A.
% THE q < 0 BRANCH USES THE CANCELLATION-FREE FORM b/(sqrt(q^2+ab)-q).
% THE RESULT IS THEN SHIFTED INTO THE QUADRATURE'S COORDINATE.
if q >= 0
    u = (q + sqrt(q*q+ab))/a;
else
    u = (ab/a)/(sqrt(q*q+ab)-q);
end
t = log(u/x_mw);
end
% =========================================================================
function [lo,hi] = v3_hb_win(gfun, tmode, A, B, delta)
% THE WINDOW WHERE THE CONCAVE EXPONENT gfun(t) STAYS WITHIN `delta` NATS
% OF ITS MAXIMUM (WHICH IS AT t = tmode). THE TWO ROOTS ARE FOUND BY
% BRACKETING AND BISECTION. gfun IS CONCAVE (gfun'' < 0).
target = gfun(tmode) - delta;
% ---- the right root -----------------------------------------------------
hi = tmode + max(1, log(2*delta/max(A,realmin))+1);
guard = 0;
while gfun(hi) > target && guard < 400
    hi = 2*hi - tmode + 1; guard = guard + 1;
end
a = tmode; b = hi;
for k=1:200
    m = 0.5*(a+b);
    if gfun(m) > target, a = m; else, b = m; end
    if b-a <= 1e-12*max(1,abs(b)), break; end
end
hi = b;
% ---- the left root ------------------------------------------------------
lo = tmode - max(1, log(2*delta/max(B,realmin))+1);
guard = 0;
while gfun(lo) > target && guard < 400
    lo = 2*lo - tmode - 1; guard = guard + 1;
end
a = lo; b = tmode;
for k=1:200
    m = 0.5*(a+b);
    % ON THE LEFT SIDE gfun IS **INCREASING** (ITS MAXIMUM IS AT tmode):
    % IF gfun(m) IS AT OR BELOW THE TARGET, THE ROOT IS TO THE RIGHT OF m
    % (a = m); OTHERWISE IT IS TO THE LEFT (b = m). **THE TWO BRANCHES
    % MUST NOT BE SWAPPED** (THE PREVIOUS ROUND'S WINDOW FUNCTION HAS
    % THEM SWAPPED, WHICH CUTS THE LEFT HALF OF THE PEAK OFF).
    if gfun(m) <= target, a = m; else, b = m; end
    if b-a <= 1e-12*max(1,abs(b)), break; end
end
lo = b;
end
% =========================================================================
function [xg,wg] = v3_hb_legendre(n)
% THE GAUSS-LEGENDRE NODES AND WEIGHTS ON [-1,1], BY THE NEWTON ITERATION
% ON THE LEGENDRE POLYNOMIAL (AN INDEPENDENT IMPLEMENTATION: NO TOOLBOX
% FUNCTION IS CALLED).
assert(n>=2 && mod(n,2)==0, 'V3:HB_LEG', 'the node count must be even and at least 2');
xg = zeros(n,1); wg = zeros(n,1);
m = (n+1)/2;
for i=1:m
    z = cos(pi*(i-0.25)/(n+0.5));
    dp = 0;
    for it=1:100
        p1 = 1; p2 = 0;
        for j=1:n
            p3 = p2; p2 = p1;
            p1 = ((2*j-1)*z*p2 - (j-1)*p3)/j;
        end
        dp = n*(z*p1-p2)/(z*z-1);
        dz = p1/dp;
        z = z - dz;
        if abs(dz) <= 1e-15, break; end
    end
    xg(i) = -z; xg(n+1-i) = z;
    w = 2/((1-z*z)*dp*dp);
    wg(i) = w; wg(n+1-i) = w;
end
end
