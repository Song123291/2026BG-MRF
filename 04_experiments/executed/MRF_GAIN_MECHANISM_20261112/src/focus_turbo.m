function out = focus_turbo(Y,X,tau,a)
% Unitary partial Fourier Turbo-CS; same linear module for ALL arms.
% Added guard policy is explicit and counted. No learning or truth input.
Q = numel(Y); [N,M] = size(Y);
F = @(D) fft(ifft(D,[],1),[],2)*sqrt(N/M);
FH = @(H) ifft(fft(H,[],1),[],2)*sqrt(M/N);
u = zeros(size(Y)); va = 1;
out = struct('hat',u,'rejected',0,'nonconv',0,'failed',false,'iters',0);
for t=1:30
    hp = F(u);
    vh = va*tau./(tau+va*abs(X).^2);
    hpost = hp + (va*conj(X)./(tau+va*abs(X).^2)).*(Y-X.*hp);
    vpostA = sum(vh(:))/Q;
    prec = 1/vpostA-1/va;
    if ~isfinite(prec) || prec<=0
        out.failed=true; return;
    end
    vb = 1/prec;
    r = vb*(FH(hpost)/vpostA-u/va);
    [m,v,~,bi] = focus_denoise(r,vb,a);
    out.hat=m; out.iters=t;
    out.nonconv=out.nonconv+~bi.bp_converged;
    vm=sum(v(:))/Q;
    if vm<=0 || ~isfinite(vm) || ~all(isfinite(m(:)))
        out.failed=true; return;
    end
    prec = 1/vm-1/vb;
    if ~isfinite(prec) || prec<=0
        out.rejected=out.rejected+1; continue;
    end
    vanew=1/prec;
    unew=vanew*(m/vm-r/vb);
    if ~isfinite(vanew) || ~all(isfinite(unew(:)))
        out.failed=true; return;
    end
    va=vanew; u=unew;
end
end
