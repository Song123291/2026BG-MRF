function test_anisotropic_bgmrf_package()
% Small-tree enumeration checks the entire public entry, not a duplicate BP.
pkg=fileparts(fileparts(mfilename('fullpath')));
addpath(fullfile(pkg,'algorithms','bgmrf'));
rng(4201); A=eye(3); y=[0.2+0.1i;0.7-0.2i;-0.1+0.4i]; tau=0.15;
c=struct('K',3,'Lg',1,'Tsweeps',1,'eta',-0.2,'beta_nu',0.2, ...
 'beta_tau',0,'v_act',0.25,'bp_maxit',300,'bp_tol',1e-12, ...
 'prior_bp_tol',1e-12,'prior_bp_maxit',300,'mode','full');
o=fun6_anisotropic_bgmrf_uamp_v1(y,A,tau,c);
vq=c.v_act+tau; ell=log(vq/(vq+c.v_act))+abs(y).^2*(1/vq-1/(vq+c.v_act));
s=2*(dec2bin(0:7,3)-'0')-1; S=sum(s,2); T=s(:,1).*s(:,2)+s(:,2).*s(:,3);
w=exp(-c.eta*S+c.beta_nu*T+s*ell/2); w=w/sum(w);
rho=((s+1)/2)'*w;
assert(max(abs(o.rho-rho))<1e-10,'node posterior differs from enumeration');
mu=c.v_act/(vq+c.v_act)*y; u=vq*c.v_act/(vq+c.v_act);
assert(norm(o.h_hat-rho.*mu)<1e-10);
vm=sum(rho.*(abs(mu).^2+u))/sum(rho);
assert(abs(o.v_after-vm)<1e-10,'slab EM mismatch');
w0=exp(-c.eta*S+c.beta_nu*T); w0=w0/sum(w0);
g=[S'*w0-S'*w; T'*w-T'*w0;0];
gf=[o.traj_g_eta;o.traj_g_nu;o.traj_g_delay];
assert(max(abs(g-gf))<2e-5,'complete-objective gradient mismatch');
assert(all(o.traj_dQ(isfinite(o.traj_dQ))>=-1e-8));
% Upper-box inward gradient: strong evidence drives eta down from its upper bound.
c.eta=3; c.beta_nu=0; c.mode='eta_only';
o2=fun6_anisotropic_bgmrf_uamp_v1(20*y,A,tau,c);
assert(o2.eta_after<o2.eta_used,'upper-bound inward step lost');
% Fixed mode and directional edge construction with arbitrary column order.
c.mode='fixed'; c.Tsweeps=3; c=rmfield(c,{'K','Lg'});
c.node_k=[1;0;2]; c.node_l=[0;0;0]; c.beta_nu=0.2; c.beta_tau=0.1;
o3=fun6_anisotropic_bgmrf_uamp_v1(y,A,tau,c);
assert(o3.graph.n_doppler==2&&o3.graph.n_delay==0);
assert(all(o3.traj_v_used==c.v_act)&&o3.v_after==c.v_act);
assert(all(o3.traj_eta_after==c.eta));
% Repeated columns average noise variance consistently.
o4=fun6_anisotropic_bgmrf_uamp_v1([y y],A,2*tau,c);
assert(norm(o3.h_hat-o4.h_hat)<1e-12);
% Independent BG analytic eta.
c.mode='bg_activity'; c.Tsweeps=1;
o5=fun6_anisotropic_bgmrf_uamp_v1(y,A,tau,c);
eta=max(-3,min(3,0.5*log((1-mean(o5.rho))/mean(o5.rho))));
assert(abs(eta-o5.eta_after)<1e-10);
assert(all(isfinite(o5.h_hat)));
fprintf('ANISOTROPIC_PACKAGE_TEST: PASS (enumeration, gradients, bounds, variance, fixed, coordinates, repeats, BG)\n');
end
