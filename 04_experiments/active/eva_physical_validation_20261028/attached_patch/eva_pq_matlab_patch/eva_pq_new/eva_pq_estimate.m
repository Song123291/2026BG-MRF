function result = eva_pq_estimate(y, sigma2, G, C, mode)
% EVA_PQ_ESTIMATE: same UAMP likelihood + BG evidence + optional Ising BP.
% mode='BG', 'IsoMRF', 'AniMRF' ; output excludes all ground truth.
assert(isvector(y) && numel(y)==G.P && iscolumn(y),'EVA:EST_Y');
assert(isscalar(sigma2) && isfinite(sigma2) && sigma2>0);
assert(G.P<G.Q && isequal(size(G.A),[G.P,G.Q]),'EVA:EST_DIM');
switch lower(mode)
    case 'bg'
        E=zeros(0,2); beta=zeros(0,1);
    case 'isomrf'
        E=[G.E_delay;G.E_doppler];
        beta=C.beta_iso*ones(size(E,1),1);
    case 'animrf'
        E=[G.E_delay;G.E_doppler];
        beta=[C.beta_delay*ones(size(G.E_delay,1),1); ...
              C.beta_doppler*ones(size(G.E_doppler,1),1)];
    otherwise
        error('EVA:MODE','Unknown mode: %s', mode);
end
% Based on the source R2 UAMP/BG module, but independent NEW experimental arm:
% UAMP interface is scalar variance and the same BP log-odds equations.
r=G.U'*y;
B=G.Arot;
lam=G.lambda;
Q=G.Q; P=G.P;
v_act=C.v_act;
prior_logit=log(C.prior_active/(1-C.prior_active));
h0=prior_logit*ones(Q,1); % NOT calibrated between beta models
h=complex(zeros(Q,1)); vh=max(v_act*C.prior_active,1e-12);
g=complex(zeros(P,1));
prevV=zeros(Q,1);
relHist=nan(C.T,1); bpResidual=nan(C.T,1);
for t=1:C.T
    vp=max(vh*lam,1e-14);
    p=B*h-vp.*g;
    tg=1./(vp+sigma2);
    gNew=tg.*(r-p);
    % First-order damping on Onsager/residual vector.
    g=(1-C.posterior_damping)*gNew+C.posterior_damping*g;
    vq=Q/max(real(lam'*tg),eps);
    q=h+vq*(B'*g);
    logLR=log(vq/(vq+v_act)) ...
         + abs(q).^2*(1/vq - 1/(vq+v_act));
    if isempty(E)
        rho=eva_pq_sigmoid(logLR+h0);
        bpResidual(t)=0;
    else
        [rho,bpResidual(t)]=eva_pq_bp(logLR,E,beta,Q,h0, ...
            C.bp_damping,C.bp_maxit,C.bp_tol);
    end
    muAct=(v_act/(vq+v_act))*q;
    varAct=vq*v_act/(vq+v_act);
    hNew=rho.*muAct;
    vhNew=max(rho.*(varAct+abs(muAct).^2)-abs(hNew).^2,1e-12);
    if t>1
        vhNew=(1-C.posterior_damping)*vhNew+C.posterior_damping*prevV;
    end
    prevV=vhNew;
    relHist(t)=norm(hNew-h)/max(norm(hNew),eps);
    h=(1-C.posterior_damping)*hNew+C.posterior_damping*h;
    vh=mean(vhNew);
end
result=struct('h_hat',h,'rho',rho,'iters',C.T, ...
    'rel',relHist,'bp_residual',bpResidual, ...
    'mode',mode,'beta_delay',0,'beta_doppler',0, ...
    'posterior_mean_sparsity',mean(rho));
if strcmpi(mode,'IsoMRF')
    result.beta_delay=C.beta_iso; result.beta_doppler=C.beta_iso;
elseif strcmpi(mode,'AniMRF')
    result.beta_delay=C.beta_delay; result.beta_doppler=C.beta_doppler;
end
end

function p=eva_pq_sigmoid(x)
% stable logistic
p=zeros(size(x)); idx=x>=0;
p(idx)=1./(1+exp(-x(idx)));
ex=exp(x(~idx)); p(~idx)=ex./(1+ex);
end

function [rho, finalResidual]=eva_pq_bp(logLR,E,kapE,Q,h0,damping,maxit,tol)
% Port of R2 bp_core_field_local, now with edge-specific beta.
nE=size(E,1); src=E(:,1); dst=E(:,2);
mfw=zeros(nE,1); mbk=zeros(nE,1); msum=zeros(Q,1);
finalResidual=Inf;
for it=1:maxit
    Afw=logLR(src)+h0(src)+msum(src)-mbk;
    Abk=logLR(dst)+h0(dst)+msum(dst)-mfw;
    nfw=eva_pq_lse(kapE+Afw,-kapE)-eva_pq_lse(Afw-kapE,kapE);
    nbk=eva_pq_lse(kapE+Abk,-kapE)-eva_pq_lse(Abk-kapE,kapE);
    nfw=max(min(nfw,40),-40); nbk=max(min(nbk,40),-40);
    nfw=damping*mfw+(1-damping)*nfw;
    nbk=damping*mbk+(1-damping)*nbk;
    finalResidual=max(abs([nfw-mfw;nbk-mbk]));
    msum=msum+accumarray(dst,nfw-mfw,[Q,1]) ...
              +accumarray(src,nbk-mbk,[Q,1]);
    mfw=nfw; mbk=nbk;
    if finalResidual<=tol, break; end
end
rho=eva_pq_sigmoid(logLR+h0+msum);
end

function z=eva_pq_lse(a,b)
m=max(a,b); z=m+log(exp(a-m)+exp(b-m));
end
