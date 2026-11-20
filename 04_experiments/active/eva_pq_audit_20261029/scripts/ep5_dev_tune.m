function out = ep5_dev_tune()
% EP5_DEV_TUNE -- choose the anisotropic arm's parameters on the DEV block,
% then freeze them BEFORE the formal test.
%
% Only the anisotropic arm has free parameters (the other four arms use the
% frozen production configuration).  The grid covers
%     eta            in {0.2, 0.4, 0.6}                (the Ising unary field)
%     v_act          in {0.012, 0.0236921, 0.04}      (the activity prior)
%     (beta_nu,beta_tau) in 5 directional-coupling settings
% plus two references:
%     ISO   : beta_nu = beta_tau = kappa   (equal directional weights)
%     ZERO  : mode A_zero, no coupling at all
%
% The selection criterion is the MAIN-CURVE one: the mean of the LINEAR NMSE
% over the DEV channels and DEV SNR points, then 10log10.  The winner is
% written to params/ep5_params_frozen.mat (with its SHA-256 registered by
% scripts/ep5_register_geometry.m).
%
% 2026-10-29
here = fileparts(mfilename('fullpath'));
root = fileparts(here);
addpath(fullfile(root, 'src'));

devdir = fullfile(root, 'DEV');
if ~isfolder(devdir), mkdir(devdir); end
paramdir = fullfile(root, 'params');
if ~isfolder(paramdir), mkdir(paramdir); end

C    = ep5_config();
geom = ep5_geom(C);
par0 = ep5_params(C, geom);

nChan = 20;
chanSeeds = C.dev_chan_seeds(1:nChan);
snrs = [10 15 20 25 30];
kappa = par0.aniso.kappa;

% ------------------------------------------------------------- the grid
etas = [0.2 0.4 0.6];
vacts = [0.012 0.0236921 0.04];
betas = [0.30 0.05; 0.30 0.30; 0.15 0.15; 0.45 0.05; 0.05 0.05];
cfg = struct('eta', {}, 'v_act', {}, 'beta_nu', {}, 'beta_tau', {}, 'mode', {}, 'tag', {});
for a = 1:numel(etas)
    for b = 1:numel(vacts)
        for c = 1:size(betas,1)
            cfg(end+1) = struct('eta', etas(a), 'v_act', vacts(b), ...
                'beta_nu', betas(c,1), 'beta_tau', betas(c,2), 'mode', 'C_explicit', ...
                'tag', sprintf('e%.2f_v%.4f_b%.2f-%.2f', etas(a), vacts(b), betas(c,1), betas(c,2)));
        end
    end
end
% references
cfg(end+1) = struct('eta', 0.4, 'v_act', 0.0236921, 'beta_nu', kappa, 'beta_tau', kappa, ...
    'mode', 'B_equal', 'tag', 'REF_ISO_equal_weights');
cfg(end+1) = struct('eta', 0.4, 'v_act', 0.0236921, 'beta_nu', 0, 'beta_tau', 0, ...
    'mode', 'A_zero', 'tag', 'REF_ZERO_no_coupling');
nCfg = numel(cfg);
fprintf('EP5 DEV tuning: %d configs x %d channels x %d SNR points\n', ...
    nCfg, nChan, numel(snrs));

% --------------------------------------------------------- the cases
Xdd = ep5_pilot_band(C, C.pilot_seed, geom.pilot_band);
tx  = ep5_otfs_tx(Xdd, C);
A   = ep5_dict(C, tx, geom.cand_k, geom.cand_l, geom.obsIndex);

nCase = nChan*numel(snrs);
lin = NaN(nCase, nCfg);
ci  = zeros(nCase,1); si_ = zeros(nCase,1);
k = 0;
for a = 1:nChan
    for b = 1:numel(snrs)
        k = k + 1; ci(k) = a; si_(k) = b;
    end
end

rawf = fullfile(devdir, 'dev_tuning_raw.mat');
reuse = false;
try
    reuse = evalin('base', 'ep5_dev_tune_reuse');
catch
    reuse = false;
end
if reuse && isfile(rawf)
    S = load(rawf);
    lin = S.lin; cfg = S.cfg; chanSeeds = S.chanSeeds; snrs = S.snrs;
    ci = S.ci; si_ = S.si_;
    fprintf('DEV grid reused from %s\n', rawf);
else
t0 = tic();
parfor kk = 1:nCase
    ep5_paths();
    a = ci(kk); b = si_(kk);
    L = ep5_link(C, Xdd, chanSeeds(a));
    nseed = C.dev_noise_base + (a-1)*7 + (b-1);
    cs = ep5_case(C, geom, tx, A, L.pathGains, L.coeff, L.yPhys, snrs(b), nseed, false);
    cs.A = A;
    [sha, nnz_pos] = aniso_phi_gate_inputs(A);
    graph = struct('E', geom.E, 'Edir', geom.Ed, 'obs_meta', geom.obs_meta);
    row = zeros(1, nCfg);
    for c = 1:nCfg
        prm = par0.aniso.prm;
        prm.aniso_mode = cfg(c).mode;
        prm.phi_ref = struct('M', A, 'sha256', sha, 'tol', 0, 'nnz_pos', nnz_pos);
        kp = cfg(c);
        if strcmp(kp.mode, 'A_zero')
            o = aniso_uamp_bgmrf_fixed(cs.Y, A, kp.v_act, cs.sigma2, kp.eta, 0, ...
                                       graph, [], prm);
        else
            o = aniso_uamp_bgmrf_fixed(cs.Y, A, kp.v_act, cs.sigma2, kp.eta, kappa, ...
                                       graph, [], prm, kp.beta_nu, kp.beta_tau);
        end
        row(c) = norm(o.h_hat(:) - cs.h_true)^2/max(norm(cs.h_true)^2, eps);
    end
    lin(kk,:) = row;
end
fprintf('DEV grid finished in %.1f s\n', toc(t0));
save(rawf, 'lin', 'cfg', 'chanSeeds', 'snrs', 'ci', 'si_');
end

% --------------------------------------------------------- aggregation
% A configuration that produces a NON-FINITE estimate on any DEV case is
% not usable and is EXCLUDED from the selection (and reported as failed).
% Nothing is silently dropped: the counts are written out.
nBad = sum(~isfinite(lin), 1);
usable = nBad == 0;
mean_lin = nan(1, nCfg);
for c = 1:nCfg
    if usable(c)
        mean_lin(c) = mean(lin(:,c));
    end
end
db = 10*log10(mean_lin);
[bestVal, ib] = min(db);
fprintf('\n=== DEV ranking (mean linear NMSE -> dB) ===\n');
fprintf('  %d of %d configurations are usable (no non-finite estimate)\n', ...
    sum(usable), nCfg);
for c = 1:nCfg
    if ~usable(c)
        fprintf('  %-28s INVALID: %d of %d DEV cases gave a non-finite estimate\n', ...
            cfg(c).tag, nBad(c), nCase);
    end
end
fprintf('\n');
ord = zeros(1, nCfg);
[~, ord] = sort(db);
for ii = 1:nCfg
    c = ord(ii);
    if ~isfinite(db(c)), continue; end
    fprintf('  %-28s eta %.2f  v_act %.4f  beta (%.2f,%.2f) mode %-10s  %8.3f dB\n', ...
        cfg(c).tag, cfg(c).eta, cfg(c).v_act, cfg(c).beta_nu, cfg(c).beta_tau, cfg(c).mode, db(c));
end

% --------------------------------------------------------- selection rule --
% The arm's IDENTITY is the anisotropic MRF variant: the directional
% couplings must differ (beta_nu ~= beta_tau) and the engine must run in
% the explicit-coupling mode.  The parameters are therefore chosen as the
% best of the ANISOTROPIC configurations under the pre-registered criterion.
% The isotropic and zero-coupling references are reported next to it, so the
% reader can see how much of the gain comes from the MRF at all and how much
% from the directionality.
isAniso = false(1,nCfg);
for c = 1:nCfg
    isAniso(c) = strcmp(cfg(c).mode,'C_explicit') && cfg(c).beta_nu ~= cfg(c).beta_tau;
end
cand = find(isAniso & usable);
[~, jj] = min(db(cand));
ib = cand(jj);
[~, ibBest] = min(db);
fprintf('\nSELECTION RULE: best ANISOTROPIC configuration (beta_nu ~= beta_tau)\n');
fprintf('  overall best (any config) : %-28s %8.3f dB\n', cfg(ibBest).tag, db(ibBest));
fprintf('  SELECTED (anisotropic)     : %-28s %8.3f dB\n', cfg(ib).tag, db(ib));
iiso = find(strcmp({cfg.tag}, 'REF_ISO_equal_weights'));
izero = find(strcmp({cfg.tag}, 'REF_ZERO_no_coupling'));
fprintf('  ISO reference  : %.3f dB   (winner - ISO = %+.3f dB)\n', db(iiso), db(ib)-db(iiso));
fprintf('  ZERO reference : %.3f dB   (winner - ZERO = %+.3f dB)\n', db(izero), db(ib)-db(izero));

% per-SNR breakdown of the winner and of the references
perSnr = nan(numel(snrs), nCfg);
for c = 1:nCfg
    for b = 1:numel(snrs)
        sel = si_ == b;
        v = lin(sel,c); v = v(isfinite(v));
        if isempty(v), continue; end
        perSnr(b,c) = 10*log10(mean(v));
    end
end

% save the raw grid before anything else can fail
save(fullfile(devdir, 'dev_tuning_raw.mat'), 'lin', 'cfg', 'chanSeeds', 'snrs', 'ci', 'si_');

% ------------------------------------------------------------- freeze
P = struct();
P.v_act   = cfg(ib).v_act;
P.eta     = cfg(ib).eta;
P.kappa   = kappa;
P.beta_nu = cfg(ib).beta_nu;
P.beta_tau= cfg(ib).beta_tau;
P.mode    = cfg(ib).mode;
P.provenance = struct( ...
    'stage', 'DEV parameter selection before the formal test', ...
    'selected_on', 'DEV channels 261029001..261029020, SNR 10:5:30 dB', ...
    'criterion', 'mean of the linear NMSE over the DEV points, then 10log10', ...
    'selection_rule', ['best ANISOTROPIC configuration (mode C_explicit, ' ...
                       'beta_nu ~= beta_tau); the arm''s identity is the ' ...
                       'anisotropic MRF variant'], ...
    'grid_size', nCfg, ...
    'dev_mean_nmse_db', db(ib), ...
    'dev_best_any_db', db(ibBest), 'dev_best_any_tag', cfg(ibBest).tag, ...
    'dev_iso_db', db(iiso), 'dev_zero_db', db(izero), ...
    'frozen_at', datestr(now, 'yyyy-mm-dd HH:MM:SS'), ...
    'note', ['These values were selected on the DEV block only and were ' ...
             'written before the formal TEST run; the formal curves were ' ...
             'not used for any tuning.']);
params = P;      % ep5_params reads the file under the name "params"
save(fullfile(paramdir, 'ep5_params_frozen.mat'), 'params', 'P');
sha = ep5_sha256_file(fullfile(paramdir, 'ep5_params_frozen.mat'));

fid = fopen(fullfile(paramdir, 'ep5_params_frozen.txt'), 'w');
assert(fid >= 0, 'EP5:DEV_OPEN', 'cannot write the frozen parameter file');
fprintf(fid, 'FROZEN ARM PARAMETERS (selected on DEV, before the formal test)\n');
fprintf(fid, 'frozen at   : %s\n', datestr(now, 'yyyy-mm-dd HH:MM:SS'));
fprintf(fid, 'file        : params/ep5_params_frozen.mat\n');
fprintf(fid, 'sha256      : %s\n', sha);
fprintf(fid, 'selected on : DEV channels %d..%d, SNR %s dB\n', ...
    chanSeeds(1), chanSeeds(end), mat2str(snrs));
fprintf(fid, 'criterion   : mean linear NMSE over the DEV points, then 10log10\n');
fprintf(fid, 'selection   : best ANISOTROPIC configuration (mode C_explicit, beta_nu ~= beta_tau)\n');
fprintf(fid, '              the arm''s identity is the anisotropic MRF variant\n');
fprintf(fid, 'grid        : %d configurations (eta x v_act x directional coupling) + 2 references\n', nCfg);
fprintf(fid, '\n  v_act   = %.10g\n  eta     = %.10g\n  kappa   = %.10g\n', ...
    P.v_act, P.eta, P.kappa);
fprintf(fid, '  beta_nu = %.10g\n  beta_tau= %.10g\n  mode    = %s\n', ...
    P.beta_nu, P.beta_tau, P.mode);
fprintf(fid, '\n  DEV mean NMSE of the selection : %8.3f dB  (%s)\n', db(ib), cfg(ib).tag);
fprintf(fid, '  DEV mean NMSE, overall best   : %8.3f dB  (%s)\n', db(ibBest), cfg(ibBest).tag);
fprintf(fid, '  DEV mean NMSE, ISO reference   : %8.3f dB\n', db(iiso));
fprintf(fid, '  DEV mean NMSE, ZERO reference  : %8.3f dB\n', db(izero));
fprintf(fid, '\n  full DEV ranking:\n');
[~, ord] = sort(db);
for ii = 1:nCfg
    c = ord(ii);
    fprintf(fid, '    %8.3f dB  %-28s eta %.2f v_act %.4f beta (%.2f,%.2f) %s\n', ...
        db(c), cfg(c).tag, cfg(c).eta, cfg(c).v_act, cfg(c).beta_nu, cfg(c).beta_tau, cfg(c).mode);
end
fclose(fid);

% ------------------------------------------------------------- outputs
fid = fopen(fullfile(devdir, 'dev_tuning.csv'), 'w');
assert(fid >= 0, 'EP5:DEV_OPEN', 'cannot write the DEV tuning table');
fprintf(fid, 'tag,eta,v_act,beta_nu,beta_tau,mode,dev_mean_nmse_db,n_nonfinite');
for b = 1:numel(snrs)
    fprintf(fid, ',snr%g_db', snrs(b));
end
fprintf(fid, '\n');
for c = 1:nCfg
    fprintf(fid, '%s,%g,%g,%g,%g,%s,%g,%d', cfg(c).tag, cfg(c).eta, cfg(c).v_act, ...
        cfg(c).beta_nu, cfg(c).beta_tau, cfg(c).mode, db(c), nBad(c));
    for b = 1:numel(snrs)
        fprintf(fid, ',%g', perSnr(b,c));
    end
    fprintf(fid, '\n');
end
fclose(fid);

out = struct('cfg', cfg, 'db', db, 'lin', lin, 'perSnr', perSnr, ...
             'snrs', snrs, 'chanSeeds', chanSeeds, 'best', ib, ...
             'iso', iiso, 'zero', izero, 'sha', sha, 'P', P, ...
             'n_nonfinite', nBad, 'usable', usable);
save(fullfile(devdir, 'dev_tuning.mat'), 'out');
fprintf('\nDEV tuning written to %s and %s\n', devdir, paramdir);
fprintf('  frozen parameter sha256: %s\n', sha);
end
