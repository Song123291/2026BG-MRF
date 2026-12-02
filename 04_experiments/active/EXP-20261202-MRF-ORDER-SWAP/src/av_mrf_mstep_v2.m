function [theta_new,ok,info]=av_mrf_mstep_v2(C,E,nd,nl,theta,Tpost,learn,opts)
% AV_MRF_MSTEP_V2 -- the REPAIRED M step of the MRF coupling learning.
%
% IDENTITY: ALGO_VALIDATION_20261109 / MRF_CAND_V2
% IT REPLACES (it does not modify) the frozen
% experiments/BGMRF_TDLC_OTFS_EQSNR_FULLADAPT_SNR_P_20261104/src/fa_mstep.m
%
% THE THREE DETERMINISTIC REPAIRS.
%   (A) the finite difference uses av_mrf_fd_grad_v2, which clips ONLY
%       the coordinate being differentiated (the frozen code clipped every
%       coordinate to that coordinate's box);
%   (B) the projected gradient uses av_mrf_project_v2, whose upper-bound
%       component is the INWARD one min(g,0) (the frozen code used the
%       outward max(-g,0), so a trial at the upper bound never moved);
%   (C) the objective is av_mrf_objective_v2, whose belief is finite and
%       whose failure status is explicit.
%
% THE OBJECTIVE, THE ACCEPTANCE AND THE ORDER ARE UNCHANGED.
%   * the base point, the three difference sides and the trial all call
%     the SAME objective with the SAME fixed E-step statistics
%     (S_post, T_post_nu, T_post_delay); the h0 = -2*eta is rebuilt for
%     every candidate and the projected parameters are used in BOTH the
%     linear term and the logZ;
%   * a trial is accepted iff Qtrial >= Qold - epsQ with
%     epsQ = 1e-10*max(1,abs(Qold));
%   * the envelope gradient is REPORTED as an independent check and is
%     NEVER used to drive the step.
%
% THE FAILURE PROPAGATION. An invalid objective, an invalid belief and an
% invalid finite difference each produce a status and a reason, and the
% step is REFUSED. A refused step is not a silent no-op: the reason is
% recorded and the state is not advanced.
%
% opts (all optional):
%   .allow_nonconverged_prior  false (default). When true, a prior BP
%                               that did not converge but is numerically
%                               valid is accepted as the base point
%                               (the policy variant 'continue'); the
%                               acceptance rules are unchanged.
%   .policy_tag                a string recorded in the info struct.

if nargin<8, opts=struct(); end
if ~isfield(opts,'allow_nonconverged_prior'), opts.allow_nonconverged_prior=false; end
if ~isfield(opts,'policy_tag'), opts.policy_tag='default'; end
info=struct('Qold',NaN,'Qtrial',NaN,'dQ',NaN,'g',[NaN;NaN;NaN], ...
    'g_edge',[NaN;NaN;NaN],'kkt',NaN,'reason','','n_bp',0,'n_bp_iter',0, ...
    'n_backtrack',0,'accepted',false,'trials',{{}},'base_reason','', ...
    'trial_reason','','logZ_old',NaN,'logZ_trial',NaN, ...
    'fd_scheme',{{}},'fd_invalid',false,'fd_reason','', ...
    'base_numerical_valid',false,'base_bp_converged',false, ...
    'policy_tag',opts.policy_tag,'identity','MRF_CAND_V2');
theta_new=theta; ok=false;
box=[C.learn_spec.eta_box; C.learn_spec.beta_box; C.learn_spec.beta_box];
% ------------------------------------------------------------------
% the base point
% ------------------------------------------------------------------
[Qold,lgZold,st,resb,consb,nnegb,nb,nbi]=av_mrf_objective_v2(C,E,nd,nl,theta,Tpost);
info.n_bp=nb; info.n_bp_iter=nbi; info.base_reason=st.reason;
info.logZ_old=lgZold; info.base_numerical_valid=st.numerical_valid;
info.base_bp_converged=st.bp_converged;
if ~st.numerical_valid
    info.reason=sprintf('the base objective is invalid (%s): no M step',st.reason);
    return;
end
if ~st.bp_converged && ~opts.allow_nonconverged_prior
    info.reason=sprintf(['the base prior BP did not converge (%s): no M step ' ...
        '(policy: %s)'],st.reason,opts.policy_tag);
    return;
end
info.Qold=Qold;
epsQ=C.learn_spec.epsQ*max(1,abs(Qold));
% ------------------------------------------------------------------
% the gradient: the boundary-consistent finite difference of the
% COMPLETE objective, one coordinate at a time. THE FULL per-coordinate
% box is passed, so no other coordinate is ever clipped to the box of
% the coordinate being differentiated.
% ------------------------------------------------------------------
Qfun=@(x) av_qvalue(C,E,nd,nl,x,Tpost);
g=zeros(3,1); ge=zeros(3,1); sch=cell(3,1);
for d=1:3
    if ~learn(d), continue; end
    [gd,fi]=av_mrf_fd_grad_v2(Qfun,theta,d,C.learn_spec.fd_step,box);
    g(d)=gd; sch{d}=fi.scheme;
    info.n_bp=info.n_bp+fi.n_bp; info.n_bp_iter=info.n_bp_iter+fi.n_bp_iter;
    if fi.invalid
        info.fd_invalid=true; info.fd_reason=sprintf('coordinate %d: %s',d,fi.invalid_reason);
        info.reason=sprintf('the finite difference of coordinate %d is invalid (%s): no M step', ...
            d,fi.invalid_reason);
        info.g=g; info.fd_scheme=sch;
        return;
    end
end
info.g=g; info.fd_scheme=sch;
% the ENVELOPE gradient is REPORTED as an independent check (it is exact
% on a tree and at a stationary point of the BP; it is NEVER used to
% drive the step)
ge=av_mrf_envelope_grad_v2(C,E,nd,nl,theta,Tpost);
info.g_edge=ge;
% ------------------------------------------------------------------
% the projected gradient and the KKT residual
% ------------------------------------------------------------------
[pg,pginfo]=av_mrf_project_v2(g,theta,box,learn);
info.project_info=pginfo;
info.kkt=max(abs(pg));
if ~isfinite(info.kkt)
    info.reason='the projected gradient is not finite: no M step';
    return;
end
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
tr_step=[]; tr_theta=[]; tr_Q=[]; tr_dQ=[]; tr_logZ=[]; tr_acc=[]; tr_disp=[];
for it=1:C.learn_spec.backtrack_max
    trial=theta;
    for d=1:3
        if learn(d), trial(d)=trial(d)+step*gn(d); end
    end
    trial_raw=trial;
    trial=min(max(trial,box(:,1)),box(:,2));
    [Qtrial,lgZt,stt,rest,const,nnegt,nt,nit]=av_mrf_objective_v2(C,E,nd,nl,trial,Tpost);
    info.n_bp=info.n_bp+nt; info.n_bp_iter=info.n_bp_iter+nit;
    info.Qtrial=Qtrial; info.logZ_trial=lgZt; info.trial_reason=stt.reason;
    tr_disp(end+1,:)=trial(:)'-trial_raw(:)'; %#ok<AGROW>
    if stt.ok && isfinite(Qtrial)
        dQ=Qtrial-Qold;
        info.dQ=dQ;
        if dQ>=-epsQ
            theta_new=trial; ok=true; info.accepted=true;
            info.n_backtrack=it-1;
            tr_step(end+1)=it; tr_theta(end+1,:)=trial(:)'; %#ok<AGROW>
            tr_Q(end+1)=Qtrial; tr_dQ(end+1)=dQ; tr_logZ(end+1)=lgZt; tr_acc(end+1)=1; %#ok<AGROW>
            info.reason=sprintf('accepted after %d backtracks',it-1);
            info.trials=av_make_trials(tr_step,tr_theta,tr_Q,tr_dQ,tr_logZ,tr_acc,tr_disp);
            return;
        end
        info.reason=sprintf('the trial decreases Q by %.3e (> epsQ %.3e): rejected',-dQ,epsQ);
    else
        info.reason=sprintf('the trial is invalid (%s)',stt.reason);
    end
    tr_step(end+1)=it; tr_theta(end+1,:)=trial(:)'; %#ok<AGROW>
    tr_Q(end+1)=NaN; tr_dQ(end+1)=NaN; tr_logZ(end+1)=NaN; tr_acc(end+1)=0; %#ok<AGROW>
    step=step/2;
end
info.n_backtrack=C.learn_spec.backtrack_max;
info.reason=[info.reason ' after the backtracking budget'];
info.trials=av_make_trials(tr_step,tr_theta,tr_Q,tr_dQ,tr_logZ,tr_acc,tr_disp);
end

% =========================================================================
function T=av_make_trials(tr_step,tr_theta,tr_Q,tr_dQ,tr_logZ,tr_acc,tr_disp)
% THE LINE-SEARCH TRIALS as a struct array. NOT struct('step',{...}):
% a cell value would make struct() build a struct ARRAY of the wrong size.
T=struct('step',{},'theta',{},'Q',{},'dQ',{},'logZ',{},'accepted',{},'clip',{});
for k=1:numel(tr_step)
    T(k).step=tr_step(k);
    T(k).theta=tr_theta(k,:);
    T(k).Q=tr_Q(k);
    T(k).dQ=tr_dQ(k);
    T(k).logZ=tr_logZ(k);
    T(k).accepted=tr_acc(k);
    T(k).clip=tr_disp(k,:);
end
end

% =========================================================================
function [Q,nb,nit]=av_qvalue(C,E,nd,nl,x,Tpost)
% the objective value with the BP call counts (the contract of the
% finite-difference routine)
[Q,~,~,~,~,~,nb,nit]=av_mrf_objective_v2(C,E,nd,nl,x,Tpost);
end
