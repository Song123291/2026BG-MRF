function [m, v, w, aux] = stcs_bg_posterior(dpri, vpri, rho, sd2)
%STCS_BG_POSTERIOR  Posterior of ONE delay-Doppler coefficient under the
% Bernoulli-Gaussian prior of Eq.(10) with a PRIOR activity probability rho.
%
%   prior (Eq.(10)):  p(d|s) = CN(d;0,sigma_d^2) if s=+1 (active)
%                                 delta(d)      if s=-1 (inactive)
%   observation (Eq.(12)): dpri = d + w,  w ~ CN(0, vpri)   [E|w|^2 = vpri]
%   prior activity probability: P(s=+1) = rho, INDEPENDENT of the observation.
%       rho = 0.5 reproduces Eq.(15)'s pi_out exactly (the paper implicitly
%       assumes equal prior odds); rho != 0.5 is the general Bernoulli-
%       Gaussian prior with an activity probability that is NOT recomputed
%       from the current observation.
%
%   Posterior: p(d|dpri) ~ [ rho*CN(d;0,sd2) + (1-rho)*delta(d) ] * CN(d;dpri,vpri)
%
%   Outputs
%     m : posterior mean          E[d | dpri]
%     v : posterior variance      E[|d - E[d]|^2]
%     w : posterior weight of the ACTIVE component
%   aux.logZ1/logZ0 : the two component masses (log scale)
%
%   Variance convention: CN(x;mu,v) has v = E|x-mu|^2 (total complex power).
%
%   All exponentials are evaluated in LOG space: exp(-|dpri|^2/vpri) underflows
%   when vpri -> 0 (high SNR) and would produce 0*Inf = NaN.

if nargin < 4, sd2 = 1; end
if nargin < 3, rho = 0.5; end
d2 = abs(dpri(:)).^2;
logZ1 = -d2/(vpri + sd2) - log(pi*(vpri + sd2));   % p(dpri | s=+1)
logZ0 = -d2/vpri         - log(pi*vpri);           % p(dpri | s=-1)
lw1 = log(rho)   + logZ1;
lw0 = log(1-rho) + logZ0;
mx = max(lw1, lw0);
e1 = exp(lw1 - mx); e0 = exp(lw0 - mx);
w  = e1 ./ (e1 + e0);
m1 = (sd2/(vpri + sd2)) * dpri(:);                 % active-component mean
v1 = (sd2*vpri)/(vpri + sd2);                      % active-component variance
m = w .* m1;
v = w*v1 + w.*(1-w).*abs(m1).^2;                   % exact mixture variance
aux = struct('logZ1', logZ1, 'logZ0', logZ0, 'm1', m1, 'v1', v1);
end
