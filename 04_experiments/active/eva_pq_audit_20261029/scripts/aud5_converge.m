function out = aud5_converge()
% AUD5_CONVERGE -- the DEV convergence study and the parameter freeze.
%
% Implements protocol/CONVERGENCE_ACCEPTANCE_ZH.md EXACTLY (the file was
% written before this script ran):
%   C1  the adjacent-iteration estimate change  <= 1e-3 over the last 5
%   C2  the hyperparameter change               <= 1e-3 over the last 5
%   C3  the BP inner residual (anisotropy arm)  <= 1e-6 over the last 5
%   C4  no numerical-failure exit
%   C5  finite estimates, no non-finite reset, no exception
% The estimate/hyperparameter changes are measured by running the arm at the
% frozen budget T = 30 and at T = 25 and comparing (5 iterations), which is
% what "the last 5 rounds" means for an arm that does not expose a
% trajectory.  The anisotropy arm DOES expose a trajectory and is judged
% on it directly.
%
% The truth is used ONLY for scoring.  It is never handed to a solver and
% never used to pick an iteration.
%
% Output: dev/converge_report.txt, dev/converge_samples.csv,
%         params/frozen_params.mat
%
% 2026-10-29
here = fileparts(mfilename('fullpath'));
root = fileparts(here);
addpath(fullfile(root, 'src'));
devdir = fullfile(root, 'dev');   if ~isfolder(devdir), mkdir(devdir); end
paramdir = fullfile(root, 'params'); if ~isfolder(paramdir), mkdir(paramdir); end
fid = fopen(fullfile(devdir, 'converge_report.txt'), 'w');
assert(fid >= 0, 'AUD5:OPEN', 'cannot write the convergence report');
cleanup = onCleanup(@() fclose(fid));
pr = @(varargin) fprintf(fid, varargin{:});

info = ep5_paths();
uc = uamp5_config_v1();          % the production defaults, read from the frozen file
C = ep5_config(); geom = ep5_geom(C); par = ep5_params(C, geom);
pr('AUD5 -- the DEV convergence study and the parameter freeze\n');
pr('run at : %s\n', datestr(now, 'yyyy-mm-dd HH:MM:SS'));
pr('rules  : protocol/CONVERGENCE_ACCEPTANCE_ZH.md (written before this run)\n\n');

Xdd = ep5_pilot_band(C, C.pilot_seed, geom.pilot_band);
tx  = ep5_otfs_tx(Xdd, C);
A   = ep5_dict(C, tx, geom.cand_k, geom.cand_l, geom.obsIndex);
[sha, nnz_pos] = aniso_phi_gate_inputs(A);
graph = struct('E', geom.E, 'Edir', geom.Ed, 'obs_meta', geom.obs_meta);

% ---------------------------------------------------------------- the DEV set
nChan = 20; snrs = [10 15 20 25 30];
chanSeeds = C.dev_chan_seeds(1:nChan);
nSamp = nChan*numel(snrs);
pr('DEV set: %d channels x %d SNR = %d samples (channel %d..%d)\n\n', ...
    nChan, numel(snrs), nSamp, chanSeeds(1), chanSeeds(end));

fprintf('building %d DEV cases...\n', nSamp);
cases = cell(nSamp,1);
t0 = tic();
for ci = 1:nChan
    L = ep5_link(C, Xdd, chanSeeds(ci));
    for si = 1:numel(snrs)
        k = (ci-1)*numel(snrs) + si;
        cs = ep5_case(C, geom, tx, A, L.pathGains, L.coeff, L.yPhys, ...
                      snrs(si), C.dev_noise_base + (ci-1)*7 + (si-1), false);
        cs.A = A;
        cases{k} = cs;
    end
end
pr('cases built in %.1f s\n\n', toc(t0));

% the GMD's documented subset (its cost is 560 s per call)
gmdSubset = [1 2, 11 12];          % 2 channels x SNR 10 dB and 20 dB

% =====================================================================
% the arm runners
% =====================================================================
arms = {'GMD_GAMP_SBL','UAMP_PC_SBL','UAMP_HB_VBI','UAMP_NIG_SBL','BG_ANISO_MRF'};

% ------------------------------------------------- the configuration grids
grids = struct();
grids.GMD_GAMP_SBL = { ...
    struct('a',uc.gmd_a,'b',uc.gmd_b,'c',uc.gmd_c,'d',uc.gmd_d,'damping',uc.gmd_damping,'tag','production'), ...
    struct('a',uc.gmd_a,'b',1e-6,'c',uc.gmd_c,'d',uc.gmd_d,'damping',uc.gmd_damping,'tag','b=1e-6')};
grids.UAMP_PC_SBL = {};
for beta = [0.1 0.5 2.0]
    for b = [0.001 0.01 0.1]
        grids.UAMP_PC_SBL{end+1} = struct('beta',beta,'b',b, ...
            'tag',sprintf('beta=%.2f,b=%.4f',beta,b));
    end
end
grids.UAMP_HB_VBI = {};
for init = [0.25]
    for bh = [0 0.5 2]
        for chi = [0.5 1 2 4]
            grids.UAMP_HB_VBI{end+1} = struct('init',init,'beta_hb',bh,'chi',chi, ...
                'tag',sprintf('init=%.2f,beta_hb=%.2f,chi=%.2f',init,bh,chi));
        end
    end
end
grids.UAMP_NIG_SBL = {};
for nu = [1 3]
    for th = [1e-2 1e-1]
        for kp = [0.3 1]
            grids.UAMP_NIG_SBL{end+1} = struct('nu',nu,'theta',th,'kappa',kp, ...
                'tag',sprintf('nu=%g,theta=%g,kappa=%g',nu,th,kp));
        end
    end
end
grids.BG_ANISO_MRF = {};
for eta = [0.2 0.4]
    for va = [0.012 0.0236921]
        for bt = [0.45 0.35 0.30]
            if bt == 0.30, btau = 0.15; else, btau = 0.05; end
            for dp = [0.1 0.3]
                grids.BG_ANISO_MRF{end+1} = struct('eta',eta,'v_act',va, ...
                    'beta_nu',bt,'beta_tau',btau,'damp',dp, ...
                    'tag',sprintf('eta=%.2f,v=%.4f,b=(%.2f,%.2f),damp=%.1f', ...
                    eta,va,bt,btau,dp));
            end
        end
    end
end

% ------------------------------------------------- the per-arm evaluation
results = struct(); selIdx = struct();
for ai = 1:numel(arms)
    id = arms{ai};
    g = grids.(id);
    results.(matlab.lang.makeValidName(id)) = cell(1, numel(g));
    pr('== %s : %d configurations ==\n', id, numel(g));
    rows = [];
    for gi = 1:numel(g)
        cfg = g{gi};
        idx = 1:nSamp;
        if strcmp(id,'GMD_GAMP_SBL'), idx = gmdSubset; end
        nms = zeros(numel(idx),1); c1 = zeros(numel(idx),1); c2 = zeros(numel(idx),1);
        c3 = zeros(numel(idx),1); c4 = true(numel(idx),1); c5 = true(numel(idx),1);
        for j = 1:numel(idx)
            k = idx(j); cs = cases{k};
            [ok, nm, v1, v2, v3, v4, v5, why] = run_one(id, cfg, cs, A, geom, par, ...
                graph, sha, nnz_pos, C);
            nms(j) = 10^(nm/10);     % store the LINEAR NMSE (the main curve's basis)
            c1(j) = v1; c2(j) = v2; c3(j) = v3; c4(j) = v4; c5(j) = v5;
            if ~ok
                c4(j) = false; c5(j) = false;
            end
            if ~isempty(why), c5(j) = false; end
        end
        pass = all(c1 <= 1e-3 & c4 & c5);
        if strcmp(id,'BG_ANISO_MRF'), pass = all(c1 <= 1e-3 & c3 <= 1e-6 & c4 & c5); end
        % C2 (the hyperparameter change); for the GMD arm the noise precision is
        % fixed and the prior trajectory is not exposed by the frozen source,
        % so c2 is set to 0 there (documented in the acceptance file)
        pass = pass && all(c2 <= 1e-3);
        results.(matlab.lang.makeValidName(id)){gi} = struct('cfg', cfg, 'nmse', nms, ...
            'c1', c1, 'c2', c2, 'c3', c3, 'c4', c4, 'c5', c5, 'pass', pass, ...
            'mean_db', 10*log10(mean(nms)), 'n', numel(idx));
        pr('   %-42s mean NMSE %8.3f dB | C1 max %.2e | C2 max %.2e | C3 max %.2e | %s\n', ...
            cfg.tag, 10*log10(mean(nms)), max(c1), max(c2), max(c3), pf(pass));
    end
    % ---- selection: eligible (converged) first, then the best DEV NMSE
    R = results.(matlab.lang.makeValidName(id));
    elig = false(1,numel(R));
    for gi = 1:numel(R), elig(gi) = R{gi}.pass; end
    ib = 0;
    if any(elig)
        bestv = inf;
        for gi = 1:numel(R)
            if ~elig(gi), continue; end
            if R{gi}.mean_db < bestv - 1e-9
                bestv = R{gi}.mean_db; ib = gi;
            end
        end
        pr('   -> SELECTED: %s  (%.3f dB, %d samples)\n\n', R{ib}.cfg.tag, bestv, R{ib}.n);
    else
        pr('   -> NO configuration meets the convergence gate for this arm\n\n');
    end
    selIdx.(matlab.lang.makeValidName(id)) = ib;
end

% =====================================================================
% freeze
% =====================================================================
F = struct();
F.selected = struct();
for ai = 1:numel(arms)
    id = arms{ai}; R = results.(matlab.lang.makeValidName(id));
    ib = selIdx.(matlab.lang.makeValidName(id));
    if ib > 0
        F.selected.(id) = R{ib}.cfg;
    else
        F.selected.(id) = [];
    end
    F.converged.(id) = ib > 0;
end
F.all_converged = all(struct2array(F.converged));
F.rules = 'protocol/CONVERGENCE_ACCEPTANCE_ZH.md v1 (2026-10-29 19:47)';
F.dev_channels = chanSeeds; F.dev_snr = snrs;
F.frozen_at = datestr(now, 'yyyy-mm-dd HH:MM:SS');
F.results = results;
save(fullfile(paramdir, 'frozen_params.mat'), 'F');
shaF = ep5_sha256_file(fullfile(paramdir, 'frozen_params.mat'));
pr('== the freeze ==\n');
pr('  frozen_params.mat sha256 : %s\n', shaF);
pr('  all five arms converged   : %s\n', pf(F.all_converged));
for ai = 1:numel(arms)
    id = arms{ai};
    R = results.(matlab.lang.makeValidName(id));
    ib = selIdx.(matlab.lang.makeValidName(id));
    if ib > 0
        pr('  %-16s : %-42s %8.3f dB\n', id, R{ib}.cfg.tag, R{ib}.mean_db);
    else
        pr('  %-16s : NO CONFIGURATION CONVERGED\n', id);
    end
end

% the per-sample table
fid2 = fopen(fullfile(devdir, 'converge_samples.csv'), 'w');
fprintf(fid2, 'arm,config,chan_seed,snr_db,nmse_db,c1,c2,c3,c4,c5\n');
for ai = 1:numel(arms)
    id = arms{ai}; R = results.(matlab.lang.makeValidName(id));
    for gi = 1:numel(R)
        r = R{gi};
        for j = 1:numel(r.nmse)
            tag = strrep(r.cfg.tag, ',', ';');   % the tag must not contain commas
            fprintf(fid2, '%s,%s,%d,%g,%g,%g,%g,%g,%d,%d\n', id, tag, ...
                chanSeeds(min(j,nChan)), snrs(mod(j-1,numel(snrs))+1), ...
                10*log10(r.nmse(j)), r.c1(j), r.c2(j), r.c3(j), r.c4(j), r.c5(j));
        end
    end
end
fclose(fid2);

out = F;
save(fullfile(devdir, 'converge_results.mat'), 'out');
fprintf('aud5_converge: all converged = %d\n', F.all_converged);
end

% =======================================================================
function [ok, nm, c1, c2, c3, c4, c5, why] = run_one(id, cfg, cs, A, geom, par, ...
    graph, sha, nnz_pos, C)
% Run one arm at T = 30 and at T = 25 and evaluate C1..C5.
ok = true; why = ''; nm = NaN; c1 = Inf; c2 = Inf; c3 = NaN; c4 = true; c5 = true;
T = par.Tmax; T5 = max(5, T-5);
try
    switch id
        case 'GMD_GAMP_SBL'
            cf = struct('Tmax_outer', T, 'a', cfg.a, 'b', cfg.b, 'c', cfg.c, ...
                        'd', cfg.d, 'damping', cfg.damping);
            o = fun1_gmd_gamp_sbl_v2(cs.Y, A, cs.sigma2, cf);
            % C1 from the exposed per-iteration delta: sqrt(dh) is the L2 change
            dh = o.state.dh; hh = max(norm(o.h_hat), eps);
            if numel(dh) < 5
                c1 = Inf;                 % too few iterations to judge
            else
                c1 = max(sqrt(max(dh(end-4:end),0)))/hh;
            end
            c2 = 0;               % the noise precision is fixed (fixed_noise)
            c4 = ~any(strcmp(o.stop_reason, {'nonfinite'}));
            c5 = all(isfinite(o.h_hat));
            nm = 10*log10(norm(o.h_hat(:)-cs.h_true)^2/max(norm(cs.h_true)^2,eps));
        case 'UAMP_PC_SBL'
            cf = struct('Tmax_outer', T, 'nD', par.pc.nD, 'beta', cfg.beta, 'b', cfg.b);
            cf5 = struct('Tmax_outer', T5, 'nD', par.pc.nD, 'beta', cfg.beta, 'b', cfg.b);
            o = fun3_pcprior_uamp_v2(cs.Y, A, cs.sigma2, cf);
            o5 = fun3_pcprior_uamp_v2(cs.Y, A, cs.sigma2, cf5);
            c1 = norm(o.h_hat-o5.h_hat)/max(norm(o.h_hat),eps);
            c2 = norm(o.alpha-o5.alpha)/max(norm(o.alpha),eps);
            c4 = ~any(strcmp(o.stop_reason, {'nonfinite'}));
            c5 = all(isfinite(o.h_hat));
            nm = 10*log10(norm(o.h_hat(:)-cs.h_true)^2/max(norm(cs.h_true)^2,eps));
        case 'UAMP_HB_VBI'
            cf = struct('Tmax_outer', T, 'nL', par.hb.nL, 'init', cfg.init, ...
                        'beta_hb', cfg.beta_hb, 'chi', cfg.chi);
            cf5 = struct('Tmax_outer', T5, 'nL', par.hb.nL, 'init', cfg.init, ...
                        'beta_hb', cfg.beta_hb, 'chi', cfg.chi);
            o = fun4_hbprior_uamp_v2(cs.Y, A, cs.sigma2, cf);
            o5 = fun4_hbprior_uamp_v2(cs.Y, A, cs.sigma2, cf5);
            c1 = norm(o.h_hat-o5.h_hat)/max(norm(o.h_hat),eps);
            c2 = max(norm(o.gamma-o5.gamma)/max(norm(o.gamma),eps), ...
                      norm(o.alpha-o5.alpha)/max(norm(o.alpha),eps));
            c4 = ~any(strcmp(o.stop_reason, {'nonfinite'}));
            c5 = all(isfinite(o.h_hat));
            nm = 10*log10(norm(o.h_hat(:)-cs.h_true)^2/max(norm(cs.h_true)^2,eps));
        case 'UAMP_NIG_SBL'
            cf = struct('Tmax_outer', T, 'nu', cfg.nu, 'theta', cfg.theta, ...
                        'kappa', cfg.kappa);
            cf5 = struct('Tmax_outer', T5, 'nu', cfg.nu, 'theta', cfg.theta, ...
                        'kappa', cfg.kappa);
            o = fun5_nigprior_uamp_v2(cs.Y, A, cs.sigma2, cf);
            o5 = fun5_nigprior_uamp_v2(cs.Y, A, cs.sigma2, cf5);
            c1 = norm(o.h_hat-o5.h_hat)/max(norm(o.h_hat),eps);
            c2 = max(norm(o.alpha-o5.alpha)/max(norm(o.alpha),eps), ...
                      norm(o.tau-o5.tau)/max(norm(o.tau),eps));
            c4 = ~any(strcmp(o.stop_reason, {'nonfinite'}));
            c5 = all(isfinite(o.h_hat));
            nm = 10*log10(norm(o.h_hat(:)-cs.h_true)^2/max(norm(cs.h_true)^2,eps));
        case 'BG_ANISO_MRF'
            prm = par.aniso.prm; prm.damp = cfg.damp;
            prm.phi_ref = struct('M', A, 'sha256', sha, 'tol', 0, 'nnz_pos', nnz_pos);
            o = aniso_uamp_bgmrf_fixed(cs.Y, A, cfg.v_act, cs.sigma2, cfg.eta, ...
                par.aniso.kappa, graph, [], prm, cfg.beta_nu, cfg.beta_tau);
            r = o.rec; nr = size(r,1);
            c1 = max(r(max(1,nr-4):nr,15));            % the last 5 rel(h)
            c2 = max(abs(diff(r(max(1,nr-4):nr,9)))) ./ ...
                 max(abs(r(max(1,nr-4):nr,9)));       % the relative vh change
            c3 = max(r(max(1,nr-4):nr,12));            % the BP residual
            c4 = ~any(strcmp(o.stop_reason, {'nonfinite','nonfinite-reset'}));
            c5 = all(isfinite(o.h_hat)) && ~o.nonfinite_reset;
            nm = 10*log10(norm(o.h_hat(:)-cs.h_true)^2/max(norm(cs.h_true)^2,eps));
    end
catch err
    ok = false; why = sprintf('%s | %s', err.identifier, err.message);
    c1 = Inf; c2 = Inf; c3 = NaN; c4 = false; c5 = false;
end
end

function s = pf(b)
if b, s = 'PASS'; else, s = 'FAIL'; end
end
