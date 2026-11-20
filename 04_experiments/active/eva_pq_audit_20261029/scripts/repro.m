function repro()
% repro -- reproduce the phase-1 single-point PC measurement (DEV ch1, 15 dB)
% and compare it with the convergence study's value for the same sample.
root = fileparts(fileparts(mfilename('fullpath')));
addpath(fullfile(root,'src'));
info = ep5_paths();
C = ep5_config(); geom = ep5_geom(C); par = ep5_params(C, geom);
fprintf('par.pc: nD=%d beta=%g b=%g ; Tmax=%d\n', par.pc.nD, par.pc.beta, par.pc.b, par.Tmax);
Xdd = ep5_pilot_band(C, C.pilot_seed, geom.pilot_band);
tx  = ep5_otfs_tx(Xdd, C);
A   = ep5_dict(C, tx, geom.cand_k, geom.cand_l, geom.obsIndex);

% (a) exactly the phase-1 construction: noise seed = dev_noise_base + ci
L = ep5_link(C, Xdd, C.dev_chan_seeds(1));
csA = ep5_case(C, geom, tx, A, L.pathGains, L.coeff, L.yPhys, 15, C.dev_noise_base + 1, false);
csA.A = A;
cfgA = struct('Tmax_outer', par.Tmax, 'nD', par.pc.nD);
oA = fun3_pcprior_uamp_v2(csA.Y, A, csA.sigma2, cfgA);
nmA = 10*log10(norm(oA.h_hat(:)-csA.h_true)^2/max(norm(csA.h_true)^2,eps));
fprintf('(a) phase-1 style (seed=base+1, no beta/b in cfg): NMSE %.3f dB  |h|=%.4f\n', ...
    nmA, norm(oA.h_hat));

% (b) the study's construction: seed = base + (ci-1)*7 + (si-1), with beta/b
csB = ep5_case(C, geom, tx, A, L.pathGains, L.coeff, L.yPhys, 15, ...
               C.dev_noise_base + 0*7 + 1, false);
csB.A = A;
cfgB = struct('Tmax_outer', par.Tmax, 'nD', par.pc.nD, 'beta', par.pc.beta, 'b', par.pc.b);
oB = fun3_pcprior_uamp_v2(csB.Y, A, csB.sigma2, cfgB);
nmB = 10*log10(norm(oB.h_hat(:)-csB.h_true)^2/max(norm(csB.h_true)^2,eps));
fprintf('(b) study style  (seed=base+1, beta/b explicit) : NMSE %.3f dB  |h|=%.4f\n', ...
    nmB, norm(oB.h_hat));
fprintf('    the two cases are identical: %d ; the two configs are identical: %d\n', ...
    isequal(csA.Y, csB.Y) && isequal(csA.h_true, csB.h_true), ...
    isequal(cfgA.Tmax_outer, cfgB.Tmax_outer) && isequal(cfgA.nD, cfgB.nD));

% (c) the truth and the observation for reference
fprintf('    truth norm %.4f ; observed power %.4f ; sigma2 %.4e\n', ...
    norm(csA.h_true), mean(abs(csA.Y).^2), csA.sigma2);
end
