function par = ep5_params(C, geom)
% EP5_PARAMS -- the registered parameter set of the five arms.
%
% The parameter set is ONE document, frozen BEFORE the formal test.  The
% values that the DEV stage may choose (v_act, eta, kappa and the two
% directional couplings) are read from params/ep5_params_frozen.mat when that
% file exists; until then the registered production defaults are used.  The
% file's SHA-256 is part of the geometry/parameter registry, so the formal
% run can be checked against the parameters it actually used.
%
% Nothing in here may be tuned from the formal-test curves.
%
% 2026-10-29
par = struct();

% ------------------------------------------------------- common budget ----
% The same outer budget for all five arms (the frozen production value 30).
par.Tmax = C.Tmax_outer;

% ---------------------------------------------------- block-structured ----
% PC: the flat shift length is the FAST-axis length.
% HB: nL is the fast-axis length and nK = Q/nL the slow one.
% This round uses the frozen production's ORDER: the fast axis is the LAG
% axis (L_grid values) and the slow one the DOPPLER axis (K_grid values),
% exactly as cand_grid_local does in the production (cand_l fastest,
% cand_k slowest; there nD = nL = 6 = the lag count).  A flat shift of
% L_grid columns therefore couples the SAME lag at ADJACENT Doppler values
% in both the production and here, and the HB hyper-parameter matrix is
% [L_grid x K_grid] = [lag rows x Doppler columns] in both.
par.pc.nD = geom.L_grid;
par.hb.nL = geom.L_grid;

% ------------------------------------------- anisotropic engine (arm 5) ---
% The engine is aniso_uamp_bgmrf_fixed.m, a DERIVED copy of the frozen
% isotropic core uamp_bgmrf_eq13_bg_ctrl567_local.m whose only functional
% change is the per-edge coupling assignment.  It is NOT fun2_bgmrf_uamp_v2
% (which loads the frozen Q=102 E4 edge table and cannot run on this grid).
par.aniso = struct();
par.aniso.mode = 'C_explicit';
par.aniso.v_act = 0.0236921;      % production default (uamp5_config_v1)
par.aniso.eta   = 0.4;            % production default
par.aniso.kappa = 0.3;            % production default (scalar; NOT used for
                                  % the coupling in mode C_explicit)
par.aniso.beta_nu  = C.aniso_beta_nu;
par.aniso.beta_tau = C.aniso_beta_tau;
par.aniso.prm = struct( ...
    'T',          C.Tmax_outer, ...   % same outer budget as the other arms
    'tol',        1e-7, ...
    'damp',       0.1, ...
    'bp_damping', 0.1, ...
    'bp_maxit',   30, ...
    'bp_tol',     1e-6, ...
    'aniso_mode', 'C_explicit', ...
    'arm_id',     'EVA_PQ_BG_ANISO_MRF_20261029');
par.aniso.prm.h_ref = [];           % the truth is NEVER handed to a solver

% ------------------------------------------ isotropic BG core (reference) --
% Used only by the identity / degeneracy checks, never in the formal curve.
par.bg = struct();
par.bg.v_act = par.aniso.v_act;
par.bg.eta   = par.aniso.eta;
par.bg.kappa = par.aniso.kappa;
par.bg.prm = struct( ...
    'T',          C.Tmax_outer, ...
    'tol',        1e-7, ...
    'damp',       0.1, ...
    'bp_damping', 0.1, ...
    'bp_maxit',   30, ...
    'bp_tol',     1e-6);
par.bg.prm.h_ref = [];

% --------------------------------------------- DEV-frozen overrides ------
par.source = 'production-defaults';
par.frozen_file = '';
par.frozen_sha256 = '';
pf = fullfile(fileparts(fileparts(mfilename('fullpath'))), 'params', 'ep5_params_frozen.mat');
if isfile(pf)
    S = load(pf);
    if isfield(S, 'params')
        P = S.params;
    elseif isfield(S, 'P')
        P = S.P;                     % older writer
    else
        error('EP5:PARAMS_FILE', 'frozen parameter file has no "params" field');
    end
    par.aniso.v_act = P.v_act;
    par.aniso.eta   = P.eta;
    par.aniso.kappa = P.kappa;
    par.aniso.beta_nu  = P.beta_nu;
    par.aniso.beta_tau = P.beta_tau;
    par.bg.v_act = P.v_act;
    par.bg.eta   = P.eta;
    par.bg.kappa = P.kappa;
    par.source = 'DEV_FROZEN';
    par.frozen_file = pf;
    par.frozen_sha256 = ep5_sha256_file(pf);
    par.provenance = P.provenance;
end
end
