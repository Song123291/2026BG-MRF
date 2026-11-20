function R = nt6_arms(C, G, obs, arm_id)
%NT6_ARMS -- THE SIX ARMS ON THE NTN GRID.
%
% IDENTITY: EXP-20261120-NTN-SIX-ARM
%
% obs CARRIES EXACTLY {A, y, tau}: THE TRUTH IS NEVER REACHABLE FROM HERE.
% THE DISPATCH MIRRORS THE SOURCE ROUND's tsr_run_arm.m ONE FOR ONE; THE
% ONLY DIFFERENCE IS THE **GRID RE-PARAMETERISATION**:
%
%   ARM        WHAT CHANGES FOR THE NTN GRID          HOW
%   BG+MRF     Cf.Q AND THE CANDIDATE GRAPH            nt6_mcl_arm (THE COPY)
%   BG         Ct.Q                                    Ct.Q = G.Q
%   HB-VBI     cfg.nL (THE DELAY-GRID LENGTH)          cfg.nL = G.Lg
%   E-SBL      NOTHING (uamp5_config_v1 HAS NO GRID FIELD)
%   PC-SBL     cfg.nD (THE DELAY-GRID LENGTH)          cfg.nD = G.Lg
%   GMD        NOTHING (uamp5_config_v1 HAS NO GRID FIELD)
%
% EVERY PRIOR PARAMETER IS THE FROZEN ONE (VERBATIM), AND THE OUTER
% BUDGET IS 30 FOR EVERY ARM, AS IN THE SOURCE ROUND.
switch arm_id
    case 'MCL_CLOSED_LOOP_V1'
        R = local_mrf(C,G,obs);
    case 'UAMP_BG_EMV'
        R = local_bg(C,G,obs);
    case 'HB_CANDIDATE_BC'
        R = local_hb(C,G,obs);
    case 'UAMP_NIGPRIOR'
        R = local_esbl(C,G,obs);
    case 'PC_CANDIDATE_UAMPE'
        R = local_pc(C,G,obs);
    case 'GMD_GAMP_SBL'
        R = local_gmd(C,G,obs);
    otherwise
        error('NT6:ARM_UNKNOWN','unknown arm id %s',arm_id);
end

% ------------------------------------------------------------------------
% (THE MAIN FUNCTION IS **NOT** CLOSED HERE: A FILE THAT CONTAINS NESTED
% FUNCTIONS MUST NOT MIX CLOSED AND OPEN DEFINITIONS. THE MAIN FUNCTION's
% 'end' IS AT THE VERY BOTTOM OF THE FILE.)
% ------------------------------------------------------------------------
function R = local_mrf(C,G,obs)
Mc = mcl_config();
cfg = C.mrf_cfg;
cfg.mstep = Mc.mstep_opts;
assert(~isfield(cfg.mstep,'branch_mode') || ~strcmp(cfg.mstep.branch_mode,'continue'), ...
    'NT6:MRF_BRANCH','the branch-continued M step must not be used');
cfg.ntn_Q = G.Q;
cfg.ntn_G = G;
t0 = tic; o = nt6_mcl_arm(obs,cfg); w = toc(t0);
R = struct();
R.h_hat = o.h_hat; R.iters = o.iters; R.wall_s = w;
R.cost_solver_s = o.wall_s; R.n_outer = o.iters;
R.n_inner = o.n_bp_iter; R.n_calls = o.n_mstep;
R.stop_reason = o.the_stop_reason; R.engine_version = o.the_identity;
R.status = 'ok';
if o.iters ~= C.T_budget, R.status = 'short_budget'; end
if o.n_invalid>0, R.status = 'degraded'; end
end
% ------------------------------------------------------------------------
function R = local_bg(C,G,obs)
Ct = tud_config();
Ct.Q = G.Q;                 % THE ONLY GRID FIELD THE BG ARM READS
Ct.T_max = C.bg_cfg_T; Ct.snapshots = C.bg_cfg_T;
Ct.learn_field = false; Ct.learn_coupling = false; Ct.learn_noise = false;
t0 = tic; tud_transform(obs.A); tprep = toc(t0);
t0 = tic;
o = tud_solve(struct('A',obs.A,'ybar',obs.y,'tau',obs.tau), Ct, G, 'UAMP_BG_EMV', []);
w = toc(t0);
R = struct();
R.h_hat = o.h_hat; R.iters = o.iterations; R.wall_s = w;
R.cost_prep_s = tprep; R.cost_solver_s = o.seconds;
R.n_outer = o.iterations; R.n_inner = o.bp_inner_scans;
R.n_calls = o.bp_outer_calls;
R.stop_reason = o.stop_reason;
R.engine_version = ['tud_solve / ' Ct.identity];
R.status = 'ok';
if ~o.bp_all_converged, R.status = 'degraded'; end
if o.iterations ~= C.T_budget, R.status = 'short_budget'; end
end
% ------------------------------------------------------------------------
function R = local_hb(C,G,obs)
cfg = C.hb_cfg;
cfg.nL = G.Lg;               % THE DELAY-GRID LENGTH
t0 = tic; o = v3_hb_arm(obs.y,obs.A,obs.tau,cfg); w = toc(t0);
R = struct();
R.h_hat = o.h_hat; R.iters = o.iters; R.wall_s = w;
R.cost_solver_s = o.cost; R.n_outer = o.iters;
R.n_inner = sum(o.traj.nsw(isfinite(o.traj.nsw)));
R.n_calls = o.iters;
R.stop_reason = o.stop_reason; R.engine_version = o.identity;
R.status = 'ok';
if o.iters ~= C.T_budget, R.status = 'short_budget'; end
if ~o.numerical_valid, R.status = 'degraded'; end
end
% ------------------------------------------------------------------------
function R = local_esbl(C,G,obs)
cfg = struct('Tmax',C.nig_cfg_Tmax);
t0 = tic; o = fun5_nigprior_uamp_v2(obs.y,obs.A,obs.tau,cfg); w = toc(t0);
R = struct();
R.h_hat = o.h_hat; R.iters = o.iters; R.wall_s = w;
R.cost_solver_s = o.cost; R.n_outer = o.iters; R.n_inner = 0; R.n_calls = 0;
R.stop_reason = o.stop_reason; R.engine_version = o.algorithm_version;
R.status = 'ok';
if o.iters ~= C.T_budget, R.status = 'short_budget'; end
end
% ------------------------------------------------------------------------
function R = local_pc(C,G,obs)
cfg = C.pc_cfg;
cfg.nD = G.Lg;               % THE DELAY-GRID LENGTH
t0 = tic; o = v3_pc_arm(obs.y,obs.A,obs.tau,cfg); w = toc(t0);
R = struct();
R.h_hat = o.h_hat; R.iters = o.iters; R.wall_s = w;
R.cost_solver_s = o.cost; R.n_outer = o.iters;
R.n_inner = sum(o.traj.mstep_sweeps(isfinite(o.traj.mstep_sweeps)));
R.n_calls = o.iters;
R.stop_reason = o.stop_reason; R.engine_version = o.identity;
R.status = 'ok';
if o.iters ~= C.T_budget, R.status = 'short_budget'; end
if ~o.numerical_valid, R.status = 'degraded'; end
end
% ------------------------------------------------------------------------
function R = local_gmd(C,G,obs)
cfg = struct('Tmax',C.gmd_cfg_Tmax);
t0 = tic; o = fun1_gmd_gamp_sbl_v2(obs.y,obs.A,obs.tau,cfg); w = toc(t0);
R = struct();
R.h_hat = o.h_hat; R.iters = o.iters; R.wall_s = w;
R.cost_prep_s = o.cost_prep_s; R.cost_solver_s = o.cost_iter_s;
R.n_outer = o.iters; R.n_inner = o.state.TA + o.state.TB;
R.n_calls = o.state.gmd_sweeps;
R.stop_reason = o.stop_reason; R.engine_version = o.algorithm_version;
R.status = 'ok';
if o.iters ~= C.T_budget, R.status = 'short_budget'; end
end
% THE MAIN FUNCTION's 'end' (THE FILE HAS NESTED FUNCTIONS, SO IT MUST
% COME AFTER ALL OF THEM).
end
