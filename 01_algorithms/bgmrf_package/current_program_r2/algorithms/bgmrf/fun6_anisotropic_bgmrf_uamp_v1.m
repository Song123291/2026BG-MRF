function out=fun6_anisotropic_bgmrf_uamp_v1(Y,A,sigma2,cfg)
% Self-contained anisotropic UAMP/BG/Ising approximate GEM.
% Y: P x repeats, A: P x Q, sigma2: per-repeat complex noise variance.
% cfg.node_k/node_l match A columns, or cfg.K/Lg specify delay-fast order.
% Learn eta,beta_nu,beta_tau,v; known noise variance stays fixed.
% Model log p(s)=-eta*sum(s)+beta_nu*Tnu+beta_tau*Ttau-logZ; +1 active.
% *_used produced h_hat; *_after are the next-sweep parameter values.
% Bethe logZ is approximate on cycles. See docs/ANISOTROPIC_MRF_ZH.md.
if nargin<4, cfg=struct(); end
validateattributes(A,{'numeric'},{'2d','nonempty','finite'});
validateattributes(Y,{'numeric'},{'2d','nonempty','finite'});
validateattributes(sigma2,{'numeric'},{'scalar','real','positive','finite'});
[P,Q]=size(A); assert(size(Y,1)==P,'ANPK:DIM','Y/A rows differ');
D=struct('Tsweeps',30,'eta',0.4,'beta_nu',0.3,'beta_tau',0.3, ...
 'v_act',0.0236921,'eta_box',[-3 3],'beta_box',[0 0.6], ...
 'v_box',[1e-6 1],'mode','full','damp',0.1,'em_damping',1, ...
 'em_mass_floor',1e-3,'bp_maxit',30,'bp_tol',1e-6,'bp_damping',0.1, ...
 'prior_bp_maxit',120,'prior_bp_tol',1e-9,'fd_step',1e-3, ...
 'direction_step_max',0.05,'backtrack_max',5);
f=fieldnames(D); for j=1:numel(f), if ~isfield(cfg,f{j}), cfg.(f{j})=D.(f{j}); end, end
for nm={'Tsweeps','bp_maxit','prior_bp_maxit','backtrack_max'}
 validateattributes(cfg.(nm{1}),{'numeric'},{'scalar','integer','positive','finite'});
end
for nm={'eta_box','beta_box','v_box'}
 b=cfg.(nm{1}); assert(isnumeric(b)&&isreal(b)&&numel(b)==2&&all(isfinite(b))&&b(1)<b(2),'ANPK:BOX','Invalid box');
 cfg.(nm{1})=reshape(b,1,2);
end
assert(cfg.beta_box(1)>=0&&cfg.v_box(1)>0,'ANPK:BOX','Invalid ranges');
for nm={'damp','em_damping','bp_damping'}
 x=cfg.(nm{1}); assert(isscalar(x)&&isfinite(x)&&x>=0&&x<=1,'ANPK:DAMP','Invalid damping');
end
assert(cfg.bp_damping<1,'ANPK:DAMP','BP damping must be <1');
for nm={'bp_tol','prior_bp_tol','fd_step','direction_step_max','em_mass_floor','v_act'}
 validateattributes(cfg.(nm{1}),{'numeric'},{'scalar','real','positive','finite'});
end
for nm={'eta','beta_nu','beta_tau'}
 validateattributes(cfg.(nm{1}),{'numeric'},{'scalar','real','finite'});
end
assert(cfg.v_act>=cfg.v_box(1)&&cfg.v_act<=cfg.v_box(2),'ANPK:V','Initial v outside box');
if isfield(cfg,'node_k')&&isfield(cfg,'node_l')
 k=cfg.node_k(:); l=cfg.node_l(:);
else
 assert(isfield(cfg,'K')&&isfield(cfg,'Lg'),'ANPK:COORD','Supply node_k/node_l or K/Lg');
 validateattributes(cfg.K,{'numeric'},{'scalar','integer','positive','finite'});
 validateattributes(cfg.Lg,{'numeric'},{'scalar','integer','positive','finite'});
 assert(cfg.K*cfg.Lg==Q,'ANPK:GRID','K*Lg differs from Q');
 k=kron((0:cfg.K-1)',ones(cfg.Lg,1)); l=repmat((0:cfg.Lg-1)',cfg.K,1);
end
assert(numel(k)==Q&&numel(l)==Q&&all(isfinite(k))&&all(isfinite(l))&& ...
 all(k==fix(k))&&all(l==fix(l))&&size(unique([k l],'rows'),1)==Q,'ANPK:COORD','Invalid coordinates');
En=zeros(0,2); El=zeros(0,2);
for i=1:Q
 j=find(k==k(i)+1 & l==l(i)); En=[En; [repmat(i,numel(j),1) j]]; %#ok<AGROW>
 j=find(k==k(i) & l==l(i)+1); El=[El; [repmat(i,numel(j),1) j]]; %#ok<AGROW>
end
G=struct('doppler_edges',En,'delay_edges',El,'n_doppler',size(En,1),'n_delay',size(El,1));
C=struct('Q',Q,'T_budget',cfg.Tsweeps);
C.learn_spec=struct('eta_init',cfg.eta,'beta_init',cfg.beta_nu, ...
 'eta_box',cfg.eta_box,'beta_box',cfg.beta_box,'v_init',cfg.v_act, ...
 'outer_max',cfg.Tsweeps,'fd_step',cfg.fd_step,'direction_step_max',cfg.direction_step_max, ...
 'backtrack_max',cfg.backtrack_max,'prior_bp_maxit',cfg.prior_bp_maxit, ...
 'prior_bp_tol',cfg.prior_bp_tol,'bp_damping_prior',cfg.bp_damping, ...
 'post_bp_maxit',cfg.bp_maxit,'post_bp_tol',cfg.bp_tol,'epsQ',1e-10, ...
 'objective','-eta*Spost+beta_nu*Tnu_post+beta_tau*Ttau_post-logZ_Bethe');
C.gates=struct('pair_node_consistency',1e-8,'kkt_residual',1e-8); C.runtime=cfg;
obs=struct('A',A,'y',mean(Y,2),'tau',sigma2/size(Y,2));
out=fa_learn_arm_v1(C,G,obs,cfg.mode,[cfg.eta;cfg.beta_nu;cfg.beta_tau]);
out.beta_tau_used=out.beta_delay_used; out.beta_tau_after=out.beta_delay_after;
out.tau_eff=obs.tau; out.graph=G; out.algorithm_version='ANISOTROPIC_BGMRF_UAMP_GEM_PACKAGE_V1';
out.state=struct('rho',out.rho); out.cost=out.wall_s;
end

function O=fa_learn_arm_v1(C,G,obs,mode,theta0)
% FA_LEARN_ARM_V1 -- the FULL-ADAPTIVE coupling learning arm.
%
% mode = 'full'         the MAIN arm: eta, beta_nu and beta_delay are
%                       learned online (together) and v is learned by
%                       the EM step
%        'eta_only'     eta is learned, the couplings stay at 0.3/0.3
%                       (the INTERNAL control: the sparse bias alone)
%        'bg_activity'  eta is learned, the couplings stay at 0/0
%                       (the INTERNAL control: an activity-rate
%                       adaptive INDEPENDENT BG, with the ANALYTIC
%                       M step, which is the exact maximiser of the
%                       complete objective when beta = 0)
%        'fixed'        nothing is learned (the FROZEN MRF reference)
%
% THE ORDER INSIDE ONE OUTER ROUND (the instruction's binding):
%   1. the posterior h/rho are computed with theta_USED and v_USED;
%   2. the v-EM and the prior M step use THAT E-step statistic;
%   3. the result is used by the NEXT round.
% The parameter that produced the final h_hat is recorded SEPARATELY
% (eta_used and the two betas_used) and the post-M-step values are
% recorded as well: the "after" values never masquerade as the values
% that produced the estimate.
%
% The M step may be SKIPPED (a BP that does not converge, an invalid
% objective, the KKT criterion, the backtracking budget); the reason is
% always recorded. "Learning is allowed" does NOT mean that every one
% of the four quantities changes in every case and every round.
Ct=C.runtime;
Ct.T_max=C.T_budget; Ct.snapshots=C.T_budget;
Ct.learn_field=false; Ct.learn_coupling=false; Ct.learn_noise=false;
A=obs.A; y=obs.y; tau=obs.tau;
[P,Q]=size(A);
E=[G.doppler_edges; G.delay_edges];
nd=G.n_doppler; nl=G.n_delay;
switch mode
    case 'full'
        learn=[true true true];
    case 'eta_only'
        learn=[true false false];
    case 'bg_activity'
        learn=[true false false];
    case 'fixed'
        learn=[false false false];
    otherwise
        error('FA:LEARN','unknown mode %s',mode);
end
if nargin>=5 && ~isempty(theta0)
    theta=theta0(:);
else
    theta=[C.learn_spec.eta_init; C.learn_spec.beta_init; C.learn_spec.beta_init];
end
if strcmp(mode,'bg_activity')
    theta(2)=0; theta(3)=0;
end
if strcmp(mode,'eta_only')
    theta(2)=C.learn_spec.beta_init; theta(3)=C.learn_spec.beta_init;
end
box=[C.learn_spec.eta_box; C.learn_spec.beta_box; C.learn_spec.beta_box];
theta=min(max(theta,box(:,1)),box(:,2));
[U,Al,lambda]=tud_transform(A);
R=U'*y;
v=C.learn_spec.v_init; h=zeros(Q,1); vh=v; g=zeros(P,1);
vv_prev=[];
nT=C.T_budget;
% the trajectory (one row per outer round)
tr_sweep=nan(nT,1);
tr_eta_used=nan(nT,1); tr_bn_used=nan(nT,1); tr_bd_used=nan(nT,1); tr_v_used=nan(nT,1);
tr_eta_after=nan(nT,1); tr_bn_after=nan(nT,1); tr_bd_after=nan(nT,1); tr_v_after=nan(nT,1);
tr_accept=nan(nT,1); tr_reason=cell(nT,1);
tr_Qold=nan(nT,1); tr_Qtrial=nan(nT,1); tr_dQ=nan(nT,1); tr_kkt=nan(nT,1);
tr_g_eta=nan(nT,1); tr_g_nu=nan(nT,1); tr_g_dl=nan(nT,1);
tr_ge_eta=nan(nT,1); tr_ge_nu=nan(nT,1); tr_ge_dl=nan(nT,1);
tr_bp_post=nan(nT,1); tr_n_neg=nan(nT,1); tr_cons=nan(nT,1);
tr_Spost=nan(nT,1); tr_rhobar=nan(nT,1);
tr_touch=nan(nT,1);   % the number of coordinates at a bound after the step
n_bp_prior=0; n_bp_prior_iter=0; n_bp_post=0; n_bp_post_iter=0;
n_mstep=0; n_skip=0; n_backtrack_total=0; n_accepted_decrease=0;
n_update_eta=0; n_update_nu=0; n_update_dl=0; n_update_v=0;
n_touch_eta=0; n_touch_nu=0; n_touch_dl=0;
skip_reason={};
eta_used=theta(1); bn_used=theta(2); bd_used=theta(3); v_used=v;
t_start=tic;
for t=1:nT
    tr_sweep(t)=t;
    eta_used=theta(1); bn_used=theta(2); bd_used=theta(3); v_used=v;
    tr_eta_used(t)=eta_used; tr_bn_used(t)=bn_used; tr_bd_used(t)=bd_used; tr_v_used(t)=v_used;
    kapE=[bn_used*ones(nd,1); bd_used*ones(nl,1)];
    h0=-2*eta_used*ones(Q,1);
    L=tud_uamp_linear(R,Al,lambda,h,vh,tau,struct('mode','trace','g_init',g));
    g=L.g; q=L.q_hat; vq=L.vq;
    ell=-log(vq+v)-abs(q).^2/(vq+v)+log(vq)+abs(q).^2/vq;
    bp=fa_learn_bp(ell,E,kapE,Q,h0,Ct.bp_damping,Ct.bp_maxit,Ct.bp_tol);
    n_bp_post=n_bp_post+1; n_bp_post_iter=n_bp_post_iter+bp.iters;
    rho=bp.rho;
    tr_bp_post(t)=double(bp.converged);
    mu=(v/(vq+v))*q; u=vq*v/(vq+v);
    hn=rho.*mu; vv=rho.*(u+abs(mu).^2)-abs(hn).^2; vv=max(vv,1e-12);
    if isempty(vv_prev), vv_prev=vv; else
        vv=max((1-Ct.damp)*vv+Ct.damp*vv_prev,1e-12);
    end
    vv_prev=vv;
    h=hn; vh=mean(vv);
    if strcmp(mode,'fixed'), v_new=v; else, [v_new,mi]=tud_emv(rho,mu,u,v,Ct); end
    % the E-step statistics (FIXED during the M step)
    S_post=sum(2*rho-1);
    Tpost=[S_post; sum(bp.pair_mean(1:nd)); sum(bp.pair_mean(nd+1:end))];
    tr_Spost(t)=S_post; tr_rhobar(t)=mean(rho);
    [~,cons,n_neg]=fa_pair_beliefs(bp,E,kapE);
    tr_cons(t)=cons; tr_n_neg(t)=n_neg;
    % the M step
    theta_new=theta; mok=false; info=struct();
    if ~any(learn)
        tr_accept(t)=NaN; tr_reason{t}='the fixed reference: no M step';
    elseif ~bp.converged
        n_skip=n_skip+1; tr_accept(t)=0;
        tr_reason{t}='the posterior BP did not converge: no M step';
        skip_reason{end+1}='the posterior BP did not converge';
    else
        if strcmp(mode,'bg_activity')
            % the ANALYTIC M step: with beta = 0 the complete objective is
            % concave in eta and its maximiser is eta = 0.5*log((1-rho_bar)/rho_bar)
            rhobar=mean(rho);
            if rhobar<=0
                eta_new=C.learn_spec.eta_box(2);
            elseif rhobar>=1
                eta_new=C.learn_spec.eta_box(1);
            else
                eta_new=0.5*log((1-rhobar)/rhobar);
            end
            eta_new=min(max(eta_new,C.learn_spec.eta_box(1)),C.learn_spec.eta_box(2));
            theta_new=theta; theta_new(1)=eta_new;
            mok=true; n_mstep=n_mstep+1; tr_accept(t)=1;
            tr_reason{t}='the analytic M step (the exact maximiser for beta = 0)';
            tr_Qold(t)=NaN; tr_Qtrial(t)=NaN; tr_dQ(t)=NaN; tr_kkt(t)=NaN;
        else
            [theta_new,mok,info]=fa_mstep(C,E,nd,nl,theta,Tpost,learn);
            n_bp_prior=n_bp_prior+info.n_bp; n_bp_prior_iter=n_bp_prior_iter+info.n_bp_iter;
            tr_Qold(t)=info.Qold; tr_Qtrial(t)=info.Qtrial; tr_dQ(t)=info.dQ;
            tr_kkt(t)=info.kkt; tr_reason{t}=info.reason;
            if numel(info.g)==3
                tr_g_eta(t)=info.g(1); tr_g_nu(t)=info.g(2); tr_g_dl(t)=info.g(3);
            end
            if numel(info.g_edge)==3
                tr_ge_eta(t)=info.g_edge(1); tr_ge_nu(t)=info.g_edge(2); tr_ge_dl(t)=info.g_edge(3);
            end
            if mok
                n_mstep=n_mstep+1; tr_accept(t)=1;
                n_backtrack_total=n_backtrack_total+info.n_backtrack;
                if isfinite(info.dQ) && info.dQ<0, n_accepted_decrease=n_accepted_decrease+1; end
            else
                n_skip=n_skip+1; tr_accept(t)=0;
                skip_reason{end+1}=info.reason;
            end
        end
    end
    % the bound hits
    touch=0;
    for d=1:3
        if learn(d)
            if abs(theta_new(d)-box(d,1))<=1e-12 || abs(theta_new(d)-box(d,2))<=1e-12
                touch=touch+1;
            end
        end
    end
    tr_touch(t)=touch;
    if touch>=1
        if learn(1) && (abs(theta_new(1)-box(1,1))<=1e-12 || abs(theta_new(1)-box(1,2))<=1e-12), n_touch_eta=n_touch_eta+1; end
        if learn(2) && (abs(theta_new(2)-box(2,1))<=1e-12 || abs(theta_new(2)-box(2,2))<=1e-12), n_touch_nu=n_touch_nu+1; end
        if learn(3) && (abs(theta_new(3)-box(3,1))<=1e-12 || abs(theta_new(3)-box(3,2))<=1e-12), n_touch_dl=n_touch_dl+1; end
    end
    % the actual updates
    if theta_new(1)~=theta(1), n_update_eta=n_update_eta+1; end
    if theta_new(2)~=theta(2), n_update_nu=n_update_nu+1; end
    if theta_new(3)~=theta(3), n_update_dl=n_update_dl+1; end
    if v_new~=v, n_update_v=n_update_v+1; end
    tr_eta_after(t)=theta_new(1); tr_bn_after(t)=theta_new(2); tr_bd_after(t)=theta_new(3);
    tr_v_after(t)=v_new;
    theta=theta_new; v=v_new;
end
O=struct('arm',mode,'h_hat',h,'rho',rho,'iters',nT, ...
    'stop_reason','fixed-budget-end (the frozen engine''s own stop reason is inside the trajectory)', ...
    'wall_s',toc(t_start), ...
    'eta_used',eta_used,'beta_nu_used',bn_used,'beta_delay_used',bd_used,'v_used',v_used, ...
    'eta_after',theta(1),'beta_nu_after',theta(2),'beta_delay_after',theta(3),'v_after',v, ...
    'theta_final',theta, ...
    'traj_sweep',tr_sweep, ...
    'traj_eta_used',tr_eta_used,'traj_beta_nu_used',tr_bn_used, ...
    'traj_beta_delay_used',tr_bd_used,'traj_v_used',tr_v_used, ...
    'traj_eta_after',tr_eta_after,'traj_beta_nu_after',tr_bn_after, ...
    'traj_beta_delay_after',tr_bd_after,'traj_v_after',tr_v_after, ...
    'traj_accept',tr_accept,'traj_reason',{tr_reason}, ...
    'traj_Qold',tr_Qold,'traj_Qtrial',tr_Qtrial,'traj_dQ',tr_dQ,'traj_kkt',tr_kkt, ...
    'traj_g_eta',tr_g_eta,'traj_g_nu',tr_g_nu,'traj_g_delay',tr_g_dl, ...
    'traj_ge_eta',tr_ge_eta,'traj_ge_nu',tr_ge_nu,'traj_ge_delay',tr_ge_dl, ...
    'traj_bp_post_converged',tr_bp_post,'traj_n_neg',tr_n_neg,'traj_consistency',tr_cons, ...
    'traj_S_post',tr_Spost,'traj_rho_bar',tr_rhobar,'traj_touch',tr_touch, ...
    'n_mstep',n_mstep,'n_skip',n_skip,'n_backtrack',n_backtrack_total, ...
    'n_accepted_decrease',n_accepted_decrease, ...
    'n_update_eta',n_update_eta,'n_update_beta_nu',n_update_nu, ...
    'n_update_beta_delay',n_update_dl,'n_update_v',n_update_v, ...
    'n_touch_eta',n_touch_eta,'n_touch_beta_nu',n_touch_nu,'n_touch_beta_delay',n_touch_dl, ...
    'n_bp_prior',n_bp_prior,'n_bp_prior_iterations',n_bp_prior_iter, ...
    'n_bp_post',n_bp_post,'n_bp_post_iterations',n_bp_post_iter, ...
    'skip_reasons',{skip_reason}, ...
    'learn',learn, ...
    'identity',['FA_LEARN_' upper(mode)], ...
    'config',struct('eta_init',C.learn_spec.eta_init,'beta_init',C.learn_spec.beta_init, ...
        'eta_box',C.learn_spec.eta_box,'beta_box',C.learn_spec.beta_box, ...
        'v_init',C.learn_spec.v_init,'fd_step',C.learn_spec.fd_step, ...
        'prior_bp_maxit',C.learn_spec.prior_bp_maxit,'prior_bp_tol',C.learn_spec.prior_bp_tol, ...
        'post_bp_maxit',C.learn_spec.post_bp_maxit,'post_bp_tol',C.learn_spec.post_bp_tol, ...
        'outer_max',C.learn_spec.outer_max,'backtrack_max',C.learn_spec.backtrack_max, ...
        'epsQ',C.learn_spec.epsQ,'kkt_residual',C.gates.kkt_residual, ...
        'objective',C.learn_spec.objective));
end


function [theta_new,ok,info]=fa_mstep(C,E,nd,nl,theta,Tpost,learn)
% FA_MSTEP -- ONE M step of the full-adaptive coupling learning.
%
% THE COMPLETE OBJECTIVE is used everywhere: the base point, the three
% difference sides and the trial call fa_objective with the SAME fixed
% E-step statistics (S_post, T_post_nu, T_post_delay) and with the
% PROJECTED parameters. The h0 = -2*eta is rebuilt for every candidate.
%
% THE ACCEPTANCE: the trial is accepted iff
%     Qtrial >= Qold - epsQ,   epsQ = 1e-10*max(1,abs(Qold)).
% A decrease beyond epsQ is REJECTED and the step is backtracked; an
% accepted decrease beyond epsQ raises an error (it is never repaired
% silently). The previous rule (comparing the trial logZ with the
% COMPLETE objective of the base) is not used anywhere.
%
% THE DIRECTION: the PROJECTED gradient of the maximisation over the
% box (the box only restricts the walk direction) and the KKT residual
% decides whether a step is needed at all.
%
% learn is a 3-vector of logicals: [eta, beta_nu, beta_delay].
info=struct('Qold',NaN,'Qtrial',NaN,'dQ',NaN,'g',[NaN;NaN;NaN], ...
    'g_edge',[NaN;NaN;NaN],'kkt',NaN,'reason','','n_bp',0,'n_bp_iter',0, ...
    'n_backtrack',0,'accepted',false,'trials',{{}},'base_reason','', ...
    'trial_reason','','logZ_old',NaN,'logZ_trial',NaN);
theta_new=theta; ok=false;
box=[C.learn_spec.eta_box; C.learn_spec.beta_box; C.learn_spec.beta_box];
% ------------------------------------------------------------------
% the base point
% ------------------------------------------------------------------
[Qold,lgZold,okb,reasonb,nb,nbi,resb]=fa_objective(C,E,nd,nl,theta,Tpost);
info.n_bp=nb; info.n_bp_iter=nbi; info.base_reason=reasonb; info.logZ_old=lgZold;
if ~okb
    info.reason=sprintf('the base prior is invalid (%s): no M step',reasonb);
    return;
end
info.Qold=Qold;
epsQ=C.learn_spec.epsQ*max(1,abs(Qold));
% ------------------------------------------------------------------
% the gradient: the boundary-consistent finite difference of the
% COMPLETE objective, one coordinate at a time
% ------------------------------------------------------------------
Qfun=@(x) fa_qvalue(C,E,nd,nl,x,Tpost);
g=zeros(3,1); ge=zeros(3,1); sch=cell(3,1);
for d=1:3
    if ~learn(d), continue; end
    [gd,fi]=fa_fd_grad(Qfun,theta,d,C.learn_spec.fd_step,box(d,:));
    g(d)=gd; sch{d}=fi.scheme;
    info.n_bp=info.n_bp+fi.n_bp; info.n_bp_iter=info.n_bp_iter+fi.n_bp_iter;
end
info.g=g; info.fd_scheme=sch;
% the ENVELOPE gradient is REPORTED as an independent check (it is only
% exact on a tree and it is NEVER used to drive the step)
ge=fa_envelope_grad(C,E,nd,nl,theta,Tpost);
info.g_edge=ge;
% ------------------------------------------------------------------
% the projected gradient and the KKT residual
% ------------------------------------------------------------------
pg=fa_project(g,theta,box,learn);
info.kkt=max(abs(pg));
if info.kkt<=C.gates.kkt_residual
    info.reason=sprintf('the projected gradient is %.3e (<= %.1e): no M step is needed', ...
        info.kkt,C.gates.kkt_residual);
    return;
end
% ------------------------------------------------------------------
% the line search on the SAME objective
% ------------------------------------------------------------------
den=max(norm(pg),eps);
gn=pg/den;
step=C.learn_spec.direction_step_max;
tr_step=[]; tr_theta=[]; tr_Q=[]; tr_dQ=[]; tr_logZ=[]; tr_acc=[];
for it=1:C.learn_spec.backtrack_max
    trial=theta;
    for d=1:3
        if learn(d), trial(d)=trial(d)+step*gn(d); end
    end
    trial=min(max(trial,box(:,1)),box(:,2));
    [Qtrial,lgZt,okt,rt,nt,nit]=fa_objective(C,E,nd,nl,trial,Tpost);
    info.n_bp=info.n_bp+nt; info.n_bp_iter=info.n_bp_iter+nit;
    info.Qtrial=Qtrial; info.logZ_trial=lgZt; info.trial_reason=rt;
    if okt && isfinite(Qtrial)
        dQ=Qtrial-Qold;
        info.dQ=dQ;
        if dQ>=-epsQ
            assert(dQ>=-epsQ,'FA:MSTEP_DECREASE', ...
                ['an accepted step decreased the declared objective by %.6e, beyond ' ...
                 'epsQ = %.3e'],-dQ,epsQ);
            theta_new=trial; ok=true; info.accepted=true;
            info.n_backtrack=it-1;
            tr_step(end+1)=it; tr_theta(end+1,:)=trial(:)'; %#ok<AGROW>
            tr_Q(end+1)=Qtrial; tr_dQ(end+1)=dQ; tr_logZ(end+1)=lgZt; tr_acc(end+1)=1; %#ok<AGROW>
            info.reason=sprintf('accepted after %d backtracks',it-1);
            info.trials=fa_make_trials(tr_step,tr_theta,tr_Q,tr_dQ,tr_logZ,tr_acc);
            return;
        end
        info.reason=sprintf('the trial decreases Q by %.3e (> epsQ %.3e): rejected',-dQ,epsQ);
    else
        info.reason=sprintf('the trial is invalid (%s)',rt);
    end
    tr_step(end+1)=it; tr_theta(end+1,:)=trial(:)'; %#ok<AGROW>
    tr_Q(end+1)=NaN; tr_dQ(end+1)=NaN; tr_logZ(end+1)=NaN; tr_acc(end+1)=0; %#ok<AGROW>
    step=step/2;
end
info.n_backtrack=C.learn_spec.backtrack_max;
info.reason=[info.reason ' after the backtracking budget'];
info.trials=fa_make_trials(tr_step,tr_theta,tr_Q,tr_dQ,tr_logZ,tr_acc);
end

% =========================================================================
function T=fa_make_trials(tr_step,tr_theta,tr_Q,tr_dQ,tr_logZ,tr_acc)
% THE LINE-SEARCH TRIALS as a struct array. NOT struct('step',{...}):
% a cell value would make struct() build a struct ARRAY of the wrong
% size.
T=struct('step',{},'theta',{},'Q',{},'dQ',{},'logZ',{},'accepted',{});
for k=1:numel(tr_step)
    T(k).step=tr_step(k);
    T(k).theta=tr_theta(k,:);
    T(k).Q=tr_Q(k);
    T(k).dQ=tr_dQ(k);
    T(k).logZ=tr_logZ(k);
    T(k).accepted=tr_acc(k);
end
end

% =========================================================================
function [Q,nb,nit]=fa_qvalue(C,E,nd,nl,x,Tpost)
% the objective value with the BP call counts (the contract of
% fa_fd_grad)
[Q,~,~,~,nb,nit]=fa_objective(C,E,nd,nl,x,Tpost);
end

% =========================================================================
function pg=fa_project(g,theta,box,learn)
% the PROJECTED gradient of a MAXIMISATION over the box: a coordinate on
% a bound may only move inwards, so its outward component is dropped.
pg=zeros(3,1);
for d=1:3
    if ~learn(d), continue; end
    if theta(d)<=box(d,1)+1e-15
        pg(d)=max(g(d),0);
    elseif theta(d)>=box(d,2)-1e-15
        pg(d)=min(g(d),0);
    else
        pg(d)=g(d);
    end
end
end

% =========================================================================
function ge=fa_envelope_grad(C,E,nd,nl,theta,Tpost)
% the ENVELOPE gradient (an INDEPENDENT check, never used to drive the
% step): dQ/deta = S_prior - S_post, dQ/dbeta = T_post - T_prior.
b=min(max(theta(:),[C.learn_spec.eta_box(1); C.learn_spec.beta_box(1); C.learn_spec.beta_box(1)]), ...
    [C.learn_spec.eta_box(2); C.learn_spec.beta_box(2); C.learn_spec.beta_box(2)]);
eta=b(1); bn=b(2); bd=b(3);
kapE=[bn*ones(nd,1); bd*ones(nl,1)];
h0=-2*eta*ones(C.Q,1);
bp=fa_learn_bp(zeros(C.Q,1),E,kapE,C.Q,h0,C.learn_spec.bp_damping_prior, ...
    C.learn_spec.prior_bp_maxit,C.learn_spec.prior_bp_tol);
if ~bp.converged || isempty(bp.pair_mean)
    ge=[NaN;NaN;NaN]; return;
end
S_prior=sum(2*bp.rho-1);
T_prior_nu=sum(bp.pair_mean(1:nd));
T_prior_dl=sum(bp.pair_mean(nd+1:end));
ge=[S_prior-Tpost(1); Tpost(2)-T_prior_nu; Tpost(3)-T_prior_dl];
end


function [Q,lgZ,ok,reason,n_bp,n_bp_iter,res,cons,n_neg,theta_used]=fa_objective(C,E,nd,nl,theta,Tpost)
% FA_OBJECTIVE -- the UNIFIED complete objective of the full-adaptive
% coupling learning.
%
%   Q(theta;Tpost) = -eta*S_post
%                  + beta_nu*T_post_nu
%                  + beta_delay*T_post_delay
%                  - logZ(theta)
%
% with the NORMALISED prior
%   log p(z;theta) = -eta*sum_i z_i
%                  + beta_nu*sum_(E_nu) z_i z_j
%                  + beta_delay*sum_(E_delay) z_i z_j
%                  - logZ(theta),
% z_i in {-1,+1}, z_i = +1 active, rho_i = P(z_i=+1), and the unary
% field of the BP is h0 = -2*eta (the BP's spin field is h0/2 = -eta).
% E = [E_nu; E_delay], nd = the number of nu edges.
%
% THE UNARY TERM: the previous round's objective omitted it, which was
% harmless while eta was FIXED (a constant). With eta learned it is
% essential, and it is the term that separates the sparse bias from the
% adjacency structure.
%
% THE PARAMETERS ARE PROJECTED FIRST and the PROJECTED values are used
% in BOTH the linear term and the logZ, so the objective is a single
% function of the projected theta.
%
% Tpost = [S_post; T_post_nu; T_post_delay] are the FIXED E-step
% statistics: the base point, the three difference sides and the trial
% all call this function with the SAME statistics, and the h0 is rebuilt
% for every candidate (the logZ of one eta is never reused for another).
%
% The logZ is the Bethe/BP approximation (exact on a tree, an
% approximation on the production loopy graph): this is an approximate
% EM/GEM, NOT an exact likelihood maximisation.
box=[C.learn_spec.eta_box; C.learn_spec.beta_box; C.learn_spec.beta_box];
b=min(max(theta(:),box(:,1)),box(:,2));
eta=b(1); bn=b(2); bd=b(3);
theta_used=b;
nE=size(E,1);
assert(nE==nd+nl,'FA:OBJ','the edge count %d does not match nd+nl = %d',nE,nd+nl);
kapE=[bn*ones(nd,1); bd*ones(nl,1)];
h0=-2*eta*ones(C.Q,1);
bp=fa_learn_bp(zeros(C.Q,1),E,kapE,C.Q,h0,C.learn_spec.bp_damping_prior, ...
    C.learn_spec.prior_bp_maxit,C.learn_spec.prior_bp_tol);
n_bp=1; n_bp_iter=bp.iters; res=bp.final_res;
lgZ=NaN; Q=NaN; ok=true; reason=''; cons=NaN; n_neg=0;
if ~bp.converged
    ok=false; reason='the prior BP did not converge'; return;
end
if ~isfinite(bp.logZ)
    ok=false; reason='the prior logZ is not finite'; return;
end
[~,cons,n_neg]=fa_pair_beliefs(bp,E,kapE);
if ~isfinite(cons) || cons>C.gates.pair_node_consistency
    ok=false; reason=sprintf('the pair/node consistency is %.3e (> %.1e)', ...
        cons,C.gates.pair_node_consistency); return;
end
if n_neg>0
    ok=false; reason=sprintf('%d negative pair probabilities (the clamping is not accepted)',n_neg); return;
end
lgZ=bp.logZ;
Q=-eta*Tpost(1) + bn*Tpost(2) + bd*Tpost(3) - lgZ;
end


function [g,info]=fa_fd_grad(Qfun,b,d,h,box)
% DR_FD_GRAD -- the finite difference of the COMPLETE objective in one
% coordinate, using the ACTUAL displacement after clipping to the box.
%
% THE REPAIR (the second proven defect of the previous round): the
% previous code divided by 2h even when the perturbed point had been
% clipped back onto the base point, and it mixed the clipped beta into
% the logZ with the unclipped beta into the linear term. Here:
%
%   * the perturbation is clipped to the box FIRST and the ACTUAL
%     displacement (dp or dm) is used as the step;
%   * in the interior the three-point central formula with the ACTUAL
%     (possibly unequal) steps is used;
%   * on a face or a corner the ONE-SIDED second-order formula is used
%     with the inward direction and the actual steps;
%   * the scheme and the steps are RECORDED.
%
% Qfun must be a handle on the complete objective; it returns
% [Q, n_bp, n_bp_iter] so that the BP calls are counted.
b=b(:); b(d)=min(max(b(d),box(1)),box(2));
bp=b; bp(d)=min(b(d)+h,box(2));
bm=b; bm(d)=max(b(d)-h,box(1));
dp=bp(d)-b(d);        % >= 0
dm=bm(d)-b(d);        % <= 0
info=struct('scheme','','dp',dp,'dm',dm,'h',h,'h1',NaN,'h2',NaN, ...
    'Q0',NaN,'Qp',NaN,'Qm',NaN,'n_bp',0,'n_bp_iter',0);
[Q0,nb,ni]=Qfun(b); info.Q0=Q0; info.n_bp=info.n_bp+nb; info.n_bp_iter=info.n_bp_iter+ni;
if dp>0 && dm<0
    % the interior: the central difference with the actual steps
    h1=-dm; h2=dp;                 % x0-x- and x+-x0
    [Qp,nb,ni]=Qfun(bp); [Qm,nb2,ni2]=Qfun(bm);
    info.n_bp=info.n_bp+nb+nb2; info.n_bp_iter=info.n_bp_iter+ni+ni2;
    info.scheme='central (the actual steps)'; info.h1=h1; info.h2=h2;
    info.Qp=Qp; info.Qm=Qm;
    g=(-h2/(h1*(h1+h2)))*Qm + ((h2-h1)/(h1*h2))*Q0 + (h1/(h2*(h1+h2)))*Qp;
elseif dp>0
    % the lower bound: the one-sided forward difference, second order
    b2=b; b2(d)=min(b(d)+2*h,box(2));
    [Qp,nb,ni]=Qfun(bp); [Qp2,nb2,ni2]=Qfun(b2);
    info.n_bp=info.n_bp+nb+nb2; info.n_bp_iter=info.n_bp_iter+ni+ni2;
    s1=dp; s2=b2(d)-bp(d);
    info.scheme='one-sided forward (second order)'; info.h1=s1; info.h2=s2;
    info.Qp=Qp;
    if s2>0
        % the three-point one-sided formula through (0,Q0), (s1,Qp), (s1+s2,Qp2):
        %   Q'(0) = -(2s1+s2)/(s1(s1+s2))*Q0 + (s1+s2)/(s1*s2)*Qp - s1/((s1+s2)*s2)*Qp2
        g=-(2*s1+s2)/(s1*(s1+s2))*Q0 + (s1+s2)/(s1*s2)*Qp - s1/((s1+s2)*s2)*Qp2;
    else
        g=(Qp-Q0)/s1;
        info.scheme='one-sided forward (first order: the second point is on the bound)';
    end
elseif dm<0
    % the upper bound: the one-sided backward difference, second order
    b2=b; b2(d)=max(b(d)-2*h,box(1));
    [Qm,nb,ni]=Qfun(bm); [Qm2,nb2,ni2]=Qfun(b2);
    info.n_bp=info.n_bp+nb+nb2; info.n_bp_iter=info.n_bp_iter+ni+ni2;
    s1=-dm; s2=bm(d)-b2(d);
    info.scheme='one-sided backward (second order)'; info.h1=s1; info.h2=s2;
    info.Qm=Qm;
    if s2>0
        % the three-point one-sided formula through (0,Q0), (-s1,Qm), (-(s1+s2),Qm2):
        %   Q'(0) = (2s1+s2)/(s1(s1+s2))*Q0 - (s1+s2)/(s1*s2)*Qm + s1/((s1+s2)*s2)*Qm2
        g=(2*s1+s2)/(s1*(s1+s2))*Q0 - (s1+s2)/(s1*s2)*Qm + s1/((s1+s2)*s2)*Qm2;
    else
        g=(Q0-Qm)/s1;
        info.scheme='one-sided backward (first order: the second point is on the bound)';
    end
else
    info.scheme='degenerate (no displacement)';
    g=0;
end
end


function out = fa_learn_bp(logLR, E, kapE, Q, h0, damping, maxit, tol)
% EL_LEARN_BP -- the frozen BP (tud_bp) with TWO additions that the
% coupling learning needs:
%
%   (1) the NORMALISED PAIR BELIEFS E[s_i s_j] on every edge, and
%   (2) the BETHE logZ of the model the messages define.
%
% THE NODE PATH IS UNCHANGED: the rho computation, the message update,
% the damping and the stopping rule are the frozen ones, so a run with
% the frozen coupling values reproduces the frozen arm.
%
% THE CONVENTION (frozen): the messages are the log-odds TIMES TWO of the
% pair spin given the cavity, and the node marginal is
% rho_i = sigmoid(logLR_i + h0_i + sum_j m_{j->i}). The cavity spin mean
% of node i excluding node j is therefore
%     t_{i->j} = tanh( (logLR_i + h0_i + msum_i - m_{j->i}) / 2 ),
% which is the frozen message read back as a spin mean.
%
% THE PAIR BELIEF is the usual pairwise-moment form evaluated with those
% cavity means:
%     E[s_i s_j] = (t_{i->j} t_{j->i} + tanh(kappa_ij))
%                   / (1 + tanh(kappa_ij) t_{i->j} t_{j->i}).
% At kappa = 0 the messages vanish, the cavity means equal the node means
% and the pair belief is the EXACT one of an independent model.
%
% THE MODEL the messages describe is
%     log p(s) = sum_i abar_i s_i + sum_e kappa_e s_i s_j,
%     abar_i = (logLR_i + h0_i)/2  (the EXOGENOUS spin field; the message
%     feedback enters the marginals, never the field), with s in {-1,+1}
% and every undirected edge counted ONCE.
%
% THE BETHE FREE ENERGY is
%     F_B = sum_i E_{mu_i}[log psi_i] + sum_e E_{mu_e}[log psi_e]
%           + sum_e H(mu_e) - sum_i (deg_i - 1) H(mu_i),
% and logZ_B := -F_B. It is EXACT on a tree (there the Bethe marginals
% ARE the true marginals) and EXACT at kappa = 0 (the independent model:
% E_{mu_i}[log psi_i] + H(mu_i) = log(2 cosh abar_i)).
% The pair joint is reconstructed from the node means m_i, m_j and the
% pair moment; the number of clamped (negative) pair probabilities is
% reported and NEVER silently normalised away.
%
% THE CAVEAT: on a loopy graph the Bethe value is an APPROXIMATION. Its
% error is MEASURED on a small cyclic graph and REPORTED, never claimed
% to vanish. The frozen BP is the standard (exact-on-trees) BP rule; the
% earlier "robust variant" description was refuted by measurement.
if nargin < 7 || isempty(maxit), maxit = 30; end
if nargin < 8 || isempty(tol), tol = 1e-6; end
if isempty(h0), h0 = zeros(Q, 1); end
nE = size(E, 1);
abar = (logLR+h0)/2;                      % the exogenous spin field
if nE == 0
    rho = 1./(1+exp(-(logLR+h0)));
    out = struct('rho',rho,'converged',true,'iters',0,'final_res',0, ...
        'pair_mean',zeros(0,1),'edge_id',zeros(0,2), ...
        'logZ',sum(log(2*cosh(abar))), ...
        'msum',zeros(Q,1),'cavity',zeros(0,1),'n_clamped_pair',0);
    return;
end
src = E(:,1); dst = E(:,2);
mfw = zeros(nE,1); mbk = zeros(nE,1); msum = zeros(Q,1);
converged = false; final_res = Inf; iters = maxit;
Afw = zeros(nE,1); Abk = zeros(nE,1);
for it = 1:maxit
    Afw = logLR(src)+h0(src)+msum(src)-mbk;
    Abk = logLR(dst)+h0(dst)+msum(dst)-mfw;
    nfw = lse2_(kapE+Afw, -kapE)-lse2_(Afw-kapE, kapE);
    nbk = lse2_(kapE+Abk, -kapE)-lse2_(Abk-kapE, kapE);
    nfw = min(max(nfw,-40),40); nbk = min(max(nbk,-40),40);
    nfw = damping*mfw+(1-damping)*nfw;
    nbk = damping*mbk+(1-damping)*nbk;
    final_res = max(abs([nfw-mfw; nbk-mbk]));
    msum = msum+accumarray(dst,nfw-mfw,[Q 1])+accumarray(src,nbk-mbk,[Q 1]);
    mfw = nfw; mbk = nbk;
    if final_res <= tol, converged = true; iters = it; break; end
end
rho = 1./(1+exp(-(logLR+h0+msum)));
% ---- the pair beliefs from the FINAL messages ----
% The cavity fields are recomputed from the final message state so that
% the pair beliefs and the returned node marginals describe the same
% state (this matters when the iteration limit is reached).
Afw = logLR(src)+h0(src)+msum(src)-mbk;
Abk = logLR(dst)+h0(dst)+msum(dst)-mfw;
t_src = tanh(Afw/2); t_dst = tanh(Abk/2);
k = tanh(kapE);
den = 1 + k.*t_src.*t_dst;
den(den==0) = eps;
pair_mean = (t_src.*t_dst + k)./den;
% ---- the Bethe logZ ----
m_node = 2*rho-1;                        % the node marginal means
deg = accumarray(src,1,[Q 1])+accumarray(dst,1,[Q 1]);
Hn = el_bin_ent(m_node);
[He,n_clamp] = el_pair_ent(m_node(src), m_node(dst), pair_mean);
logZ = sum(abar.*m_node) + sum(kapE.*pair_mean) + sum(He) ...
    - sum((deg-1).*Hn);
out = struct('rho',rho,'converged',converged,'iters',iters,'final_res',final_res, ...
    'pair_mean',pair_mean,'edge_id',E,'logZ',logZ,'msum',msum, ...
    'cavity_src',t_src,'cavity_dst',t_dst,'n_clamped_pair',n_clamp, ...
    'm_node',m_node);
end

% =========================================================================
function H = el_bin_ent(m)
% the binary entropy of a marginal with mean m (P(+1) = (1+m)/2)
p1 = (1+m)/2; p0 = (1-m)/2;
H = -(p1.*log(max(p1,realmin)) + p0.*log(max(p0,realmin)));
end

function [H,nclamp] = el_pair_ent(mi,mj,q)
% the entropy of the pair joint reconstructed from (m_i, m_j, E[s_i s_j])
pp = (1+mi+mj+q)/4; pm = (1+mi-mj-q)/4;
mp = (1-mi+mj-q)/4; mm = (1-mi-mj+q)/4;
P = [pp pm mp mm];
nclamp = sum(min(P,[],2)<0);
if nclamp>0
    P = max(P,0);
    s = sum(P,2);
    s(s==0) = 1;
    P = P./s;
end
L = log(max(P,realmin));
H = -sum(sum(P.*L));
end

function y = lse2_(a,b)
m = max(a,b);
y = m + log(exp(a-m) + exp(b-m));
end


function [q, consistency, n_neg, joint] = fa_pair_beliefs(bp, E, kapE)
% CQ_PAIR_BELIEFS -- the NORMALISED 2x2 pair belief built DIRECTLY from the
% FINAL cavity, and the consistency of its node marginals with the
% returned rho.
%
% The cavity means are converted back to the field units
%   a = atanh(cavity_src),  c = atanh(cavity_dst)
% and the joint of one edge is
%   log p(++ , +- , -+ , --) = [ kap+a+c , -kap+a-c , -kap-a+c , kap-a-c ]
% normalised per edge.
%
% The node marginal of that joint MUST equal the rho that the same BP
% returned. The deviation is REPORTED as `consistency`; it is never
% removed by clipping a negative probability and renormalising, which
% would hide the inconsistency.
%
% The pair moment q = E[s_i s_j] = p(++) + p(--) - p(+-) - p(-+).
[nE,~]=size(E);
if nE==0
    q=zeros(0,1); consistency=0; n_neg=0; joint=zeros(0,4);
    return;
end
a=atanh(bp.cavity_src(:));
c=atanh(bp.cavity_dst(:));
kap=kapE(:);
jointlog=[kap+a+c, -kap+a-c, -kap-a+c, kap-a-c];
mx=max(jointlog,[],2);
joint=exp(jointlog-mx);
s=sum(joint,2);
n_neg=sum(min(joint./s,[],2)<0);
joint=joint./s;
rho1=bp.rho(E(:,1)); rho2=bp.rho(E(:,2));
consistency=max([abs(joint(:,1)+joint(:,2)-rho1); ...
    abs(joint(:,1)+joint(:,3)-rho2)]);
q=joint(:,1)+joint(:,4)-joint(:,2)-joint(:,3);
end


function [U,A,lambda]=tud_transform(Phi)
% Exact cache of the original full-SVD preprocessing; no basis substitution.
persistent PHIS US AS LS
if isempty(PHIS), PHIS={}; US={}; AS={}; LS={}; end
for j=1:numel(PHIS)
    if isequal(PHIS{j},Phi), U=US{j}; A=AS{j}; lambda=LS{j}; return; end
end
[U,S,~]=svd(Phi); A=U'*Phi; lambda=real(diag(S*S'));
if numel(PHIS)>=3, PHIS(1)=[]; US(1)=[]; AS(1)=[]; LS(1)=[]; end
PHIS{end+1}=Phi; US{end+1}=U; AS{end+1}=A; LS{end+1}=lambda;
end


function out = tud_uamp_linear(R, A, lambda, h_hat, vh, tau_w, prm)
% UAMP_LIKELIHOOD_PAPER_LOCAL -- paper-faithful UAMP likelihood module.
% PDF source equations (V5.4.9.1 binding mapping -- ORIGINAL-PAGE layout
% evidence results/logs/tmp_v5491_page2_layout.txt, pdftotext -layout p.2;
% SUPERSEDES the V5.4.7 raw-stream mapping, which mis-numbered Eq.(6)-(8)
% from scrambled two-column extraction order; errata:
% docs/Fig2_V5491_equation_number_errata.md):
%   Eq.(5)  Y = Phi*h + W,  W ~ CN(0, sigma^(-1) I_P)  [ideal sensing
%           matrix Phi; NOT a pilot-restricted A_n; single column]
%   (unnumbered display above Eq.(6)): Phi = U*Lambda*V^H
%   Eq.(6)  R = A*h + W_tilde, with unnumbered prose definitions
%           R := U^H*Y, A := U^H*Phi = Lambda*V^H, W_tilde := U^H*W
%   (unnumbered inline def) z := A*h,  z_k = sum_q A_kq h_q
%   Eq.(7)  p(R,z|h) = p(R|z)p(z|h)
%   Eq.(8)  ONE tag covering BOTH product rows:
%           p(R|z) = prod_k CN(r_k; z_k, sigma^(-1));
%           p(z|h) = prod_k delta(z_k - sum_q A_kq h_q).
% The UAMP update steps 5-12 are NOT shown in the template; their source
% is the UAMP paper (Algorithm 1 Part I, "UAMP-Based Hierarchical Sparse
% Channel Estimation for Massive MIMO with Antenna Delay Correlation";
% extraction evidence results/logs/tmp_uamp_alg1.txt) -- never attribute
% them to the template.  V5.4.1 formula fix applied (commander order):
% sigma = 1/tau_w = noise PRECISION enters steps 7-8 (NOT tau_w),
% lambda = real(diag(S*S')) has length P, and the trace mode returns real
% per-step trajectories.
%
% Notation contract (V5.4.1 + V5.4.6.2 unify, binding):
%   tau_w   -- noise VARIANCE (paper dot-symbol, prose "noise variance").
%              MATH formulas write sigma with sigma = 1/tau_w,
%              sigma^(-1) = tau_w; step 7-8 use sigma, step 9 uses
%              sigma^(-1). The CODE keeps the input argument tau_w and sets
%              sigma_inv = tau_w directly (never recomputes 1/sigma) so the
%              arithmetic is bitwise unchanged.
%   lambda  -- paper Input: "lambda := Lambda Lambda^H", Lambda = P x P
%              left-singular diagonal of Phi = U Lambda V^H. Hence
%              lambda = real(diag(S*S')) is P x 1 (asserted). vp, vz,
%              tau_g, g, R, z_hat are all P x 1; q_hat is Q x 1; vq scalar.
%   R       -- TRANSFORMED observation (P x 1 complex) [PDF Eq. (6):
%              R := U^H*Y,
%              computed by the OUTER module; this function receives R, NOT
%              the raw Y]
%   A       -- transformed matrix A = U^H*Phi = Lambda*V^H (P x Q complex,
%              PDF Eq. (6) prose definition); z=A*h (unnumbered PDF
%              definition, z_k = sum_q A_kq h_q) and p(z|h)=prod delta(...)
%              in Eq.(8)
%   vh      -- SCALAR h belief variance (faithful scalar-UAMP interface;
%              element-wise vectors are REJECTED -- caller must explicitly
%              apply vh = mean(vh_vector) and register the adaptation).
%              DECLARATION (V5.4.7 order 6.4): vh = mean(vh_vec) is NOT a
%              full reproduction of the PDF element-wise v_h^(t) .* lambda;
%              it is a registered scalar-interface adaptation, NOT an
%              equivalence.
%   q_hat uses A' (conjugate transpose A^H); A.' is FORBIDDEN.
%
% Steps (paper line numbers; elementwise where vector; time markers per
% V5.4.6.2: incoming g = g^(t-1), outgoing g = g^(t)):
%   5:  vp^(t)    = vh * lambda                     (P x 1; vh SCALAR)
%   6:  p_hat^(t) = A*h_hat - vp^(t).*g^(t-1)       (extrapolation)
%   7:  den^(t)   = 1 + sigma*vp^(t);  vz^(t) = vp^(t)./den^(t)
%   8:  z_hat^(t) = (sigma.*vp^(t).*R + p_hat^(t))./den^(t)
%   9:  tau_g^(t) = 1./(vp^(t) + sigma^(-1))        (sigma^(-1)=tau_w)
%   10: g^(t)     = tau_g^(t) .* (R - p_hat^(t))
%   11: vq_inv^(t) = (1/Q) * real(lambda' * tau_g^(t))   (D = Q)
%   12: q_hat^(t) = h_hat + vq^(t) * (A^H * g^(t))  [CONJUGATE transpose;
%                                                     A.' is FORBIDDEN]
%
% Output message (paper): m_UAMP->h(h) = CN(h; q_hat^(t), vq^(t) * I_Q),
% vq SCALAR. vq^(t) is the UAMP EXTRINSIC likelihood-message variance --
% NOT the BG posterior variance; the two objects must not be conflated
% (V5.4.1 instruction 4 / V5.4.6.2 order 6).
%
% prm fields:
%   .mode   'faithful' (single pass, vh scalar) | 'trace'
%   .g_init initial g (P x 1; default zeros)
%   .q_ref  optional exact reference for the diagnostic err_vs_ref field

if ~isfield(prm, 'mode'),   prm.mode = 'faithful'; end
if ~isfield(prm, 'g_init'), prm.g = zeros(numel(R), 1); else, prm.g = prm.g_init; end

% ---------- input validation (fails fast, honest errors) ----------
validateattributes(R,      {'numeric'}, {'vector', 'finite'}, mfilename, 'R', 1);
validateattributes(A,      {'numeric'}, {'2d', 'finite'},     mfilename, 'A', 2);
P = size(A, 1); Q = size(A, 2);
assert(isscalar(tau_w) && isfinite(tau_w) && tau_w > 0, ...
    'UAMP:TAUW', 'tau_w must be a positive finite scalar (noise VARIANCE)');
assert(numel(R) == P, "UAMP:DIM_R", "R must be %d x 1", P);
assert(isscalar(vh) && isfinite(vh) && vh >= 0, ...
    'UAMP:VH_SCALAR', ['vh must be a nonnegative SCALAR (scalar-UAMP ' ...
    'interface; element-wise variance vectors are rejected, caller must ' ...
    'explicitly apply vh = mean(vh_vector) and register the adaptation)']);
assert(numel(lambda) == P && all(isfinite(lambda)) && all(lambda >= 0), ...
    'UAMP:LAMBDA_P', 'lambda must be a finite nonnegative P x 1 vector (P = %d)', P);
assert(all(size(h_hat) == [Q 1]), 'UAMP:HAT_DIM', 'h_hat must be %d x 1', Q);
assert(numel(prm.g) == P, 'UAMP:G_DIM', 'g must be %d x 1', P);

sigma     = 1/tau_w;                 % noise PRECISION (paper sigma symbol)
sigma_inv = tau_w;                   % sigma^(-1) := tau_w EXACTLY (order 4:
                                     % set, never recomputed, bitwise-safe)
g = prm.g;
tr = struct('vp', {}, 'p_hat', {}, 'vz', {}, 'z_hat', {}, 'tau_g', {}, ...
            'g', {}, 'vq', {}, 'q_hat', {});

% ---------- step 5 ----------
vp = vh * lambda;                          % P x 1 (scalar * vector)
% ---------- step 6: Onsager extrapolation of z = A*h_hat (PDF: z := A*h) ----------
p_hat = A*h_hat - vp.*g;
% ---------- step 7 ----------
den = 1 + sigma*vp;
vz = vp ./ den;
% ---------- step 8 ----------
z_hat = (sigma*vp.*R + p_hat) ./ den;
% ---------- step 9 ----------
tau_g = 1 ./ (vp + sigma_inv);             % sigma^(-1) := tau_w (order 4)
% ---------- step 10 ----------
g = tau_g .* (R - p_hat);
% ---------- step 11 ----------
vq_inv = (1/Q) * real(lambda' * tau_g);    % 1 x P * P x 1 -> scalar
assert(vq_inv > 0, 'UAMP:VQ_INV', 'vq_inv = %.6g <= 0', vq_inv);
vq = 1/vq_inv;
% ---------- step 12 ----------
q_hat = h_hat + vq * (A' * g);             % A^H CONJUGATE transpose

assert(all(isfinite(q_hat)) && isfinite(vq), 'UAMP:FINITE');
assert(isequal(size(q_hat), [Q 1]) && isscalar(vq), 'UAMP:OUT_DIM', ...
    'q_hat must be Q x 1 and vq scalar');
assert(isequal(size(vp,1), P) && isscalar(vq) && numel(tau_g) == P, ...
    'UAMP:DIM_CONTRACT', 'vp/vz/tau_g/g/R are P x 1; q_hat Q x 1; vq scalar');

out = struct('q_hat', q_hat, 'vq', vq, 'vp', vp, 'p_hat', p_hat, ...
    'vz', vz, 'z_hat', z_hat, 'tau_g', tau_g, 'g', g, 'vq_inv', vq_inv, ...
    'sigma', sigma, 'P', P, 'Q', Q);
if strcmp(prm.mode, 'trace')
    out.trace = tr;                        % single-sweep module: one row is
    out.trace(1) = struct('vp', vp, 'p_hat', p_hat, 'vz', vz, 'z_hat', z_hat, ...
        'tau_g', tau_g, 'g', g, 'vq', vq, 'q_hat', q_hat);
end
if isfield(prm, 'q_ref') && ~isempty(prm.q_ref)
    out.err_vs_ref = norm(out.q_hat - prm.q_ref)/max(norm(prm.q_ref), eps);
end
end


function [vnew,info]=tud_emv(rho,mu,u,v,C)
% Copy V603's EM block verbatim after binding its original variable names.
q_hat=mu; k_on=1; var_on=u; v_act=v;
lam=C.em_damping; v_min=C.v_box(1); v_max=C.v_box(2);
rho_floor=C.em_mass_floor; learn=true;
    if learn
        sw = sum(rho);
        if sw < rho_floor
            % 分母退化：跳过，不外推
        else
            v_emp = sum(rho .* (abs(k_on.*q_hat).^2 + var_on)) / sw;
            v_act = (1-lam)*v_act + lam*v_emp;
            v_act = min(max(v_act, v_min), v_max);
        end
    end
vnew=v_act; energy=sum(rho.*(abs(mu).^2+u));
info=struct('mass',sw,'skipped',sw<rho_floor,'Qold',NaN,'Qnew',NaN);
if sw>=rho_floor
    info.Qold=-sw*log(v)-energy/v;
    info.Qnew=-sw*log(vnew)-energy/vnew;
    assert(info.Qnew>=info.Qold-1e-10*(1+abs(info.Qold)),'TPE:EM_Q','Fixed-statistic slab objective decreased');
end
end

