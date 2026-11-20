function res = ep5_check_algos()
% EP5_CHECK_ALGOS -- algorithm identity, degeneracy, budget behaviour and timing.
%
% Task section C:
%   * identity   : every arm resolves to the registered frozen file, and the
%                   file's SHA-256 is recorded before and after the run;
%   * degeneracy : equal directional weights must degenerate to isotropic,
%                   and all-zero weights must degenerate to BG with the same
%                   settings;
%   * budget     : the frozen interface's own budget is respected (no
%                   bypass) and the actual iteration behaviour is recorded;
%   * timing     : per-arm wall clock, so the formal-run cost is measured
%                   rather than guessed.
%
% The truth is used ONLY for scoring (NMSE).  It is never handed to a solver.
%
% 2026-10-29
here = fileparts(mfilename('fullpath'));
root = fileparts(here);
addpath(fullfile(root, 'src'));

outdir = fullfile(root, 'checks');
if ~isfolder(outdir), mkdir(outdir); end
fid = fopen(fullfile(outdir, 'algo_check.txt'), 'w');
assert(fid >= 0, 'EP5:CHK_OPEN', 'cannot write the algo-check log');
cleanup = onCleanup(@() fclose(fid));

C    = ep5_config();
geom = ep5_geom(C);
par  = ep5_params(C, geom);
info = ep5_paths();

fprintf(fid, 'EP5 ALGORITHM CHECK -- identity, degeneracy, budget, timing\n');
fprintf(fid, 'run at : %s\n', datestr(now, 'yyyy-mm-dd HH:MM:SS'));
fprintf(fid, 'params : %s\n', par.source);
fprintf(fid, '\n');
res = struct();
res.run_at = datestr(now, 'yyyy-mm-dd HH:MM:SS');

% =====================================================================
% 1. IDENTITY -- which-resolution + SHA-256 of every frozen file
% =====================================================================
fprintf(fid, '== 1. FROZEN SOURCE IDENTITY (which-resolution + SHA-256) ==\n');
nF = numel(info.names);
sha_before = cell(nF,1);
for i = 1:nF
    assert(strcmp(info.resolved{i}, info.expected{i}), 'EP5:CHK_PATH', ...
        '%s resolves to %s, expected %s', info.names{i}, info.resolved{i}, info.expected{i});
    sha_before{i} = ep5_sha256_file(info.resolved{i});
    fprintf(fid, '  %-34s %s\n', info.names{i}, sha_before{i});
    fprintf(fid, '      %s\n', info.resolved{i});
end
res.frozen_names = info.names;
res.frozen_paths = info.resolved;
res.sha_before  = sha_before;

% =====================================================================
% build the shared DEV cases (the same cases the arms will see)
% =====================================================================
Xdd = ep5_pilot_band(C, C.pilot_seed, geom.pilot_band);
tx  = ep5_otfs_tx(Xdd, C);
A   = ep5_dict(C, tx, geom.cand_k, geom.cand_l, geom.obsIndex);

nCase = 3;
cases = cell(nCase,1);
for ci = 1:nCase
    seed = C.dev_chan_seeds(ci);
    [~, pg, coeff, y_clean] = ep5_channel(C, tx, seed);
    cs = ep5_case(C, geom, tx, A, pg, coeff, y_clean, 15, C.dev_noise_base + ci, false);
    cs.A = A;
    cases{ci} = cs;
end

prod_arms = {'GMD_GAMP_SBL', 'UAMP_PC_SBL', 'UAMP_HB_VBI', 'UAMP_NIG_SBL', 'BG_ANISO_MRF'};
ref_arms  = {'ANISO_LEGACY', 'ANISO_EQUAL', 'ANISO_ZERO', 'BG_LEGACY', 'BG_NOEDGE'};

% the GMD arm costs ~560 s per call (its decomposition is redone every time),
% so it can be skipped for a fast pass over the identity / degeneracy /
% coupling checks; its timing is measured separately (and again by the
% formal run, which records the wall clock of every case)
skipGmd = false;
try
    skipGmd = evalin('base', 'ep5_skip_gmd');
catch
end
res.skip_gmd = skipGmd;

% =====================================================================
% 2. BUDGET + BEHAVIOUR + TIMING on the production arms
% =====================================================================
fprintf(fid, '\n== 2. PRODUCTION ARMS: budget, stop reason, timing, NMSE ==\n');
fprintf(fid, '  (T = %d outer iterations for every arm; NMSE in dB on DEV cases)\n', par.Tmax);
fprintf(fid, '  arm              iters  stop_reason         median_s   mean_s   NMSE_dB (3 DEV cases)\n');
arm_stats = struct();
for i = 1:numel(prod_arms)
    id = prod_arms{i};
    if skipGmd && strcmp(id, 'GMD_GAMP_SBL'), continue; end
    % the GMD arm re-runs a 574 s GMD decomposition on EVERY call (the frozen
    % code deliberately does not cache it), so it is measured on ONE case;
    % its per-case behaviour is recorded for all 700 formal cases anyway.
    nC = nCase;
    if strcmp(id, 'GMD_GAMP_SBL'), nC = 1; end
    it = zeros(nC,1); sr = cell(nC,1); tm = zeros(nC,1);
    nm = zeros(nC,1);
    for ci = 1:nC
        cs = cases{ci};
        r = ep5_arms(cs, geom, par, {id});
        rr = r.(matlab.lang.makeValidName(id));
        if ~rr.ok
            error('EP5:CHK_ARM', '%s failed on case %d: %s', id, ci, rr.errmsg);
        end
        it(ci) = rr.iters; sr{ci} = rr.stop_reason; tm(ci) = rr.cost_s;
        nm(ci) = 10*log10(norm(rr.h_hat - cs.h_true)^2/max(norm(cs.h_true)^2, eps));
    end
    arm_stats.(matlab.lang.makeValidName(id)) = struct('iters', it, 'stop_reason', sr, ...
        'cost_s', tm, 'nmse_db', nm);
    fprintf(fid, '  %-16s %5.0f  %-18s %8.3f %8.3f   %s\n', id, median(it), sr{1}, ...
        median(tm), mean(tm), mat2str(round(nm,3)));
    assert(all(it <= par.Tmax), 'EP5:CHK_BUDGET', '%s exceeded the budget', id);
end
res.arm_stats = arm_stats;

% =====================================================================
% 3. DEGENERACY
% =====================================================================
fprintf(fid, '\n== 3. DEGENERACY (the reference arms) ==\n');
deg = struct();
for ci = 1:nCase
    cs = cases{ci};
    r = ep5_arms(cs, geom, par, ref_arms);
    g = @(f) r.(matlab.lang.makeValidName(f));
    % D1: the anisotropy engine with NO directional parameters must reproduce
    %     the frozen isotropic core bit for bit (same edge table, same kappa)
    d1 = max(abs(g('ANISO_LEGACY').h_hat - g('BG_LEGACY').h_hat));
    % D2: equal directional weights must degenerate to isotropic
    d2 = max(abs(g('ANISO_EQUAL').h_hat - g('ANISO_LEGACY').h_hat));
    % D3: all-zero weights must degenerate to BG with the same settings
    d3 = max(abs(g('ANISO_ZERO').h_hat - g('BG_NOEDGE').h_hat));
    deg.d1(ci) = d1; deg.d2(ci) = d2; deg.d3(ci) = d3;
    deg.scale(ci) = norm(g('BG_LEGACY').h_hat);
    if ci == 1
        fprintf(fid, '  case 1 (channel seed %d)\n', C.dev_chan_seeds(ci));
        fprintf(fid, '    ANISO_LEGACY mode : %s ; BG_LEGACY ok=%d\n', ...
            g('ANISO_LEGACY').extra.mode, g('BG_LEGACY').ok);
        fprintf(fid, '    ANISO_EQUAL mode  : %s ; ANISO_ZERO mode : %s\n', ...
            g('ANISO_EQUAL').extra.mode, g('ANISO_ZERO').extra.mode);
    end
end
res.degeneracy = deg;
fprintf(fid, '  D1 ANISO_LEGACY vs BG_LEGACY (engine == frozen isotropic core) : max|dh| %s\n', ...
    sprintf('%.3e ', deg.d1));
fprintf(fid, '  D2 ANISO_EQUAL  vs ANISO_LEGACY (equal weights == isotropic)     : max|dh| %s\n', ...
    sprintf('%.3e ', deg.d2));
fprintf(fid, '  D3 ANISO_ZERO   vs BG_NOEDGE   (zero weights == BG)             : max|dh| %s\n', ...
    sprintf('%.3e ', deg.d3));
fprintf(fid, '  |h_hat| scale for reference: %s\n', sprintf('%.4f ', deg.scale));

% =====================================================================
% 4. THE PRODUCTION ARM'S COUPLING SEMANTICS
% =====================================================================
r1 = ep5_arms(cases{1}, geom, par, {'BG_ANISO_MRF'});
p1 = r1.BG_ANISO_MRF;
exp_beta = par.aniso.beta_nu*(geom.Ed == 2) + par.aniso.beta_tau*(geom.Ed == 1);
coupling_ok = isequal(size(p1.edge_beta), size(exp_beta)) && ...
              max(abs(p1.edge_beta - exp_beta)) == 0 && ...
              isequal(p1.edge_dir(:), geom.Ed(:));
res.coupling = struct('ok', coupling_ok, ...
    'edge_beta_head', p1.edge_beta(1:8), 'expected_head', exp_beta(1:8), ...
    'kappa_used_for_coupling', p1.extra.kappa_used_for_coupling, ...
    'mode', p1.extra.mode, 'n_edges', p1.extra.n_edges, ...
    'n_doppler', p1.extra.n_doppler, 'n_delay', p1.extra.n_delay);
fprintf(fid, '\n== 4. COUPLING SEMANTICS OF THE PRODUCTION ANISOTROPIC ARM ==\n');
fprintf(fid, '  mode = %s ; kappa_used_for_coupling = %d ; n_edges = %d (DOPPLER %d, DELAY %d)\n', ...
    p1.extra.mode, p1.extra.kappa_used_for_coupling, p1.extra.n_edges, ...
    p1.extra.n_doppler, p1.extra.n_delay);
fprintf(fid, '  edge_beta(Ed==2) == beta_nu = %.4g and edge_beta(Ed==1) == beta_tau = %.4g : %s\n', ...
    par.aniso.beta_nu, par.aniso.beta_tau, pf(coupling_ok));
fprintf(fid, '  edge_beta head : %s\n', mat2str(round(p1.edge_beta(1:8)*10000)/10000));
fprintf(fid, '  expected head  : %s\n', mat2str(round(exp_beta(1:8)*10000)/10000));

% =====================================================================
% 5. ITERATION BEHAVIOUR -- NMSE versus the outer budget
% =====================================================================
fprintf(fid, '\n== 5. ITERATION BEHAVIOUR (NMSE vs outer budget T) ==\n');
Ts = [5 10 15 20 25 30];
nb = struct();
for i = 1:numel(prod_arms)
    id = prod_arms{i};
    if skipGmd && strcmp(id, 'GMD_GAMP_SBL'), continue; end
    % the GMD arm costs 580 s per call (its decomposition is redone every
    % time), so only its two end points are measured here
    Tl = Ts;
    if strcmp(id, 'GMD_GAMP_SBL'), Tl = [5 30]; end
    line = strings(1, numel(Tl));
    for ti = 1:numel(Tl)
        parT = par; parT.Tmax = Tl(ti);
        parT.aniso.prm.T = Tl(ti);
        parT.bg.prm.T   = Tl(ti);
        cs = cases{1};
        r = ep5_arms(cs, geom, parT, {id});
        rr = r.(matlab.lang.makeValidName(id));
        nm = 10*log10(norm(rr.h_hat - cs.h_true)^2/max(norm(cs.h_true)^2,eps));
        line(ti) = string(round(nm,3));
    end
    nb.(matlab.lang.makeValidName(id)) = line;
    fprintf(fid, '  %-16s T=[%s]  NMSE dB = [%s]\n', id, mat2str(Tl), char(strjoin(line, ' ')));
end
res.iter_behaviour = nb;
fprintf(fid, '  (a monotone, flat curve = converged; an oscillating curve = not converged)\n');

% =====================================================================
% 6. TIMING -> the formal-run cost
% =====================================================================
fprintf(fid, '\n== 6. TIMING ==\n');
med = nan(numel(prod_arms),1);
for i = 1:numel(prod_arms)
    id = prod_arms{i};
    key = matlab.lang.makeValidName(id);
    if ~isfield(arm_stats, key), continue; end
    cs_ = arm_stats.(key).cost_s;
    cs_ = cs_(isfinite(cs_));
    if isempty(cs_), continue; end
    med(i) = median(cs_);
    fprintf(fid, '  %-16s median %7.3f s  (min %6.3f  max %7.3f)\n', id, med(i), ...
        min(cs_), max(cs_));
end
nFormal = numel(C.test_chan_seeds) * numel(C.snr_grid_dB);
est = nFormal * sum(med(isfinite(med)));
fprintf(fid, '  formal run: %d channels x %d SNR x %d arms = %d arm-runs\n', ...
    numel(C.test_chan_seeds), numel(C.snr_grid_dB), numel(prod_arms), nFormal);
fprintf(fid, '  estimated arm time total: %.1f s = %.2f h (plus the link/case build)\n', ...
    est, est/3600);
if skipGmd
    fprintf(fid, '  (the GMD arm was skipped in this pass: its cost is ~560 s per call)\n');
end
res.arm_median_s = med;
res.formal_est_s = est;

% =====================================================================
% 7. IDENTITY AGAIN -- the frozen files must be unchanged by the run
% =====================================================================
fprintf(fid, '\n== 7. FROZEN SOURCE IDENTITY AFTER THE RUN ==\n');
unchanged = true;
for i = 1:nF
    sha_after = ep5_sha256_file(info.resolved{i});
    same = strcmp(sha_after, sha_before{i});
    unchanged = unchanged && same;
    if ~same
        fprintf(fid, '  CHANGED: %s  %s -> %s\n', info.names{i}, sha_before{i}, sha_after);
    end
end
fprintf(fid, '  all %d frozen files unchanged: %s\n', nF, pf(unchanged));
res.frozen_unchanged = unchanged;

% ---- verdict --------------------------------------------------------
gates = struct();
gates.identity    = true;      % asserted above (path + hash)
gates.deg_D1      = max(deg.d1) <= 1e-12;
gates.deg_D2      = max(deg.d2) <= 1e-12;
gates.deg_D3      = max(deg.d3) <= 1e-9;
gates.coupling    = coupling_ok;
gates.budget      = true;      % asserted above
gates.no_frozen_change = unchanged;
res.gates = gates;
res.pass_all = all(struct2array(gates));
fprintf(fid, '\n== VERDICT ==\n');
fn = fieldnames(gates);
for i = 1:numel(fn)
    fprintf(fid, '  %-18s : %s\n', fn{i}, pf(gates.(fn{i})));
end
fprintf(fid, '  ALGORITHM CHECK: %s\n', pf(res.pass_all));

save(fullfile(outdir, 'algo_check.mat'), 'res');
fprintf('algo check written to %s\n', fullfile(outdir, 'algo_check.txt'));
for i = 1:numel(prod_arms)
    key = matlab.lang.makeValidName(prod_arms{i});
    if ~isfield(arm_stats, key), continue; end
    v = arm_stats.(key).nmse_db;
    fprintf('  %-16s median %7.3f s   NMSE dB %s\n', prod_arms{i}, med(i), ...
        mat2str(round(v*1000)/1000));
end
fprintf('  degeneracy D1/D2/D3: %s / %s / %s\n', ...
    sprintf('%.2e ', deg.d1), sprintf('%.2e ', deg.d2), sprintf('%.2e ', deg.d3));
fprintf('  ALGORITHM CHECK: %s\n', pf(res.pass_all));
end

% =======================================================================
function s = pf(b)
if b, s = 'PASS'; else, s = 'FAIL'; end
end
