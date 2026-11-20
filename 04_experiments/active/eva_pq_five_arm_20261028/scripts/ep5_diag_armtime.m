function ep5_diag_armtime()
% EP5_DIAG_ARMTIME -- wall clock of the four NON-GMD arms and of the
% anisotropic engine on this round's geometry.
%
% The GMD arm's cost is known separately: gmd_decomp_v5361 alone needs
% 574 s per call (135708 Jacobi sweeps) and the frozen code deliberately
% re-runs it on every call, so it is not repeated here.
%
% 2026-10-29
here = fileparts(mfilename('fullpath'));
root = fileparts(here);
addpath(fullfile(root, 'src'));
info = ep5_paths();
C = ep5_config();
geom = ep5_geom(C);
Xdd = ep5_pilot_band(C, C.pilot_seed, geom.pilot_band);
tx  = ep5_otfs_tx(Xdd, C);
A   = ep5_dict(C, tx, geom.cand_k, geom.cand_l, geom.obsIndex);
Y   = complex(zeros(size(A,1),1));
s2  = 1e-3;

fprintf('A: %d x %d, Q=%d, edges=%d\n', size(A,1), size(A,2), geom.Q, size(geom.E,1));

t = tic; o3 = fun3_pcprior_uamp_v2(Y, A, s2, struct('Tmax_outer',30,'nD',geom.K_grid));
fprintf('UAMP_PC_SBL   : %7.3f s  iters %d  stop %s\n', toc(t), o3.iters, o3.stop_reason);

t = tic; o4 = fun4_hbprior_uamp_v2(Y, A, s2, struct('Tmax_outer',30,'nL',geom.K_grid));
fprintf('UAMP_HB_VBI   : %7.3f s  iters %d  stop %s\n', toc(t), o4.iters, o4.stop_reason);

t = tic; o5 = fun5_nigprior_uamp_v2(Y, A, s2, struct('Tmax_outer',30));
fprintf('UAMP_NIG_SBL  : %7.3f s  iters %d  stop %s\n', toc(t), o5.iters, o5.stop_reason);

prm = struct('T',30,'tol',1e-7,'damp',0.1,'bp_damping',0.1,'bp_maxit',30,'bp_tol',1e-6, ...
             'aniso_mode','C_explicit');
[sha, nnz_pos] = aniso_phi_gate_inputs(A);
prm.phi_ref = struct('M', A, 'sha256', sha, 'tol', 0, 'nnz_pos', nnz_pos);
graph = struct('E', geom.E, 'Edir', geom.Ed, 'obs_meta', geom.obs_meta);
t = tic; oa = aniso_uamp_bgmrf_fixed(Y, A, 0.0236921, s2, 0.4, 0.3, graph, [], prm, 0.3, 0.05);
fprintf('BG_ANISO_MRF  : %7.3f s  iters %d  stop %s  conv %d\n', toc(t), oa.iters, oa.stop_reason, oa.conv);

% the frozen isotropic core (used by the degeneracy references)
prb = struct('T',30,'tol',1e-7,'damp',0.1,'bp_damping',0.1,'bp_maxit',30,'bp_tol',1e-6);
prb.phi_ref = prm.phi_ref;
t = tic; ob = uamp_bgmrf_eq13_bg_ctrl567_local(Y, A, 0.0236921, s2, 0.4, 0.3, graph, [], prb);
fprintf('BG_LEGACY     : %7.3f s  iters %d  stop %s\n', toc(t), ob.iters, ob.stop_reason);

% the physical case build (channel + noise + RX)
t = tic;
L = ep5_link(C, Xdd, C.dev_chan_seeds(1));
t_link = toc(t);
t = tic;
cs = ep5_case(C, geom, tx, A, L.pathGains, L.coeff, L.yPhys, 15, C.dev_noise_base, false);
t_case = toc(t);
fprintf('ep5_link      : %7.3f s\n', t_link);
fprintf('ep5_case      : %7.3f s\n', t_case);
fprintf('done\n');
end
