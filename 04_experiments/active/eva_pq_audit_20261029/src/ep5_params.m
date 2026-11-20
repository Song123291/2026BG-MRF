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
par.provenance = struct();
% the per-arm configuration knobs (each frozen source's own public entry).
% The PRODUCTION defaults are read from the frozen config file itself, so
% they can never drift from it (an earlier hard-coded copy was wrong: the
% production GMD defaults are a=1, b=1e-8, c=1, d=1e-8, damping=0.1).
ep5_paths();                       % puts the frozen config on the path
uc = uamp5_config_v1();
par.gmd = struct('a', uc.gmd_a, 'b', uc.gmd_b, 'c', uc.gmd_c, 'd', uc.gmd_d, ...
                  'damping', uc.gmd_damping);
par.pc.beta = uc.pc_beta;  par.pc.b = uc.pc_b;
par.hb.init = uc.hb_init; par.hb.beta_hb = uc.hb_beta; par.hb.chi = uc.hb_chi;
par.nig.nu = uc.es_nu; par.nig.theta = uc.es_theta; par.nig.kappa = uc.es_kappa;

pf = fullfile(fileparts(fileparts(mfilename('fullpath'))), 'params', 'frozen_params.mat');
if isfile(pf)
    S = load(pf);
    F = S.F;
    sel = F.selected;
    if ~isfield(F,'bestConfig'), F.bestConfig = struct(); end
    % A converged selection is used when one exists.  When NO configuration
    % met the convergence gate the best DEV-NMSE configuration is used and
    % the provenance records that it is NOT a converged one (a diagnostic
    % configuration, never presented as a converged result).
    used = struct();
    ids = {'GMD_GAMP_SBL','UAMP_PC_SBL','UAMP_HB_VBI','UAMP_NIG_SBL','BG_ANISO_MRF'};
    for k = 1:numel(ids)
        id = ids{k};
        if isfield(sel,id) && ~isempty(sel.(id))
            used.(id) = sel.(id); used.(id).converged = true;
        elseif isfield(F,'bestConfig') && isfield(F.bestConfig,id) && ~isempty(F.bestConfig.(id))
            used.(id) = F.bestConfig.(id); used.(id).converged = false;
        else
            used.(id) = [];
        end
    end
    sel = used;
    if ~isempty(sel.GMD_GAMP_SBL)
        par.gmd.a = sel.GMD_GAMP_SBL.a; par.gmd.b = sel.GMD_GAMP_SBL.b;
        par.gmd.c = sel.GMD_GAMP_SBL.c; par.gmd.d = sel.GMD_GAMP_SBL.d;
        par.gmd.damping = sel.GMD_GAMP_SBL.damping;
    end
    if ~isempty(sel.UAMP_PC_SBL)
        par.pc.beta = sel.UAMP_PC_SBL.beta; par.pc.b = sel.UAMP_PC_SBL.b;
    end
    if ~isempty(sel.UAMP_HB_VBI)
        par.hb.init = sel.UAMP_HB_VBI.init; par.hb.beta_hb = sel.UAMP_HB_VBI.beta_hb;
        par.hb.chi = sel.UAMP_HB_VBI.chi;
    end
    if ~isempty(sel.UAMP_NIG_SBL)
        par.nig.nu = sel.UAMP_NIG_SBL.nu; par.nig.theta = sel.UAMP_NIG_SBL.theta;
        par.nig.kappa = sel.UAMP_NIG_SBL.kappa;
    end
    if ~isempty(sel.BG_ANISO_MRF)
        par.aniso.v_act = sel.BG_ANISO_MRF.v_act;
        par.aniso.eta   = sel.BG_ANISO_MRF.eta;
        par.aniso.beta_nu  = sel.BG_ANISO_MRF.beta_nu;
        par.aniso.beta_tau = sel.BG_ANISO_MRF.beta_tau;
        par.aniso.prm.damp = sel.BG_ANISO_MRF.damp;
    end
    par.bg.v_act = par.aniso.v_act;
    par.bg.eta   = par.aniso.eta;
    par.bg.kappa = par.aniso.kappa;
    par.source = 'DEV_FROZEN_AUDIT';
    par.frozen_file = pf;
    par.frozen_sha256 = ep5_sha256_file(pf);
    par.provenance = F;
end
end
