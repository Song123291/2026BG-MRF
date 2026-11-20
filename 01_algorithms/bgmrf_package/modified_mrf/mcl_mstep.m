function [theta_new, ok, info] = mcl_mstep(C,E,nd,nl,theta,Tpost,learn,opts)
% MCL_MSTEP -- THE LEARNING STEP OF THE MRF_CLOSED_LOOP_REPAIR ROUND.
%
% IDENTITY: MRF_CLOSED_LOOP_REPAIR_20261111 / MRF
%
% IT IS A **FAITHFUL COPY** OF v3_mrf_mstep. THE OBJECTIVE, THE
% PROJECTION, THE LINE SEARCH, THE BACKTRACKING AND THE ACCEPTANCE RULE
% ARE **UNCHANGED**. WHAT IS ADDED IS THE **GRADIENT-MODE DECISION**:
%
%   opts.grad_mode   'fd'       (THE REGISTERED BEHAVIOUR): THE STEP IS
%                              DRIVEN BY THE FINITE-DIFFERENCE GRADIENT.
%                       'envelope' THE STEP IS DRIVEN BY THE **ANALYTIC**
%                              (ENVELOPE) GRADIENT, WHICH IS THE EXACT
%                              DERIVATIVE OF THE REGISTERED OBJECTIVE
%                              **ON THE BRANCH THE BASE POINT SELECTS**:
%                                  dQ/deta      = S_prior - S_post
%                                  dQ/dbeta_nu  = Tpost_nu - T_prior_nu
%                                  dQ/dbeta_del = Tpost_del - T_prior_del
%                              WITH THE PRIOR'S STATISTICS TAKEN FROM A BP
%                              RUN WITH **THE SAME** OPTIONS (AND THEREFORE
%                              THE SAME BRANCH) AS THE OBJECTIVE'S OWN.
%                              IT COSTS **ONE** EXTRA PRIOR BP RUN.
%                       'auto'     THE FINITE DIFFERENCE IS USED WHEN THE
%                              BRANCH IS CONSISTENT (THE PROJECTED
%                              GRADIENTS AT THE PROBE STEP SIZES AGREE
%                              WITHIN opts.branch_tol) AND THE ENVELOPE
%                              GRADIENT IS USED WHEN THEY DO NOT. THE
%                              CHOICE AND THE DISAGREEMENT ARE RECORDED.
%   opts.branch_tol  THE RELATIVE DISAGREEMENT BETWEEN THE PROJECTED
%                     GRADIENTS AT THE PROBE STEP SIZES THAT DECIDES
%                     "THE BRANCH IS CONSISTENT".
%
% WHY THE ENVELOPE GRADIENT IS CORRECT HERE: THE OBJECTIVE IS
% Q(theta) = -eta*S_post + bn*Tpost_nu + bd*Tpost_del - logZ_prior, AND
% (BY THE ENVELOPE THEOREM, EXACTLY ON A TREE, AND EXACTLY AT A
% STATIONARY POINT OF THE BP)
%     d logZ_prior/d eta     = -S_prior,
%     d logZ_prior/d kappa_e = E[s_i s_j]_prior,e,
% SO THE GRADIENT ABOVE IS THE **ANALYTIC** DERIVATIVE OF THE REGISTERED
% OBJECTIVE. THE FINITE DIFFERENCE, IN CONTRAST, IS A DIFFERENCE OF TWO
% *BRANCH-SELECTED* VALUES: IF THE BP SWITCHES BRANCH BETWEEN THE BASE
% POINT AND THE DIFFERENCE POINT, THE FINITE DIFFERENCE MEASURES A JUMP
% AND NOT A GRADIENT.
%
% WITH THE DEFAULT OPTIONS (grad_mode = 'fd') THIS FUNCTION IS
% BIT-IDENTICAL TO v3_mrf_mstep (THE REGRESSION PROBE CHECKS IT).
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
if ~isfield(opts,'grad_mode'), opts.grad_mode = 'fd'; end
if ~isfield(opts,'branch_tol'), opts.branch_tol = 1e-3; end
% opts.branch_mode  'registered' (THE REGISTERED BEHAVIOUR): THE PRIOR BP
%                 IS RE-INITIALISED FROM ZERO MESSAGES AT **EVERY**
%                 OBJECTIVE EVALUATION. THE OBJECTIVE IS THEREFORE A
%                 **BRANCH-SELECTED** FUNCTION: WHERE THE BP SWITCHES
%                 BRANCH, Q IS DISCONTINUOUS, THE LINE SEARCH SEES A
%                 "PEAK" THAT IS AN ARTEFACT, AND THE M STEP CANNOT
%                 MOVE (THE MEASURED PROFILE: THE PRIOR'S ACTIVITY FLIPS
%                 SIGN ACROSS THE SEARCH DIRECTION, SEE
%                 results/phase2b_profile.csv).
%                 'continue' (THE REPAIR): THE PRIOR BP IS **WARM
%                 STARTED FROM THE BASE POINT's MESSAGES** FOR EVERY
%                 EVALUATION OF THIS M STEP, SO THE WHOLE LINE SEARCH
%                 FOLLOWS **ONE** BRANCH AND Q IS CONTINUOUS ALONG THE
%                 DIRECTION. IT COSTS **ONE** EXTRA PRIOR BP RUN PER M
%                 STEP. **THIS CHANGES THE OBJECTIVE's BRANCH
%                 SELECTION** (THE VALUE OF Q AT A GIVEN theta MAY
%                 CHANGE WHERE THE BRANCHES DIFFER), SO IT IS A
%                 **REGISTERED CHANGE OF THE TARGET**, LISTED AS ITS OWN
%                 VERSION IN THE REPORT.
if ~isfield(opts,'branch_mode'), opts.branch_mode = 'registered'; end
% opts.grad_mode 'newton' (THE REPAIR): THE **DIAGONAL NEWTON DIRECTION**.
%                 THE MEASURED DEFECT: THE OBJECTIVE IS EXTREMELY STIFF
%                 (THE CURVATURE ALONG THE SEARCH DIRECTION IS ~2e5)
%                 WHILE THE GRADIENT IS ~1e2, SO A STEP ALONG THE
%                 **NORMALISED** GRADIENT MUST BE ~1e-4 LONG AND THE
%                 PARAMETERS MOVE ONLY ~1e-4 PER ACCEPTED STEP: THE KKT
%                 RESIDUAL THEN DECAYS FAR TOO SLOWLY TO SETTLE
%                 INSIDE THE BUDGET. THE DIAGONAL NEWTON DIRECTION
%                 SCALES EACH COORDINATE BY ITS OWN CURVATURE, SO ALL
%                 THE COORDINATES MOVE AT THE SAME RATE.
%                 THE CURVATURE IS TAKEN FROM **THE FINITE DIFFERENCE's
%                 OWN EVALUATIONS** (THE SECOND DIFFERENCE OF THE THREE
%                 VALUES IT ALREADY COMPUTES), SO IT COSTS **NOTHING**.
%                 IT CHANGES THE **DIRECTION** ONLY (NOT THE OBJECTIVE,
%                 NOT THE PROJECTION, NOT THE ACCEPTANCE RULE); THE
%                 STATIONARY POINT OF THE OBJECTIVE IS UNCHANGED (A
%                 NEWTON STEP IS A DESCENT DIRECTION FOR A CONCAVE
%                 OBJECTIVE), BUT THE PATH CHANGES.
if ~isfield(opts,'newton_floor'), opts.newton_floor = 1; end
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
    'prior_ratio',NaN,'g_env',[NaN;NaN;NaN],'S_prior',NaN, ...
    'Tprior_nu',NaN,'Tprior_del',NaN,'grad_mode_used','fd', ...
    'branch_consistent',NaN,'fd_env_rel',NaN,'n_bp_env',0, ...
    'probe_rel_spread',NaN,'branch_mode','registered','n_bp_branch',0, ...
    'the_branch_activity_base',NaN,'the_branch_activity_trial',NaN, ...
    'the_branch_continuous',NaN,'newton_dir',[NaN;NaN;NaN], ...
    'the_curvature',[NaN;NaN;NaN]);
theta_new=theta; ok=false;
box=[C.learn_spec.eta_box; C.learn_spec.beta_box; C.learn_spec.beta_box];
% ------------------------------------------------------------------
% THE BRANCH CONTINUATION (THE REGISTERED REPAIR)
% ------------------------------------------------------------------
% THE PRIOR BP AT THE BASE POINT, WITH ITS MESSAGES. EVERY LATER
% EVALUATION OF THIS M STEP IS WARM-STARTED FROM THEM, SO THE LINE
% SEARCH FOLLOWS ONE BRANCH.
info.branch_mode = opts.branch_mode;
if strcmp(opts.branch_mode,'continue')
    b0=min(max(theta(:),[C.learn_spec.eta_box(1);C.learn_spec.beta_box(1); ...
        C.learn_spec.beta_box(1)]),[C.learn_spec.eta_box(2); ...
        C.learn_spec.beta_box(2);C.learn_spec.beta_box(2)]);
    kapE0=[b0(2)*ones(nd,1); b0(3)*ones(nl,1)];
    bp0 = v3_mrf_bp(zeros(C.Q,1),E,kapE0,C.Q,-2*b0(1)*ones(C.Q,1), ...
        C.learn_spec.bp_damping_prior,C.learn_spec.prior_bp_maxit, ...
        C.learn_spec.prior_bp_tol,struct());
    info.n_bp_branch = 1;
    if bp0.converged && bp0.numerical_valid
        opts.bp.warm_mfw = bp0.mfw; opts.bp.warm_mbk = bp0.mbk;
        info.the_branch_activity_base = sum(2*bp0.rho-1);
    end
end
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
g=zeros(3,1); ge=zeros(3,1); sch=cell(3,1); Curv=zeros(3,1);
for d=1:3
    if ~learn(d), continue; end
    [gd,fi]=av_mrf_fd_grad_v2(Qfun,theta,d,C.learn_spec.fd_step,box);
    g(d)=gd; sch{d}=fi.scheme;
    % THE DIAGONAL CURVATURE, FROM THE FD's OWN THREE VALUES (FREE):
    % H_d = (Q(+h) - 2 Q(0) + Q(-h)) / h^2
    if isfield(fi,'Qp') && isfield(fi,'Qm') && isfield(fi,'Q0') && ...
            all(isfinite([fi.Qp fi.Qm fi.Q0]))
        hsym = 0.5*(abs(fi.dp)+abs(fi.dm));
        if hsym>0
            Curv(d) = (fi.Qp - 2*fi.Q0 + fi.Qm)/(hsym^2);
        end
    end
    info.n_bp=info.n_bp+fi.n_bp; info.n_bp_iter=info.n_bp_iter+fi.n_bp_iter;
    if fi.invalid
        info.fd_invalid=true; info.fd_reason=sprintf('coordinate %d: %s',d,fi.invalid_reason);
        info.reason=sprintf('the finite difference of coordinate %d is invalid (%s): no M step', ...
            d,fi.invalid_reason);
        info.g=g; info.fd_scheme=sch; info.the_curvature=Curv;
        return;
    end
end
info.g=g; info.fd_scheme=sch; info.the_curvature=Curv;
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
% =====================================================================
% THE GRADIENT-MODE DECISION (THE REGISTERED CANDIDATE)
% =====================================================================
% THE ENVELOPE GRADIENT, COMPUTED WITH **THE SAME** BP (THE SAME BRANCH,
% THE SAME OPTIONS, THE SAME BUDGET) AS THE OBJECTIVE'S OWN EVALUATION.
% IT IS ONLY EVALUATED WHEN THE MODE NEEDS IT, SO THE DEFAULT MODE
% ('fd') COSTS EXACTLY WHAT v3_mrf_mstep COSTS.
if ~strcmp(opts.grad_mode,'fd')
    [ge2,Spri,Tnu,Tdl] = local_envelope(C,E,nd,nl,theta,Tpost,opts);
    info.g_env=ge2; info.S_prior=Spri; info.Tprior_nu=Tnu; info.Tprior_del=Tdl;
    info.n_bp_env=1;
    % THE BRANCH CONSISTENCY: THE PROJECTED GRADIENTS AT THE PROBE STEP
    % SIZES MUST AGREE. THE SPREAD IS THE INSTRUMENT.
    if ~isempty(opts.grad_probe) && numel(gp)>=2 && all(isfinite(gp)) && max(gp)>0
        info.probe_rel_spread = max(abs(gp-min(gp)))/max(gp);
        info.branch_consistent = double(info.probe_rel_spread <= opts.branch_tol);
    end
    switch opts.grad_mode
        case 'envelope'
            if all(isfinite(ge2))
                g = ge2; info.grad_mode_used='envelope';
            else
                info.reason='the envelope gradient is not finite: no M step';
                info.g=g; return;
            end
        case 'auto'
            if isfinite(info.branch_consistent) && info.branch_consistent==1
                % THE BRANCH IS CONSISTENT: THE FINITE DIFFERENCE IS USED
                % (THE REGISTERED BEHAVIOUR)
            else
                if all(isfinite(ge2))
                    g = ge2; info.grad_mode_used='envelope';
                else
                    info.reason=['the branch is inconsistent and the envelope ' ...
                        'gradient is not finite: no M step'];
                    info.g=g; return;
                end
            end
    end
    % THE DISAGREEMENT BETWEEN THE TWO GRADIENTS: RECORDED, NEVER A
    % SILENT SUBSTITUTE
    if all(isfinite(ge)) && all(isfinite(ge2)) && max(abs(ge))>0
        info.fd_env_rel = max(abs(ge-ge2))/max(max(abs(ge)),eps);
    end
end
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
% THE DIAGONAL NEWTON DIRECTION (THE REPAIR). THE LINE SEARCH USES
% `dir` INSTEAD OF `gn`; THE KKT RESIDUAL IS STILL THE PROJECTED
% GRADIENT's NORM (THE REGISTERED MEASURE).
dir=gn; info.newton_dir=[NaN;NaN;NaN];
if strcmp(opts.grad_mode,'newton')
    Hn = Curv;
    Hn(~isfinite(Hn)) = 0;
    small = abs(Hn)<opts.newton_floor;
    Hn(small) = opts.newton_floor;
    Hn(Hn==0) = opts.newton_floor;
    ndv = (pg./Hn)';
    % THE BOX-AWARE NEWTON DIRECTION: A COORDINATE THAT IS PINNED (THE
    % GRADIENT POINTS OUT OF THE BOX) DOES NOT MOVE.
    pinned = (pg>0 & theta>=box(:,2)-1e-12) | (pg<0 & theta<=box(:,1)+1e-12);
    ndv(pinned) = 0;
    if norm(ndv)>0
        dir = ndv/norm(ndv);
        info.newton_dir = ndv(:);
    end
end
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
            if learn(d), trial(d)=trial(d)+sg(i)*dir(d); end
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
        [s2,q2,lg2]=local_golden(C,E,nd,nl,theta,Tpost,opts,box,dir,learn, ...
            slo, shi, opts.scan_refine);
        if isfinite(q2)
            trial=theta;
            for d=1:3
                if learn(d), trial(d)=trial(d)+s2*dir(d); end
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
        if learn(d), trial(d)=trial(d)+step*dir(d); end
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
function [ge,Sprior,Tprior_nu,Tprior_dl] = local_envelope(C,E,nd,nl,theta,Tpost,opts)
% THE ENVELOPE GRADIENT, COMPUTED WITH **THE SAME** BP CALL AS THE
% OBJECTIVE'S OWN (THE SAME BRANCH, THE SAME OPTIONS, THE SAME BUDGET).
box=[C.learn_spec.eta_box; C.learn_spec.beta_box; C.learn_spec.beta_box];
b=min(max(theta(:),box(:,1)),box(:,2));
eta=b(1); bn=b(2); bd=b(3);
kapE=[bn*ones(nd,1); bd*ones(nl,1)];
h0=-2*eta*ones(C.Q,1);
bp = v3_mrf_bp(zeros(C.Q,1),E,kapE,C.Q,h0, ...
    C.learn_spec.bp_damping_prior,C.learn_spec.prior_bp_maxit, ...
    C.learn_spec.prior_bp_tol, opts.bp);
if ~bp.converged || isempty(bp.pair_mean) || ~bp.numerical_valid
    ge=[NaN;NaN;NaN]; Sprior=NaN; Tprior_nu=NaN; Tprior_dl=NaN; return;
end
Sprior=sum(2*bp.rho-1);
Tprior_nu=sum(bp.pair_mean(1:nd));
Tprior_dl=sum(bp.pair_mean(nd+1:end));
ge=[Sprior-Tpost(1); Tpost(2)-Tprior_nu; Tpost(3)-Tprior_dl];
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
