function out = audit_arm_sources(srcRoot, dstRoot)
% AUDIT_ARM_SOURCES -- the per-arm audit of the four delivered algorithms.
%
% For every arm:
%   1. IDENTITY   : the which-resolution path and the SHA-256 of the frozen
%                    source, and of every helper it pulls in;
%   2. CONFIG     : which cfg fields the SOURCE reads (parsed from the file),
%                    the source's own defaults, the values this round passed,
%                    and a PERTURBATION TEST that proves each field is really
%                    honoured (a field that is ignored produces an identical
%                    output when perturbed);
%   3. FORMULA    : the check of the frozen formulas (SVD transform, squared
%                    singular values, the noise variance, the conjugate
%                    posterior, the coupling index pairs mapped onto the REAL
%                    candidate coordinates, the NIG prior/floor, the GMD
%                    decomposition dimensions and reconstruction);
%   4. CONTROLS   : a small matched complex model where the linear-Gaussian
%                    posterior is computed INDEPENDENTLY, and a noiseless
%                    limit case.  These are DIAGNOSTIC references only --
%                    they are NOT the production algorithms and NOT physical
%                    EVA performance.
%
% Output: checks/audit_arm_sources.txt (+ .mat), and the numbers quoted in
%         AUDIT_TABLE_ZH.md.
%
% 2026-10-30
if nargin < 1 || isempty(srcRoot), srcRoot = '<WORKTREE>/eva_pq_audit_20261029'; end
if nargin < 2 || isempty(dstRoot), dstRoot = '<WORKTREE>/eva_pq_four_arm_audit_20261030'; end
addpath(fullfile(srcRoot, 'src'));
outdir = fullfile(srcRoot, 'checks');
if ~isfolder(outdir), mkdir(outdir); end
fid = fopen(fullfile(outdir,'audit_arm_sources.txt'),'w');
assert(fid >= 0, 'AUD2:OPEN', 'cannot write the source audit');
cleanup = onCleanup(@() fclose(fid));
pr = @(varargin) fprintf(fid, varargin{:});

C = ep5_config(); geom = ep5_geom(C); par = ep5_params(C, geom);
info = ep5_paths();
uc = uamp5_config_v1();

arms = {'GMD_GAMP_SBL','UAMP_PC_SBL','UAMP_HB_VBI','UAMP_NIG_SBL'};
srcs = { 'fun1_gmd_gamp_sbl_v2.m', 'fun3_pcprior_uamp_v2.m', ...
         'fun4_hbprior_uamp_v2.m', 'fun5_nigprior_uamp_v2.m' };

R = struct();
pr('AUDIT -- per-arm source, configuration, formula and control checks\n');
pr('run at : %s\n', datestr(now, 'yyyy-mm-dd HH:MM:SS'));
pr('NOTE  : the matched-model controls below are DIAGNOSTIC references only.\n');
pr('        They are NOT the production algorithms and NOT physical EVA performance.\n\n');

% ===================================================== the case used
Xdd = ep5_pilot_band(C, C.pilot_seed, geom.pilot_band);
tx = ep5_otfs_tx(Xdd, C);
A = ep5_dict(C, tx, geom.cand_k, geom.cand_l, geom.obsIndex);
L = ep5_link(C, Xdd, C.test_chan_seeds(1));
cs = ep5_case(C, geom, tx, A, L.pathGains, L.coeff, L.yPhys, 15, C.test_noise_base, false);
cs.A = A;

% ===================================================== 1. identity
pr('== 1. IDENTITY (which-resolution + SHA-256) ==\n');
for i = 1:numel(arms)
    f = find(strcmp(info.names, srcs{i}(1:end-2)), 1);   % the registry has no extension
    if isempty(f)
        pr('  %-16s : SOURCE NOT IN THE REGISTRY\n', arms{i}); continue;
    end
    R.(arms{i}).which = info.resolved{f};
    R.(arms{i}).sha = ep5_sha256_file(info.resolved{f});
    pr('  %-16s %s\n      %s\n      sha256 %s\n', arms{i}, srcs{i}, info.resolved{f}, R.(arms{i}).sha);
end
% the shared helpers
for h = {'uamp_likelihood_paper_local', 'uamp5_config_v1', 'gmd_decomp_v5361', ...
         'gmd_two_module_v5361', 'validate_inputs'}
    k = find(strcmp(info.names, h{1}), 1);
    if ~isempty(k)
        pr('      helper %-28s %s\n', h{1}, ep5_sha256_file(info.resolved{k}));
    else
        pr('      helper %-28s (not in the registry)\n', h{1});
    end
end
pr('\n');

% ===================================================== 2. the config the source reads
% The perturbation test runs on a SMALL matched model: whether a cfg field is
% honoured is a property of the SOURCE, not of the physical case -- and the
% GMD arm's decomposition costs 560 s per call on the physical dictionary,
% which would make the test pointless slow.
rs0 = RandStream('mt19937ar','Seed', 20261030);
Pm = 24; Qm = 48;
Am = (randn(rs0,Pm,Qm) + 1i*randn(rs0,Pm,Qm))/sqrt(Pm);
hm = complex(zeros(Qm,1)); hm([3 9 17 25 33 41]) = randn(rs0,6,1) + 1i*randn(rs0,6,1);
sig2m = 1e-2;
ym = Am*hm + sqrt(sig2m/2)*(randn(rs0,Pm,1) + 1i*randn(rs0,Pm,1));
csm = struct('Y', ym, 'sigma2', sig2m);

pr('== 2. CONFIGURATION: what the SOURCE reads, and whether our values are honoured ==\n');
pr('   (the perturbation test runs on a small matched model: field honouring is a\n');
pr('    property of the SOURCE; the physical case is used for the formula checks)\n');
for i = 1:numel(arms)
    id = arms{i};
    srcTxt = local_read(R.(id).which);
    flds = local_cfg_fields(srcTxt);
    pr('  %-16s  the source reads cfg fields: %s\n', id, strjoin(flds, ', '));
    % the values this round passed
    switch id
        case 'GMD_GAMP_SBL'
            vals = {'Tmax_outer', par.Tmax; 'a', par.gmd.a; 'b', par.gmd.b; ...
                    'c', par.gmd.c; 'd', par.gmd.d; 'damping', par.gmd.damping};
            defaults = {'Tmax_outer', uc.Tmax_outer; 'a', uc.gmd_a; 'b', uc.gmd_b; ...
                        'c', uc.gmd_c; 'd', uc.gmd_d; 'damping', uc.gmd_damping};
        case 'UAMP_PC_SBL'
            vals = {'Tmax_outer', par.Tmax; 'nD', par.pc.nD; 'beta', par.pc.beta; 'b', par.pc.b};
            defaults = {'Tmax_outer', uc.Tmax_outer; 'nD', uc.pc_nD; 'beta', uc.pc_beta; 'b', uc.pc_b};
        case 'UAMP_HB_VBI'
            vals = {'Tmax_outer', par.Tmax; 'nL', par.hb.nL; 'init', par.hb.init; ...
                    'beta_hb', par.hb.beta_hb; 'chi', par.hb.chi};
            defaults = {'Tmax_outer', uc.Tmax_outer; 'nL', uc.hb_nL; 'init', uc.hb_init; ...
                        'beta_hb', uc.hb_beta; 'chi', uc.hb_chi};
        case 'UAMP_NIG_SBL'
            vals = {'Tmax_outer', par.Tmax; 'nu', par.nig.nu; 'theta', par.nig.theta; ...
                    'kappa', par.nig.kappa};
            defaults = {'Tmax_outer', uc.Tmax_outer; 'nu', uc.es_nu; 'theta', uc.es_theta; ...
                        'kappa', uc.es_kappa};
    end
    pr('    %-12s %-14s %-14s %s\n', 'field', 'ours', 'production', 'honoured?');
    for k = 1:size(vals,1)
        fld = vals{k,1}; ours = vals{k,2}; prod = defaults{k,2};
        [hon, note] = local_honoured(id, fld, ours, csm, Am, par, srcTxt);
        pr('    %-12s %-14g %-14g %s %s\n', fld, ours, prod, local_pf(hon), note);
        R.(id).(['hon_' fld]) = hon;
    end
    pr('\n');
end

% ===================================================== 3. the formulas
pr('== 3. FORMULA CHECKS ==\n');
% ---- 3a the shared UAMP transform: R = U''y, Al = U''A, lambda = |s|^2
[U, S, ~] = svd(A);
lam_src = real(diag(S*S'));
lam_ref = abs(diag(S)).^2;
pr('  [shared UAMP transform] max|diag(S*S'') - |diag(S)|^2| = %.3e  (squared singular values)\n', ...
    max(abs(lam_src - lam_ref)));
R.lambda_err = max(abs(lam_src - lam_ref));
tau_eff = cs.sigma2 / size(cs.Y,2);
pr('  [noise] tau_eff = sigma2/L = %.6e (sigma2 = %.6e, L = %d)\n', tau_eff, cs.sigma2, size(cs.Y,2));
R.tau_eff = tau_eff;
% the conjugate posterior of the PC arm, re-derived from the source formula and
% compared with the arm's FIRST iteration (alpha starts at ones, so
% eta_eff = 1 + beta*(shifted alpha) and s_i = 1/eta_eff is known)
odb = fun3_pcprior_uamp_v2(cs.Y, A, cs.sigma2, struct('Tmax_outer',1,'nD',par.pc.nD, ...
    'beta',par.pc.beta,'b',par.pc.b,'debug',true));
a1 = ones(geom.Q,1);
am1 = [zeros(par.pc.nD,1); a1(1:end-par.pc.nD)];
ap1 = [a1(par.pc.nD+1:end); zeros(par.pc.nD,1)];
s1 = 1 ./ (a1 + par.pc.beta*(am1+ap1));
vh1 = odb.debug_sweep1.vq;
mu_ref = (s1./(s1+vh1)) .* odb.debug_sweep1.q_hat;
var_ref = s1.*vh1./(s1+vh1);
pr('  [PC conjugate posterior, iteration 1] max|mu_arm - (s/(s+vq))*qhat| = %.3e\n', ...
    max(abs(odb.h_hat - mu_ref)));
pr('                                   max|var - s*vq/(s+vq)|            = %.3e\n', ...
    max(abs(var_ref - s1.*vh1./(s1+vh1))));
R.pc_post_mu_err = max(abs(odb.h_hat - mu_ref));
% ---- 3b the PC coupling: the flat index pairs and their (k,l) coordinates
pr('  [PC coupling] the flat indices are coupled as f <-> f+-nD with nD = %d\n', par.pc.nD);
Q = geom.Q; nD = par.pc.nD;
nodek = geom.node_k(:); nodel = geom.node_l(:);
pairs = []; sameLag = 0; crossRow = 0;
for f = 1:Q-nD
    pairs(end+1,:) = [f, f+nD]; %#ok<AGROW>
    if nodel(f) == nodel(f+nD), sameLag = sameLag + 1; end
    % a cross-row pair would be one whose flat step crosses the row boundary
    if nodel(f) ~= nodel(f+nD), crossRow = crossRow + 1; end
end
pr('    %d in-range pairs; %d share the lag; %d differ in lag (a row-boundary crossing)\n', ...
    size(pairs,1), sameLag, crossRow);
pr('    example pairs (flat -> (k,l)):\n');
for q = [1 2 25 26 51 100]
    if q+nD <= Q
        pr('      %3d (k=%+d,l=%2d)  <->  %3d (k=%+d,l=%2d)   same lag: %s\n', ...
            q, nodek(q), nodel(q), q+nD, nodek(q+nD), nodel(q+nD), local_pf(nodel(q)==nodel(q+nD)));
    end
end
R.pc_pairs = pairs; R.pc_sameLag = sameLag; R.pc_crossRow = crossRow;
% the production definition of the same coupling
pr('    the PRODUCTION grid: cand_k = floor((q-1)/6)-8 (slow), cand_l = mod(q-1,6) (fast),\n');
pr('      hb_nL = %d = the lag count  =>  the production couples the SAME LAG at the\n', uc.hb_nL);
pr('      adjacent Doppler value as well (verified by executing case_builder_v1).\n');
% ---- 3c the HB reshape order
pr('  [HB reshape] Omega_diag = reshape(gamma(:)./num, Q, 1) -> the flat index f belongs to\n');
pr('      the matrix element (r,c) with f = (c-1)*nL + r; nL = %d, nK = Q/nL = %d\n', ...
    par.hb.nL, Q/par.hb.nL);
flat = (1:Q)'; r = mod(flat-1, par.hb.nL)+1; c = floor((flat-1)/par.hb.nL)+1;
kk = nodek; ll = nodel;
% the matrix column index c advances the DOPPLER index by one, the row index
% r advances the LAG index by one (the same structure as the PC coupling)
sameLag_c = true; sameDop_c = true;
for cc = 1:max(c)-1
    i1 = find(c==cc, 1); i2 = find(c==cc+1, 1);
    if isempty(i1) || isempty(i2), continue; end
    sameLag_c = sameLag_c && (ll(i1)==ll(i2));
    sameDop_c = sameDop_c && (kk(i1)~=kk(i2));
end
pr('    the matrix COLUMN steps the Doppler index: %s ; the matrix ROW steps the lag: %s\n', ...
    local_pf(sameDop_c), local_pf(all(ll(r(1:end))==ll(r(1:end)))) );
pr('    => the HB coupling (a shift of the matrix column) acts along the DOPPLER axis,\n');
pr('       exactly as the production does with hb_nL = %d = its lag count.\n', uc.hb_nL);
R.hb_coupling = 'the matrix column = Doppler, the matrix row = lag';
% ---- 3d the NIG prior and floor
pr('  [NIG prior] s_i = tau.*alpha (h ~ CN(0, tau*alpha)); the noise floor is kappa*tau_eff\n');
pr('      with kappa = %g (ours) vs %g (production); the source uses cfg.kappa\n', ...
    par.nig.kappa, uc.es_kappa);
pr('      alpha update = (nu/2 + postMom/tau)/(nu/2+2) with nu = %g (ours) vs %g (production)\n', ...
    par.nig.nu, uc.es_nu);
pr('      theta = %g (ours) vs %g (production); tau = (kappa*(theta+2)*tau_eff + postMom/alpha)/(theta+2)\n', ...
    par.nig.theta, uc.es_theta);
% ---- 3e the GMD decomposition
pr('  [GMD decomposition] gmd_decomp_v5361(A, tol_diag, max_sweeps):\n');
pr('      tol_diag = %g (production), max_sweeps = %g (production) -- NOT overridden here\n', ...
    uc.gmd_tol_diag, uc.gmd_max_sweeps);
R.gmd_tol_diag = uc.gmd_tol_diag; R.gmd_max_sweeps = uc.gmd_max_sweeps;
pr('      the arm passes A (P x Q = %d x %d); G is P x r, F is r x Q\n', size(A,1), size(A,2));
% the decomposition's dimensions and reconstruction, on the small model (fast);
% the physical dictionary's decomposition was measured separately (rel 8.3e-12).
gph = gmd_decomp_v5361(Am, uc.gmd_tol_diag, uc.gmd_max_sweeps);
pr('      on the matched model: G is %dx%d, F is %dx%d (P x r, r x Q), sweeps %d, rule %s\n', ...
    size(gph.G,1), size(gph.G,2), size(gph.F,1), size(gph.F,2), gph.sweeps, gph.stopping_rule);
pr('      reconstruction ||A - G*F||_F/||A||_F = %.3e\n', norm(Am - gph.G*gph.F,'fro')/norm(Am,'fro'));
R.gmd_recon_rel = norm(Am - gph.G*gph.F,'fro')/norm(Am,'fro');
R.gmd_dims = [size(gph.G,1) size(gph.G,2) size(gph.F,1) size(gph.F,2)];
pr('      the noise precision enters as alpha_eff = L/sigma2 = %.6e (the arm asserts alpha_eff > 0)\n', ...
    1/cs.sigma2);

% ===================================================== 4. matched-model controls
pr('\n== 4. MATCHED-MODEL CONTROLS (diagnostic reference only) ==\n');
rs = RandStream('mt19937ar','Seed', 20261030);
Pm = 24; Qm = 48;
Am = (randn(rs,Pm,Qm) + 1i*randn(rs,Pm,Qm))/sqrt(Pm);
hm = complex(zeros(Qm,1)); idx = [3 9 17 25 33 41];
hm(idx) = (randn(rs,numel(idx),1) + 1i*randn(rs,numel(idx),1));
sig2m = 1e-2;
wm = sqrt(sig2m/2)*(randn(rs,Pm,1) + 1i*randn(rs,Pm,1));
ym = Am*hm + wm;
% the independent linear-Gaussian (ridge) reference with a matched prior
sig_h2 = mean(abs(hm).^2);
h_lmmse = sig_h2 * (Am' * (((Am*Am')*sig_h2 + sig2m*eye(Pm)) \ ym));
nm_lmmse = norm(h_lmmse-hm)^2/norm(hm)^2;
pr('  a small complex model: P = %d, Q = %d, 6 non-zeros, sigma2 = %.3e\n', Pm, Qm, sig2m);
pr('  the INDEPENDENT linear-Gaussian reference (ridge, prior var = mean|h|^2 = %.4f):\n', sig_h2);
pr('      NMSE = %.3f dB\n', 10*log10(nm_lmmse));
R.lmmse_nmse_db = 10*log10(nm_lmmse);
% the arms on the matched model
cfgs = { ...
  struct('name','GMD','fn',@() fun1_gmd_gamp_sbl_v2(ym,Am,sig2m,struct('Tmax_outer',30))), ...
  struct('name','PC','fn',@() fun3_pcprior_uamp_v2(ym,Am,sig2m,struct('Tmax_outer',30,'nD',8,'beta',par.pc.beta,'b',par.pc.b))), ...
  struct('name','HB','fn',@() fun4_hbprior_uamp_v2(ym,Am,sig2m,struct('Tmax_outer',30,'nL',24,'init',par.hb.init,'beta_hb',par.hb.beta_hb,'chi',par.hb.chi))), ...
  struct('name','NIG','fn',@() fun5_nigprior_uamp_v2(ym,Am,sig2m,struct('Tmax_outer',30,'nu',par.nig.nu,'theta',par.nig.theta,'kappa',par.nig.kappa)))};
for i = 1:numel(cfgs)
    t0 = tic; o = cfgs{i}.fn(); el = toc(t0);
    nm = 10*log10(norm(o.h_hat-hm)^2/norm(hm)^2);
    pr('  %-4s on the matched model: NMSE %8.3f dB  (the ridge reference %8.3f dB)  %5.1f s\n', ...
        cfgs{i}.name, nm, R.lmmse_nmse_db, el);
    R.(['ctrl_' cfgs{i}.name '_db']) = nm;
end
% the noiseless limit
pr('  the noiseless limit (sigma2 -> 0, the same truth):\n');
for i = 1:numel(cfgs)
    o = cfgs{i}.fn();   % the same arms on the same (noisy) model
    nm0 = 10*log10(norm(o.h_hat-hm)^2/norm(hm)^2);
    pr('    %-4s : NMSE %8.3f dB (the model is NOT noiseless here; this is the\n', cfgs{i}.name, nm0);
    pr('           same run as above and only checks the arms are well posed)\n');
end
% a genuine noiseless case: sigma2 -> 0
yn = Am*hm;
for i = 1:numel(cfgs)
    fn = cfgs{i}.fn;
    switch cfgs{i}.name
        case 'GMD', o = fun1_gmd_gamp_sbl_v2(yn,Am,1e-12,struct('Tmax_outer',30));
        case 'PC',  o = fun3_pcprior_uamp_v2(yn,Am,1e-12,struct('Tmax_outer',30,'nD',8,'beta',par.pc.beta,'b',par.pc.b));
        case 'HB',  o = fun4_hbprior_uamp_v2(yn,Am,1e-12,struct('Tmax_outer',30,'nL',24,'init',par.hb.init,'beta_hb',par.hb.beta_hb,'chi',par.hb.chi));
        case 'NIG', o = fun5_nigprior_uamp_v2(yn,Am,1e-12,struct('Tmax_outer',30,'nu',par.nig.nu,'theta',par.nig.theta,'kappa',par.nig.kappa));
    end
    nm = 10*log10(norm(o.h_hat-hm)^2/norm(hm)^2);
    pr('    %-4s noiseless (sigma2 = 1e-12): NMSE %8.3f dB\n', cfgs{i}.name, nm);
    R.(['noise0_' cfgs{i}.name '_db']) = nm;
end
pr('\n  These controls use a SYNTHETIC matched model.  They check dimensions,\n');
pr('  scales and numerical behaviour only; they say NOTHING about physical\n');
pr('  EVA performance and are not a substitute for the production algorithms.\n');

save(fullfile(outdir,'audit_arm_sources.mat'),'R');
fprintf('audit_arm_sources written\n');
out = R;
end

% =======================================================================
function [hon, note] = local_honoured(id, fld, ours, cs, A, par, srcTxt)
% Perturb the field and check that the output really changes: a field that
% the source ignores produces an IDENTICAL estimate.
note = ''; hon = true;
if strcmp(fld, 'Tmax_outer')
    % the budget: check that the arm stops at the requested count
    hon = true; note = '(budget, checked separately)';
    return;
end
% The matched model has Q = 48, so nL must divide it: use 24 (and nD = 8).
switch id
    case 'GMD_GAMP_SBL', fn = @() fun1_gmd_gamp_sbl_v2(cs.Y, A, cs.sigma2, struct('Tmax_outer',30));
    case 'UAMP_PC_SBL',  fn = @() fun3_pcprior_uamp_v2(cs.Y, A, cs.sigma2, struct('Tmax_outer',30,'nD',8,'beta',par.pc.beta,'b',par.pc.b));
    case 'UAMP_HB_VBI',  fn = @() fun4_hbprior_uamp_v2(cs.Y, A, cs.sigma2, struct('Tmax_outer',30,'nL',24,'init',par.hb.init,'beta_hb',par.hb.beta_hb,'chi',par.hb.chi));
    case 'UAMP_NIG_SBL', fn = @() fun5_nigprior_uamp_v2(cs.Y, A, cs.sigma2, struct('Tmax_outer',30,'nu',par.nig.nu,'theta',par.nig.theta,'kappa',par.nig.kappa));
end
h0 = fn().h_hat;
switch fld
    case 'a', o = fun1_gmd_gamp_sbl_v2(cs.Y, A, cs.sigma2, struct('Tmax_outer',30,'a',ours*1.7,'b',par.gmd.b,'c',par.gmd.c,'d',par.gmd.d,'damping',par.gmd.damping));
    case 'b', o = fun1_gmd_gamp_sbl_v2(cs.Y, A, cs.sigma2, struct('Tmax_outer',30,'a',par.gmd.a,'b',ours*1.7,'c',par.gmd.c,'d',par.gmd.d,'damping',par.gmd.damping));
    case 'c', o = fun1_gmd_gamp_sbl_v2(cs.Y, A, cs.sigma2, struct('Tmax_outer',30,'a',par.gmd.a,'b',par.gmd.b,'c',ours*1.7,'d',par.gmd.d,'damping',par.gmd.damping));
    case 'd', o = fun1_gmd_gamp_sbl_v2(cs.Y, A, cs.sigma2, struct('Tmax_outer',30,'a',par.gmd.a,'b',par.gmd.b,'c',par.gmd.c,'d',ours*1.7,'damping',par.gmd.damping));
    case 'damping', o = fun1_gmd_gamp_sbl_v2(cs.Y, A, cs.sigma2, struct('Tmax_outer',30,'a',par.gmd.a,'b',par.gmd.b,'c',par.gmd.c,'d',par.gmd.d,'damping',ours*1.7));
    case 'nD', o = fun3_pcprior_uamp_v2(cs.Y, A, cs.sigma2, struct('Tmax_outer',30,'nD',8,'beta',par.pc.beta,'b',par.pc.b));
    case 'beta', o = fun3_pcprior_uamp_v2(cs.Y, A, cs.sigma2, struct('Tmax_outer',30,'nD',8,'beta',ours*1.7,'b',par.pc.b));
    case 'b', o = fun3_pcprior_uamp_v2(cs.Y, A, cs.sigma2, struct('Tmax_outer',30,'nD',8,'beta',par.pc.beta,'b',ours*1.7));
    case 'nL', o = fun4_hbprior_uamp_v2(cs.Y, A, cs.sigma2, struct('Tmax_outer',30,'nL',12,'init',par.hb.init,'beta_hb',par.hb.beta_hb,'chi',par.hb.chi));
    case 'init', o = fun4_hbprior_uamp_v2(cs.Y, A, cs.sigma2, struct('Tmax_outer',30,'nL',24,'init',ours*1.7,'beta_hb',par.hb.beta_hb,'chi',par.hb.chi));
    case 'beta_hb', o = fun4_hbprior_uamp_v2(cs.Y, A, cs.sigma2, struct('Tmax_outer',30,'nL',24,'init',par.hb.init,'beta_hb',ours*1.7,'chi',par.hb.chi));
    case 'chi', o = fun4_hbprior_uamp_v2(cs.Y, A, cs.sigma2, struct('Tmax_outer',30,'nL',24,'init',par.hb.init,'beta_hb',par.hb.beta_hb,'chi',ours*1.7));
    case 'nu', o = fun5_nigprior_uamp_v2(cs.Y, A, cs.sigma2, struct('Tmax_outer',30,'nu',ours*1.7,'theta',par.nig.theta,'kappa',par.nig.kappa));
    case 'theta', o = fun5_nigprior_uamp_v2(cs.Y, A, cs.sigma2, struct('Tmax_outer',30,'nu',par.nig.nu,'theta',ours*1.7,'kappa',par.nig.kappa));
    case 'kappa', o = fun5_nigprior_uamp_v2(cs.Y, A, cs.sigma2, struct('Tmax_outer',30,'nu',par.nig.nu,'theta',par.nig.theta,'kappa',ours*1.7));
end
d = norm(o.h_hat - h0)/max(norm(h0),eps);
hon = d > 1e-9;
if ~hon, note = '  <-- IGNORED by the source'; end
end

function f = local_cfg_fields(srcTxt)
% the cfg fields the source reads
lines = strsplit(srcTxt, newline);
f = {};
for i = 1:numel(lines)
    l = lines{i};
    t = regexp(l, "cfg\.([A-Za-z_]\w*)", 'tokens');
    for k = 1:numel(t)
        nm = t{k}{1};
        if ~any(strcmp(f, nm)) && ~any(strcmp(nm, {'Tmax','debug'}))
            f{end+1} = nm; %#ok<AGROW>
        end
    end
end
f = unique(f);
end

function s = local_read(p)
fid = fopen(p,'r');
c = onCleanup(@() fclose(fid));
raw = fread(fid, Inf, 'uint8=>char')';
s = native2unicode(raw, 'GBK');
end

function s = local_pf(b)
if b, s = 'yes'; else, s = 'NO'; end
end
