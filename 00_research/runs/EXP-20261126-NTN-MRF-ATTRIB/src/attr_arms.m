function R = attr_arms(C, G, obs, arm_id)
%ATTR_ARMS -- THE SEVEN ARMS OF THE ATTRIBUTION ROUND.
%
% IDENTITY: EXP-20261126-NTN-MRF-ATTRIB
%
% obs CARRIES EXACTLY {A, y, tau}: THE TRUTH IS NEVER REACHABLE FROM HERE.
% THE PERMUTED ARM (MCL_permuted) IS **NOT** BUILT HERE: ITS OBSERVATION IS
% PERMUTED BY THE RUNNER, WHICH ALSO PERMUTES THE TRUTH FOR THE SCORE.
%
% THE THREE tud_solve ARMS SHARE THE ENGINE, THE BP, THE LEARNING AND THE
% BUDGET; THEY DIFFER ONLY IN THE COUPLING AND IN THE PRIOR MARGINAL:
%
%   UAMP_BG_EMV          NO COUPLING, THE PRODUCTION FIXED MARGINAL (h0=-2*eta)
%   UAMP_BG_MATCHED_EMV  NO COUPLING, THE MARGINAL ALIGNED TO THE MRF PRIOR
%                        (prior_logit = logit(p) + 2*eta, p = tud_prior_marginal)
%   UAMP_MRF_EMV         THE COUPLING ON (beta_nu = beta_tau = 0.3, NOT LEARNED),
%                        THE PRODUCTION FIXED MARGINAL
%
% THE THREE MCL ARMS SHARE THE CLOSED LOOP; THEY DIFFER ONLY IN THE LEARNED
% PARAMETERS:
%
%   MCL_CLOSED_LOOP_V1    THE PRODUCTION ARM (eta AND beta ARE LEARNED)
%   MCL_NOCPL_LEARN       beta == 0 FOR EVER, eta IS LEARNED
%   MCL_NOCPL_FIXED       beta == 0 AND eta == 0.4 FOR EVER (NOTHING IS LEARNED)
%
% THE PRODUCTION ARM'S NUMBERS MUST BE THE PRODUCTION ARM's NUMBERS: THE
% FAITHFULNESS GATE (tests/attr_test_faithful.m) COMPARES THIS ROUND's MCL ARM
% AGAINST THE **UPSTREAM** nt6_mcl_arm ON THE SAME OBSERVATION AND REQUIRES
% A BIT-FOR-BIT AGREEMENT OF h_hat.
switch arm_id
    case 'MCL_CLOSED_LOOP_V1'
        R = local_mrf(C,G,obs,struct());
    case 'MCL_CLOSED_LOOP_V1_PERM'
        % THE NEGATIVE CONTROL: **THE SAME PRODUCTION ARM**. THE PERMUTATION
        % IS **IN THE OBSERVATION** (THE RUNNER PERMUTES A's COLUMNS AND THE
        % TRUTH TOGETHER, SO THE PRIOR's ADJACENCY NO LONGER MATCHES THE
        % DATA WHILE THE TARGET's ENERGY AND THE NOISE ARE UNCHANGED).
        R = local_mrf(C,G,obs,struct());
    case 'MCL_NOCPL_LEARN'
        R = local_mrf(C,G,obs,C.mcl_nocpl_learn);
    case 'MCL_NOCPL_FIXED'
        R = local_mrf(C,G,obs,C.mcl_nocpl_fixed);
    case 'UAMP_BG_EMV'
        R = local_tud(C,G,obs,'UAMP_BG_EMV',[]);
    case 'UAMP_BG_MATCHED_EMV'
        R = local_tud(C,G,obs,'UAMP_BG_MATCHED_EMV',local_matched_logit(C,G));
    case 'UAMP_MRF_EMV'
        R = local_tud(C,G,obs,'UAMP_MRF_EMV',[]);
    otherwise
        error('ATTR:ARM_UNKNOWN','unknown arm id %s',arm_id);
end
% ------------------------------------------------------------------------
function R = local_mrf(C,G,obs,extra)
Mc = mcl_config();
cfg = C.mrf_cfg;
cfg.mstep = Mc.mstep_opts;
assert(~isfield(cfg.mstep,'branch_mode') || ~strcmp(cfg.mstep.branch_mode,'continue'), ...
    'ATTR:MRF_BRANCH','the branch-continued M step must not be used');
cfg.ntn_Q = G.Q;
cfg.ntn_G = G;
for f = {'beta_init','eta_init','policy'}
    if isfield(extra,f), cfg.(f{1}) = extra.(f{1}); end
end
t0 = tic; o = attr_mcl_arm(obs,cfg); w = toc(t0);
R = struct();
R.h_hat = o.h_hat; R.iters = o.iters; R.wall_s = w;
R.cost_solver_s = o.wall_s; R.n_outer = o.iters;
R.n_inner = o.n_bp_iter; R.n_calls = o.n_mstep;
R.stop_reason = o.the_stop_reason; R.engine_version = o.the_identity;
R.status = 'ok';
% THE LEARNED PARAMETERS (THE DIAGNOSTIC OF THE DECOMPOSITION).
R.theta = o.theta;
R.rho = o.rho;          % THE POSTERIOR BELIEF (THE DIAGNOSTIC OF THE MARGINAL)
R.n_bp_not_conv = o.n_bp_not_conv;
R.n_invalid = o.n_invalid;
if o.iters ~= C.T_budget, R.status = 'short_budget'; end
if o.n_invalid>0, R.status = 'degraded'; end
end
% ------------------------------------------------------------------------
function R = local_tud(C,G,obs,arm_id,prior_logit)
Ct = tud_config();
Ct.Q = G.Q;                 % THE ONLY GRID FIELD THE BG ARM READS
Ct.T_max = C.bg_cfg_T; Ct.snapshots = C.bg_cfg_T;
Ct.learn_field = false; Ct.learn_coupling = false; Ct.learn_noise = false;
t0 = tic; tud_transform(obs.A); tprep = toc(t0);
t0 = tic;
o = tud_solve(struct('A',obs.A,'ybar',obs.y,'tau',obs.tau), Ct, G, arm_id, prior_logit);
w = toc(t0);
R = struct();
R.h_hat = o.h_hat; R.iters = o.iterations; R.wall_s = w;
R.cost_prep_s = tprep; R.cost_solver_s = o.seconds;
R.n_outer = o.iterations; R.n_inner = o.bp_inner_scans;
R.n_calls = o.bp_outer_calls;
R.stop_reason = o.stop_reason;
R.engine_version = ['tud_solve / ' Ct.identity ' [' arm_id ']'];
R.prior_used = o.prior_used;
R.status = 'ok';
if ~o.bp_all_converged, R.status = 'degraded'; end
if o.iterations ~= C.T_budget, R.status = 'short_budget'; end
end
% ------------------------------------------------------------------------
function pl = local_matched_logit(C,G)
% THE MATCHED-MARGINAL CONTROL: logit(p) IS THE **ONLY** SUPPORT PRIOR.
% THE PRODUCTION UNARY FIELD IS `prior_logit - 2*eta`, SO THE CONTROL PASSES
% `prior_logit = logit(p) + 2*eta` AND THE RECONSTRUCTED UNARY FIELD IS
% logit(p). THE MERGE HAPPENS EXACTLY ONCE (tud_solve.m:36-46).
Ct = tud_config();
Ct.Q = G.Q;
p = tud_prior_marginal(Ct,G);
assert(all(p>0 & p<1),'ATTR:MATCHED','the prior marginal left (0,1)');
pl = log(p./(1-p)) + 2*Ct.eta;
end
% ------------------------------------------------------------------------
% (THE MAIN FUNCTION IS **NOT** CLOSED HERE: A FILE THAT CONTAINS NESTED
% FUNCTIONS MUST NOT MIX CLOSED AND OPEN DEFINITIONS. THE MAIN FUNCTION's
% 'end' IS AT THE VERY BOTTOM OF THE FILE.)
% ------------------------------------------------------------------------
end
