function o = mcl_arm(obs, cfg)
% MCL_ARM -- THE MRF ARM OF THIS ROUND, AS A GRID ARM.
%
% IDENTITY: MRF_CLOSED_LOOP_REPAIR_20261111 / MRF
%
% THE ARM READS **ONLY** {A, y, tau}. THE TRUTH IS NEVER READ HERE.
%
% cfg FIELDS
%   .name        THE ARM'S NAME
%   .learn       true: THE M STEP RUNS; false: THE PARAMETERS ARE FROZEN
%   .h_damp .g_damp .rho_damp .v_damp   THE PER-COMPONENT RELAXATIONS
%   .vh_mode     'damped' (THE REGISTERED) | 'raw'
%   .T           THE OUTER BUDGET
%   .stop_on_stable  true: THE RUN STOPS WHEN THE PER-COMPONENT GATE IS MET
%   .stable_consec   THE WINDOW OF CONSECUTIVE ROUNDS
%   .mstep       THE M STEP's OPTIONS (THE STRUCT PASSED TO mcl_mstep)
%   .keep_h_traj true: EVERY ROUND's h IS KEPT (THE GRID's VARIANTS)
%   .final_residual_check  true: ONE EXTRA UNDAMPED MAP EVALUATION AT THE
%                    RETURNED STATE (THE CLOSING RESIDUAL)
%
% THE RETURNED FIELDS
%   .h_hat       THE ESTIMATE AT THE STOP
%   .h_traj      THE PER-ROUND ESTIMATES (IF .keep_h_traj)
%   .wall_cum    THE PER-ROUND CUMULATIVE WALL CLOCK
%   .iters .wall_s .the_stop_reason
%   .the_residual  THE CLOSING UNDAMPED RESIDUAL (THE LARGEST COMPONENT)
%   .the_resvec    THE CLOSING PER-COMPONENT RESIDUAL
%   .n_bp .n_mstep .n_reject .n_gate  THE COST ACCOUNT
C = mcl_config();
% THE PATH IS SET UP BY mcl_config (THE ROUND'S OWN DIRECTORIES
% FIRST, THE READ-ONLY ONES AT THE END): SEE mcl_config.m.
Cf = fa_config(); G = tud_grid(tud_config());
if nargin<2 || isempty(cfg), cfg = struct(); end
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
if ~isfield(cfg,'stage_order'), cfg.stage_order = 'v_first'; end
if ~isfield(cfg,'final_residual_check'), cfg.final_residual_check = false; end
if ~isfield(cfg,'mstep'), cfg.mstep = struct(); end
run_cfg = struct('Cf',Cf,'Ct',tud_config(),'G',G,'learn',cfg.learn, ...
    'mode','full','h_damp',cfg.h_damp,'rho_damp',cfg.rho_damp, ...
    'v_damp',cfg.v_damp,'g_damp',cfg.g_damp,'v_update','em', ...
    'vh_mode',cfg.vh_mode, ...
    'bp_post',struct(),'track_branch',false,'undamped',false, ...
    'mstep',cfg.mstep,'T',cfg.T,'record_at',[],'keep_vectors',false, ...
    'stop_on_stable',cfg.stop_on_stable,'stable_consec',cfg.stable_consec, ...
    'stage_order',cfg.stage_order,'keep_h_traj',cfg.keep_h_traj, ...
    'final_residual_check',cfg.final_residual_check);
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
