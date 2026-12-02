function R = sf_arms(C, G, obs, arm_id)
%SF_ARMS -- THE NINE ARMS ON THE SECOND CHANNEL FAMILY.
%
% IDENTITY: EXP-20261122-NTN-SECOND-FAMILY
%
% obs CARRIES EXACTLY {A, y, tau}: THE TRUTH IS NEVER REACHABLE FROM HERE.
%
% THE THREE NON-PC ARMS ARE THE **DISPATCH MIRRORS** OF
% EXP-20261120-NTN-SIX-ARM/src/nt6_arms.m, ONE FOR ONE: THE SAME CALLS,
% THE SAME CONFIGURATIONS, THE SAME STATUS RULES. THE ONLY DIFFERENCE IS
% THE GRID, AND THE GRID IS RE-PARAMETERISED EXACTLY AS THERE.
%
% THE SIX PC BUILDS RUN ON THE **SAME** ENGINE (tsr_pc_arm_repair, THIS
% ROUND's OWN BIT-IDENTICAL COPY) AND DIFFER **ONLY** IN THE CONFIG
% (b, b_rel, beta). NOTHING ELSE IS TOUCHED.
%
% EVERY PC BUILD IS RUN WITH cfg.save_at = 1:Tmax, SO THE PER-ROUND
% TRAJECTORY AND THE ALPHA FIELD ARE AVAILABLE FOR THE MECHANISM
% DIAGNOSTICS. **save_at DOES NOT CHANGE THE NUMERICS**: IT ONLY
% SELECTS WHICH ROUNDS ARE STORED.
switch arm_id
    case 'MCL_CLOSED_LOOP_V1'
        R = local_mrf(C,G,obs);
    case 'UAMP_BG_EMV'
        R = local_bg(C,G,obs);
    case 'UAMP_NIGPRIOR'
        R = local_esbl(C,G,obs);
    case 'PC_CANDIDATE_UAMPE'
        R = local_pc(C,G,obs,C.pc_b001,'PC-SBL');
    case 'PC_CANDIDATE_PAPER_ABS'
        R = local_pc(C,G,obs,C.pc_paper_abs,'PC-SBL(paper)');
    case 'PC_CANDIDATE_PAPER_REL'
        R = local_pc(C,G,obs,C.pc_paper_rel,'PC-SBL(paper_rel)');
    case 'PC_CANDIDATE_NOCPL'
        R = local_pc(C,G,obs,C.pc_nocpl,'PC-SBL(no-coupling)');
    case 'PC_CANDIDATE_NOCPL_PAPER_ABS'
        R = local_pc(C,G,obs,C.pc_nocpl_paper_abs,'PC-SBL(no-coupling, paper)');
    case 'PC_CANDIDATE_NOCPL_PAPER_REL'
        R = local_pc(C,G,obs,C.pc_nocpl_paper_rel,'PC-SBL(no-coupling, paper_rel)');
    otherwise
        error('SF:ARM_UNKNOWN','unknown arm id %s',arm_id);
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
    'SF:MRF_BRANCH','the branch-continued M step must not be used');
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
function R = local_pc(C,G,obs,cfg0,arm_name)
% nD IS THE **GRID-DERIVED** DELAY-GRID LENGTH (THE SAME RULE THE
% FAMILY-1 ROUND's DISPATCH USES FOR EVERY ARM): cfg.nD = G.Lg.
cfg = cfg0;
cfg.nD = G.Lg;
cfg.save_at = 1:cfg.Tmax;
t0 = tic; o = tsr_pc_arm_repair(obs.y,obs.A,obs.tau,cfg); w = toc(t0);
R = struct();
R.o = o;
R.cfg = cfg;
R.arm_name = arm_name;
R.h_hat = o.h_hat; R.iters = o.iters; R.wall_s = w;
R.cost_solver_s = o.cost; R.n_outer = o.iters;
R.n_inner = sum(o.traj.mstep_sweeps(isfinite(o.traj.mstep_sweeps)));
R.n_calls = o.iters;
R.stop_reason = o.stop_reason;
R.numerical_valid = o.numerical_valid;
% THE ENGINE VERSION **NAMES THE RATE MECHANISM AND THE COUPLING** (the
% implementation's OWN identity string does NOT mention b_rel, so it is
% kept separately and the rate is spelled out here).
R.engine_version = sprintf(['%s: V3_PC/%s+%s ' ...
    '[b=%g, b_rel=%g, beta=%g, nD=%d, a=%g, Tmax=%d]'], arm_name, ...
    cfg.estep,cfg.mstep,cfg.b,local_b_rel(cfg),cfg.beta,cfg.nD,cfg.a,cfg.Tmax);
R.impl_identity = o.identity;
R.status = 'ok';
if o.iters ~= C.T_budget, R.status = 'short_budget'; end
if ~o.numerical_valid, R.status = 'degraded'; end
end
% ------------------------------------------------------------------------
function v = local_b_rel(cfg)
if isfield(cfg,'b_rel') && ~isempty(cfg.b_rel), v = cfg.b_rel; else, v = 0; end
end
% THE MAIN FUNCTION's 'end' (THE FILE HAS NESTED FUNCTIONS, SO IT MUST
% COME AFTER ALL OF THEM).
end
