function O = tud_solve(obs,C,G,arm,prior_logit)
% TUD_SOLVE -- long-iteration solver for the diagnostics round.
%
% Numeric path is inherited unchanged from the read-only baseline solver
% (BGMRF_TDLC_UAMP_BP_EM_PERF_20261029/src/tpe_solve.m). The only additions
% are: (i) C.T_max sweeps instead of 30, with tol=0 so there is no early
% exit and no message restart; (ii) pre-registered snapshots at
% 30/60/120/240; (iii) per-sweep scalar diagnostics; (iv) full h/rho/vv
% trajectories for the first C.keep_full_trace_sweeps sweeps.
%
% The first 30 sweeps must reproduce the read-only baseline bit for bit;
% this is verified by the acceptance checks and by every case file.
%
% Solver inputs are ONLY A, ybar, tau, the public grid and the public
% prior/initialisation. True H/h, true support, true per-cell PDP, the raw
% noise and the generating seeds never enter this function.
assert(isequal(sort(fieldnames(obs)),sort({'A';'ybar';'tau'})), 'TUD:INPUT', ...
    'Estimator observations may contain only A, ybar and tau');
assert(any(strcmp(arm,C.arms_all)),'TUD:ARM','Unknown arm');
Phi=obs.A; y=obs.ybar; tau=obs.tau;
[P,Q]=size(Phi);
assert(Q==C.Q && isequal(size(y),[P 1]) && all(isfinite(y)) && tau>0,'TUD:SHAPE','Bad observation');
assert(all(isfinite(Phi(:))),'TUD:FINITE','Nonfinite operator');
assert(~C.learn_field && ~C.learn_coupling && ~C.learn_noise,'TUD:IDENTITY', ...
    'This version learns slab variance only');
is_mrf=contains(arm,'MRF');
is_matched=contains(arm,'MATCHED');
learn=endsWith(arm,'EMV');
if is_mrf
    E=[G.doppler_edges;G.delay_edges];
    kapE=[C.beta_nu*ones(G.n_doppler,1);C.beta_tau*ones(G.n_delay,1)];
else
    E=zeros(0,2); kapE=zeros(0,1);
end
% Unary field. Production contract (see tud_production_reference.m): when a
% prior logit is supplied the unary field is prior_logit - 2*eta, otherwise
% -2*eta for every node. The merge happens EXACTLY ONCE.
if isempty(prior_logit)
    h0=-2*C.eta*ones(Q,1);
    prior_used=false; prior_logit=[];
else
    assert(numel(prior_logit)==Q,'TUD:LOGIT_DIM','prior_logit must be Q x 1');
    prior_logit=prior_logit(:);
    h0=prior_logit-2*C.eta;
    prior_used=true;
end
t0=tic;
[U,A,lambda]=tud_transform(Phi); R=U'*y;
v=C.v_init; h=zeros(Q,1); vh=v; g=zeros(P,1);
T=C.T_max;
ND=24;
D=zeros(T,ND);
snapshots=struct('T',{},'h',{},'rho',{},'v_used',{},'v_updated',{},'rel_h',{},'rel_v',{});
K=C.keep_full_trace_sweeps;
TRh=zeros(Q,K); TRrho=zeros(Q,K); TRvv=zeros(Q,K);
bp_outer_calls=0; bp_inner_scans=0; bp_all_conv=true;
stop='MAXITER';
for t=1:T
    v_used=v;
    L=tud_uamp_linear(R,A,lambda,h,vh,tau,struct('mode','trace','g_init',g));
    g=L.g; q=L.q_hat; vq=L.vq;
    ell=-log(vq+v)-abs(q).^2/(vq+v)+log(vq)+abs(q).^2/vq;
    bp=tud_bp(ell,E,kapE,Q,h0,C.bp_damping,C.bp_maxit,C.bp_tol);
    rho=bp.rho;
    if ~isempty(E)
        bp_outer_calls=bp_outer_calls+1;
        bp_inner_scans=bp_inner_scans+bp.iters;
        bp_all_conv=bp_all_conv && bp.converged;
    end
    mu=(v/(vq+v))*q; u=vq*v/(vq+v);
    hn=rho.*mu;
    vv=rho.*(u+abs(mu).^2)-abs(hn).^2;
    vv=max(vv,1e-12);
    if t==1, vv_prev=vv; end
    vv=max((1-C.damp)*vv+C.damp*vv_prev,1e-12);
    vv_prev=vv;
    rel=norm(hn-h)/max(norm(hn),eps);
    h=hn; vh=mean(vv);
    mi=struct('mass',sum(rho),'skipped',true,'Qold',NaN,'Qnew',NaN);
    if learn, [v,mi]=tud_emv(rho,mu,u,v,C); end
    % v_updated only takes effect from the NEXT sweep onwards; the estimate
    % produced at sweep t was generated with v_used(t).
    rel_v=abs(v-v_used)/max(abs(v_used),eps);
    D(t,:)=[rel, rel_v, v_used, v, vq, vh, mean(rho), bp.final_res, ...
        double(bp.converged), bp.iters, norm(y-Phi*h), mi.mass, double(mi.skipped), ...
        mi.Qold, mi.Qnew, mean(L.vp), norm(L.p_hat), mean(L.vz), norm(L.z_hat), ...
        mean(L.tau_g), norm(L.g), norm(q), toc(t0), ...
        double(v<=C.v_box(1))+2*double(v>=C.v_box(2))];
    if t<=K
        TRh(:,t)=h; TRrho(:,t)=rho; TRvv(:,t)=vv;
    end
    if any(C.snapshots==t)
        snapshots(end+1)=struct('T',t,'h',h,'rho',rho,'v_used',v_used, ...
            'v_updated',v,'rel_h',rel,'rel_v',rel_v);
    end
end
assert(all(isfinite(h)) && all(isfinite(vv)),'TUD:FAILED','Nonfinite estimate');
O=struct('arm',arm,'identity',C.identity,'h_hat',h,'rho',rho,'vh_vec',vv, ...
    'v_of_estimate',D(T,3),'v_after_last_update',v, ...
    'iterations',T,'stop_reason',stop,'bp_all_converged',bp_all_conv, ...
    'bp_outer_calls',bp_outer_calls,'bp_inner_scans',bp_inner_scans, ...
    'snapshots',snapshots,'diag',D,'diag_names',{{'rel_h','rel_v','v_used','v_updated', ...
    'vq','vh','rho_mean','bp_res','bp_converged','bp_iters','residual','em_mass', ...
    'em_skipped','em_Qold','em_Qnew','uamp_mean_vp','uamp_norm_p_hat','uamp_mean_vz', ...
    'uamp_norm_z_hat','uamp_mean_tau_g','uamp_norm_g','uamp_norm_q','cum_seconds', ...
    'em_box_flag'}}, ...
    'trace_h',TRh,'trace_rho',TRrho,'trace_vv',TRvv, ...
    'seconds',toc(t0),'learn_v',learn,'prior_used',prior_used, ...
    'prior_logit',prior_logit,'unary_field',h0,'n_edges',size(E,1));
end
