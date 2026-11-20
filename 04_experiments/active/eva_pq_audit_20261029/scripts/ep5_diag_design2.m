function ep5_diag_design2()
% EP5_DIAG_DESIGN2 -- freeze the sensing geometry for the P<Q five-arm round.
%
% (2) a design sweep: closure residual, A conditioning, observed level,
%     captured truth energy, activity.  The pilot region is derived
%     automatically as the difference set {p - q} that has to be covered for
%     every candidate to be observable from some observation cell.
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
fprintf('EP5 design2: ref cell (%d,%d)  closure thr %.2e  sigma2@30dB %.1e\n', ...
    a_c, m_c, THR, C.sigma2_30dB);

X = complex(zeros(N, M)); X(a_c, m_c) = 1;
L = ep5_link(C, X, C.dev_chan_seeds(1));
T = L.Ydd;

%% -------------------------------------------------------------- (2) -------
% design rows: Kv l1 Ko o0 o1 dens excl0   (candidate lags are 0..l1)
designs = [ ...
    8  16   7   4  13  0.30  1 ; ...
    8  16   7   6  11  0.30  1 ; ...
    8  12   6   4   9  0.30  1 ; ...
    6  13   6   4   9  0.30  1 ; ...
    6  13   5   4   9  0.30  1 ; ...
    8  16   7   4  13  0.60  1 ; ...
    8  16   7   4  13  0.30  0 ; ...
    8  16   7   4  13  0.15  1 ; ...
   10  16   8   4  12  0.30  1 ; ...
    8  20   7   4  15  0.30  1 ];
fprintf('\n=== (2) design sweep (chan seed %d) ===\n', C.dev_chan_seeds(1));
best = [];
for id = 1:size(designs,1)
    D = designs(id,:);
    [A, Xdd, cq, op, icq] = build_design(C, a_c, m_c, D, C.pilot_seed);
    h = T(icq);
    Lp = ep5_link(C, Xdd, C.dev_chan_seeds(1));
    Ydd = Lp.Ydd;
    [ia, im] = obs_cells(a_c, m_c, D(3), D(4):D(5));
    yobs = Ydd(sub2ind([N M], ia, im));
    ymod = A * h;
    e = yobs - ymod;
    m2 = mean(abs(e).^2);
    rel = norm(e)/max(norm(yobs), eps);
    sv = svd(A);
    nrm = sum(sv > sv(1)*1e-10);
    cap = sum(abs(h).^2)/sum(abs(T(:)).^2);
    mx = max(abs(h));
    act1 = nnz(abs(h) > 0.01*mx);
    fprintf(['  D%d Kv=%2d l[0:%2d] Ko=%d o[%2d:%2d] dens=%.2f x0=%d | ' ...
             'P=%3d Q=%3d npil=%3d | rel %.2e  m|e|^2 %.2e %s | cond %.2e rank %d ' ...
             'mean|A|=%.3f | yrms %.4e SNRobs@30 %.2f dB | keep %.2f%% act %d\n'], ...
        id, D(1), D(2), D(3), D(4), D(5), D(6), D(7), ...
        size(A,1), size(A,2), nnz(Xdd), rel, m2, pf(m2 <= THR), ...
        sv(1)/max(sv(end), eps), nrm, mean(abs(A(:))), ...
        sqrt(mean(abs(ymod).^2)), 10*log10(mean(abs(ymod).^2)/C.sigma2_30dB), ...
        100*cap, act1);
end

%% -------------------------------------------------------------- (3) -------
fprintf('\n=== (3) DD-domain noise variance / whiteness ===\n');
D = designs(1,:);
[A, Xdd] = build_design(C, a_c, m_c, D, C.pilot_seed);
Lp = ep5_link(C, Xdd, C.dev_chan_seeds(1));
Yclean = Lp.Ydd;
for snr = [0 30]
    s2 = C.sigma2_of(snr);
    rs = RandStream('mt19937ar','Seed',C.dev_noise_base+snr);
    w = sqrt(s2/2)*(randn(rs, C.ns, 1) + 1i*randn(rs, C.ns, 1));
    Yn = ep5_otfs_rx(Lp.yPhys + w, C);
    nd = Yn - Yclean;
    fprintf('  SNR_ref %2d dB : sigma2=%.3e  var(DD noise) mean %.6e (ratio %.4f)\n', ...
        snr, s2, mean(abs(nd(:)).^2), mean(abs(nd(:)).^2)/s2);
    n1 = nd(1:end-1,:); n2 = nd(2:end,:);
    c1 = abs(sum(n1(:).*n2(:)))/sqrt(sum(abs(n1(:)).^2)*sum(abs(n2(:)).^2));
    m1 = nd(:,1:end-1); m2 = nd(:,2:end);
    c2 = abs(sum(m1(:).*m2(:)))/sqrt(sum(abs(m1(:)).^2)*sum(abs(m2(:)).^2));
    fprintf('               corr lag1 doppler %.3e  lag1 delay %.3e\n', c1, c2);
end

%% -------------------------------------------------------------- (4) -------
fprintf('\n=== (4) closure stability of D1 over 5 channel seeds ===\n');
D = designs(1,:);
[A, Xdd, cq, op, icq] = build_design(C, a_c, m_c, D, C.pilot_seed);
h = T(icq);
[ia, im] = obs_cells(a_c, m_c, D(3), D(4):D(5));
for cs = C.dev_chan_seeds(1:5)
    Lp = ep5_link(C, Xdd, cs);
    yobs = Lp.Ydd(sub2ind([N M], ia, im));
    e = yobs - A*h;
    fprintf('  chan seed %d : rel %.3e  mean|e|^2 %.3e %s\n', cs, ...
        norm(e)/norm(yobs), mean(abs(e).^2), pf(mean(abs(e).^2) <= THR));
end

%% -------------------------------------------------------------- (5) -------
fprintf('\n=== (5) truth activity + autocorrelation on the D1 candidate grid ===\n');
D = designs(1,:);
[A, Xdd, cq, op, icq] = build_design(C, a_c, m_c, D, C.pilot_seed);
h = T(icq);
mx = max(abs(h));
fprintf('  Q=%d  |h|>1%%peak %d (%.2f%%)  |h|>10%%peak %d  energy kept %.3f%%\n', ...
    numel(h), nnz(abs(h)>0.01*mx), 100*nnz(abs(h)>0.01*mx)/numel(h), ...
    nnz(abs(h)>0.10*mx), 100*sum(abs(h).^2)/sum(abs(T(:)).^2));
kk = cq(:,1); ll = cq(:,2);
for dl = 1:3
    n1 = 0; d1 = 0;
    for k = unique(kk).'
        idx = find(kk == k);
        v = h(idx); v = v - mean(v);
        if numel(v) > dl
            n1 = n1 + abs(v(1:end-dl)*v(dl+1:end).');
            d1 = d1 + sum(abs(v).^2);
        end
    end
    fprintf('  delay corr  lag %d : %.4f\n', dl, real(n1)/max(d1,eps));
end
for dk = 1:3
    n1 = 0; d1 = 0;
    for l = unique(ll).'
        idx = find(ll == l);
        v = h(idx); v = v - mean(v);
        if numel(v) > dk
            n1 = n1 + abs(v(1:end-dk).'*v(dk+1:end));
            d1 = d1 + sum(abs(v).^2);
        end
    end
    fprintf('  doppler corr shift %d : %.4f\n', dk, real(n1)/max(d1,eps));
end
end

% =======================================================================
function s = pf(ok)
    if ok, s = 'PASS'; else, s = 'FAIL'; end
end

function [A, Xdd, cq, op, icq] = build_design(C, a_c, m_c, D, seed)
% D = [Kv l1 Ko o0 o1 dens excl0]
N = C.N; M = C.M;
Kv = D(1); l1 = D(2); Ko = D(3); o0 = D(4); o1 = D(5);
dens = D(6); excl0 = D(7);

% ---- pilot region: the difference set that must be covered -------------
Da = Ko + Kv;
Dm = max(abs(o0 - l1), abs(o1 - 0));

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

% ---- candidate coordinates: PRODUCTION order (k slow, lag fast) --------
ck = (-Kv:Kv).';  cl = (0:l1).';
[lq, kq] = ndgrid(cl, ck);
cq = [kq(:) lq(:)];
Q = size(cq,1);

% ---- observation coordinates -------------------------------------------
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

% absolute candidate cell indices (for the truth lookup)
ica = mod(a_c + cq(:,1), N) + 1;
icm = mod(m_c + cq(:,2), M) + 1;
icq = sub2ind([N M], ica, icm);
end

function [ia, im] = obs_cells(a_c, m_c, Ko, ol)
C = ep5_config(); N = C.N; M = C.M;
[ka, la] = ndgrid((-Ko:Ko).', ol(:));
ia = mod(a_c + ka(:), N) + 1;
im = mod(m_c + la(:), M) + 1;
end
