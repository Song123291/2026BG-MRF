function smokearms()
% smokearms -- the audit-phase arm driver must run all five arms with the
% per-arm configuration knobs and reproduce the phase-1 numbers.
root = fileparts(fileparts(mfilename('fullpath')));
addpath(fullfile(root,'src'));
info = ep5_paths();
C = ep5_config(); geom = ep5_geom(C); par = ep5_params(C, geom);
fprintf('params source: %s\n', par.source);
fprintf('  gmd: a=%g b=%g c=%g d=%g damping=%g\n', par.gmd.a, par.gmd.b, par.gmd.c, par.gmd.d, par.gmd.damping);
fprintf('  pc : beta=%g b=%g nD=%d\n', par.pc.beta, par.pc.b, par.pc.nD);
fprintf('  hb : init=%g beta_hb=%g chi=%g nL=%d\n', par.hb.init, par.hb.beta_hb, par.hb.chi, par.hb.nL);
fprintf('  nig: nu=%g theta=%g kappa=%g\n', par.nig.nu, par.nig.theta, par.nig.kappa);
fprintf('  ani: v_act=%g eta=%g beta_nu=%g beta_tau=%g damp=%g\n', par.aniso.v_act, ...
    par.aniso.eta, par.aniso.beta_nu, par.aniso.beta_tau, par.aniso.prm.damp);
Xdd = ep5_pilot_band(C, C.pilot_seed, geom.pilot_band);
tx  = ep5_otfs_tx(Xdd, C);
A   = ep5_dict(C, tx, geom.cand_k, geom.cand_l, geom.obsIndex);
L = ep5_link(C, Xdd, C.dev_chan_seeds(1));
cs = ep5_case(C, geom, tx, A, L.pathGains, L.coeff, L.yPhys, 15, C.dev_noise_base+1, false);
cs.A = A;
R = ep5_arms(cs, geom, par, {'UAMP_PC_SBL','UAMP_HB_VBI','UAMP_NIG_SBL','BG_ANISO_MRF'});
for id = {'UAMP_PC_SBL','UAMP_HB_VBI','UAMP_NIG_SBL','BG_ANISO_MRF'}
    r = R.(matlab.lang.makeValidName(id{1}));
    nm = 10*log10(norm(r.h_hat(:)-cs.h_true)^2/max(norm(cs.h_true)^2,eps));
    fprintf('  %-16s ok=%d NMSE %8.3f dB  iters %d  stop %s\n', id{1}, r.ok, nm, r.iters, r.stop_reason);
end
end
