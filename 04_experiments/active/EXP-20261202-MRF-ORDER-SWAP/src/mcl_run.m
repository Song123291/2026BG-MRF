function O = mcl_run(obs, cfg)
% MCL_RUN -- THE MRF ARM'S TRAJECTORY, BUILT ON THE STANDALONE ONE-STEP
% MAP (mcl_step).
%
% IDENTITY: MRF_CLOSED_LOOP_REPAIR_20261111 / MRF
%
% THE INITIAL STATE IS THE REGISTERED ONE (v_init from the learn_spec, h
% = 0, vh = v, g = 0, theta = (eta_init, beta_init, beta_init)), SO THE
% FIRST ROUND IS THE SAME FIRST ROUND AS THE FROZEN PRODUCTION'S.
%
% THE RUNNER IS **RESUMABLE**: THE STATE AFTER EVERY ROUND IS KEPT, AND
% opts.resume_from GIVES A STATE TO CONTINUE FROM. THE RESUMED RUN IS
% BIT-FOR-BIT THE UNINTERRUPTED ONE (THE EQUIVALENCE PROBE CHECKS IT).
%
% THE TRUTH IS NEVER READ HERE: THE RUNNER SEES ONLY {A, y, tau}.
if nargin < 2 || isempty(cfg), cfg = struct(); end
Cf = cfg.Cf; Ct = cfg.Ct; G = cfg.G;
if ~isfield(cfg,'T'), cfg.T = Cf.learn_spec.outer_max; end
if ~isfield(cfg,'learn'), cfg.learn = true; end
if ~isfield(cfg,'mode'), cfg.mode = 'full'; end
if ~isfield(cfg,'keep_vectors'), cfg.keep_vectors = true; end
if ~isfield(cfg,'record_at'), cfg.record_at = []; end
if ~isfield(cfg,'resume_from'), cfg.resume_from = []; end
if ~isfield(cfg,'stable_rel'), cfg.stable_rel = 1e-4; end
if ~isfield(cfg,'stable_consec'), cfg.stable_consec = 3; end
if ~isfield(cfg,'C'), cfg.C = mcl_config(); end
CC = cfg.C;

A = obs.A; y = obs.y; tau = obs.tau;
[P,Q] = size(A);

% ---- the INITIAL STATE ---------------------------------------------------
st = struct();
st.h = zeros(Q,1); st.vh = Cf.learn_spec.v_init; st.v = Cf.learn_spec.v_init;
st.g = zeros(P,1);
st.theta = [Cf.learn_spec.eta_init; Cf.learn_spec.beta_init; Cf.learn_spec.beta_init];
if strcmp(cfg.mode,'eta_only')
    st.theta(2) = Cf.learn_spec.beta_init; st.theta(3) = Cf.learn_spec.beta_init;
end
box = [Cf.learn_spec.eta_box; Cf.learn_spec.beta_box; Cf.learn_spec.beta_box];
st.theta = min(max(st.theta,box(:,1)),box(:,2));
st.vv = []; st.rho = ones(Q,1); st.rho_prev = ones(Q,1);
st.vv_prev = []; st.vv_prev_rel = []; st.h_prev = []; st.d_prev = [];
st.rho_ref = []; st.rho_ref_d = []; st.vv_ref = [];
st.bp_mfw = []; st.bp_mbk = [];
st.step0 = [];
if isfield(cfg,'mstep') && isfield(cfg.mstep,'step0'), st.step0 = cfg.mstep.step0; end
st.used_for_h = [st.theta; st.v]; st.after_update = st.used_for_h;
st.round = 0;
if ~isempty(cfg.resume_from)
    st = cfg.resume_from;
end

nT = cfg.T;
if ~isempty(cfg.record_at), nT = max(nT, max(cfg.record_at)); end

tr = struct();
tr.round = nan(nT,1);
tr.res = nan(nT,6); tr.change = nan(nT,6); tr.atten = nan(nT,6);
tr.bp_conv = nan(nT,1); tr.bp_res = nan(nT,1); tr.bp_iters = nan(nT,1);
tr.bp_scale = nan(nT,1); tr.bp_rule = cell(nT,1);
tr.S_post = nan(nT,1); tr.rho_bar = nan(nT,1);
tr.Qold = nan(nT,1); tr.Qtrial = nan(nT,1); tr.dQ = nan(nT,1); tr.kkt = nan(nT,1);
tr.m_ok = nan(nT,1); tr.m_reason = cell(nT,1); tr.m_attempt = nan(nT,1);
tr.eta_used = nan(nT,1); tr.bn_used = nan(nT,1); tr.bd_used = nan(nT,1); tr.v_used = nan(nT,1);
tr.eta_after = nan(nT,1); tr.bn_after = nan(nT,1); tr.bd_after = nan(nT,1); tr.v_after = nan(nT,1);
tr.h_norm = nan(nT,1); tr.valid = nan(nT,1); tr.stable = nan(nT,1);
tr.gate = nan(nT,1); tr.gate_win = nan(nT,1); tr.gate_fail = cell(nT,1);
tr.step0 = nan(nT,1); tr.step_used = nan(nT,1);
tr.vh_used = nan(nT,1); tr.vh_matching = nan(nT,1); tr.vh_mismatch = nan(nT,1);
tr.bp_nclamped = nan(nT,1); tr.bp_minprob = nan(nT,1); tr.bp_msgclamped = nan(nT,1);
tr.vv_floor = nan(nT,1); tr.em_skipped = nan(nT,1);
tr.stage_order_used = cell(nT,1);
tr.grad_mode = cell(nT,1); tr.branch_consistent = nan(nT,1);
tr.fd_env_rel = nan(nT,1); tr.probe_spread = nan(nT,1);
tr.audit = cell(nT,1);
tr.wall_cum = nan(nT,1); tr.h_traj = cell(nT,1);
tr.states = cell(nT,1);
tr.vvnorm = nan(nT,1); tr.gnorm = nan(nT,1); tr.rhonorm = nan(nT,1);
tr.Tpost = nan(nT,3); tr.mstep = cell(nT,1);
COMP = {'h','g','vv','rho','v','theta'};

n_bp_post = 0; n_bp_post_iter = 0; n_mstep = 0; n_reject = 0;
n_stable = 0; n_invalid = 0; n_bp_not_conv = 0; n_gate = 0;
if ~isfield(cfg,'stop_on_stable'), cfg.stop_on_stable = false; end
if ~isfield(cfg,'final_residual_check'), cfg.final_residual_check = false; end
if ~isfield(cfg,'keep_h_traj'), cfg.keep_h_traj = false; end
t_start = tic;
stop_reason = 'the budget ended'; iters_done = 0;
for t = 1:nT
    [stn,dg] = mcl_step(st,A,y,tau,cfg);
    tr.round(t) = t;
    tr.res(t,:) = [dg.res.h dg.res.g dg.res.vv dg.res.rho dg.res.v dg.res.theta];
    tr.change(t,:) = [dg.change.h dg.change.g dg.change.vv dg.change.rho dg.change.v dg.change.theta];
    tr.atten(t,:) = [dg.atten.h dg.atten.g dg.atten.vv dg.atten.rho dg.atten.v dg.atten.theta];
    tr.bp_conv(t) = double(dg.bp_converged);
    tr.stage_order_used{t} = dg.stage_order_used;
    tr.bp_res(t) = dg.bp_res; tr.bp_iters(t) = dg.bp_iters;
    tr.bp_scale(t) = dg.bp_scale; tr.bp_rule{t} = dg.bp_stop_rule;
    tr.S_post(t) = dg.S_post; tr.rho_bar(t) = dg.rho_bar;
    tr.Tpost(t,:) = dg.Tpost(:)';
    tr.Qold(t) = dg.Qold; tr.Qtrial(t) = dg.Qtrial; tr.dQ(t) = dg.dQ; tr.kkt(t) = dg.kkt;
    tr.m_ok(t) = double(dg.mstep_ok);
    tr.m_attempt(t) = dg.m_attempt;
    tr.mstep{t} = dg.mstep;
    if isfield(dg.mstep,'grad_mode_used'), tr.grad_mode{t} = dg.mstep.grad_mode_used; else, tr.grad_mode{t} = ''; end
    if isfield(dg.mstep,'branch_consistent'), tr.branch_consistent(t) = dg.mstep.branch_consistent; end
    if isfield(dg.mstep,'fd_env_rel'), tr.fd_env_rel(t) = dg.mstep.fd_env_rel; end
    if isfield(dg.mstep,'probe_rel_spread'), tr.probe_spread(t) = dg.mstep.probe_rel_spread; end
    tr.vh_used(t) = dg.vh_used; tr.vh_matching(t) = dg.vh_matching;
    tr.vh_mismatch(t) = dg.vh_rel_mismatch;
    tr.bp_nclamped(t) = dg.bp_nclamped; tr.bp_minprob(t) = dg.bp_minprob;
    tr.bp_msgclamped(t) = dg.bp_msgclamped; tr.vv_floor(t) = dg.vv_floor;
    tr.em_skipped(t) = dg.em_skipped;
    tr.audit{t} = struct('mu',dg.mu,'u',dg.u,'rho',dg.rho,'h_raw',dg.h_raw, ...
        'vv_raw',dg.vv_raw,'q',dg.q,'vq',dg.vq,'g_init',dg.g_init);
    if isfield(dg.mstep,'reason'), tr.m_reason{t} = dg.mstep.reason; else tr.m_reason{t}=''; end
    tr.eta_used(t) = stn.used_for_h(1); tr.bn_used(t) = stn.used_for_h(2);
    tr.bd_used(t) = stn.used_for_h(3); tr.v_used(t) = stn.used_for_h(4);
    tr.eta_after(t) = stn.after_update(1); tr.bn_after(t) = stn.after_update(2);
    tr.bd_after(t) = stn.after_update(3); tr.v_after(t) = stn.after_update(4);
    tr.h_norm(t) = norm(stn.h); tr.vvnorm(t) = norm(stn.vv);
    tr.wall_cum(t) = toc(t_start);
    if cfg.keep_h_traj, tr.h_traj{t} = stn.h; end
    tr.gnorm(t) = norm(stn.g); tr.rhonorm(t) = norm(stn.rho);
    if isfield(st,'step0') && ~isempty(st.step0), tr.step0(t) = st.step0; end
    if isfield(dg.mstep,'step_used') && isfinite(dg.mstep.step_used)
        tr.step_used(t) = dg.mstep.step_used;
    end
    tr.valid(t) = dg.numerical_valid;
    n_bp_post = n_bp_post+1; n_bp_post_iter = n_bp_post_iter + dg.bp_iters;
    if ~dg.bp_converged, n_bp_not_conv = n_bp_not_conv+1; end
    if dg.mstep_ok, n_mstep = n_mstep+1; else, n_reject = n_reject+1; end
    if dg.numerical_valid==0, n_invalid = n_invalid+1; end
    if any(cfg.record_at==t), tr.states{t} = stn; end
    % THE OUTER STABILITY INDICATOR (THE h CHANGE, THE REGISTERED ONE)
    if isfinite(tr.change(t,1)) && tr.change(t,1)<=cfg.stable_rel
        n_stable = n_stable+1;
    else
        n_stable = 0;
    end
    tr.stable(t) = double(n_stable>=cfg.stable_consec);
    % =====================================================================
    % THE PER-COMPONENT ACCEPTANCE (THE PRE-REGISTERED GATE)
    % =====================================================================
    % EVERY COMPONENT'S **UNDAMPED** RELATIVE RESIDUAL MUST BE WITHIN
    % ITS OWN TOLERANCE (THE RELATIVE FORM OR THE ABSOLUTE FORM). THE
    % GATE IS **NOT** SATISFIED BY A SMALL DAMPING: THE RESIDUAL IS
    % MEASURED ON THE UNDAMPED MAP, AND THE ACTUAL STEP SIZE (THE
    % CHANGE) AND THE ATTENUATION ARE RECORDED FOR EVERY ROUND.
    gate_ok = true; gate_fail = '';
    for c=1:numel(COMP)
        tc = CC.comp.(COMP{c});
        r = tr.res(t,c); a = tr.change(t,c);
        if ~isfinite(r)
            gate_ok = false; gate_fail = sprintf('%s: the residual is undefined',COMP{c});
            break;
        end
        if ~(r<=tc.rel || a<=tc.abs)
            gate_ok = false;
            gate_fail = sprintf('%s: the residual %.3e (the change %.3e)',COMP{c},r,a);
            break;
        end
    end
    tr.gate(t) = double(gate_ok);
    tr.gate_fail{t} = gate_fail;
    if gate_ok
        n_gate = n_gate+1;
    else
        n_gate = 0;
    end
    tr.gate_win(t) = double(n_gate>=cfg.stable_consec);
    st = stn;
    iters_done = t;
    if tr.valid(t)==0
        stop_reason = 'a non-finite state'; break;
    end
    if cfg.stop_on_stable && tr.gate_win(t)
        stop_reason = 'the per-component residual gate was met'; break;
    end
end
O = struct();
O.h_hat = st.h; O.rho = st.rho; O.vv = st.vv; O.theta = st.theta;
O.final_state = st; O.identity = ['MCL_MRF_' upper(cfg.mode)];
O.iters = iters_done; O.iters_budget = cfg.T;
O.stop_reason = stop_reason; O.wall_s = toc(t_start);
% THE CLOSING RESIDUAL: ONE MORE **UNDAMPED** MAP EVALUATION AT THE
% STATE THAT IS RETURNED. THE ACCEPTANCE IS ABOUT THE **RETURNED**
% STATE, NOT ABOUT THE STATE BEFORE THE LAST UPDATE. THIS COSTS ONE
% EXTRA MAP EVALUATION AND IT IS COUNTED.
O.final_res = []; O.final_change = []; O.final_atten = []; O.final_valid = NaN;
O.n_extra_map = 0;
if cfg.final_residual_check && iters_done>0
    [~,dgF] = mcl_step(st,A,y,tau,cfg);
    O.final_res = dgF.res; O.final_change = dgF.change; O.final_atten = dgF.atten;
    O.final_valid = dgF.numerical_valid;
    O.n_extra_map = 1;
end
O.traj = tr; O.COMP = COMP;
O.n_bp_post = n_bp_post; O.n_bp_post_iter = n_bp_post_iter;
O.n_mstep = n_mstep; O.n_reject = n_reject; O.n_invalid = n_invalid;
O.n_bp_not_conv = n_bp_not_conv;
O.config = cfg;
end
