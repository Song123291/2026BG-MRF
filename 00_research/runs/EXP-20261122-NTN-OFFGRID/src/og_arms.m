function R = og_arms(C, G, obs, arm_id)
%OG_ARMS -- THE SEVEN ARMS OF EXP-20261122-NTN-OFFGRID.
%
% IDENTITY: EXP-20261122-NTN-OFFGRID
%
% THE THREE NON-PC ARMS (E-SBL, BG, BG+MRF) ARE CALLED ON THE **PARENT's
% OWN DISPATCH** (nt6_arms.m, READ-ONLY), SO THEY ARE THE UPSTREAM
% IMPLEMENTATIONS BIT FOR BIT.
%
% THE FOUR PC ARMS RUN ON **THIS ROUND's OWN BIT-IDENTICAL COPY** OF
% tsr_pc_arm_repair.m (THE 2026-11-15 REPAIR, THE SAME FILE THE
% PCVARIANTS ROUND CARRIED) AND DIFFER **ONLY** IN THE CONFIG (b, b_rel,
% beta). NOTHING ELSE IS TOUCHED.
%
% obs CARRIES EXACTLY {A, y, tau}: THE TRUTH IS NEVER REACHABLE FROM HERE.
switch arm_id
    case 'UAMP_NIGPRIOR'
        R = nt6_arms(C,G,obs,'UAMP_NIGPRIOR');
    case 'UAMP_BG_EMV'
        R = nt6_arms(C,G,obs,'UAMP_BG_EMV');
    case 'MCL_CLOSED_LOOP_V1'
        R = nt6_arms(C,G,obs,'MCL_CLOSED_LOOP_V1');
    case 'PC_CANDIDATE_UAMPE'
        R = local_pc(C,G,obs,C.pc_b001,'PC-SBL');
    case 'PC_CANDIDATE_PAPER_ABS'
        R = local_pc(C,G,obs,C.pc_paper_abs,'PC-SBL(paper)');
    case 'PC_CANDIDATE_PAPER_REL'
        R = local_pc(C,G,obs,C.pc_paper_rel,'PC-SBL(paper_rel)');
    case 'PC_CANDIDATE_NOCPL'
        R = local_pc(C,G,obs,C.pc_nocpl,'PC-SBL(no-coupling)');
    otherwise
        error('OG:ARM_UNKNOWN','unknown arm id %s',arm_id);
end
end
% ------------------------------------------------------------------------
function R = local_pc(C,G,obs,cfg0,arm_name)
% nD IS THE **GRID-DERIVED** DELAY-GRID LENGTH (THE PARENT ROUND's RULE).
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
