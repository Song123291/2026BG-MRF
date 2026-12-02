function R = prc_arms(C, G, obs, arm_id)
%PRC_ARMS -- THE DISPATCH OF THE **FITTED** ARM (AND OF THE DEV CONTROL).
%
% IDENTITY: EXP-20261122-NTN-PCREL
%
% THIS ROUND FITS **ONE** ARM: THE PC-SBL ARM IN ITS **paper_rel** BUILD
% (THE 2026-11-15 REPAIR: THE EXACT MAP M STEP + THE **SCALE-RELATIVE**
% HYPERPRIOR's RATE, b = 1e-4 WITH b_rel = 1). THE OTHER SIX ARMS ARE
% **REUSED** FROM EXP-20261120-NTN-SIX-ARM-CURVE AND ARE NEVER FITTED
% HERE.
%
% obs CARRIES EXACTLY {A, y, tau}: THE TRUTH IS NEVER REACHABLE FROM HERE.
switch arm_id
    case 'PC_CANDIDATE_PAPER_REL'
        R = local_paper_rel(C,G,obs);
    case 'PC_CANDIDATE_UAMPE'
        % THE DEV-ONLY CONTROL (GATE D1): THE b = 0.01 MAIN-CONTROL ARM OF
        % THE PARENT ROUND, RE-RUN ON A HANDFUL OF SLOTS TO PROVE THAT
        % THIS ROUND's HARNESS REPRODUCES THE PARENT ROUND's DELIVERED
        % VALUES. IT IS **NOT** USED IN THE MAIN RUN.
        R = local_pc_b001(C,G,obs);
    otherwise
        error('PRC:ARM_UNKNOWN','unknown arm id %s',arm_id);
end
end
% ------------------------------------------------------------------------
function R = local_paper_rel(C,G,obs)
% THE PAPER's Eq (26) RATE b = 1e-4 **IS DIMENSIONAL** (THE UNITS OF A
% PRECISION), SO THE REPAIR MAKES IT **RELATIVE TO THE DATA's OWN
% SECOND-MOMENT SCALE**:
%     b_eff = b * b_rel * (THE MEAN OF THE POSTERIOR SECOND MOMENTS).
% THE SENSITIVITY IS FLAT (b_rel IN [0.1,10] CHANGES THE NMSE BY AT MOST
% 0.5 dB OVER SIX CASE/SNR COMBINATIONS, MEASURED IN THE SOURCE ROUND),
% SO b_rel = 1 IS A **UNITS CONVENTION**, NOT A TUNED PARAMETER.
%
% nD IS THE **GRID-DERIVED** DELAY-GRID LENGTH (THE SAME RULE THE
% PARENT ROUND's DISPATCH USES FOR EVERY ARM): cfg.nD = G.Lg.
cfg = C.pcrel_cfg;
cfg.nD = G.Lg;
t0 = tic; o = tsr_pc_arm_repair(obs.y,obs.A,obs.tau,cfg); w = toc(t0);
R = struct();
R.h_hat = o.h_hat; R.iters = o.iters; R.wall_s = w;
R.cost_solver_s = o.cost; R.n_outer = o.iters;
R.n_inner = sum(o.traj.mstep_sweeps(isfinite(o.traj.mstep_sweeps)));
R.n_calls = o.iters;
R.stop_reason = o.stop_reason;
R.numerical_valid = o.numerical_valid;
% THE ENGINE VERSION **NAMES THE RATE MECHANISM** (the implementation's OWN
% identity string does NOT mention b_rel, so it is kept separately).
R.engine_version = sprintf(['PC_CANDIDATE_PAPER_REL: V3_PC/%s+%s ' ...
    '[b=%g, b_rel=%g, beta=%g, nD=%d, a=%g, Tmax=%d]'], ...
    cfg.estep,cfg.mstep,cfg.b,cfg.b_rel,cfg.beta,cfg.nD,cfg.a,cfg.Tmax);
R.impl_identity = o.identity;
R.status = 'ok';
if o.iters ~= C.T_budget, R.status = 'short_budget'; end
if ~o.numerical_valid, R.status = 'degraded'; end
end
% ------------------------------------------------------------------------
function R = local_pc_b001(C,G,obs)
cfg = C.pc_cfg_b001;
cfg.nD = G.Lg;               % THE DELAY-GRID LENGTH (SAME RULE)
t0 = tic; o = v3_pc_arm(obs.y,obs.A,obs.tau,cfg); w = toc(t0);
R = struct();
R.h_hat = o.h_hat; R.iters = o.iters; R.wall_s = w;
R.cost_solver_s = o.cost; R.n_outer = o.iters;
R.n_inner = sum(o.traj.mstep_sweeps(isfinite(o.traj.mstep_sweeps)));
R.n_calls = o.iters;
R.stop_reason = o.stop_reason; R.engine_version = o.identity;
R.numerical_valid = o.numerical_valid;
R.impl_identity = o.identity;
R.status = 'ok';
if o.iters ~= C.T_budget, R.status = 'short_budget'; end
if ~o.numerical_valid, R.status = 'degraded'; end
end
