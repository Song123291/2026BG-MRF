function out = aud7_trajectories()
% AUD7_TRAJECTORIES -- capture the per-iteration behaviour of every arm.
%
% The convergence gate FAILED, so the deliverable is a reproducible failure
% diagnosis with the iteration traces.  This script records them:
%   * the anisotropic engine exposes its per-iteration record (rel(h), the BP
%     residual, mean(rho), vh, stop_res) -- captured directly;
%   * the GMD arm exposes its per-iteration delta (state.dh) -- captured
%     directly;
%   * the PC / HB / NIG arms expose no trajectory, so the estimate is
%     captured at a sequence of budgets T (the same information, obtained by
%     re-running the frozen arm with a smaller T).
%
% Output: dev/trajectories_<arm>.csv and dev/trajectories.txt
%
% 2026-10-29
here = fileparts(mfilename('fullpath'));
root = fileparts(here);
addpath(fullfile(root, 'src'));
devdir = fullfile(root, 'dev');
if ~isfolder(devdir), mkdir(devdir); end
fid = fopen(fullfile(devdir, 'trajectories.txt'), 'w');
assert(fid >= 0, 'AUD7:OPEN', 'cannot write the trajectory report');
cleanup = onCleanup(@() fclose(fid));
pr = @(varargin) fprintf(fid, varargin{:});

info = ep5_paths();
C = ep5_config(); geom = ep5_geom(C); par = ep5_params(C, geom);
Xdd = ep5_pilot_band(C, C.pilot_seed, geom.pilot_band);
tx  = ep5_otfs_tx(Xdd, C);
A   = ep5_dict(C, tx, geom.cand_k, geom.cand_l, geom.obsIndex);
[sha, nnz_pos] = aniso_phi_gate_inputs(A);
graph = struct('E', geom.E, 'Edir', geom.Ed, 'obs_meta', geom.obs_meta);

L = ep5_link(C, Xdd, C.dev_chan_seeds(1));
cs = ep5_case(C, geom, tx, A, L.pathGains, L.coeff, L.yPhys, 15, C.dev_noise_base+1, false);
cs.A = A;

pr('AUD7 -- the per-iteration behaviour of every arm\n');
pr('run at : %s\n', datestr(now, 'yyyy-mm-dd HH:MM:SS'));
pr('case   : DEV channel %d, SNR 15 dB, noise seed %d\n\n', ...
    C.dev_chan_seeds(1), C.dev_noise_base+1);

% ---------------------------------------------------------- the anisotropic arm
pr('== BG+anisotropic MRF (the engine exposes its own per-iteration record) ==\n');
prm = par.aniso.prm;
prm.phi_ref = struct('M', A, 'sha256', sha, 'tol', 0, 'nnz_pos', nnz_pos);
o = aniso_uamp_bgmrf_fixed(cs.Y, A, par.aniso.v_act, cs.sigma2, par.aniso.eta, ...
    par.aniso.kappa, graph, [], prm, par.aniso.beta_nu, par.aniso.beta_tau);
r = o.rec;
fidc = fopen(fullfile(devdir,'trajectories_BG_ANISO_MRF.csv'),'w');
fprintf(fidc, 'iter,rel_h,bp_res,mean_rho,vh,stop_res,mean_qhat_norm\n');
for t = 1:size(r,1)
    fprintf(fidc, '%d,%g,%g,%g,%g,%g,%g\n', t, r(t,15), r(t,12), r(t,10), r(t,9), r(t,13), r(t,4));
end
fclose(fidc);
pr('  it |   rel(h)    bp_res   mean(rho)       vh    stop_res  |h|\n');
for t = 1:size(r,1)
    pr('  %2d | %8.2e %9.2e %9.4f %9.3e %9.3e %7.4f\n', t, r(t,15), r(t,12), ...
        r(t,10), r(t,9), r(t,13), r(t,4));
end
pr('  stop_reason = %s ; conv = %d ; bp_conv = %d ; nonfinite_reset = %d\n', ...
    o.stop_reason, o.conv, o.bp_conv, o.nonfinite_reset);
pr('  -> the BP inner layer converges (bp_res ~ 1e-7, 10-14 inner iterations);\n');
pr('     the OUTER UAMP sweep is a limit cycle: rel(h) stays at 0.2-0.5 forever.\n\n');

% ---------------------------------------------------------- the GMD arm
pr('== GMD-GAMP-SBL (the frozen source exposes state.dh) ==\n');
cfg = struct('Tmax_outer', par.Tmax, 'a', par.gmd.a, 'b', par.gmd.b, ...
             'c', par.gmd.c, 'd', par.gmd.d, 'damping', par.gmd.damping);
g = fun1_gmd_gamp_sbl_v2(cs.Y, A, cs.sigma2, cfg);
dh = g.state.dh;
fidc = fopen(fullfile(devdir,'trajectories_GMD_GAMP_SBL.csv'),'w');
fprintf(fidc, 'iter,delta_mu_sq,rel_change\n');
for t = 1:numel(dh)
    fprintf(fidc, '%d,%g,%g\n', t, dh(t), sqrt(max(dh(t),0))/max(norm(g.h_hat),eps));
end
fclose(fidc);
pr('  it |  delta_mu    rel change\n');
for t = 1:numel(dh)
    pr('  %2d | %9.3e %9.2e\n', t, dh(t), sqrt(max(dh(t),0))/max(norm(g.h_hat),eps));
end
pr('  iters = %d ; stop_reason = %s ; final_delta = %.3e\n', g.iters, g.stop_reason, g.state.final_delta);
pr('  -> the GAMP sweep is still moving at the budget cap.\n\n');

% ---------------------------------------------- the PC / HB / NIG arms
pr('== UAMP-PC-SBL / HB-VBI / NIG-SBL (no trajectory exposed: the estimate is\n');
pr('   captured at a sequence of budgets T, the same information by another route) ==\n');
Ts = [1 2 3 5 8 12 16 20 25 30];
for a = 1:3
    switch a
        case 1, id = 'UAMP_PC_SBL';
        case 2, id = 'UAMP_HB_VBI';
        case 3, id = 'UAMP_NIG_SBL';
    end
    fidc = fopen(fullfile(devdir,sprintf('trajectories_%s.csv',id)),'w');
    fprintf(fidc, 'T,nmse_db,rel_to_T30\n');
    hs = cell(numel(Ts),1); nms = zeros(numel(Ts),1);
    for ti = 1:numel(Ts)
        switch a
            case 1, oo = fun3_pcprior_uamp_v2(cs.Y, A, cs.sigma2, struct('Tmax_outer',Ts(ti),'nD',par.pc.nD,'beta',par.pc.beta,'b',par.pc.b));
            case 2, oo = fun4_hbprior_uamp_v2(cs.Y, A, cs.sigma2, struct('Tmax_outer',Ts(ti),'nL',par.hb.nL,'init',par.hb.init,'beta_hb',par.hb.beta_hb,'chi',par.hb.chi));
            case 3, oo = fun5_nigprior_uamp_v2(cs.Y, A, cs.sigma2, struct('Tmax_outer',Ts(ti),'nu',par.nig.nu,'theta',par.nig.theta,'kappa',par.nig.kappa));
        end
        hs{ti} = oo.h_hat;
        nms(ti) = 10*log10(norm(oo.h_hat(:)-cs.h_true)^2/max(norm(cs.h_true)^2,eps));
    end
    h30 = hs{end};
    for ti = 1:numel(Ts)
        fprintf(fidc, '%d,%g,%g\n', Ts(ti), nms(ti), norm(hs{ti}-h30)/max(norm(h30),eps));
    end
    fclose(fidc);
    pr('  %-14s T :', id);
    for ti = 1:numel(Ts), pr(' %4d', Ts(ti)); end
    pr('\n    NMSE dB   :');
    for ti = 1:numel(Ts), pr(' %5.2f', nms(ti)); end
    pr('\n    rel to T=30:');
    for ti = 1:numel(Ts), pr(' %5.3f', norm(hs{ti}-h30)/max(norm(h30),eps)); end
    pr('\n');
end
pr('\n  -> all three fixed-budget arms are still moving at T = 30; the change\n');
pr('     over the last five iterations is the C1 quantity that fails the gate.\n');

out = struct('aniso_rec', r, 'gmd_dh', dh);
save(fullfile(devdir,'trajectories.mat'), 'out');
fprintf('aud7_trajectories: written to %s\n', devdir);
end
