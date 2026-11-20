function ep5_diag_design()
% EP5_DIAG_DESIGN -- freeze the sensing geometry for the P<Q five-arm round.
%
% Measured here:
%   (1) the physical tap profile vs the DD delay profile  -> the delay offset
%   (2) a design sweep: closure residual, A conditioning, observed level,
%       captured truth energy, activity
%   (3) the DD-domain noise variance / whiteness  (the arms' sigma2 contract)
%
% Closure metric (pre-registered): mean |e|^2 over the observed cells <= 1e-4
%   = 10% of sigma2 at 30 dB.
%
% 2026-10-29
here = fileparts(mfilename('fullpath'));
addpath(fullfile(here, '..', 'src'));
C = ep5_config(); N = C.N; M = C.M;
a_c = 64;  m_c = 60;
THR = C.closure_abs_thresh;
fprintf('EP5 design diag: ref cell (%d,%d)  closure thr %.2e  sigma2@30dB %.1e\n', ...
    a_c, m_c, THR, C.sigma2_30dB);

%% -------------------------------------------------------------- (1) -------
X = complex(zeros(N, M)); X(a_c, m_c) = 1;
L = ep5_link(C, X, C.dev_chan_seeds(1));
T = L.Ydd;
pM = sum(abs(T).^2, 1);
fprintf('\n=== (1) physical tap profile vs DD delay profile ===\n');
[~, imx] = max(pM);
fprintf('  FIR length %d   DD peak m = %d (lag %+d)\n', size(L.g, 2), imx, imx - m_c);
fprintf('  lag :   tap mean|g|^2      DD profile\n');
for lag = 0:min(size(L.g,2)-1, 18)
    fprintf('   %3d :  %.6e      %.6e\n', lag, mean(abs(L.g(:,lag+1)).^2), pM(mod(m_c+lag, M)+1));
end
fprintf('  per-path (nominal delay -> measured peak tap):\n');
for ip = 1:numel(C.path_delay_ns)
    grow = abs(L.pathGains(:,ip)).*L.coeff(ip,:);
    gp = mean(abs(grow).^2, 1);
    [~, ix] = max(gp);
    fprintf('    path %d : %5.0f ns (%5.3f smp) -> peak tap %2d   mean|pathGain|^2 %.4e\n', ...
        ip, C.path_delay_ns(ip), C.path_delay_ns(ip)*1e-9*C.Fs, ix-1, ...
        mean(abs(L.pathGains(:,ip)).^2));
end

%% -------------------------------------------------------------- (2) -------
% design rows: Kv l0 l1 Ko o0 o1 Da Dm dens excl0
designs = [ ...
    8  4 15  7  4 11  15  7  0.30  1 ; ...
    8  4 15  7  4 11  15  7  0.60  1 ; ...
    8  4 15  7  4 11  15  7  0.30  0 ; ...
    8  4 15  6  4 10  14  6  0.30  1 ; ...
   10  3 16  8  4 12  18  8  0.30  1 ; ...
    6  4 15  5  4 10  11  6  0.30  1 ; ...
    8  4 15  7  4 11  15  7  0.15  1 ; ...
    8  5 14  7  5 10  15  6  0.30  1 ; ...
    8  4 15  7  4 11  15  7  0.45  1 ];
fprintf('\n=== (2) design sweep (seed %d) ===\n', C.dev_chan_seeds(1));
for id = 1:size(designs,1)
    D = designs(id,:);
    [A, h, Xdd, ck, cl, ok_, ol] = build_design(C, a_c, m_c, D, C.pilot_seed);
    Lp = ep5_link(C, Xdd, C.dev_chan_seeds(1));
    Ydd = Lp.Ydd;
    [ia, im] = obs_cells(a_c, m_c, ok_, ol);
    yobs = Ydd(sub2ind([N M], ia, im));
    ymod = A * h;
    e = yobs - ymod;
    m2 = mean(abs(e).^2);
    rel = norm(e)/max(norm(yobs), eps);
    sv = svd(A);
    tolrank = sv(1)*1e-10;
    nrm = sum(sv > tolrank);
    cap = sum(abs(h).^2)/sum(abs(T(:)).^2);
    mx = max(abs(h));
    act1 = nnz(abs(h) > 0.01*mx);
    fprintf(['  D%d Kv=%2d l[%d:%d] Ko=%d o[%d:%d] Da=%2d Dm=%d dens=%.2f x0=%d | ' ...
             'P=%3d Q=%3d npil=%3d | rel %.2e  m|e|^2 %.2e %s | cond %.2e rank %d ' ...
             'mean|A|=%.3f | yrms %.4e SNRobs@30 %.2f dB | keep %.2f%% act %d\n'], ...
        id, D(1), D(2), D(3), D(4), D(5), D(6), D(7), D(8), D(9), D(10), ...
        size(A,1), size(A,2), nnz(Xdd), rel, m2, pf(m2 <= THR), ...
        sv(1)/max(sv(end), eps), nrm, mean(abs(A(:))), ...
        sqrt(mean(abs(ymod).^2)), 10*log10(mean(abs(ymod).^2)/C.sigma2_30dB), ...
        100*cap, act1);
end

%% -------------------------------------------------------------- (3) -------
fprintf('\n=== (3) DD-domain noise variance / whiteness ===\n');
D = designs(1,:);
[A, h, Xdd] = build_design(C, a_c, m_c, D, C.pilot_seed);
Lp = ep5_link(C, Xdd, C.dev_chan_seeds(1));
Yclean = Lp.Ydd;
for snr = [0 30]
    s2 = C.sigma2_of(snr);
    rs = RandStream('mt19937ar','Seed',C.dev_noise_base+snr);
    w = sqrt(s2/2)*(randn(rs, C.ns, 1) + 1i*randn(rs, C.ns, 1));
    Yn = ep5_otfs_rx(Lp.yPhys + w, C);
    nd = Yn - Yclean;
    fprintf('  SNR_ref %2d dB : sigma2=%.3e  var(DD noise) mean %.6e  (ratio %.4f)\n', ...
        snr, s2, mean(abs(nd(:)).^2), mean(abs(nd(:)).^2)/s2);
    % off-cell correlation (lag 1 in each axis)
    n1 = nd(1:end-1,:); n2 = nd(2:end,:);
    c1 = abs(sum(n1(:).*n2(:)))/sqrt(sum(abs(n1(:)).^2)*sum(abs(n2(:)).^2));
    m1 = nd(:,1:end-1); m2 = nd(:,2:end);
    c2 = abs(sum(m1(:).*m2(:)))/sqrt(sum(abs(m1(:)).^2)*sum(abs(m2(:)).^2));
    fprintf('               corr lag1 doppler %.3e  lag1 delay %.3e\n', c1, c2);
end

%% -------------------------------------------------------------- (4) -------
fprintf('\n=== (4) closure stability of D1 over 5 channel seeds ===\n');
D = designs(1,:);
[A, h, Xdd] = build_design(C, a_c, m_c, D, C.pilot_seed);
[ia, im] = obs_cells(a_c, m_c, D(4), D(5):D(6));
for cs = C.dev_chan_seeds(1:5)
    Lp = ep5_link(C, Xdd, cs);
    yobs = Lp.Ydd(sub2ind([N M], ia, im));
    e = yobs - A*h;
    fprintf('  chan seed %d : rel %.3e  mean|e|^2 %.3e %s\n', cs, ...
        norm(e)/norm(yobs), mean(abs(e).^2), pf(mean(abs(e).^2) <= THR));
end
end

% =======================================================================
function s = pf(ok)
    if ok, s = 'PASS'; else, s = 'FAIL'; end
end

function [A, h, Xdd, ck, cl, ok_, ol] = build_design(C, a_c, m_c, D, seed)
% D = [Kv l0 l1 Ko o0 o1 Da Dm dens excl0]
N = C.N; M = C.M;
Kv = D(1); l0 = D(2); l1 = D(3); Ko = D(4); o0 = D(5); o1 = D(6);
Da = D(7); Dm = D(8); dens = D(9); excl0 = D(10);

rs = RandStream('mt19937ar','Seed',seed);
offs = [];
for dm = -Dm:Dm
    for da = -Da:Da
        offs = [offs; da dm]; %#ok<AGROW>
    end
end
if excl0 == 1
    cand = offs(any(offs ~= 0, 2), :);
else
    cand = offs;
end
np = max(1, round(dens*size(cand,1)));
sel = randperm(rs, size(cand,1), min(np, size(cand,1)));
off = cand(sel, :);
ph = randi(rs, [0 3], size(off,1), 1);
Xdd = complex(zeros(N, M));
for i = 1:size(off,1)
    a = mod(a_c+off(i,1), N) + 1;  m = mod(m_c+off(i,2), M) + 1;
    Xdd(a, m) = exp(1i*(pi/4 + pi/2*ph(i)));
end

% candidate coordinates: PRODUCTION order (k slow, lag fast) = cand_grid_local
ck = (-Kv:Kv).';  cl = (l0:l1).';
Lg = numel(cl);
[lq, kq] = ndgrid(cl, ck);
cq = [kq(:) lq(:)];
Q = size(cq,1);

ok_ = (-Ko:Ko).';  ol = (o0:o1).';
[lo, ko] = ndgrid(ol, ok_);
op = [ko(:) lo(:)];
P = size(op,1);

A = complex(zeros(P, Q));
for p = 1:P
    ra = mod(op(p,1) - cq(:,1), N) + 1;
    rl = mod(op(p,2) - cq(:,2), M) + 1;
    A(p,:) = Xdd(sub2ind([N M], ra(:), rl(:))).';
end
end

function [ia, im] = obs_cells(a_c, m_c, Ko, ol)
C = ep5_config(); N = C.N; M = C.M;
[ka, la] = ndgrid((-Ko:Ko).', ol(:));
ia = mod(a_c + ka(:), N) + 1;
im = mod(m_c + la(:), M) + 1;
end
