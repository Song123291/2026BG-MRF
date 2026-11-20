function ep5_diag_gmdtime2()
% EP5_DIAG_GMDTIME2 -- where does the GMD arm's time go on THIS dictionary?
% One frozen-arm call, with the decomposition and the iteration timed
% separately by the frozen code itself (cost_prep_s / cost_iter_s) and the
% GMD sweep count reported.
% 2026-10-29
here = fileparts(mfilename('fullpath'));
root = fileparts(here);
addpath(fullfile(root, 'src'));
info = ep5_paths();
C = ep5_config(); geom = ep5_geom(C);
Xdd = ep5_pilot_band(C, C.pilot_seed, geom.pilot_band);
tx  = ep5_otfs_tx(Xdd, C);
A   = ep5_dict(C, tx, geom.cand_k, geom.cand_l, geom.obsIndex);
fprintf('A: %d x %d\n', size(A,1), size(A,2));
sv = svd(A, 'econ');
fprintf('sv spread: min %.4e max %.4e cond %.3f\n', min(sv(sv>0)), max(sv), max(sv)/min(sv(sv>0)));
Y = complex(zeros(size(A,1),1));
t = tic; o = fun1_gmd_gamp_sbl_v2(Y, A, 1e-3, struct('Tmax_outer',30)); t_all = toc(t);
fprintf('fun1 total %.2f s | prep %.2f s | iter %.2f s | sweeps %d | rule %s\n', ...
    t_all, o.cost_prep_s, o.cost_iter_s, o.state.gmd_sweeps, o.state.gmd_stopping_rule);
fprintf('  recon rel %.3e | iters %d | stop %s\n', o.state.phi_recon_rel_err, o.iters, o.stop_reason);
fprintf('  ms per sweep: %.4f\n', 1000*o.cost_prep_s/max(o.state.gmd_sweeps,1));
fprintf('done\n');
end
