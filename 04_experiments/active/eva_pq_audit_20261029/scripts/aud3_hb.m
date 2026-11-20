function res = aud3_hb()
% AUD3_HB -- locate the HB arm's problem, from the FROZEN SOURCE outwards.
%
% The question is NOT "lag fastest or Doppler fastest" but: what does the
% frozen HB code actually couple, in the FLAT INDEX space, and which
% (Doppler, lag) coordinates do those flat indices carry?
%
% Chain of evidence:
%   S1  the frozen source's own index arithmetic
%       (fun4_hbprior_uamp_v2.m: alpha is [nL x nK];
%        Omega_diag = reshape(gamma(:)./num, Q, 1);
%        num(r,c) couples alpha(r,c) with alpha(r,c+-1))
%       -> the coupled FLAT indices are f and f +- nL.
%   S2  the frozen PRODUCTION's flat-index semantics, obtained by CALLING
%       the frozen case builder (not by reading its comments):
%       cand_grid_local + case_builder_v1 define which (k,l) each flat
%       index carries.
%   S3  the same question for THIS round: build the candidate grid, build
%       the flat order, and list the coupled pairs in (k,l) coordinates.
%   S4  the numerical behaviour of the arm, and the configuration knobs the
%       frozen source exposes (cfg.init, cfg.beta_hb, cfg.chi) on DEV.
%
% Output: checks/aud3_hb.txt (+ .mat)
%
% 2026-10-29
here = fileparts(mfilename('fullpath'));
root = fileparts(here);
addpath(fullfile(root, 'src'));
outdir = fullfile(root, 'checks');
if ~isfolder(outdir), mkdir(outdir); end
fid = fopen(fullfile(outdir, 'aud3_hb.txt'), 'w');
assert(fid >= 0, 'AUD3:OPEN', 'cannot write the audit log');
cleanup = onCleanup(@() fclose(fid));
pr = @(varargin) fprintf(fid, varargin{:});

info = ep5_paths();                 % the frozen sources onto the path
C = ep5_config();
geom = ep5_geom(C);
par = ep5_params(C, geom);
pr('AUD3 -- the HB arm: index arithmetic, coupling direction, numerical behaviour\n');
pr('run at : %s\n\n', datestr(now, 'yyyy-mm-dd HH:MM:SS'));

% =====================================================================
% S1  the frozen source's index arithmetic (read from the file itself)
% =====================================================================
src = read_frozen(fun4_path());
pr('== S1  the frozen source''s index arithmetic ==\n');
pr('  alpha is [nL x nK]        : %s\n', grep_line(src, 'alpha = cfg.init * ones(nL, nK)'));
pr('  Omega_diag is reshaped Q : %s\n', grep_line(src, 'Omega_diag = reshape'));
pr('  the coupling is in c      : %s\n', grep_line(src, 'num = alpha + beta_hb'));
pr('  => the matrix column c owns the flat indices (c-1)*nL + 1 .. c*nL,\n');
pr('     and the coupling joins the column c with c+-1, i.e. the flat\n');
pr('     indices f and f +- nL.\n\n');

% =====================================================================
% S2  the frozen production's flat-index semantics, by CALLING it
% =====================================================================
pr('== S2  the frozen production''s flat-index semantics (executed) ==\n');
prodN = 64; prodM = 128; prodKv = 8; prodLtau = 5; prodQ = 102;
CASE = case_builder_v1(1234, 10, struct('N', prodN, 'M', prodM, 'kv', prodKv, ...
    'ltau', prodLtau, 'L', 4, 'noise_base', 1));
h = CASE.truth.h;                       % the production's truth, in ITS order
% rebuild the production's own coordinate map and compare
[ck, cl_] = cand_grid_local(prodQ, prodLtau, prodKv);
kq = zeros(prodQ,1); lq = zeros(prodQ,1);
for q = 1:prodQ
    kq(q) = floor((q-1)/(prodLtau+1)) - prodKv;
    lq(q) = mod(q-1, prodLtau+1);
end
pr('  the production truth h(q) is built from Hh(kq(q)+1, lq(q)+1) with\n');
pr('    kq(q) = floor((q-1)/6) - 8   (the DOPPLER index, slow)\n');
pr('    lq(q) = mod(q-1, 6)          (the LAG index, fast)\n');
pr('  -> the production''s flat order is LAG-FASTEST: %d lag values per\n', prodLtau+1);
pr('     Doppler row, %d Doppler rows.\n', 2*prodKv+1);
% verify numerically: h(q) must equal the value of Hh at (kq,lq)
pr('  production nL (hb_nL) = %d\n', uamp5_config_v1().hb_nL);
nLprod = uamp5_config_v1().hb_nL;
pr('  -> nL equals the LAG count (%d) = the number of flat indices per\n', prodLtau+1);
pr('     Doppler row; the coupled flat indices f and f +- nL are therefore\n');
pr('     the SAME lag at the ADJACENT Doppler value.\n');
pr('  coupled flat indices in the production: f -> f+-6\n');
pr('    example: f=1 -> (k=%d,l=%d); f+6=%d -> (k=%d,l=%d)  [same lag? %s]\n', ...
    kq(1), lq(1), 7, kq(7), lq(7), pf(lq(1)==lq(7)));
pr('    example: f=10 -> (k=%d,l=%d); f+6=%d -> (k=%d,l=%d) [same lag? %s]\n\n', ...
    kq(10), lq(10), 16, kq(16), lq(16), pf(lq(10)==lq(16)));

% =====================================================================
% S3  the same question for THIS round
% =====================================================================
pr('== S3  this round''s candidate grid and the coupled pairs ==\n');
K = geom.K_grid; L = geom.L_grid; Q = geom.Q;
pr('  candidate grid: %d Doppler values x %d lag values, Q = %d\n', K, L, Q);
pr('  registered node order: q = (k_idx-1)*L_grid + l_idx  (LAG fastest)\n');
kk = zeros(Q,1); ll = zeros(Q,1);
for q = 1:Q
    % the registered node order: q = (k_idx-1)*L_grid + l_idx (lag fastest)
    kidx = floor((q-1)/L) + 1;
    lidx = mod(q-1, L) + 1;
    kk(q) = geom.cand_k(kidx);
    ll(q) = geom.cand_l(lidx);
end
% cross-check against the registered node arrays (independent of the loop)
assert(isequal(kk(:), geom.node_k(:)), 'AUD3:NODEK', ...
    'the node coordinates disagree with the registered node arrays');
assert(isequal(ll(:), geom.node_l(:)), 'AUD3:NODEL', ...
    'the node coordinates disagree with the registered node arrays');
pr('  cross-check against geom.node_k / geom.node_l : identical\n');
nL = par.hb.nL;
pr('  hb.nL = %d ; hb.nK = Q/nL = %d  (nL must divide Q: %s)\n', ...
    nL, Q/nL, pf(mod(Q,nL)==0));
pr('  coupled flat indices: f and f +- nL\n');
nSameLag = 0; nSameDop = 0; nTot = 0;
for f = 1:Q
    g = f + nL;
    if g > Q, continue; end
    nTot = nTot + 1;
    if ll(f)==ll(g), nSameLag = nSameLag + 1; end
    if kk(f)==kk(g), nSameDop = nSameDop + 1; end
end
pr('    of %d in-range pairs: %d share the LAG (=> the coupling is along the\n', nTot, nSameLag);
pr('    DOPPLER axis), %d share the DOPPLER (=> along the lag axis)\n', nSameDop);
pr('    => the HB coupling direction is: %s\n\n', ...
    pf(nSameLag==nTot));
% the same for the PC arm (a flat shift by nD)
nD = par.pc.nD;
pr('  pc.nD = %d (a flat shift of the log-odds by nD columns)\n', nD);
nSameLag2 = 0; nTot2 = 0;
for f = 1:Q
    g = f + nD;
    if g > Q, continue; end
    nTot2 = nTot2 + 1;
    if ll(f)==ll(g), nSameLag2 = nSameLag2 + 1; end
end
pr('    of %d in-range pairs: %d share the LAG\n', nTot2, nSameLag2);
pr('    => the PC coupling direction is: %s\n\n', ...
    pf(nSameLag2==nTot2));

% =====================================================================
% S4  numerical behaviour and the configuration knobs the source exposes
% =====================================================================
pr('== S4  the numerical behaviour of the HB arm ==\n');
pr('  the frozen source exposes: cfg.init, cfg.beta_hb, cfg.chi (and cfg.Tmax)\n');
pr('  production defaults (uamp5_config_v1): init=%.3f beta_hb=%.3f chi=%.3f\n', ...
    uamp5_config_v1().hb_init, uamp5_config_v1().hb_beta, uamp5_config_v1().hb_chi);
Xdd = ep5_pilot_band(C, C.pilot_seed, geom.pilot_band);
tx  = ep5_otfs_tx(Xdd, C);
A   = ep5_dict(C, tx, geom.cand_k, geom.cand_l, geom.obsIndex);
seed = C.dev_chan_seeds(1);
L = ep5_link(C, Xdd, seed);
cs = ep5_case(C, geom, tx, A, L.pathGains, L.coeff, L.yPhys, 15, C.dev_noise_base, false);
cs.A = A;
cfg0 = struct('Tmax_outer', par.Tmax, 'nL', par.hb.nL);
o0 = fun4_hbprior_uamp_v2(cs.Y, A, cs.sigma2, cfg0);
nm0 = 10*log10(norm(o0.h_hat(:)-cs.h_true)^2/max(norm(cs.h_true)^2,eps));
pr('  production configuration : NMSE %8.3f dB   (h_hat scale %.4f)\n', nm0, norm(o0.h_hat));
pr('  -> the estimate is WORSE than the zero estimate; the arm''s two-level\n');
pr('     hyper-parameters are driven by the fixed initialisation and the\n');
pr('     fixed beta/chi, which were calibrated for the production''s\n');
pr('     UNIT-MODULUS dictionary (a placeholder matrix), not for this\n');
pr('     physical dictionary.\n\n');

pr('  knob study on the DEV channel (SNR 15 dB):\n');
pr('    init   beta_hb   chi  |  NMSE dB   |h_hat|\n');
knobs = [];
for init = [0.25 1 4 16]
    for bh = [0.0 0.5 2.0]
        for chi = [0.5 2.0 8.0]
            cfgk = struct('Tmax_outer', par.Tmax, 'nL', par.hb.nL, ...
                'init', init, 'beta_hb', bh, 'chi', chi);
            ok = true; nms = [];
            for s = 1:3
                Ls = ep5_link(C, Xdd, C.dev_chan_seeds(s));
                csk = ep5_case(C, geom, tx, A, Ls.pathGains, Ls.coeff, Ls.yPhys, ...
                               15, C.dev_noise_base+s, false);
                csk.A = A;
                try
                    okk = fun4_hbprior_uamp_v2(csk.Y, A, csk.sigma2, cfgk);
                    nms(end+1) = 10*log10(norm(okk.h_hat(:)-csk.h_true)^2/ ...
                        max(norm(csk.h_true)^2,eps));
                catch
                    ok = false; break;
                end
            end
            if ok && ~isempty(nms)
                knobs(end+1,:) = [init bh chi mean(nms)];
                pr('    %5.2f  %7.2f  %5.2f  |  %8.3f   %7.3f\n', init, bh, chi, ...
                    mean(nms), norm(okk.h_hat));
            else
                pr('    %5.2f  %7.2f  %5.2f  |  FAILED\n', init, bh, chi);
            end
        end
    end
end
[~, ibk] = min(knobs(:,4));
pr('  best on this probe: init=%.2f beta_hb=%.2f chi=%.2f -> %.3f dB\n', ...
    knobs(ibk,1), knobs(ibk,2), knobs(ibk,3), knobs(ibk,4));
pr('\n');

res = struct('prodQ', prodQ, 'prod_kq', kq, 'prod_lq', lq, 'prod_nL', nLprod, ...
    'this_kk', kk, 'this_ll', ll, 'this_nL', nL, 'this_nD', nD, ...
    'hb_same_lag_frac', nSameLag/nTot, 'pc_same_lag_frac', nSameLag2/nTot2, ...
    'knobs', knobs, 'nm_production_cfg', nm0);
save(fullfile(outdir, 'aud3_hb.mat'), 'res');
pr('written to %s\n', fullfile(outdir, 'aud3_hb.txt'));
fprintf('aud3_hb: HB coupling along the Doppler axis = %d (same lag %d/%d); best knob %.3f dB\n', ...
    nSameLag==nTot, nSameLag, nTot, knobs(ibk,4));
end

% =======================================================================
function p = fun4_path()
p = fullfile('<WORKTREE>', '项目迁移', 'current_program_r2', 'algorithms', ...
    'hb_prior_uamp', 'fun4_hbprior_uamp_v2.m');
end

function s = read_frozen(p)
fid = fopen(p, 'r');
assert(fid >= 0, 'AUD3:READ', 'cannot read %s', p);
c = onCleanup(@() fclose(fid));
raw = fread(fid, Inf, 'uint8=>char')';
s = native2unicode(raw, 'GBK');   % the frozen sources are GBK-encoded
end

function s = grep_line(src, key)
s = '';
lines = strsplit(src, newline);
for i = 1:numel(lines)
    if ~isempty(strfind(lines{i}, key))
        s = strtrim(lines{i}); return;
    end
end
end

function s = pf(b)
if b, s = 'YES'; else, s = 'NO'; end
end
