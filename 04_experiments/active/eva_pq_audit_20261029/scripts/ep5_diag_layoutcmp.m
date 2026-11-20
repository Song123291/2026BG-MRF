function ep5_diag_layoutcmp()
% EP5_DIAG_LAYOUTCMP -- NMSE of the four fast arms under the current
% (production-order) layout, for comparison with the earlier layout.
% 2026-10-29
here = fileparts(mfilename('fullpath'));
root = fileparts(here);
addpath(fullfile(root, 'src'));
C = ep5_config(); geom = ep5_geom(C); par = ep5_params(C, geom);
ep5_paths();
Xdd = ep5_pilot_band(C, C.pilot_seed, geom.pilot_band);
tx  = ep5_otfs_tx(Xdd, C);
A   = ep5_dict(C, tx, geom.cand_k, geom.cand_l, geom.obsIndex);
fprintf('node order: lag fastest, pc.nD=%d hb.nL=%d\n', par.pc.nD, par.hb.nL);
arms = {'UAMP_PC_SBL','UAMP_HB_VBI','UAMP_NIG_SBL','BG_ANISO_MRF'};
for ci = 1:3
    L = ep5_link(C, Xdd, C.dev_chan_seeds(ci));
    cs = ep5_case(C, geom, tx, A, L.pathGains, L.coeff, L.yPhys, 15, C.dev_noise_base + ci, false);
    cs.A = A;
    R = ep5_arms(cs, geom, par, arms);
    fprintf('chan %d :', C.dev_chan_seeds(ci));
    for ai = 1:numel(arms)
        rr = R.(matlab.lang.makeValidName(arms{ai}));
        nm = 10*log10(norm(rr.h_hat(:) - cs.h_true)^2/max(norm(cs.h_true)^2,eps));
        fprintf('  %s %7.3f dB', arms{ai}, nm);
    end
    fprintf('\n');
end
end
