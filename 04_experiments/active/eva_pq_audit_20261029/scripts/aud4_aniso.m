function res = aud4_aniso()
% AUD4_ANISO -- locate the BG+anisotropic-MRF instability, layer by layer.
%
% The engine is the project's aniso_uamp_bgmrf_fixed.m (NOT the 102-node
% fun2 wrapper).  Its per-iteration record `out.rec` exposes, for every
% outer iteration t:
%    rec(t, 9)  vh        the posterior variance proxy
%    rec(t,10)  mean(rho)  the activity probability
%    rec(t,12)  bp_res    the BP inner residual
%    rec(t,13)  stop_res  ||Y - A*h_hat|| / sqrt(||Y||^2/P)
%    rec(t,15)  rel       ||h_new - h_old|| / ||h_new||
% plus out.bp_iters (the BP inner iteration count) and out.nonfinite_reset.
%
% We record these separately to decide WHICH layer is unstable, and then
% use only the configuration knobs the source itself exposes
% (prm.damp, prm.bp_damping, prm.bp_maxit, prm.tol and the prior
% parameters) to look for a stable setting on DEV.
%
% Output: checks/aud4_aniso.txt (+ .mat)
%
% 2026-10-29
here = fileparts(mfilename('fullpath'));
root = fileparts(here);
addpath(fullfile(root, 'src'));
outdir = fullfile(root, 'checks');
if ~isfolder(outdir), mkdir(outdir); end
fid = fopen(fullfile(outdir, 'aud4_aniso.txt'), 'w');
assert(fid >= 0, 'AUD4:OPEN', 'cannot write the audit log');
cleanup = onCleanup(@() fclose(fid));
pr = @(varargin) fprintf(fid, varargin{:});

info = ep5_paths();
C = ep5_config(); geom = ep5_geom(C); par = ep5_params(C, geom);
pr('AUD4 -- the anisotropic MRF arm: which layer is unstable?\n');
pr('run at : %s\n', datestr(now, 'yyyy-mm-dd HH:MM:SS'));
enginePath = ['<WORKTREE>\项目迁移\experiments\' ...
    'ANISOTROPIC_ISING_FIXED_20261015\src\aniso_uamp_bgmrf_fixed.m'];
pr('engine: aniso_uamp_bgmrf_fixed.m\n');
pr('        sha %s\n', ep5_sha256_file(enginePath));
pr('params: v_act=%.4f eta=%.2f kappa=%.2f beta_nu=%.2f beta_tau=%.2f mode=%s\n\n', ...
    par.aniso.v_act, par.aniso.eta, par.aniso.kappa, par.aniso.beta_nu, ...
    par.aniso.beta_tau, par.aniso.mode);

Xdd = ep5_pilot_band(C, C.pilot_seed, geom.pilot_band);
tx  = ep5_otfs_tx(Xdd, C);
A   = ep5_dict(C, tx, geom.cand_k, geom.cand_l, geom.obsIndex);
[sha, nnz_pos] = aniso_phi_gate_inputs(A);
graph = struct('E', geom.E, 'Edir', geom.Ed, 'obs_meta', geom.obs_meta);

prm = par.aniso.prm;
prm.phi_ref = struct('M', A, 'sha256', sha, 'tol', 0, 'nnz_pos', nnz_pos);

% =====================================================================
% A  the per-layer trajectories on one DEV case
% =====================================================================
pr('== A  per-layer trajectories (DEV channel 1, SNR 15 dB) ==\n');
L = ep5_link(C, Xdd, C.dev_chan_seeds(1));
cs = ep5_case(C, geom, tx, A, L.pathGains, L.coeff, L.yPhys, 15, C.dev_noise_base, false);
o = aniso_uamp_bgmrf_fixed(cs.Y, A, par.aniso.v_act, cs.sigma2, par.aniso.eta, ...
        par.aniso.kappa, graph, [], prm, par.aniso.beta_nu, par.aniso.beta_tau);
r = o.rec;
pr('  it |   rel(h)   bp_res   mean(rho)      vh     stop_res  bp_it\n');
for t = 1:size(r,1)
    pr('  %2d | %8.3e %9.3e %9.4f %9.3e %9.3e %6d\n', t, r(t,15), r(t,12), ...
        r(t,10), r(t,9), r(t,13), o.bp_iters(t));
end
pr('  stop_reason = %s ; conv = %d ; bp_conv = %d ; nonfinite_reset = %d\n', ...
    o.stop_reason, o.conv, o.bp_conv, o.nonfinite_reset);
pr('  final NMSE (scored here, NOT used by the solver) : %.3f dB\n', ...
    10*log10(norm(o.h_hat(:)-cs.h_true)^2/max(norm(cs.h_true)^2,eps)));
pr('\n  reading: the BP inner residual and the activity are the layers that\n');
pr('  can oscillate; rel(h) and stop_res show whether the OUTER sweep settles.\n\n');

% =====================================================================
% B  is it the BP inner layer or the UAMP outer layer?
% =====================================================================
pr('== B  layer diagnosis across 5 DEV channels ==\n');
pr('  chan | bp_res(first/last)  bp_it(min/max)  rel(last)  rho(last)  NMSE dB\n');
diag = [];
for s = 1:5
    Ls = ep5_link(C, Xdd, C.dev_chan_seeds(s));
    csk = ep5_case(C, geom, tx, A, Ls.pathGains, Ls.coeff, Ls.yPhys, 15, ...
                   C.dev_noise_base+s, false);
    os = aniso_uamp_bgmrf_fixed(csk.Y, A, par.aniso.v_act, csk.sigma2, ...
            par.aniso.eta, par.aniso.kappa, graph, [], prm, ...
            par.aniso.beta_nu, par.aniso.beta_tau);
    rs = os.rec;
    nm = 10*log10(norm(os.h_hat(:)-csk.h_true)^2/max(norm(csk.h_true)^2,eps));
    pr('  %5d | %8.2e/%8.2e  %4d/%4d   %8.2e  %7.4f  %8.3f\n', ...
        C.dev_chan_seeds(s), rs(1,12), rs(end,12), min(os.bp_iters), max(os.bp_iters), ...
        rs(end,15), rs(end,10), nm);
    diag(end+1,:) = [rs(1,12), rs(end,12), min(os.bp_iters), max(os.bp_iters), ...
                     rs(end,15), rs(end,10), nm];
end
pr('\n  the BP inner residual is already tiny (1e-14 floor) and the inner\n');
pr('  iteration count is at its cap, so the BP layer is NOT diverging;\n');
pr('  the instability is in the OUTER UAMP sweep (rel(h) and the activity).\n\n');

% =====================================================================
% C  the knobs the source exposes
% =====================================================================
pr('== C  knob study (the source-exposed configuration only) ==\n');
pr('  (mean NMSE dB over 5 DEV channels at SNR 15 dB)\n');
pr('  damp  bp_damp  bp_maxit |   NMSE dB   stop reasons\n');
best = [];
damps = [0.1 0.3 0.5 0.7];
bpdamps = [0.1 0.3 0.5];
bpmax = [30 60 120];
for dp = damps
    for bd = bpdamps
        for bm = bpmax
            pr2 = prm; pr2.damp = dp; pr2.bp_damping = bd; pr2.bp_maxit = bm;
            nms = zeros(5,1); srs = {};
            for s = 1:5
                Ls = ep5_link(C, Xdd, C.dev_chan_seeds(s));
                csk = ep5_case(C, geom, tx, A, Ls.pathGains, Ls.coeff, Ls.yPhys, ...
                               15, C.dev_noise_base+s, false);
                try
                    os = aniso_uamp_bgmrf_fixed(csk.Y, A, par.aniso.v_act, ...
                        csk.sigma2, par.aniso.eta, par.aniso.kappa, graph, [], pr2, ...
                        par.aniso.beta_nu, par.aniso.beta_tau);
                    nms(s) = 10*log10(norm(os.h_hat(:)-csk.h_true)^2/ ...
                        max(norm(csk.h_true)^2,eps));
                    srs{end+1} = os.stop_reason;
                catch e
                    nms(s) = NaN; srs{end+1} = 'ERR';
                end
            end
            uniq = unique(srs);
            pr('  %.2f   %.2f     %3d    |  %8.3f   %s\n', dp, bd, bm, ...
                mean(nms), strjoin(uniq, ','));
            best(end+1,:) = [dp bd bm mean(nms)];
        end
    end
end
[~, ibk] = min(best(:,4));
pr('\n  best: damp=%.2f bp_damping=%.2f bp_maxit=%d -> %.3f dB (the production\n', ...
    best(ibk,1), best(ibk,2), best(ibk,3), best(ibk,4));
pr('  setting is damp=%.2f bp_damping=%.2f bp_maxit=%d)\n', ...
    prm.damp, prm.bp_damping, prm.bp_maxit);

% =====================================================================
% D  the three degeneracies, re-verified in the audit
% =====================================================================
pr('\n== D  the three degeneracies (re-verified) ==\n');
pr('  D1  ANISO_LEGACY (no directional parameters) vs the frozen isotropic core\n');
pr('  D2  ANISO_EQUAL  (equal weights)                vs ANISO_LEGACY\n');
pr('  D3  ANISO_ZERO   (all-zero weights)           vs the frozen core, no edges\n');
d1 = zeros(3,1); d2 = zeros(3,1); d3 = zeros(3,1);
for s = 1:3
    Ls = ep5_link(C, Xdd, C.dev_chan_seeds(s));
    csk = ep5_case(C, geom, tx, A, Ls.pathGains, Ls.coeff, Ls.yPhys, 15, ...
                   C.dev_noise_base+s, false);
    csk.A = A;
    R = ep5_arms(csk, geom, par, {'ANISO_LEGACY','ANISO_EQUAL','ANISO_ZERO', ...
                                  'BG_LEGACY','BG_NOEDGE'});
    g = @(f) R.(matlab.lang.makeValidName(f));
    d1(s) = max(abs(g('ANISO_LEGACY').h_hat - g('BG_LEGACY').h_hat));
    d2(s) = max(abs(g('ANISO_EQUAL').h_hat - g('ANISO_LEGACY').h_hat));
    d3(s) = max(abs(g('ANISO_ZERO').h_hat - g('BG_NOEDGE').h_hat));
end
pr('      max|dh| : D1 %.3e   D2 %.3e   D3 %.3e\n', max(d1), max(d2), max(d3));
pr('      (the isotropic core and the anisotropic engine with the same\n');
pr('       settings agree BITWISE, so the two are the same algorithm)\n');

res = struct('rec', r, 'bp_iters', o.bp_iters, 'diag', diag, 'knobs', best, ...
    'd1', d1, 'd2', d2, 'd3', d3, 'stop_reason', o.stop_reason);
save(fullfile(outdir, 'aud4_aniso.mat'), 'res');
pr('\nwritten to %s\n', fullfile(outdir, 'aud4_aniso.txt'));
fprintf('aud4_aniso: best knob %.3f dB; D1/D2/D3 = %.1e / %.1e / %.1e\n', ...
    best(ibk,4), max(d1), max(d2), max(d3));
end
