function ep5_diag_gmdtime()
% EP5_DIAG_GMDTIME -- how long does the frozen GMD arm actually cost, and why?
%
% Splits the cost into the GMD decomposition (gmd_decomp_v5361) and the
% two-module GAMP iteration, and reports the sweep count and the stopping
% rule.  The frozen code deliberately performs the decomposition on EVERY
% call (no caching), so this number is what the formal run has to pay.
%
% 2026-10-29
here = fileparts(mfilename('fullpath'));
root = fileparts(here);
addpath(fullfile(root, 'src'));
info = ep5_paths();          % puts the frozen sources on the path
C = ep5_config();
geom = ep5_geom(C);
Xdd = ep5_pilot_band(C, C.pilot_seed, geom.pilot_band);
tx  = ep5_otfs_tx(Xdd, C);
A   = ep5_dict(C, tx, geom.cand_k, geom.cand_l, geom.obsIndex);
fprintf('A: %d x %d\n', size(A,1), size(A,2));

t = tic; gPh = gmd_decomp_v5361(A, 1e-13, 200000); t_dec = toc(t);
fprintf('gmd_decomp: %.2f s, sweeps %d, rule %s, r %d, recon rel %.3e\n', ...
    t_dec, gPh.sweeps, gPh.stopping_rule, gPh.r, norm(A - gPh.G*gPh.F,'fro')/norm(A,'fro'));

% the decomposition for the PRODUCTION tolerance but with the plateau rule in
% charge: report how the deviation actually evolves
sv = svd(A, 'econ');
fprintf('svd spread: min %.4e max %.4e\n', min(sv(sv>0)), max(sv));

% a full arm call, timed
Y = complex(zeros(size(A,1),1));
cfg = struct('Tmax_outer', 30);
t = tic; o = fun1_gmd_gamp_sbl_v2(Y, A, 1e-3, cfg); t_all = toc(t);
fprintf('fun1 total %.2f s (prep %.2f s, iter %.2f s), iters %d, stop %s\n', ...
    t_all, o.cost_prep_s, o.cost_iter_s, o.iters, o.stop_reason);
fprintf('  gmd_sweeps %d, rule %s, final_delta %.3e\n', ...
    o.state.gmd_sweeps, o.state.gmd_stopping_rule, o.state.final_delta);

% and the other four arms on the same matrix
for id = {'UAMP_PC_SBL','UAMP_HB_VBI','UAMP_NIG_SBL'}
    switch id{1}
        case 'UAMP_PC_SBL', f = @() fun3_pcprior_uamp_v2(Y, A, 1e-3, struct('Tmax_outer',30,'nD',geom.K_grid));
        case 'UAMP_HB_VBI', f = @() fun4_hbprior_uamp_v2(Y, A, 1e-3, struct('Tmax_outer',30,'nL',geom.K_grid));
        case 'UAMP_NIG_SBL', f = @() fun5_nigprior_uamp_v2(Y, A, 1e-3, struct('Tmax_outer',30));
    end
    t = tic; oo = f(); fprintf('%s: %.2f s (iters %d)\n', id{1}, toc(t), oo.iters);
end

% the anisotropic engine
prm = struct('T',30,'tol',1e-7,'damp',0.1,'bp_damping',0.1,'bp_maxit',30,'bp_tol',1e-6, ...
             'aniso_mode','C_explicit');
[sha, nnz_pos] = aniso_phi_gate_inputs(A);
prm.phi_ref = struct('M', A, 'sha256', sha, 'tol', 0, 'nnz_pos', nnz_pos);
graph = struct('E', geom.E, 'Edir', geom.Ed, 'obs_meta', geom.obs_meta);
t = tic; oa = aniso_uamp_bgmrf_fixed(Y, A, 0.0236921, 1e-3, 0.4, 0.3, graph, [], prm, 0.3, 0.05);
fprintf('BG_ANISO_MRF: %.2f s (iters %d, stop %s)\n', toc(t), oa.iters, oa.stop_reason);
fprintf('done\n');
end
