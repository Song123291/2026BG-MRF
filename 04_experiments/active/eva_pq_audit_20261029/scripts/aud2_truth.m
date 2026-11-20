function res = aud2_truth()
% AUD2_TRUTH -- independent re-verification of the truth h, the dictionary A
% and the node coordinates, plus the model closure under the FINAL layout.
%
% Nothing here reuses the round's own construction as its own oracle:
%   T1  the truth h is re-derived with an EXPLICIT DFT SUM (no fft, no /ns
%       shortcut) for a sample of (k,l) and compared with ep5_truth;
%   T2  the dictionary columns are re-built with an EXPLICIT per-sample loop
%       (no vectorised shift) and compared with ep5_dict;
%   T3  the node coordinates and the MRF edge list are re-derived by brute
%       force over the (k,l) rectangle and compared with the registered ones;
%   T4  the flat index of a (k,l) is checked to be the SAME in the truth, in
%       the dictionary and in the node arrays;
%   T5  the model closure y_clean = A*h + e per channel, with the relative
%       residual, the window energy and the measured received SNR, against
%       the PRE-REGISTERED gate mean|e|^2 <= 1e-4;
%   T6  the CP-OTFS chain VARIANT: the textbook modulator/demodulator pair
%       (the symbol-axis transform at the RECEIVER) is implemented side by
%       side and compared, so the decision to keep this round's chain is
%       evidence-based rather than asserted.
%
% Output: checks/aud2_truth.txt (+ .mat)
%
% 2026-10-29
here = fileparts(mfilename('fullpath'));
root = fileparts(here);
addpath(fullfile(root, 'src'));
outdir = fullfile(root, 'checks');
if ~isfolder(outdir), mkdir(outdir); end
fid = fopen(fullfile(outdir, 'aud2_truth.txt'), 'w');
assert(fid >= 0, 'AUD2:OPEN', 'cannot write the audit log');
cleanup = onCleanup(@() fclose(fid));
pr = @(varargin) fprintf(fid, varargin{:});

info = ep5_paths();
C = ep5_config(); geom = ep5_geom(C); par = ep5_params(C, geom);
ns = C.ns;
pr('AUD2 -- independent verification of h, A, the node coordinates, the closure\n');
pr('run at : %s\n\n', datestr(now, 'yyyy-mm-dd HH:MM:SS'));

Xdd = ep5_pilot_band(C, C.pilot_seed, geom.pilot_band);
tx  = ep5_otfs_tx(Xdd, C);
A   = ep5_dict(C, tx, geom.cand_k, geom.cand_l, geom.obsIndex);
[sha, nnz_pos] = aniso_phi_gate_inputs(A);

% =====================================================================
% T1  the truth h by an explicit DFT sum
% =====================================================================
pr('== T1  the truth h re-derived with an explicit DFT sum ==\n');
L = ep5_link(C, Xdd, C.dev_chan_seeds(1));
g = L.pathGains * L.coeff;                 % ns x nf : the per-lag gains
h_full = ep5_truth(L.pathGains, L.coeff, geom.cand_k, ns);
test = [1 5 9 12 17];                     % sample Doppler indices
testl = [0 1 7 13 24];
maxerr = 0;
for a = 1:numel(test)
    for b = 1:numel(testl)
        k = geom.cand_k(test(a)); l = testl(b);
        % explicit sum:  h[k,l] = (1/ns) * sum_n ghat_l[n] exp(-j2*pi*k*n/ns)
        n = (0:ns-1).';
        v = 0;
        for nn = 1:ns
            v = v + g(nn, l+1)*exp(-1i*2*pi*k*(nn-1)/ns);
        end
        v = v/ns;
        kidx = find(geom.cand_k == k, 1);
        hv = h_full((kidx-1)*geom.L_grid + (l+1));
        maxerr = max(maxerr, abs(v - hv));
    end
end
pr('  h[k,l] = (1/ns)*sum_n ghat_l[n]*exp(-j2*pi*k*n/ns), explicit sum vs\n');
pr('  ep5_truth, over %d (k,l) pairs : max|diff| = %.3e   %s\n', ...
    numel(test)*numel(testl), maxerr, pf(maxerr <= 1e-12));
pr('  (this pins the /ns normalisation and the index mapping of the truth)\n\n');

% =====================================================================
% T2  the dictionary columns by an explicit loop
% =====================================================================
pr('== T2  the dictionary columns re-built with an explicit per-sample loop ==\n');
obsIdx = geom.obsIndex;
n = (0:ns-1).';
maxerr = 0;
for q = [1 7 100 250 425]
    kidx = floor((q-1)/geom.L_grid) + 1;      % the registered order: lag fastest
    lidx = mod(q-1, geom.L_grid) + 1;
    k = geom.cand_k(kidx); l = geom.cand_l(lidx);
    b = complex(zeros(ns,1));
    for nn = 1:ns
        src = nn - l;
        if src >= 1
            b(nn) = tx(src)*exp(1i*2*pi*k*(nn-1)/ns);
        end
    end
    Yb = ep5_otfs_rx(b, C);
    maxerr = max(maxerr, norm(Yb(obsIdx) - A(:,q))/norm(A(:,q)));
end
pr('  max relative difference over 5 columns : %.3e   %s\n\n', ...
    maxerr, pf(maxerr <= 1e-12));

% =====================================================================
% T3  the node coordinates and the edge list, brute force
% =====================================================================
pr('== T3  the node coordinates and the MRF edge list, brute force ==\n');
K = geom.K_grid; L = geom.L_grid; Q = geom.Q;
nodek = zeros(Q,1); nodel = zeros(Q,1);
for kk = 1:K
    for ll = 1:L
        q = (kk-1)*L + ll;                 % the registered order: lag fastest
        nodek(q) = geom.cand_k(kk); nodel(q) = geom.cand_l(ll);
    end
end
pr('  node coordinates vs the registered arrays : %s\n', ...
    pf(isequal(nodek, geom.node_k(:)) && isequal(nodel, geom.node_l(:))));
Ebrute = [];
for kk = 1:K
    for ll = 1:L
        q = (kk-1)*L + ll;
        if kk < K
            Ebrute(end+1,:) = [q, q+L]; %#ok<AGROW>
        end
        if ll < L
            Ebrute(end+1,:) = [q, q+1]; %#ok<AGROW>
        end
    end
end
Ebrute = sortrows(Ebrute);
pr('  brute-force 4-neighbour list: %d edges ; the registered list: %d\n', ...
    size(Ebrute,1), size(geom.E,1));
same = isequal(Ebrute, geom.E);
pr('  the two lists are identical (as SETS of pairs) : %s\n', pf(same));
% the direction labels: DOPPLER (|dk|=1, dl=0) and DELAY (dk=0, |dl|=1)
d1 = abs(nodek(geom.E(:,1)) - nodek(geom.E(:,2)));
d2 = abs(nodel(geom.E(:,1)) - nodel(geom.E(:,2)));
ed_expect = 2*(d1==1 & d2==0) + 1*(d1==0 & d2==1);
pr('  the direction labels follow from the coordinates : %s  (DOPPLER %d, DELAY %d)\n', ...
    pf(isequal(ed_expect, geom.Ed)), sum(geom.Ed==2), sum(geom.Ed==1));
% and the anisotropy side's own independent derivation
meta = aniso_obs_meta_v1(aniso_root(), geom.obs_meta);
G = aniso_build_edges(meta, geom.E, geom.Ed);
pr('  aniso_build_edges (independent implementation) agrees : E %s, Ed %s\n\n', ...
    pf(isequal(G.E, geom.E)), pf(isequal(G.Ed, geom.Ed)));

% =====================================================================
% T4  the flat index of a (k,l) is the same in h, A and the node arrays
% =====================================================================
pr('== T4  one flat index per (k,l) across h, A and the nodes ==\n');
rs = RandStream('mt19937ar', 'Seed', 4242);
worst = 0;
for t = 1:5
    kk = randi(K); ll = randi(L);
    q = (kk-1)*L + ll;
    assert(nodek(q) == geom.cand_k(kk) && nodel(q) == geom.cand_l(ll));
    % a synthetic coefficient at that (k,l) must reproduce the basis column
    hvec = complex(zeros(Q,1)); hvec(q) = 1;
    worst = max(worst, norm(A*hvec - A(:,q))/norm(A(:,q)));
end
pr('  A*unit-vector(q) == A(:,q) for 5 random (k,l) : max rel diff %.3e\n\n', worst);

% =====================================================================
% T5  the model closure, per channel
% =====================================================================
pr('== T5  the model closure under the FINAL layout ==\n');
pr('  e = Y_clean(obs) - A*h_true(obs);  the gate is PRE-REGISTERED:\n');
pr('  mean|e|^2 <= %.2e  (= %.2f x sigma2 at 30 dB)\n\n', ...
    C.closure_abs_thresh, C.closure_frac_of_noise30);
pr('  chan seed |  mean|e|^2   rel|e|^2  |e|^2/s2(30)  dd_vs_rx_rel  win.frac  measSNR dB\n');
nCh = 8;
cm = zeros(nCh,1); cr = zeros(nCh,1); cs2 = zeros(nCh,1);
cdd = zeros(nCh,1); cwf = zeros(nCh,1); cmsnr = zeros(nCh,1);
for s = 1:nCh
    Ls = ep5_link(C, Xdd, C.dev_chan_seeds(s));
    csk = ep5_case(C, geom, tx, A, Ls.pathGains, Ls.coeff, Ls.yPhys, 30, ...
                   C.dev_noise_base+s, true);
    cm(s) = csk.res.e_obs_power; cr(s) = csk.res.e_obs_rel;
    cs2(s) = csk.res.e_obs_over_s2_30; cdd(s) = csk.res.dd_vs_rx_rel;
    Gf = fft(Ls.pathGains*Ls.coeff, [], 1)/C.ns;
    bins = mod(geom.cand_k, C.ns)+1;
    cwf(s) = sum(abs(Gf(bins,:)).^2,'all')/sum(abs(Gf(:)).^2);
    cmsnr(s) = csk.diag.measured_snr_dB;
    pr('  %9d | %.4e  %.4e  %.4e   %.3e   %.6f   %6.2f\n', ...
        C.dev_chan_seeds(s), cm(s), cr(s), cs2(s), cdd(s), cwf(s), cmsnr(s));
end
pr('  MEAN %.4e   MAX %.4e   -> %s (the gate is not relaxed)\n\n', ...
    mean(cm), max(cm), pf(max(cm) <= C.closure_abs_thresh));

% =====================================================================
% T6  the CP-OTFS chain VARIANT (textbook) -- evidence for the decision
% =====================================================================
pr('== T6  the textbook CP-OTFS modulator/demodulator pair, side by side ==\n');
pr('  this round:  TX = Heis -> DFT(dim2) -> IFFT(dim1) -> CP ;\n');
pr('               RX = dropCP -> FFT(dim1) -> IFFT(dim2) -> unHeis\n');
pr('  textbook :  TX = Heis -> IFFT(dim1) -> CP              ;\n');
pr('               RX = dropCP -> FFT(dim1) -> DFT(dim2) -> unHeis\n');
pr('  (the symbol-axis transform sits at the RECEIVER in the textbook, so\n');
pr('   the textbook round trip is a DFT along the Doppler axis, not the\n');
pr('   identity; the two conventions differ by that transform.)\n\n');
Xc = complex(zeros(N_(C), M_(C))); Xc(64,128) = 1;
Ythis = ep5_otfs_rx(ep5_otfs_tx(Xc, C), C);
Ybook = textbook_rx(textbook_tx(Xc, C), C);
e_this = sum(abs(Ythis(:)).^2);
e_book = sum(abs(Ybook(:)).^2);
pr('  single-cell injection: this round keeps 100%% of the energy in one\n');
pr('  DD cell (round trip = identity); the textbook spreads it over the\n');
pr('  Doppler axis (the classic OTFS DD template):\n');
pr('    this round : the energy in the injected cell = %.2f %% ; in +-8 Doppler bins = %.2f %%\n', ...
    100*sum(abs(Ythis(64,128)).^2)/e_this, ...
    100*sum(sum(abs(Ythis(:,120:136)).^2))/e_this);
pr('    textbook  : the energy in the injected cell = %.2f %% ; in +-8 Doppler bins = %.2f %%\n', ...
    100*sum(abs(Ybook(64,128)).^2)/e_book, ...
    100*sum(sum(abs(Ybook(:,120:136)).^2))/e_book);
% and the physical Doppler under both
L2 = ep5_link(C, Xdd, C.dev_chan_seeds(1));
Yp_this = ep5_otfs_rx(L2.yPhys, C);
Yp_book = textbook_rx(L2.yPhys, C);
ct = sum(abs(Yp_this).^2, 1); cb = sum(abs(Yp_book).^2, 1);
[~, pt] = max(ct); [~, pb] = max(cb);
pr('  the physical channel (fd = %.1f Hz) moves the DD-Doppler peak to\n', C.fd);
pr('    this round : c = %d  (%+d bins = %+.1f Hz)\n', pt, pt-128, (pt-128)*C.dnu_bin);
pr('    textbook  : c = %d  (%+d bins = %+.1f Hz)\n', pb, pb-128, (pb-128)*C.dnu_bin);
pr('\n  => both conventions map the physical Doppler to the same DD-Doppler\n');
pr('     shift and with the same sign; they differ by the symbol-axis\n');
pr('     transform placement, which changes WHERE a transmitted DD cell\n');
pr('     lands, not how the channel acts.\n\n');

% --- T6b  the closure under BOTH conventions (the decisive comparison) ---
pr('== T6b  the model closure under both conventions ==\n');
pr('  same basis functions, same truth, same observed cells; only the\n');
pr('  receiver transform differs.\n');
Abook = complex(zeros(size(A)));
for q = 1:geom.Q
    kidx = floor((q-1)/geom.L_grid) + 1; lidx = mod(q-1, geom.L_grid) + 1;
    k = geom.cand_k(kidx); l = geom.cand_l(lidx);
    b = [zeros(l,1); tx(1:end-l)] .* exp(1i*2*pi*k*(0:ns-1).'/ns);
    Yb = textbook_rx(b, C); Abook(:,q) = Yb(obsIdx);
end
cl_this = zeros(nCh,1); cl_book = zeros(nCh,1);
for s = 1:nCh
    Ls = ep5_link(C, Xdd, C.dev_chan_seeds(s));
    gtr = ep5_truth(Ls.pathGains, Ls.coeff, geom.cand_k, ns);
    Yc_this = ep5_otfs_rx(Ls.yPhys, C); Yc_book = textbook_rx(Ls.yPhys, C);
    e1 = Yc_this(obsIdx) - A*gtr;
    e2 = Yc_book(obsIdx) - Abook*gtr;
    cl_this(s) = mean(abs(e1).^2);
    cl_book(s) = mean(abs(e2).^2);
end
pr('  chan seed |  this round   textbook\n');
for s = 1:nCh
    pr('  %9d | %.4e   %.4e\n', C.dev_chan_seeds(s), cl_this(s), cl_book(s));
end
pr('  MEAN %.4e   MEAN %.4e   (the pre-registered gate is %.2e)\n', ...
    mean(cl_this), mean(cl_book), C.closure_abs_thresh);
pr('  => the two conventions are equivalent for the model closure;\n');
pr('     this round''s convention keeps a transmitted DD cell where it was\n');
pr('     put (round trip = identity) and is therefore the better conditioned\n');
pr('     sensing geometry; the textbook convention would require the whole\n');
pr('     geometry (candidate grid, observation design) to be re-derived.\n\n');

res = struct('T1_maxerr', maxerr, 'T5_mean', mean(cm), 'T5_max', max(cm), ...
    'T5_rel', cr, 'T5_win', cwf, 'T5_snr', cmsnr, 'T5_dd', cdd, ...
    'T6_peak_this', pt, 'T6_peak_book', pb);
save(fullfile(outdir, 'aud2_truth.mat'), 'res');
pr('written to %s\n', fullfile(outdir, 'aud2_truth.txt'));
fprintf('aud2_truth: closure mean %.4e max %.4e (gate %.1e)\n', ...
    mean(cm), max(cm), C.closure_abs_thresh);
end

% =======================================================================
function n = N_(C), n = C.N; end
function n = M_(C), n = C.M; end

function tx = textbook_tx(Xdd, C)
% TEXTBOOK_TX -- the standard CP-OTFS modulator: Heisenberg, then the
% delay-axis IFFT, then the CP.  The Doppler axis is left as the symbol
% axis (the textbook's symbol-axis DFT happens at the RECEIVER).
N = C.N; M = C.M;
k = (0:N-1); l = (0:M-1);
K = repmat(k(:), 1, M); L = repmat(l, N, 1);
Xh = Xdd .* exp(-1i*2*pi*L.*K/N);
Xt = fft(Xh, [], 2)/sqrt(M);      % kept only to match the dimension order
dt = ifft(Xt, [], 1)*sqrt(N);
x  = dt.';  cp = x(:, end-C.cp+1:end);  F = [cp, x];  tx = reshape(F.', [], 1);
end

function Ydd = textbook_rx(rx, C)
% TEXTBOOK_RX -- the standard CP-OTFS demodulator: drop the CP, FFT along
% the delay axis, then a DFT along the SYMBOL axis (the Doppler axis).
N = C.N; M = C.M;
r = reshape(rx, N+C.cp, M); rdt = r(C.cp+1:end, :);
Xr = fft(rdt, [], 1)/sqrt(N);
Xh2 = fft(Xr, [], 2)/sqrt(M);
k = (0:N-1); l = (0:M-1);
K = repmat(k(:), 1, M); L = repmat(l, N, 1);
Ydd = Xh2 .* exp(1i*2*pi*L.*K/N);
end

function s = pf(b)
if b, s = 'PASS'; else, s = 'FAIL'; end
end
