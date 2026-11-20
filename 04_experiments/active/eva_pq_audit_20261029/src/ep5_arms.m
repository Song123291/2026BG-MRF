function res = ep5_arms(cs, geom, par, arm_ids)
% EP5_ARMS -- run the arms on ONE shared case.
%
%   cs      : case struct from ep5_case  (Y : P x 1, A : P x Q, sigma2, h_true)
%   geom    : the frozen geometry (node order, edge list, obs_meta)
%   par     : registered arm parameters (see ep5_params.m)
%   arm_ids : cellstr of the arms to run
%
% All five arms consume the SAME Y, the SAME A and the SAME sigma2: the case
% is built once per (channel, SNR) and handed to every arm unchanged.
%
% Every arm is wrapped: a failure is RECORDED (ok = false + the MATLAB
% identifier and message) instead of aborting the run, because the formal
% comparison must keep failed samples in the per-sample table.
%
% The truth (cs.h_true) is NEVER passed to an arm.  Scoring happens in the
% caller.
%
% 2026-10-29
if nargin < 4 || isempty(arm_ids), arm_ids = default_arms(); end

Y  = cs.Y;
A  = cs.A;
s2 = cs.sigma2;

% ---- the gate input of the anisotropy engine: the matrix we hand over must
% ---- be the registered one (self-hash), computed exactly as the frozen gate does.
[sha, nnz_pos] = aniso_phi_gate_inputs(A);

graph = struct('E', geom.E, 'Edir', geom.Ed, 'obs_meta', geom.obs_meta);

res = struct();
for i = 1:numel(arm_ids)
    id = arm_ids{i};
    r  = struct('id', id, 'ok', false, 'errmsg', '', 'h_hat', [], ...
                'iters', NaN, 'stop_reason', '', 'cost_s', NaN, 'extra', struct());
    t0 = tic;
    try
        switch id
            case 'GMD_GAMP_SBL'
                cfg = struct('Tmax_outer', par.Tmax, 'a', par.gmd.a, ...
                             'b', par.gmd.b, 'c', par.gmd.c, 'd', par.gmd.d, ...
                             'damping', par.gmd.damping);
                o = fun1_gmd_gamp_sbl_v2(Y, A, s2, cfg);
                r = fill(r, o);

            case 'UAMP_PC_SBL'
                cfg = struct('Tmax_outer', par.Tmax, 'nD', par.pc.nD, ...
                             'beta', par.pc.beta, 'b', par.pc.b);
                o = fun3_pcprior_uamp_v2(Y, A, s2, cfg);
                r = fill(r, o);

            case 'UAMP_HB_VBI'
                cfg = struct('Tmax_outer', par.Tmax, 'nL', par.hb.nL, ...
                             'init', par.hb.init, 'beta_hb', par.hb.beta_hb, ...
                             'chi', par.hb.chi);
                o = fun4_hbprior_uamp_v2(Y, A, s2, cfg);
                r = fill(r, o);

            case 'UAMP_NIG_SBL'
                cfg = struct('Tmax_outer', par.Tmax, 'nu', par.nig.nu, ...
                             'theta', par.nig.theta, 'kappa', par.nig.kappa);
                o = fun5_nigprior_uamp_v2(Y, A, s2, cfg);
                r = fill(r, o);

            case 'BG_ANISO_MRF'
                prm = par.aniso.prm;
                prm.phi_ref = struct('M', A, 'sha256', sha, 'tol', 0, 'nnz_pos', nnz_pos);
                o = aniso_uamp_bgmrf_fixed(Y, A, par.aniso.v_act, s2, ...
                        par.aniso.eta, par.aniso.kappa, graph, [], prm, ...
                        par.aniso.beta_nu, par.aniso.beta_tau);
                r.h_hat = o.h_hat;
                r.iters = o.iters;
                r.stop_reason = o.stop_reason;
                r.extra = struct('conv', o.conv, 'bp_conv', o.bp_conv, ...
                    'stop_res', o.stop_res, 'mode', o.aniso.mode, ...
                    'beta_nu', o.aniso.beta_nu, 'beta_tau', o.aniso.beta_tau, ...
                    'kappa_used_for_coupling', o.aniso.kappa_used_for_coupling, ...
                    'n_edges', o.n_edges, 'n_doppler', o.aniso.n_doppler, ...
                    'n_delay', o.aniso.n_delay, 'nonfinite_reset', o.nonfinite_reset);
                % the resolved per-edge coupling, kept so the identity check
                % can verify it against the registered direction labels
                r.edge_beta = o.aniso.edge_beta;
                r.edge_dir  = o.aniso.edge_dir;

            % ---- reference arms: used ONLY by the degeneracy / identity checks,
            % ---- never in the formal comparison.
            case 'ANISO_LEGACY'
                prm = par.aniso.prm;
                prm.aniso_mode = '';
                prm.phi_ref = struct('M', A, 'sha256', sha, 'tol', 0, 'nnz_pos', nnz_pos);
                o = aniso_uamp_bgmrf_fixed(Y, A, par.aniso.v_act, s2, ...
                        par.aniso.eta, par.aniso.kappa, graph, [], prm);
                r.h_hat = o.h_hat; r.iters = o.iters; r.stop_reason = o.stop_reason;
                r.extra = struct('mode', o.aniso.mode, 'edge_beta_sha256', o.aniso.edge_beta_sha256);

            case 'ANISO_EQUAL'
                prm = par.aniso.prm;
                prm.aniso_mode = 'B_equal';
                prm.phi_ref = struct('M', A, 'sha256', sha, 'tol', 0, 'nnz_pos', nnz_pos);
                o = aniso_uamp_bgmrf_fixed(Y, A, par.aniso.v_act, s2, ...
                        par.aniso.eta, par.aniso.kappa, graph, [], prm, ...
                        par.aniso.kappa, par.aniso.kappa);
                r.h_hat = o.h_hat; r.iters = o.iters; r.stop_reason = o.stop_reason;
                r.extra = struct('mode', o.aniso.mode, 'edge_beta_sha256', o.aniso.edge_beta_sha256);

            case 'ANISO_ZERO'
                prm = par.aniso.prm;
                prm.aniso_mode = 'A_zero';
                prm.phi_ref = struct('M', A, 'sha256', sha, 'tol', 0, 'nnz_pos', nnz_pos);
                o = aniso_uamp_bgmrf_fixed(Y, A, par.aniso.v_act, s2, ...
                        par.aniso.eta, 0, graph, [], prm);
                r.h_hat = o.h_hat; r.iters = o.iters; r.stop_reason = o.stop_reason;
                r.extra = struct('mode', o.aniso.mode);

            case 'BG_LEGACY'
                % the FROZEN isotropic core, fed with THIS round's edge table
                prm = par.bg.prm;
                prm.phi_ref = struct('M', A, 'sha256', sha, 'tol', 0, 'nnz_pos', nnz_pos);
                o = uamp_bgmrf_eq13_bg_ctrl567_local(Y, A, par.bg.v_act, s2, ...
                        par.bg.eta, par.bg.kappa, graph, [], prm);
                r.h_hat = o.h_hat; r.iters = o.iters; r.stop_reason = o.stop_reason;
                r.extra = struct('conv', o.conv, 'stop_res', o.stop_res);

            case 'BG_NOEDGE'
                % the FROZEN isotropic core with NO edges and kappa = 0: the
                % reference the "all-zero coupling" anisotropy arm must match
                prm = par.bg.prm;
                prm.phi_ref = struct('M', A, 'sha256', sha, 'tol', 0, 'nnz_pos', nnz_pos);
                g0 = struct('E', zeros(0, 2), 'obs_meta', []);
                o = uamp_bgmrf_eq13_bg_ctrl567_local(Y, A, par.bg.v_act, s2, ...
                        par.bg.eta, 0, g0, [], prm);
                r.h_hat = o.h_hat; r.iters = o.iters; r.stop_reason = o.stop_reason;
                r.extra = struct('conv', o.conv, 'stop_res', o.stop_res);

            otherwise
                error('EP5:UNKNOWN_ARM', 'unknown arm id %s', id);
        end
        r.ok = true;
    catch err
        r.ok = false;
        r.errmsg = sprintf('%s | %s', err.identifier, err.message);
        r.h_hat = [];
    end
    r.cost_s = toc(t0);
    res.(matlab.lang.makeValidName(id)) = r;
end
end

% =======================================================================
function r = fill(r, o)
r.h_hat = o.h_hat;
r.iters = o.iters;
r.stop_reason = o.stop_reason;
e = struct();
if isfield(o, 'cost'),       e.cost_inner_s = o.cost; end
if isfield(o, 'cost_prep_s'), e.cost_prep_s = o.cost_prep_s; end
if isfield(o, 'cost_iter_s'), e.cost_iter_s = o.cost_iter_s; end
if isfield(o, 'state'),      e.state = o.state; end
if isfield(o, 'algorithm_version'), e.algorithm_version = o.algorithm_version; end
r.extra = e;
end

function ids = default_arms()
ids = {'GMD_GAMP_SBL', 'UAMP_PC_SBL', 'UAMP_HB_VBI', 'UAMP_NIG_SBL', 'BG_ANISO_MRF'};
end
