function [m,v,w,info] = focus_denoise(r,tau,a)
% Coefficient MMSE with ONCE-only own evidence, Eqs.10,15,19,21,23.
assert(isscalar(tau) && isfinite(tau) && tau>0);
L = log(tau/(tau+a.sd2)) + abs(r).^2*(a.sd2/(tau*(tau+a.sd2)));
info = struct('bp_converged',true,'bp_steps',0);
if strcmp(a.kind,'MRF')
    po = sigm(L); % LIKELIHOOD only. No rho here.
    opt = struct('init','uniform','sweeps',a.bp_steps,'damp',0,'tol',1e-9,'rule','derived');
    if isempty(a.perm)
        [pin,~,bi] = focus_bp2d(po,a.alpha,a.beta,opt);
    else
        pin = zeros(size(po));
        z = reshape(po(a.perm),size(po));
        [q,~,bi] = focus_bp2d(z,a.alpha,a.beta,opt);
        pin(a.perm) = q(:);
    end
    info.bp_converged = bi.converged; info.bp_steps = bi.sweeps;
else
    pin = a.pin;
end
pin = min(max(pin,1e-12),1-1e-12);
w = sigm(L + log(pin)-log1p(-pin));
m1 = a.sd2/(tau+a.sd2)*r;
m = w.*m1;
v = w.*(a.sd2*tau/(a.sd2+tau)) + w.*(1-w).*abs(m1).^2;
assert(all(isfinite(m(:))) && all(isfinite(v(:))));
end

function p = sigm(x)
e = exp(-abs(x)); p = 1./(1+e); q = x<0; p(q) = e(q)./(1+e(q));
p = min(max(p,1e-12),1-1e-12);
end
