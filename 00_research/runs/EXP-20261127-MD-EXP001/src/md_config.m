function C = md_config()
%MD_CONFIG  THE FROZEN PARAMETERS OF EXP-20261127-MD-EXP001.
%
% EVERY NUMBER THE ROUND USES IS HERE, ONCE.  The config snapshot
% (config_snapshot.yaml) restates the same values in the archival form and
% carries the identity hash; this function is the code side of the same
% freeze.  NOTHING in the drivers may introduce a constant that is not in
% this file or in the snapshot.
%
% THE TWO COUPLING SCALES (P0 audit M2) -- BOTH ARE CARRIED EVERYWHERE:
%     kappa_prod : the PRODUCTION scale (the parameter the production code
%                  learns: beta_nu / beta_tau in fa_config.m, box [0, 0.6],
%                  working point 0.3)
%     beta01     : the 0/1 scale of the attachment's model, and
%                  beta01 = 4 * kappa_prod  (the conversion factor of the
%                  P0 audit section 3.1)
% THE SCAN COVERS THE PRODUCTION SCALE (M2: the proposal's beta_01 in
% {0,0.2,0.4,0.6} reached only kappa in {0,0.05,0.1,0.15}, a quarter of the
% production box and BELOW the working point 0.3).

C = struct();

% ---- the grid -------------------------------------------------------------
C.K = 4;
C.L = 4;
C.Q = 16;
C.n_nu = 12;
C.n_tau = 12;
C.nE = 24;
C.degree_hist = [0 0 4 8 4];

% ---- the prior target -----------------------------------------------------
% pi_0 = 0.1 IS NOT A PRODUCTION WORKING POINT.  The production point is
% eta = 0.4 with kappa = 0.3, whose 4x4 prior marginal is 0.124807 (the P0
% audit section 5.0).  See card.md, "what may NOT be claimed".
C.pi0 = 0.1;
C.eta = -0.5 * log(C.pi0 / (1 - C.pi0));    % = 1.0986122886681098

% ---- the coupling scan (PRODUCTION scale) ---------------------------------
C.kappa_scan = [0, 0.05, 0.10, 0.15, 0.20, 0.30, 0.45, 0.60];
C.beta01_scan = 4 * C.kappa_scan;
C.production_beta_box = [0, 0.6];
C.production_working_kappa = 0.3;

% ---- an anisotropic mini-sweep (the directed-edge consistency scenario) ---
% Under an ISOTROPIC coupling the E/Ed misalignment is invisible; under an
% anisotropic one the per-node marginals move by up to 2.2e-1 (the upstream
% pmed_grid defect).  These four points exercise that case.
C.aniso_points = [0.20 0.00; 0.00 0.20; 0.30 0.10; 0.10 0.30];   % [kappa_nu kappa_tau]

% ---- E2: the parameter-map round trip ------------------------------------
C.e2_uniform_fields = log([0.05, 0.1, 0.2, 0.5] ./ (1 - [0.05, 0.1, 0.2, 0.5]));
C.e2_uniform_kappas = [0, 0.15, 0.30, 0.60];
% the degree-type non-uniform fields: h_i = c0 + c1 * (deg_i - 3)
C.e2_degree_fields = [0.00 0.00; -1.00 0.50; -2.20 0.80; 0.50 -0.40];
C.e2_degree_kappas = [0, 0.30, 0.60];

% ---- E3: the constrained-gradient certificate ----------------------------
C.e3_eps_list = [1e-2, 1e-3, 1e-4, 1e-5, 1e-6];
C.e3_mix_alpha = 0.5;
C.e3_emp_N = 10000;
C.e3_q_names = {'p', 'bern_pi', 'bern_off', 'cluster', 'mix', 'emp'};

% ---- E4: the exact MLE ---------------------------------------------------
% THE TRUTH IS ANISOTROPIC ON PURPOSE: with kappa_nu = kappa_tau a swap of
% the two directions would be invisible in the estimates.
C.e4_eta_true = 0.40;
C.e4_kappa_nu_true = 0.20;
C.e4_kappa_tau_true = 0.35;
C.e4_N_list = [1000, 10000, 100000];
C.e4_R = 200;
% the seed base: a fresh, unregistered range (261127xxx).  The registered
% ranges are 425xxx, 322xxx, 993xxx, 1022xxx and 612xxx -- see the project
% seed registry.  The zero intersection is checked by tests/t_seed_registry.m.
C.e4_seed_base = 261127001;
C.e4_seed_stride_N = 1000;      % the N block size inside the seed range

% ---- the acceptance tolerances (the criteria are frozen here) -------------
C.tol_match = 1e-14;           % the D arm's mean-marginal residual (target)
C.floor_tol_match = 1e-11;     % the precision floor at which a stall is accepted
C.tol_xcheck = 1e-12;          % enumeration vs stripe
C.tol_grad_fd = 1e-5;          % E3-G1, the audit's value
C.tol_mle_res = 1e-11;         % E4-G2, the MEAN-UNIT KKT residual
C.tol_mle_grad = 1e-8;         % the audit's raw-score form (reported)
C.mle_bias_over_se_max = 3;    % E4-G5
C.mle_rmse_over_se_band = [0.9, 1.2];   % E4-G6
C.cond_C_max = 1e12;           % E1-G4

end
