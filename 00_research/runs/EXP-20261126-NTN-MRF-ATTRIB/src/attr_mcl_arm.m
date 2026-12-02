function o = attr_mcl_arm(obs, cfg)
%ATTR_MCL_ARM -- THE MCL ARM FOR THE ATTRIBUTION ROUND.
%
% IDENTITY: EXP-20261126-NTN-MRF-ATTRIB
%
% THIS IS THE **COPY** OF THE PRODUCTION MRF ARM
% (00_research/runs/EXP-20261120-NTN-SIX-ARM/src/nt6_mcl_arm.m, WHICH ITSELF
% IS A COPY OF 项目迁移/experiments/MRF_CLOSED_LOOP_REPAIR_20261111/src/mcl_arm.m)
% WITH THE FOLLOWING ADDITIONS AND **NOTHING ELSE**:
%
%   (1) `cfg.policy` IS PASSED THROUGH TO THE STEP. THE UPSTREAM `mcl_run`
%       HAS NO `policy` FIELD OF ITS OWN: THE STEP READS `cfg.policy` AND
%       DEFAULTS IT TO 'skip_all'. THE TWO NEW POLICIES ('freeze_coupling_always'
%       AND 'learn_nothing_always') LIVE IN THIS ROUND's OWN COPY OF THE STEP
%       (`attr_mcl_step.m`) AND ARE **THE ONLY** THING THAT COPY CHANGES.
%   (2) `cfg.beta_init` / `cfg.eta_init` MAY OVERRIDE THE PRIOR'S INITIAL
%       VALUES (`Cf.learn_spec.beta_init` / `.eta_init`). THE DEFAULT IS THE
%       PRODUCTION VALUE (0.3 / 0.4) => THE PRODUCTION ARM IS UNCHANGED.
%   (3) THE RUNNER IS THIS ROUND's OWN COPY (`attr_mcl_run`), WHICH DIFFERS
%       FROM THE UPSTREAM `mcl_run.m` IN **TWO LINES** (THE `mcl_step` CALL
%       SITES). THE PRODUCTION POLICY ('skip_all') IS UNAFFECTED BY THE PATCH.
%   (4) THE DIAGNOSTICS ARE RETURNED: THE FINAL `theta` (eta, beta_nu,
%       beta_delay), THE POSTERIOR `rho`, AND THE PRIOR'S NODE MARGINAL.
%
% **THE FAITHFULNESS GATE** (tests/attr_test_faithful.m) RUNS THE UPSTREAM
% `nt6_mcl_arm` AND THIS ARM ON THE SAME OBSERVATION AND REQUIRES THE TWO
% h_hat VECTORS TO AGREE BIT FOR BIT. THE PRODUCTION ARM OF THIS ROUND IS
% THEREFORE THE PRODUCTION ARM.
%
% THE UPSTREAM FILES ARE **NOT** TOUCHED.
if nargin<2 || isempty(cfg), cfg = struct(); end
C = mcl_config();
% THE PATH IS SET UP BY mcl_config (THE ROUND's OWN DIRECTORIES
% FIRST, THE READ-ONLY ONES AT THE END): SEE mcl_config.m.
Cf = fa_config();
if isfield(cfg,'ntn_Q'), Cf.Q = cfg.ntn_Q; end
if isfield(cfg,'ntn_G'), G = cfg.ntn_G; else, G = tud_grid(tud_config()); end
% ---- THE PRIOR'S INITIAL VALUES (THE PRODUCTION DEFAULTS UNLESS OVERRIDDEN)
if isfield(cfg,'beta_init')
    Cf.learn_spec.beta_init = cfg.beta_init;
    assert(Cf.learn_spec.beta_init>=0 && isfinite(Cf.learn_spec.beta_init), ...
        'ATTR:MCL:BETA', 'beta_init must be a finite nonnegative scalar');
end
if isfield(cfg,'eta_init'), Cf.learn_spec.eta_init = cfg.eta_init; end
if ~isfield(cfg,'learn'), cfg.learn = true; end
if ~isfield(cfg,'h_damp'), cfg.h_damp = 0; end
if ~isfield(cfg,'g_damp'), cfg.g_damp = 0; end
if ~isfield(cfg,'rho_damp'), cfg.rho_damp = 0; end
if ~isfield(cfg,'v_damp'), cfg.v_damp = 0; end
if ~isfield(cfg,'vh_mode'), cfg.vh_mode = 'damped'; end
if ~isfield(cfg,'T'), cfg.T = Cf.learn_spec.outer_max; end
if ~isfield(cfg,'stop_on_stable'), cfg.stop_on_stable = false; end
if ~isfield(cfg,'stable_consec'), cfg.stable_consec = C.window; end
if ~isfield(cfg,'keep_h_traj'), cfg.keep_h_traj = false; end
if ~isfield(cfg,'final_residual_check'), cfg.final_residual_check = false; end
if ~isfield(cfg,'mstep'), cfg.mstep = struct(); end
if ~isfield(cfg,'mode'), cfg.mode = 'full'; end
run_cfg = struct('Cf',Cf,'Ct',tud_config(),'G',G,'learn',cfg.learn, ...
    'mode',cfg.mode, 'h_damp',cfg.h_damp,'rho_damp',cfg.rho_damp, ...
    'v_damp',cfg.v_damp,'g_damp',cfg.g_damp,'v_update','em', ...
    'vh_mode',cfg.vh_mode, ...
    'bp_post',struct(),'track_branch',false,'undamped',false, ...
    'mstep',cfg.mstep,'T',cfg.T,'record_at',[],'keep_vectors',false, ...
    'stop_on_stable',cfg.stop_on_stable,'stable_consec',cfg.stable_consec, ...
    'keep_h_traj',cfg.keep_h_traj,'final_residual_check',cfg.final_residual_check);
% ---- THE POLICY (THE STEP's ONLY NEW SWITCHES) -------------------------
if isfield(cfg,'policy'), run_cfg.policy = cfg.policy; end
M = attr_mcl_run(obs,run_cfg);
o = struct();
o.h_hat = M.h_hat;
o.h_traj = M.traj.h_traj;
o.wall_cum = M.traj.wall_cum;
o.iters = M.iters; o.wall_s = M.wall_s;
o.the_stop_reason = M.stop_reason;
o.theta = M.theta;
o.rho = M.rho;
o.n_bp = M.n_bp_post; o.n_bp_iter = M.n_bp_post_iter;
o.n_mstep = M.n_mstep; o.n_reject = M.n_reject;
o.n_invalid = M.n_invalid; o.n_bp_not_conv = M.n_bp_not_conv;
o.n_extra_map = M.n_extra_map;
o.the_identity = M.identity;
o.traj = M.traj;
o.iters_budget = M.iters_budget;
if isfield(M,'final_res') && ~isempty(M.final_res)
    v = M.final_res;
    vals = [v.h v.g v.vv v.rho v.v v.theta];
    vals = vals(isfinite(vals));
    o.the_resvec = v;
    o.the_residual = max(vals);
else
    o.the_resvec = [];
    o.the_residual = NaN;
end
% THE GATE: THE ROUND AT WHICH THE PER-COMPONENT WINDOW WAS MET
gw = M.traj.gate_win(1:M.iters);
k = find(gw==1, 1);
if isempty(k), o.the_gate_round = NaN; else, o.the_gate_round = k; end
o.the_converged = double(~isnan(o.the_gate_round));
end
