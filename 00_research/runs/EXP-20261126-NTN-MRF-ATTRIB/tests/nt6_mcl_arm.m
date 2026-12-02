function o = nt6_mcl_arm(obs, cfg)
%NT6_MCL_ARM -- THE MRF ARM, RE-PARAMETERISED FOR THE NTN GRID.
%
% IDENTITY: EXP-20261120-NTN-SIX-ARM / NT6-MCL-ARM-v1.0
%
% THIS IS A **COPY** OF THE FROZEN MRF ARM
% (项目迁移/experiments/MRF_CLOSED_LOOP_REPAIR_20261111/src/mcl_arm.m) WITH
% **THREE** CHANGES, AND NOTHING ELSE. THE FROZEN FILE IS **NOT** TOUCHED.
%
% THE CHANGES (AND WHY THEY ARE THE ONLY POSSIBLE ONES):
%
%   (1) THE cfg DEFAULT BLOCK MOVED **UP**, ABOVE THE TWO LINES BELOW
%       THAT NOW READ cfg. NOTHING ELSE MOVED: THE ORDER OF THE REMAINING
%       STATEMENTS IS UNCHANGED.
%   (2) `Cf.Q = cfg.ntn_Q` (ONLY WHEN THE CALLER SUPPLIES IT).
%       THE COUPLING SURFACE WAS ENUMERATED FIELD BY FIELD: THE MRF CHAIN
%       READS Ct.{T_max,bp_damping,bp_maxit,bp_tol,damp,learn_*,snapshots}
%       AND Cf.learn_spec.* -- **NO GRID FIELD** EXCEPT **Cf.Q**, WHICH
%       THE OBJECTIVE USES (v3_mrf_objective: h0 = -2*eta*ones(C.Q,1) AND
%       THE BP's Q). EVERYTHING ELSE COMES FROM size(A) (mcl_run/mcl_step).
%   (3) `G = cfg.ntn_G` (ONLY WHEN THE CALLER SUPPLIES IT). THE FROZEN
%       ARM BUILT ITS GRAPH WITH tud_grid(tud_config()), WHICH IS HARD-BOUND
%       TO THE TDL-C GEOMETRY (64 x 128, 840 CANDIDATE CELLS). THE NTN
%       CANDIDATE GRAPH IS BUILT BY THIS ROUND's OWN nt6_grid.
%
% THE CONSEQUENCE MUST BE DECLARED WHEREVER THIS ARM's NUMBERS APPEAR:
% **THIS IS NOT THE FROZEN MRF ARM**; IT IS THE SAME CODE WITH THE GRID
% RE-PARAMETERISED. THE PRIOR (eta, beta, v_init, THE BOXES, THE GATES)
% IS **BIT-IDENTICAL** TO THE FROZEN ONE -- THE PORT CHANGES THE GEOMETRY,
% NOT THE MODEL.
%
% THE UPSTREAM FILE'S SHA-256 AND THE COPY's ARE BOTH RECORDED IN
% research/runs/EXP-20261120-NTN-SIX-ARM/source_sha256.csv.
if nargin<2 || isempty(cfg), cfg = struct(); end
C = mcl_config();
% THE PATH IS SET UP BY mcl_config (THE ROUND's OWN DIRECTORIES
% FIRST, THE READ-ONLY ONES AT THE END): SEE mcl_config.m.
Cf = fa_config();
if isfield(cfg,'ntn_Q'), Cf.Q = cfg.ntn_Q; end
if isfield(cfg,'ntn_G'), G = cfg.ntn_G; else, G = tud_grid(tud_config()); end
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
run_cfg = struct('Cf',Cf,'Ct',tud_config(),'G',G,'learn',cfg.learn, ...
    'mode','full','h_damp',cfg.h_damp,'rho_damp',cfg.rho_damp, ...
    'v_damp',cfg.v_damp,'g_damp',cfg.g_damp,'v_update','em', ...
    'vh_mode',cfg.vh_mode, ...
    'bp_post',struct(),'track_branch',false,'undamped',false, ...
    'mstep',cfg.mstep,'T',cfg.T,'record_at',[],'keep_vectors',false, ...
    'stop_on_stable',cfg.stop_on_stable,'stable_consec',cfg.stable_consec, ...
    'keep_h_traj',cfg.keep_h_traj,'final_residual_check',cfg.final_residual_check);
M = mcl_run(obs,run_cfg);
o = struct();
o.h_hat = M.h_hat;
o.h_traj = M.traj.h_traj;
o.wall_cum = M.traj.wall_cum;
o.iters = M.iters; o.wall_s = M.wall_s;
o.the_stop_reason = M.stop_reason;
o.theta = M.theta;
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
