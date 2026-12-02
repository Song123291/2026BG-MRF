function [theta_new, ok, info] = v3_mrf_mstep(C,E,nd,nl,theta,Tpost,learn,opts)
% V3_MRF_MSTEP -- THE LEARNING STEP, WITH THE INNER-SOLVER OPTIONS AND
% THE GRADIENT INSTRUMENT.
%
% IDENTITY: CONTINUOUS_REPAIR_V3_20261110 / MRF
%
% IT IS A FAITHFUL COPY OF av_mrf_mstep_v2 (THE VALIDATION ROUND'S
% REPAIRED M STEP). **THE OBJECTIVE, THE PROJECTION, THE LINE SEARCH,
% THE BACKTRACKING AND THE ACCEPTANCE RULE ARE UNCHANGED.** WHAT IS ADDED:
%
%   opts.bp          THE INNER-SOLVER OPTIONS (the warm start, the
%                    relative stopping criterion) PASSED TO THE OBJECTIVE.
%                    **THEY CHANGE THE SOLVE PATH, NOT THE TARGET.**
%   opts.grad_probe  A VECTOR OF FINITE-DIFFERENCE STEP SIZES. THE
%                    PROJECTED GRADIENT IS COMPUTED AT **EACH** OF THEM
%                    AND REPORTED IN info.grad_probe. THIS IS THE
%                    INSTRUMENT THAT SEPARATES
%                      (a) A GENUINELY LARGE GRADIENT (the parameters
%                          really are far from the optimum), FROM
%                      (b) A FINITE-DIFFERENCE ESTIMATION FAILURE (the
%                          gradient is an artefact of the step size).
%                    THE REGISTERED VALUE IS THE FIRST ENTRY, SO THE
%                    BEHAVIOUR IS UNCHANGED.
%
% THE INSTRUMENT IS REGISTERED IN info.prior_res_traj (the PRIOR BP'S
% RESIDUAL TRAJECTORY AT THE BASE POINT) AND info.prior_reason.
if nargin < 8 || isempty(opts), opts = struct(); end
if ~isfield(opts,'allow_nonconverged_prior'), opts.allow_nonconverged_prior=false; end
if ~isfield(opts,'policy_tag'), opts.policy_tag='default'; end
if ~isfield(opts,'bp'), opts.bp = struct(); end
if ~isfield(opts,'grad_probe'), opts.grad_probe = []; end
% THE ADAPTIVE STEP (THE **SOLVE PATH** ONLY, REGISTERED AND LABELLED):
%   opts.step0   THE INITIAL STEP ALONG THE NORMALISED PROJECTED GRADIENT
%                (THE DEFAULT IS THE REGISTERED direction_step_max).
%   opts.growth  THE FACTOR BY WHICH THE STEP IS **ENLARGED** AFTER AN
%                ACCEPTED TRIAL. growth = 1 REPRODUCES THE REGISTERED
%                BEHAVIOUR BIT FOR BIT; growth > 1 LETS THE LINE SEARCH
%                FIND THE ONE-DIMENSIONAL OPTIMUM INSTEAD OF CRAWLING AT
%                A FIXED 0.05.
% **THE OBJECTIVE, THE GRADIENT AND THE STATIONARY POINT ARE UNCHANGED**:
% THE STEP LENGTH ONLY DECIDES HOW FAR ALONG THE (SAME) DIRECTION THE
% SOLVER WALKS. THIS IS A **SOLVER** CHANGE, NOT A MODEL CHANGE.
if ~isfield(opts,'step0'), opts.step0 = []; end
if ~isfield(opts,'growth'), opts.growth = 1; end
% THE LINE-SEARCH MODE (THE **SOLVE PATH** ONLY):
%   'registered'  THE FROZEN BEHAVIOUR: A FIXED STEP (direction_step_max)
%                 WITH A HALVING BACKTRACK. IT CAN **NEVER** ENLARGE THE
%                 STEP, SO IF THE ONE-DIMENSIONAL OPTIMUM IS FURTHER
%                 AWAY THAN THE FIXED STEP, THE M STEP CANNOT REACH IT.
%   'scan1d'      THE STEP IS CHOSEN BY **MAXIMISING Q_c** ON THE SAME
%                 DIRECTION: A GRID OF STEPS IS EVALUATED AND THE BEST
%                 ONE IS TAKEN (WITH AN OPTIONAL GOLDEN-SECTION
%                 REFINEMENT). THE OBJECTIVE, THE GRADIENT, THE
%                 PROJECTION, THE CLIPPING AND THE ACCEPTANCE RULE ARE
%                 THE REGISTERED ONES, SO **THE STATIONARY POINT DOES
%                 NOT MOVE**; ONLY THE PATH TAKEN TO IT CHANGES.
if ~isfield(opts,'linemode'), opts.linemode = 'registered'; end
if ~isfield(opts,'scan_grid'), opts.scan_grid = []; end
if ~isfield(opts,'scan_refine'), opts.scan_refine = 0; end
if ~isfield(opts,'scan_rho'), opts.scan_rho = 3; end
% THE **STEP CAP** (THE SOLVE PATH ONLY, THE FIXED POINT PRESERVED):
%   opts.step_cap  THE LARGEST STEP ALLOWED ALONG THE DIRECTION. WITH THE
%                  CAP SET TO THE REGISTERED `direction_step_max` (0.05),
%                  THE REPAIRED LINE SEARCH **NEVER TAKES A STEP LONGER
%                  THAN THE PRODUCTION ONE**, BUT IT IS FREE TO TAKE A
%                  **SHORTER** ONE -- WHICH THE PRODUCTION'S
%                  HALVING-ONLY LADDER CANNOT ALWAYS REACH (THE OPTIMAL
%                  STEP VARIES BY TWO ORDERS OF MAGNITUDE).
%                  WHY IT IS NEEDED: WITHOUT THE CAP THE ONE-DIMENSIONAL
%                  MAXIMISATION TAKES THE **LARGEST** IMPROVING STEP, AND
%                  WITH THE PARAMETERS RESTING ON A BOX BOUND THAT STEP
%                  CARRIES THEM **ACROSS THE WHOLE BOX** (THE MEASURED
%                  RESULT: THE PARAMETERS THEN OSCILLATE WITH A SMALL
%                  AMPLITUDE INSTEAD OF SETTLING).
%                  A STEP CAP **PRESERVES THE FIXED POINT** (A FIXED POINT
%                  OF THE MAP IS STILL A FIXED POINT: THE STEP IS ZERO
%                  THERE).
if ~isfield(opts,'step_cap'), opts.step_cap = []; end
info=struct('Qold',NaN,'Qtrial',NaN,'dQ',NaN,'g',[NaN;NaN;NaN], ...
    'g_edge',[NaN;NaN;NaN],'kkt',NaN,'reason','','n_bp',0,'n_bp_iter',0, ...
    'n_backtrack',0,'accepted',false,'trials',{{}},'base_reason','', ...
    'trial_reason','','logZ_old',NaN,'logZ_trial',NaN, ...
    'fd_scheme',{{}},'fd_invalid',false,'fd_reason','', ...
    'base_numerical_valid',false,'base_bp_converged',false, ...
    'policy_tag',opts.policy_tag,'identity','V3_MRF_MSTEP', ...
    'prior_res_traj',zeros(0,1),'prior_reason','','prior_scale',0, ...
    'prior_iters',0,'prior_stop_rule','','grad_probe',[], ...
    'kkt_probe',[],'prior_final_res',NaN,'prior_monotone',NaN, ...
    'prior_ratio',NaN);
theta_new=theta; ok=false;
box=[C.learn_spec.eta_box; C.learn_spec.beta_box; C.learn_spec.beta_box];
% ------------------------------------------------------------------
% the base point
% ------------------------------------------------------------------
[Qold,lgZold,st,resb,consb,nnegb,nb,nbi]=v3_mrf_objective(C,E,nd,nl,theta,Tpost,opts);
info.n_bp=nb; info.n_bp_iter=nbi; info.base_reason=st.reason;
info.logZ_old=lgZold; info.base_numerical_valid=st.numerical_valid;
info.base_bp_converged=st.bp_converged;
% THE INSTRUMENT IS FILLED **BEFORE** THE EARLY RETURNS: THE ROUNDS IN
% WHICH THE M STEP IS REFUSED ARE EXACTLY THE ROUNDS THE DIAGNOSIS NEEDS.
info.prior_res_traj=st.prior_res_traj; info.prior_reason=st.reason;
info.prior_scale=st.prior_scale; info.prior_iters=st.prior_iters;
info.prior_stop_rule=st.prior_stop_rule;
if ~isempty(st.prior_res_traj)
    info.prior_final_res=st.prior_res_traj(end);
    % THE RESIDUAL TRAJECTORY IS MONOTONICALLY DECREASING OR NOT: THAT IS
    % THE INSTRUMENT THAT SEPARATES "THE BUDGET OR THE CRITERION IS THE
    % PROBLEM" FROM "THE MESSAGE MAP DOES NOT CONVERGE".
    d=st.prior_res_traj(2:end)-st.prior_res_traj(1:end-1);
    info.prior_monotone=mean(d<=0);
    info.prior_ratio=st.prior_res_traj(end)/max(st.prior_res_traj(1),realmin);
else
    info.prior_final_res=NaN; info.prior_monotone=NaN; info.prior_ratio=NaN;
end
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
% THE BASE-POINT BUNDLE: EVERYTHING THE ONE-DIMENSIONAL PROBE NEEDS TO
% RE-EVALUATE THE OBJECTIVE AT AN ARBITRARY POINT WITHOUT RE-DERIVING
% ANYTHING. (THE OBJECTIVE IS A FUNCTION OF (E, nd, nl, Tpost, theta).)
info.base_Qc=Qold;
info.base=struct('E',E,'nd',nd,'nl',nl,'Tpost',Tpost,'theta',theta(:), ...
    'Qold',Qold,'logZ',lgZold);
epsQ=C.learn_spec.epsQ*max(1,abs(Qold));
% ------------------------------------------------------------------
% the gradient: the boundary-consistent finite difference of the
% COMPLETE objective, one coordinate at a time.
% ------------------------------------------------------------------
Qfun=@(x) v3_qvalue(C,E,nd,nl,x,Tpost,opts);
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
% ------------------------------------------------------------------
% THE GRADIENT INSTRUMENT: THE PROJECTED GRADIENT AT SEVERAL STEP SIZES
% ------------------------------------------------------------------
if ~isempty(opts.grad_probe)
    gp = zeros(numel(opts.grad_probe),1); kg = zeros(numel(opts.grad_probe),1);
    for s=1:numel(opts.grad_probe)
        hs = opts.grad_probe(s);
        gs = zeros(3,1); bad = false;
        for d=1:3
            if ~learn(d), continue; end
            [gd,fi]=av_mrf_fd_grad_v2(Qfun,theta,d,hs,box);
            if fi.invalid, bad = true; break; end
            gs(d)=gd;
        end
        if bad, continue; end
        [pgs,~]=av_mrf_project_v2(gs,theta,box,learn);
        gp(s)=max(abs(pgs)); kg(s)=max(abs(gs));
    end
    info.grad_probe=gp; info.kkt_probe=kg;
end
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
tr_step=[]; tr_theta=[]; tr_Q=[]; tr_dQ=[]; tr_logZ=[]; tr_acc=[]; tr_disp=[];
if strcmp(opts.linemode,'scan1d')
    % ---- THE 1-D MAXIMISATION ALONG THE SAME DIRECTION -------------------
    % THE OBJECTIVE, THE GRADIENT, THE PROJECTION AND THE ACCEPTANCE RULE
    % ARE THE REGISTERED ONES. ONLY THE **STEP LENGTH** IS CHOSEN BY A
    % MAXIMISATION INSTEAD OF BEING FIXED AT 0.05.
    sg = opts.scan_grid;
    if isempty(sg)
        sg = unique([logspace(-4,1.5,24), C.learn_spec.direction_step_max ./ (2.^(0:4))]);
    end
    % THE STEP CAP: THE GRID IS **TRUNCATED** AT THE CAP AND THE CAP
    % ITSELF IS ADDED (SO THE LARGEST ALLOWED STEP IS ALWAYS TRIED).
    cap = opts.step_cap;
    if isempty(cap), cap = C.learn_spec.direction_step_max; end
    if ~isempty(cap) && isfinite(cap) && cap>0
        sg = unique([sg(sg<=cap), cap]);
        sg = sg(sg>0);
    end
    bQ = -Inf; bI = NaN; bS = NaN; bLg = NaN;
    for i=1:numel(sg)
        trial=theta;
        for d=1:3
            if learn(d), trial(d)=trial(d)+sg(i)*gn(d); end
        end
        trial_raw=trial;
        trial=min(max(trial,box(:,1)),box(:,2));
        [Qtrial,lgZt,stt]=v3_mrf_objective(C,E,nd,nl,trial,Tpost,opts);
        info.n_bp=info.n_bp+1; info.n_bp_iter=info.n_bp_iter+stt.prior_iters;
        tr_disp(end+1,:)=trial(:)'-trial_raw(:)'; %#ok<AGROW>
        tr_step(end+1)=i; tr_theta(end+1,:)=trial(:)'; %#ok<AGROW>
        tr_Q(end+1)=Qtrial; tr_dQ(end+1)=Qtrial-Qold; tr_logZ(end+1)=lgZt; %#ok<AGROW>
        tr_acc(end+1)=double(stt.ok && isfinite(Qtrial) && Qtrial>=Qold-epsQ);
        if stt.ok && isfinite(Qtrial) && Qtrial>bQ
            bQ=Qtrial; bI=numel(tr_Q); bS=sg(i); bLg=lgZt;
        end
    end
    % ---- THE LOCAL REFINEMENT (A GOLDEN SECTION INSIDE A BRACKET) ------
    if opts.scan_refine>0 && isfinite(bS)
        rho = opts.scan_rho;
        slo = bS/rho; shi = bS*rho;
        if isempty(cap), cap = C.learn_spec.direction_step_max; end
    if ~isempty(cap) && isfinite(cap) && cap>0
            slo = max(slo, min(cap, sg(1))); shi = min(shi, cap);
        end
        if shi<=slo, slo = shi; end
        [s2,q2,lg2]=local_golden(C,E,nd,nl,theta,Tpost,opts,box,gn,learn, ...
            slo, shi, opts.scan_refine);
        if isfinite(q2)
            trial=theta;
            for d=1:3
                if learn(d), trial(d)=trial(d)+s2*gn(d); end
            end
            trial_raw=trial; trial=min(max(trial,box(:,1)),box(:,2));
            tr_disp(end+1,:)=trial(:)'-trial_raw(:)'; %#ok<AGROW>
            tr_step(end+1)=numel(sg)+1; tr_theta(end+1,:)=trial(:)'; %#ok<AGROW>
            tr_Q(end+1)=q2; tr_dQ(end+1)=q2-Qold; tr_logZ(end+1)=lg2; %#ok<AGROW>
            tr_acc(end+1)=double(q2>=Qold-epsQ);
            if q2>bQ, bQ=q2; bI=numel(tr_Q); bS=s2; bLg=lg2; end
        end
    end
    info.n_backtrack=numel(tr_Q);
    info.Qtrial=bQ; info.logZ_trial=bLg;
    info.step_used=bS;
    info.scan_grid=sg;
    info.trials=v3_make_trials(tr_step,tr_theta,tr_Q,tr_dQ,tr_logZ,tr_acc,tr_disp);
    if isfinite(bQ) && (bQ-Qold)>=-epsQ
        theta_new=tr_theta(bI,:)'; ok=true; info.accepted=true;
        info.dQ=bQ-Qold;
        info.reason=sprintf(['accepted by the 1-D maximisation (the step %.6e, ' ...
            'the gain %.6e)'],bS,bQ-Qold);
        info.step_after=bS;
        return;
    end
    info.dQ=NaN;
    info.reason=sprintf(['the 1-D maximisation found no improvement over %d steps ' ...
        '(the best %.6e, the base %.6e)'],numel(tr_Q),bQ,Qold);
    return;
end
if isempty(opts.step0), step=C.learn_spec.direction_step_max; else, step=opts.step0; end
for it=1:C.learn_spec.backtrack_max
    trial=theta;
    for d=1:3
        if learn(d), trial(d)=trial(d)+step*gn(d); end
    end
    trial_raw=trial;
    trial=min(max(trial,box(:,1)),box(:,2));
    [Qtrial,lgZt,stt,rest,const,nnegt,nt,nit]=v3_mrf_objective(C,E,nd,nl,trial,Tpost,opts);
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
            % THE ADAPTIVE STEP: THE NEXT TRIAL STARTS FURTHER ALONG THE
            % SAME DIRECTION (THE SOLVE PATH ONLY; THE STATIONARY POINT
            % DOES NOT MOVE).
            info.step_used=step;
            info.step_after=step*opts.growth;
            info.trials=v3_make_trials(tr_step,tr_theta,tr_Q,tr_dQ,tr_logZ,tr_acc,tr_disp);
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
info.trials=v3_make_trials(tr_step,tr_theta,tr_Q,tr_dQ,tr_logZ,tr_acc,tr_disp);
end
% =========================================================================
function T=v3_make_trials(tr_step,tr_theta,tr_Q,tr_dQ,tr_logZ,tr_acc,tr_disp)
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
function [Q,nb,nit]=v3_qvalue(C,E,nd,nl,x,Tpost,opts)
[Q,~,~,~,~,~,nb,nit]=v3_mrf_objective(C,E,nd,nl,x,Tpost,opts);
end
% =========================================================================
function [Q,lgZ]=local_Qat(C,E,nd,nl,theta,Tpost,opts,box,gn,learn,s)
% THE **REGISTERED** OBJECTIVE AT THE POINT theta + s*gn (CLIPPED TO THE
% BOX EXACTLY AS THE M STEP DOES IT). NO OTHER OBJECTIVE IS USED.
tr = theta;
for d=1:3
    if learn(d), tr(d)=tr(d)+s*gn(d); end
end
tr = min(max(tr,box(:,1)),box(:,2));
[Q,lgZ]=v3_mrf_objective(C,E,nd,nl,tr,Tpost,opts);
end
% =========================================================================
function [sbest,Qbest,lgbest]=local_golden(C,E,nd,nl,theta,Tpost,opts,box,gn,learn,s_lo,s_hi,nit)
% THE GOLDEN SECTION SEARCH ON THE BRACKET [s_lo,s_hi]. IT RE-EVALUATES
% THE **REGISTERED** OBJECTIVE, SO IT CANNOT CHANGE THE TARGET: IT ONLY
% CHOOSES THE STEP LENGTH.
gr = (sqrt(5)-1)/2;
a = s_lo; b = s_hi;
c = b - gr*(b-a); d_ = a + gr*(b-a);
Qc = local_Qat(C,E,nd,nl,theta,Tpost,opts,box,gn,learn,c);
lgC = NaN;
Qd = local_Qat(C,E,nd,nl,theta,Tpost,opts,box,gn,learn,d_);
lgD = NaN;
for it=1:nit
    if ~isfinite(Qc), Qc = -inf; end
    if ~isfinite(Qd), Qd = -inf; end
    if Qc > Qd
        b = d_; d_ = c; Qd = Qc; lgD = lgC; c = b - gr*(b-a);
        [Qc,lgC]=local_Qat(C,E,nd,nl,theta,Tpost,opts,box,gn,learn,c);
    else
        a = c; c = d_; Qc = Qd; lgC = lgD; d_ = a + gr*(b-a);
        [Qd,lgD]=local_Qat(C,E,nd,nl,theta,Tpost,opts,box,gn,learn,d_);
    end
end
s1=(a+b)/2;
[Q1,lg1]=local_Qat(C,E,nd,nl,theta,Tpost,opts,box,gn,learn,s1);
if Qc>=Q1 && Qc>=Qd, sbest=c; Qbest=Qc; lgbest=lgC;
elseif Qd>=Q1, sbest=d_; Qbest=Qd; lgbest=lgD;
else, sbest=s1; Qbest=Q1; lgbest=lg1;
end
end
