function R = pv_arms(C, G, obs, arm_id)
%PV_ARMS -- THE DISPATCH OF THE FOUR PC BUILDS.
%
% IDENTITY: EXP-20261122-NTN-PCVARIANTS
%
% ALL FOUR BUILDS RUN ON THE **SAME** ENGINE (tsr_pc_arm_repair, THIS
% ROUND's OWN BIT-IDENTICAL COPY) AND DIFFER **ONLY** IN THE CONFIG
% (b, b_rel, beta). NOTHING ELSE IS TOUCHED.
%
% obs CARRIES EXACTLY {A, y, tau}: THE TRUTH IS NEVER REACHABLE FROM HERE.
%
% EVERY BUILD IS RUN WITH cfg.save_at = 1:Tmax, SO THE PER-ROUND
% TRAJECTORY (mu, alpha, eta, e) IS AVAILABLE FOR THE MECHANISM
% DIAGNOSTICS AND FOR THE PER-ROUND NMSE CURVES. **save_at DOES NOT
% CHANGE THE NUMERICS**: IT ONLY SELECTS WHICH ROUNDS ARE STORED.
switch arm_id
    case 'PC_CANDIDATE_UAMPE'
        R = local_pc(C,G,obs,C.pc_b001,'PC-SBL');
    case 'PC_CANDIDATE_PAPER_ABS'
        R = local_pc(C,G,obs,C.pc_paper_abs,'PC-SBL(paper)');
    case 'PC_CANDIDATE_PAPER_REL'
        R = local_pc(C,G,obs,C.pc_paper_rel,'PC-SBL(paper_rel)');
    case 'PC_CANDIDATE_NOCPL'
        R = local_pc(C,G,obs,C.pc_nocpl,'PC-SBL(no-coupling)');
    otherwise
        error('PV:ARM_UNKNOWN','unknown arm id %s',arm_id);
end
end
% ------------------------------------------------------------------------
function R = local_pc(C,G,obs,cfg0,arm_name)
% nD IS THE **GRID-DERIVED** DELAY-GRID LENGTH (THE SAME RULE THE PARENT
% ROUND's DISPATCH USES FOR EVERY ARM): cfg.nD = G.Lg.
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
