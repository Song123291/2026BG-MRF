function [st_next, dg] = mcl_step(st, A, y, tau, cfg)
% MCL_STEP -- THE COMPLETE ONE-STEP MAP OF THE MRF ARM.
%
% IDENTITY: MRF_CLOSED_LOOP_REPAIR_20261111 / MRF
%
% =====================================================================
% WHAT THIS FUNCTION IS
% =====================================================================
% IT IS **ONE** ROUND OF THE MRF ARM, WRITTEN AS A FUNCTION OF THE FULL
% STATE, SO THAT
%   (1) THE CONTINUOUS EXECUTION AND A CHECKPOINT RESTORE ARE THE SAME
%       COMPUTATION (THE STATE CARRIES EVERY MEMORY), AND
%   (2) EVERY COMPONENT'S **UNDAMPED** RESIDUAL AND **ACTUAL** CHANGE CAN
%       BE MEASURED SEPARATELY, SO A SMALL DAMPING CANNOT MANUFACTURE A
%       CONVERGENCE.
%
% IT READS **NO** TRUTH, **NO** SUPPORT AND **NO** NMSE.
%
% =====================================================================
% THE STATE (EVERY FIELD THAT AFFECTS THE NEXT ROUND)
% =====================================================================
%   st.h          the estimate (the UAMP's input)
%   st.vh         the scalar belief variance (the UAMP's interface)
%   st.v          the activity variance (the E-step and the v update)
%   st.g          the UAMP Onsager message (the next sweep's initial point)
%   st.theta      (eta, beta_nu, beta_delay) -- THE CURRENT PARAMETERS
%   st.used_for_h (eta, beta_nu, beta_delay, v) -- THE PARAMETERS THAT
%                 PRODUCED st.h (SEPARATE FROM after_update)
%   st.after_update  the parameters after this round's update
%   st.vv         the belief variance vector
%   st.rho        the posterior belief of the LAST round (for the residual)
%   st.rho_prev   the posterior belief BEFORE the last round
%   st.vv_prev    the vv damping memory
%   st.vv_prev_rel the rel_vv diagnostic memory
%   st.h_prev     the h damping memory
%   st.d_prev     the drift-direction memory (diagnostic only)
%   st.rho_ref    the freeze_rho ablation memory
%   st.rho_ref_d  the rho damping memory
%   st.vv_ref     the freeze_vv ablation memory
%   st.bp_mfw     the posterior BP's forward messages (the BRANCH MEMORY;
%                 ONLY CARRIED WHEN cfg.track_branch IS TRUE)
%   st.bp_mbk     the posterior BP's backward messages
%   st.damp       THE PER-COMPONENT RELAXATION FACTORS
%                 (h, g, rho, v) WHEN THEY ARE **ADAPTIVE** (THE
%                 RESIDUAL-CONTROL CANDIDATE). THEY ARE PART OF THE
%                 STATE BECAUSE THEY AFFECT THE NEXT ROUND. FOR EVERY
%                 FACTOR d <> 0 THE RELAXED MAP HAS THE **SAME** FIXED
%                 POINTS AS THE UNRELAXED ONE (G = (1-d)x + dF,
%                 G = x <=> F = x), SO AN ADAPTIVE FACTOR DOES NOT MOVE
%                 THE FIXED POINT.
%   st.step0      THE M STEP'S STEP-SIZE MEMORY (THE ARM'S `last_step`):
%                 THE STEP OF THE LAST **ACCEPTED** TRIAL, CARRIED INTO
%                 THE NEXT ROUND. IT IS PART OF THE MAP: WITH growth = 1
%                 IT CHANGES THE LADDER'S **STARTING** STEP (AND HENCE
%                 THE TRIAL SEQUENCE) EVEN THOUGH IT CHANGES NEITHER
%                 THE OBJECTIVE NOR THE FIXED POINT.
%   st.round      the round counter
%
% =====================================================================
% THE STATE's TIMING AND UNITS (THE INSTRUCTION ASKS FOR THEM
% EXPLICITLY). "THE ROUND t" MEANS: THE MAP IS EVALUATED WITH THE STATE
% AS IT WAS AT THE END OF ROUND t-1; EVERY FIELD BELOW IS THEREFORE
% THE **INPUT** OF ROUND t, EXCEPT WHERE THE NAME SAYS OTHERWISE.
% =====================================================================
%   FIELD        | IT IS | PRODUCED BY | ITS UNIT
%   -------------|-------|-------------|------------------------------
%   h            | the estimate of the channel (the UAMP's INPUT) |
%                | the E-STEP of round t-1 (h = rho .* mu)        |
%                | dimensionless (the channel's impulse response)
%   vh           | the scalar belief variance given to the UAMP |
%                | the E-STEP of round t-1 (the mean of vv)       |
%                | the channel's amplitude squared
%   v            | the activity variance | the EM block of round t-1 |
%                | dimensionless
%   g            | the UAMP's ONSAGER MESSAGE | the UAMP sweep of round
%                | t-1 (it is the INITIAL POINT of round t's sweep) |
%                | dimensionless
%   theta        | (eta, beta_nu, beta_delay) | the M STEP of round t-1 |
%                | dimensionless
%   used_for_h   | the parameters that PRODUCED st.h (eta, bn, bd, v) |
%                | dimensionless
%   after_update | the parameters AFTER round t-1's update          |
%                | dimensionless
%   vv           | the belief variance vector (per grid cell) | the
%                | E-STEP of round t-1 | the channel's amplitude squared
%   rho          | the posterior belief (per grid cell) | the
%                | POSTERIOR BP of round t-1 | a probability in [0,1]
%   rho_prev     | the belief of round t-2 (the residual's reference) |
%                | a probability
%   vv_prev      | the DAMPED belief variance of round t-1 (the vv
%                | damping's memory) | amplitude squared
%   vv_prev_rel  | the same (the diagnostic's memory)             |
%   h_prev       | the estimate of round t-1 (the h damping's memory) |
%                | dimensionless
%   d_prev       | h_prev - h (the drift diagnostic)               |
%                | dimensionless
%   rho_ref      | the frozen rho (the ablation's memory)          |
%   rho_ref_d    | the DAMPED rho of round t-1 (the rho damping's
%                | memory) | a probability
%   vv_ref       | the frozen vv (the ablation's memory)           |
%   bp_mfw/mbk   | the posterior BP's forward/backward messages |
%                | the posterior BP of round t-1 (ONLY USED WHEN
%                | cfg.track_branch IS TRUE) | log-cavity fields
%   step0        | the M STEP's step-size memory (the accepted
%                | trial's step of the LAST ACCEPTED M step)      |
%                | a step along the NORMALISED direction (dimensionless)
%   round        | the round counter
%
% =====================================================================
% THE ORDER OF THE ROUND (THE FROZEN PRODUCTION'S ORDER, UNCHANGED)
% =====================================================================
%   1 the UAMP sweep (the trace mode) with (h, vh, g_init)
%   2 the external message ell from the sweep's (q_hat, vq)
%   3 the posterior BP on the graph -> rho, the pair means
%   4 the E-step: mu, u -> h_raw = rho.*mu, vv_raw
%   5 the vv damping (the retention semantics of the frozen code)
%   6 the h damping
%   7 the v update (the EM block)
%   8 the M step (the learning) -- ONLY IF cfg.learn
%   9 the state update
%
% EVERY STEP IS THE FROZEN PRODUCTION'S EXPRESSION (fun2_bgmrf_uamp_v2.m
% AND uamp_bgmrf_eq13_bg_ctrl567_local.m), EXCEPT WHERE A FLAG SAYS
% OTHERWISE, AND EVERY FLAG IS A REGISTERED, LABELLED CHANGE.
%
% THE OPTION OF THE MAP (cfg)
%   cfg.Cf          fa_config() (the learn_spec and the gates)
%   cfg.Ct          tud_config() (the BP damping, the budgets, the v damping)
%   cfg.G           the grid (the edge list)
%   cfg.learn       true: the M step runs; false: the parameters are fixed
%   cfg.h_damp      0 = off (the default)
%   cfg.rho_damp    0 = off
%   cfg.v_damp      0 = off
%   cfg.v_update    'em' (the default) | 'none'
%   cfg.bp_post     the posterior BP's options (the warm start)
%   cfg.mstep       the M step's options
%   cfg.track_branch  false (the registered behaviour: the BP RESTARTS FROM
%                   ZERO MESSAGES EVERY ROUND) | true (the BP's messages
%                   ARE CARRIED IN THE STATE, SO THE BRANCH IS TRACKED)
%   cfg.undamped    true: the UNDAMPED map is ALSO EVALUATED (for the
%                   per-component residuals); it costs a second sweep
if nargin < 5 || isempty(cfg), cfg = struct(); end
Cf = cfg.Cf; Ct = cfg.Ct; G = cfg.G;
if ~isfield(cfg,'learn'), cfg.learn = true; end
if ~isfield(cfg,'h_damp'), cfg.h_damp = 0; end
if ~isfield(cfg,'rho_damp'), cfg.rho_damp = 0; end
if ~isfield(cfg,'v_damp'), cfg.v_damp = 0; end
% THE UAMP MESSAGE (THE ONSAGER TERM) RELAXATION: 0 = OFF (THE
% REGISTERED BEHAVIOUR). IT IS A **COMPONENT-WISE** RELAXATION OF THE
% MESSAGE, SO THE FIXED POINT IS PRESERVED (G(x) = x <=> F(x) = x).
if ~isfield(cfg,'g_damp'), cfg.g_damp = 0; end
% THE RELAXATION FACTORS: THE STATE OVERRIDES THE CONFIGURATION WHEN IT
% CARRIES THEM (THE ADAPTIVE / RESIDUAL-CONTROL CANDIDATE).
DH = cfg.h_damp; DG = cfg.g_damp; DR = cfg.rho_damp; DV = cfg.v_damp;
if isfield(st,'damp') && ~isempty(st.damp)
    dd = st.damp(:)';
    if numel(dd)>=4
        DH = dd(1); DG = dd(2); DR = dd(3); DV = dd(4);
    end
end
% THE VARIANCE THAT IS FED TO THE UAMP:
%   'damped' (THE REGISTERED)  vh = mean(vv) WITH THE REGISTERED vv
%                              DAMPING (AN EMA OF THE LAST TWO ROUNDS)
%   'raw'    (THE CANDIDATE)  vh = mean(vv_raw) -- THE VARIANCE OF THE
%                              ESTIMATE **ACTUALLY USED** THIS ROUND.
% THE FIXED POINT IS PRESERVED: AT A FIXED POINT vv_raw = vv, SO THE TWO
% COINCIDE (THE PROOF IS COMPONENT BY COMPONENT).
if ~isfield(cfg,'vh_mode'), cfg.vh_mode = 'damped'; end
if ~isfield(cfg,'v_update'), cfg.v_update = 'em'; end
if ~isfield(cfg,'bp_post'), cfg.bp_post = struct(); end
if ~isfield(cfg,'mstep'), cfg.mstep = struct(); end
if ~isfield(cfg,'track_branch'), cfg.track_branch = false; end
if ~isfield(cfg,'undamped'), cfg.undamped = false; end
% THE POLICY ON A NON-CONVERGED POSTERIOR BP (THE ARM'S `skip_all`):
% WHEN THE POSTERIOR BP DID NOT CONVERGE, THE M STEP IS **NOT RUN AT
% ALL**: THE PARAMETERS ARE UNCHANGED AND THE ROUND IS RECORDED AS A
% SKIP. THIS IS PART OF THE MAP, NOT A DIAGNOSTIC.
if ~isfield(cfg,'policy'), cfg.policy = 'skip_all'; end

% THE ONE-TIME TRANSFORM (CACHED: THE SAME BYTES FOR THE SAME A)
persistent TKEY TCACHE
if isempty(TKEY) || ~isequal(TKEY,A)
    [U,Al,lambda] = tud_transform(A);
    TCACHE = struct('U',U,'Al',Al,'lambda',lambda);
    TKEY = A;
end
R = TCACHE.U'*y;
Al = TCACHE.Al; lambda = TCACHE.lambda;

[P,Q] = size(A);
E = [G.doppler_edges; G.delay_edges];
nd = G.n_doppler; nl = G.n_delay;

h  = st.h(:); vh = st.vh; v = st.v; g = st.g(:); theta = st.theta(:);
vv = st.vv(:); vv_prev = st.vv_prev; vv_prev_rel = st.vv_prev_rel;
h_prev = st.h_prev; d_prev = st.d_prev;
rho_ref = st.rho_ref; rho_ref_d = st.rho_ref_d; vv_ref = st.vv_ref;
rho_prev = st.rho_prev;
% THE M STEP'S STEP-SIZE MEMORY (THE ARM'S `last_step`)
if isfield(st,'step0'), step0_mem = st.step0; else, step0_mem = []; end

% ---- 1 the parameters THAT PRODUCE THIS ROUND'S h -----------------------
eta_used = theta(1); bn_used = theta(2); bd_used = theta(3); v_used = v;
kapE = [bn_used*ones(nd,1); bd_used*ones(nl,1)];
h0 = -2*eta_used*ones(Q,1);

% ---- 2 the UAMP sweep ----------------------------------------------------
L = tud_uamp_linear(R,Al,lambda,h,vh,tau,struct('mode','trace','g_init',g));
g_raw = L.g; q = L.q_hat; vq = L.vq;
% THE MESSAGE RELAXATION (COMPONENT-WISE, THE FIXED POINT IS PRESERVED)
if DG>0
    g_new = (1-DG)*g + DG*g_raw;
else
    g_new = g_raw;
end
ell = -log(vq+v) - abs(q).^2/(vq+v) + log(vq) + abs(q).^2/vq;

% ---- 3 the posterior BP ---------------------------------------------------
bpopt = cfg.bp_post;
if cfg.track_branch && isfield(st,'bp_mfw') && ~isempty(st.bp_mfw)
    bpopt.warm_mfw = st.bp_mfw; bpopt.warm_mbk = st.bp_mbk;
end
bp = v3_mrf_bp(ell,E,kapE,Q,h0,Ct.bp_damping,Ct.bp_maxit,Ct.bp_tol,bpopt);
rho = bp.rho; pair_mean = bp.pair_mean;
% ---- THE rho DAMPING (THE BP FEEDBACK GAIN) ---------------------------
% THE ARM HAS THIS SWITCH (opts.stab.rho_damp); THE REGISTERED VALUE IS
% 0 (OFF). IT IS APPLIED **BEFORE** THE E-STEP, EXACTLY AS IN THE ARM.
%
% **THE REGISTERED STATISTICAL INCONSISTENCY (FOUND BY THE SWITCH
% PARITY TEST):** THE ARM COMPUTES `S_post = sum(2*rho-1)` **BEFORE**
% THE rho DAMPING AND USES THE **DAMPED** rho IN THE E-STEP. WITH THE
% REGISTERED rho_damp = 0 THE TWO ARE THE SAME, SO IT NEVER BIT THE
% FROZEN PRODUCTION; WITH THE DAMPING ON, THE OBJECTIVE's ACTIVITY
% STATISTIC AND THE ESTIMATE COME FROM **DIFFERENT BELIEFS**.
% cfg.rho_stat_mode
%   'arm'        THE ARM's ORDER (S_post FROM THE **UNDAMPED** rho).
%                IT IS HERE ONLY SO THE MAP CAN BE PROVED TO BE THE
%                ARM's MAP (THE SWITCH PARITY TEST).
%   'consistent' (THE DEFAULT, THE REPAIR): S_post COMES FROM THE
%                **DAMPED** rho, I.E. FROM THE **SAME** BELIEF AS THE
%                ESTIMATE AND THE POSTERIOR VARIANCE. THIS IS THE
%                INSTRUCTION's RULE ("THE OBJECTIVE, THE BELIEF, THE
%                ENTROPY AND THE GRADIENT MUST COME FROM THE SAME ROUND
%                AND THE SAME STATISTICAL STATE").
if ~isfield(cfg,'rho_stat_mode'), cfg.rho_stat_mode = 'consistent'; end
S_post = sum(2*rho-1);
if DR>0 && ~isempty(rho_ref_d)
    rho = (1-DR)*rho_ref_d + DR*rho;
    if strcmp(cfg.rho_stat_mode,'consistent')
        S_post = sum(2*rho-1);
    end
end

% ---- 4 the E-step ---------------------------------------------------------
mu = (v/(vq+v)).*q; u = vq*v/(vq+v);
h_raw = rho.*mu;
vv_raw = rho.*(u+abs(mu).^2) - abs(h_raw).^2; vv_raw = max(vv_raw,1e-12);

% ---- 5 the vv damping (the FROZEN RETENTION SEMANTICS) ---------------------
if isempty(vv_prev)
    vv = vv_raw;
else
    vv = max((1-Ct.damp)*vv_raw + Ct.damp*vv_prev, 1e-12);
end

% ---- 6 the h damping ------------------------------------------------------
if DH>0 && ~isempty(h_prev)
    h_new = (1-DH)*h_prev + DH*h_raw;
else
    h_new = h_raw;
end
% THE DRIFT MEMORY (THE DIAGNOSTIC, THE SAME DEFINITION AS THE ARM'S):
% d = h_prev - h_new, TAKEN **AFTER** THE DAMPING.
d_new = [];
if ~isempty(h_prev)
    d_new = h_prev - h_new;
end

% ---- 7/8 the v update and the M step: THE ORDER IS A SWITCHABLE DEGREE OF FREEDOM ----
% THIS ROUND's ONLY CHANGE TO THE FROZEN ARM (SEE card.md Sec.2 AND Sec.5).
% BOTH BLOCKS ARE THE FROZEN ARM's, VERBATIM, AS FUNCTIONS; THEY READ THE SAME
% PRE-UPDATE STATE, SO SWAPPING THEM CHANGES ONLY THE COMMIT ORDER.
stage_order = 'v_first';
if isfield(cfg,'stage_order') && ~isempty(cfg.stage_order)
    stage_order = cfg.stage_order;
end
if strcmpi(stage_order,'mstep_first')
    [theta_new,mok,minfo,m_attempt,Tpost] = stage8_mstep(rho,mu,u,v,Ct,S_post,pair_mean,nd,nl,theta,E,Cf,cfg,step0_mem,bp,DV);
    [v_new,v_em,minfo_em] = stage7_vupdate(rho,mu,u,v,Ct,cfg,DV);
else
    [v_new,v_em,minfo_em] = stage7_vupdate(rho,mu,u,v,Ct,cfg,DV);
    [theta_new,mok,minfo,m_attempt,Tpost] = stage8_mstep(rho,mu,u,v,Ct,S_post,pair_mean,nd,nl,theta,E,Cf,cfg,step0_mem,bp,DV);
end
% ---- 9 the state update ---------------------------------------------------
st_next = st;
st_next.h = h_new;
if strcmp(cfg.vh_mode,'raw')
    st_next.vh = mean(vv_raw);   % THE VARIANCE OF THE ESTIMATE ACTUALLY USED
else
    st_next.vh = mean(vv);       % THE REGISTERED (DAMPED) VALUE
end
st_next.v = v_new;
st_next.g = g_new; st_next.theta = theta_new(:);
st_next.vv = vv; st_next.rho = rho; st_next.rho_prev = rho;
st_next.vv_prev = vv; st_next.vv_prev_rel = vv;
st_next.h_prev = h_new; st_next.d_prev = d_new;
st_next.rho_ref = rho_ref; st_next.rho_ref_d = rho; st_next.vv_ref = vv_ref;
st_next.bp_mfw = bp.mfw; st_next.bp_mbk = bp.mbk;
% THE STEP-SIZE MEMORY: IT IS UPDATED **ONLY** BY AN ACCEPTED TRIAL
% (THE ARM'S RULE). IT IS THE MEMORY THAT THE NEXT ROUND'S LADDER
% STARTS FROM.
if mok && isfield(minfo,'step_after') && isfinite(minfo.step_after)
    st_next.step0 = minfo.step_after;
else
    st_next.step0 = step0_mem;
% THE RELAXATION FACTORS ARE CARRIED IN THE STATE (THE ADAPTIVE
% CANDIDATE UPDATES THEM IN THE RUNNER)
if isfield(st,'damp') && ~isempty(st.damp)
    st_next.damp = st.damp;
end
end
st_next.used_for_h = [eta_used; bn_used; bd_used; v_used];
st_next.after_update = [theta_new(1); theta_new(2); theta_new(3); v_new];
st_next.round = st.round + 1;

% =====================================================================
% THE DIAGNOSTICS: THE PER-COMPONENT UNDAMPED RESIDUAL AND ACTUAL CHANGE
% =====================================================================
% THE UNDAMPED RESIDUAL OF A COMPONENT IS THE NORMALISED DISTANCE
% BETWEEN ITS INPUT AND ITS **UNDAMPED** OUTPUT (THE OUTPUT THE COMPONENT
% WOULD HAVE HAD WITH NO DAMPING). THE ACTUAL CHANGE IS THE NORMALISED
% DISTANCE BETWEEN ITS INPUT AND THE **DAMPED** OUTPUT THAT WAS ACTUALLY
% USED. BOTH ARE NORMALISED BY THE COMPONENT'S OWN SCALE, AND THE RATIO
% OF THE TWO IS THE **DAMPING ATTENUATION** -- THE NUMBER THAT MAKES A
% SMALL DAMPING VISIBLE (A CONVERGENCE THAT IS ONLY THE DAMPING IS A
% CONVERGENCE OF THE DAMPING, NOT OF THE MAP).
dg = struct();
dg.round = st.round+1;
dg.bp_converged = bp.converged; dg.bp_res = bp.final_res; dg.bp_iters = bp.iters;
dg.stage_order_used = stage_order;
dg.bp_scale = bp.scale; dg.bp_stop_rule = bp.stop_rule;
% THE INNER-SOLVER'S OWN DIAGNOSTICS (THE TRUNCATIONS AND THE GATES)
dg.bp_nclamped = bp.n_clamped_pair; dg.bp_minprob = bp.min_pair_prob;
dg.bp_msgclamped = sum(abs(bp.mfw)>=40) + sum(abs(bp.mbk)>=40);
dg.bp_nwarm = bp.n_warm;
% THE E-STEP'S QUANTITIES (THE AUDIT NEEDS THEM TO RECOMPUTE h AND vv)
dg.mu = mu; dg.u = u; dg.q = q; dg.vq = vq; dg.ell = ell;
dg.h_raw = h_raw; dg.vv_raw = vv_raw; dg.rho = rho;
dg.v_em = v_em; dg.v_used = v_used;
dg.em_skipped = minfo_em.skipped; dg.em_mass = minfo_em.mass;
dg.vv_floor = sum(vv_raw(:)<1e-12);
% THE VARIANCE THAT WAS FED TO THE UAMP AND THE ONE THAT MATCHES THE
% ESTIMATE ACTUALLY USED
dg.vh_used = vh; dg.vh_matching = mean(vv_raw);
dg.vh_rel_mismatch = abs(vh-mean(vv_raw))/max(abs(mean(vv_raw)),eps);
% THE MESSAGE THAT WAS USED AS THE UAMP'S INITIAL POINT
dg.g_init = g;
dg.S_post = S_post; dg.rho_bar = mean(rho);
dg.Tpost = Tpost;
dg.mstep_ok = mok; dg.mstep = minfo; dg.m_attempt = m_attempt;
dg.Qold = minfo.Qold; dg.Qtrial = minfo.Qtrial; dg.dQ = minfo.dQ;
dg.kkt = minfo.kkt;
dg.res = struct(); dg.change = struct(); dg.atten = struct();
% h
sc = norm(h);
if sc<=0
    % THE FIRST ROUND HAS NO PREVIOUS ESTIMATE: THE RELATIVE RESIDUAL IS
    % UNDEFINED (IT MUST NOT BE REPORTED AS A CONVERGENCE).
    dg.res.h = NaN; dg.change.h = NaN; dg.atten.h = NaN;
else
    dg.res.h = norm(h_raw-h)/sc;                 % THE UNDAMPED RESIDUAL
    dg.change.h = norm(h_new-h)/sc;              % THE ACTUAL CHANGE
    dg.atten.h = dg.change.h/max(dg.res.h,realmin);
end
% g (the UAMP message: THE RESIDUAL IS MEASURED ON THE **UNDAMPED**
% MESSAGE, THE CHANGE ON THE MESSAGE ACTUALLY USED)
sc = norm(g);
if sc<=0
    dg.res.g = NaN; dg.change.g = NaN; dg.atten.g = NaN;
else
    dg.res.g = norm(g_raw-g)/sc; dg.change.g = norm(g_new-g)/sc;
    dg.atten.g = dg.change.g/max(dg.res.g,realmin);
end
% vv
if isempty(vv_prev)
    % THE FIRST ROUND HAS NO PREVIOUS BELIEF VARIANCE: THE RESIDUAL IS
    % UNDEFINED (AND MATLAB'S EMPTY-OPERAND ARITHMETIC IS NOT SAFE).
    dg.res.vv = NaN; dg.change.vv = NaN; dg.atten.vv = NaN;
else
    sc = max(norm(vv_prev),eps);
    dg.res.vv = norm(vv_raw-vv_prev)/sc; dg.change.vv = norm(vv-vv_prev)/sc;
    dg.atten.vv = dg.change.vv/max(dg.res.vv,realmin);
end
% rho (the posterior belief: NOT DAMPED)
sc = max(norm(rho_prev),eps);
dg.res.rho = norm(rho-rho_prev)/sc; dg.change.rho = dg.res.rho; dg.atten.rho = 1;
% v (the activity variance: the EM damping is INSIDE tud_emv)
sc = max(norm(v),eps);
dg.res.v = norm(v_em-v)/sc; dg.change.v = norm(v_new-v)/sc;
dg.atten.v = dg.change.v/max(dg.res.v,realmin);
% theta (the parameters)
sc = max(norm(theta),eps);
dg.res.theta = norm(theta_new-theta)/sc; dg.change.theta = dg.res.theta; dg.atten.theta = 1;
% THE MEMORIES (their changes are reported so that a state that only
% rotates through its memories is visible)
dg.mem = struct('vv_prev',local_dn(vv,vv_prev), 'h_prev',local_dn(h_new,h_prev), ...
    'rho_ref_d',local_dn(rho,rho_ref_d));
dg.numerical_valid = double(all(isfinite(h_new)) && all(isfinite(vv)) && ...
    isfinite(vh) && isfinite(theta_new(1)) && isfinite(theta_new(2)) && ...
    isfinite(theta_new(3)) && all(isfinite(rho)));
end
% =========================================================================
function d = local_dn(a,b)
% THE NORMALISED DISTANCE, WITH THE EMPTY REFERENCE HANDLED (THE FIRST
% ROUND HAS NO PREVIOUS MEMORY, AND MATLAB'S EMPTY-OPERAND ARITHMETIC
% IS NOT SAFE).
d = NaN;
if isempty(a) || isempty(b), return; end
d = norm(a(:)-b(:));
end


function [v_new,v_em,minfo_em] = stage7_vupdate(rho,mu,u,v,Ct,cfg,DV)
if strcmp(cfg.v_update,'none')
    v_new = v;
    v_em = v;
    minfo_em = struct('skipped',false,'mass',sum(rho));
else
    [v_em,minfo_em] = tud_emv(rho,mu,u,v,Ct);
    if DV>0
        v_new = (1-DV)*v + DV*v_em;
    else
        v_new = v_em;
    end
end
end

function [theta_new,mok,minfo,m_attempt,Tpost] = stage8_mstep(rho,mu,u,v,Ct,S_post,pair_mean,nd,nl,theta,E,Cf,cfg,step0_mem,bp,DV)
Tpost = [S_post; sum(pair_mean(1:nd)); sum(pair_mean(nd+1:end))];
theta_new = theta; mok = false; minfo = struct();
% THE POLICY ON A NON-CONVERGED POSTERIOR BP (THE ARM'S `skip_all`):
% THE M STEP IS NOT RUN AT ALL. THE PARAMETERS ARE UNCHANGED AND THE
% ROUND'S Qold/Qtrial/dQ/kkt STAY NaN (EXACTLY AS IN THE ARM).
learn_now = [true true true];
if ~bp.converged
    switch cfg.policy
        case 'skip_all'
            learn_now = [false false false];
        case 'freeze_coupling'
            learn_now = [true false false];
        case 'continue_all'
            learn_now = [true true true];
    end
end
if cfg.learn && ~any(learn_now)
    minfo = struct('reason',sprintf( ...
        'the posterior BP did not converge: no M step (policy: %s)',cfg.policy), ...
        'Qold',NaN,'Qtrial',NaN,'dQ',NaN,'kkt',NaN,'g',[NaN;NaN;NaN], ...
        'n_bp',0,'n_bp_iter',0,'n_backtrack',NaN,'accepted',false, ...
        'trials',{{}},'step_after',NaN);
    m_attempt = 0;
elseif cfg.learn
    % THE M STEP'S OPTIONS: THE REGISTERED ONES PLUS THE **CARRIED STEP
    % MEMORY** (THE ARM'S `last_step`). THE MEMORY CHANGES THE LADDER'S
    % STARTING STEP AND NOTHING ELSE.
    mo = cfg.mstep;
    mo.step0 = step0_mem;
    [theta_new,mok,minfo] = mcl_mstep(Cf,E,nd,nl,theta,Tpost,learn_now,mo);
    m_attempt = 1;
else
    minfo = struct('reason','the parameters are frozen (the fixed-parameter study)', ...
        'Qold',NaN,'Qtrial',NaN,'dQ',NaN,'kkt',NaN,'n_bp',0,'n_bp_iter',0, ...
        'g',[NaN;NaN;NaN],'step_after',NaN);
    m_attempt = 0;
end
end
