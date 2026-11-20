function ep5_diag_truth()
% EP5_DIAG_TRUTH -- measurements that fix the frozen geometry and the truth.
%
% Measured on the physical EVA DD template T (response of a unit pilot at the
% reference cell (a_c,m_c)):
%   (1) Doppler-axis energy profile of T      -> K_grid
%   (2) Delay-axis energy profile of T         -> L_grid
%   (3) activity of the truth on candidate grids
%   (4) normalised autocorrelation of the truth ALONG DELAY vs ALONG DOPPLER
%       (this is the structure the frozen arms may couple)
%   (5) closure residual + A conditioning + observed level for the design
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
fprintf('EP5 truth diag: ref cell (%d,%d)  closure thr %.2e  (sigma2@30dB=%.1e)\n', ...
    a_c, m_c, THR, C.sigma2_30dB);

T = resp(unit_pilot(a_c, m_c));
fprintf('||T||^2 = %.6e   peak |T| = %.4f\n', sum(abs(T(:)).^2), max(abs(T(:))));

% ---------------------------------------------------------------- (1) ------
pA = sum(abs(T).^2, 2);                       % energy per Doppler bin
kc = mod((1:N)' - a_c + N/2, N) - N/2;        % signed circular distance
[~, ipk] = max(pA);
fprintf('\n=== (1) Doppler profile (bin energy / peak bin) ===\n');
fprintf('  peak bin at k = %+d\n', kc(ipk));
for k = -14:14
    v = pA(mod(a_c + k, N) + 1);
    fprintf('   k=%+3d : %.6e  (%.4f of peak)\n', k, v, v/pA(ipk));
end
fprintf('  cumulative energy within |k|<=K :\n');
for K = [1 2 3 4 6 8 10 12 16 24]
    sel = abs(kc) <= K;
    fprintf('    |k|<=%2d : %.4f %%\n', K, 100*sum(pA(sel))/sum(pA));
end

% ---------------------------------------------------------------- (2) ------
pM = sum(abs(T).^2, 1);                       % energy per delay tap
tot = sum(pA);
fprintf('\n=== (2) Delay profile (cumulative energy) ===\n');
for L = [0 2 4 6 8 10 11 12 16 20 24]
    idx = mod(m_c + (0:L), M) + 1;
    fprintf('    lag<=%2d : %.4f %%   (taps %d)\n', L, 100*sum(pM(idx))/tot, L+1);
end

% ---------------------------------------------------------------- (3) ------
fprintf('\n=== (3) truth activity on candidate grids (k in [-Kv,Kv], lag in [0,Lmax]) ===\n');
for Kv = [4 6 8 12]
    for Lmax = [10 11 12 16]
        H = mask_template(T, a_c, m_c, Kv, Lmax);
        hv = H(:);  mx = max(abs(hv));
        e1 = nnz(abs(hv) > 0.01*mx);
        e10 = nnz(abs(hv) > 0.10*mx);
        fprintf('  Kv=%2d Lmax=%2d Q=%4d : energy kept %.4f%%  |h|>1%%peak %3d (%.1f%%)  |h|>10%%peak %3d (%.1f%%)\n', ...
            Kv, Lmax, numel(hv), 100*sum(abs(hv).^2)/sum(abs(T(:)).^2), ...
            e1, 100*e1/numel(hv), e10, 100*e10/numel(hv));
    end
end

% ---------------------------------------------------------------- (4) ------
fprintf('\n=== (4) normalised autocorrelation of the truth ===\n');
% along DELAY (fixed Doppler bin, shift in lag)
fprintf('  delay  shift l : mean_k  <T[k,l0]*, T[k,l0+l]> / <|T[k,l0]|^2>\n');
for l = 1:6
    num = 0; den = 0;
    for k = -12:12
        v = T(mod(a_c+k, N)+1, :);            % 1 x M row
        num = num + abs(v(1:end-l) * v(l+1:end).');
        den = den + sum(abs(v).^2);
    end
    fprintf('    l=%d : %.4f\n', l, real(num)/max(den,eps));
end
% along DOPPLER (fixed lag, shift in Doppler bin)
fprintf('  doppler shift k : mean_l  <T[k,l]*, T[k+dk,l]> / <|T[k,l]|^2>\n');
for dk = 1:6
    num = 0; den = 0;
    for l = 0:11
        v = T(:, mod(m_c+l, M)+1);             % N x 1 column
        num = num + abs(v(1:end-dk).' * v(dk+1:end));
        den = den + sum(abs(v).^2);
    end
    fprintf('    dk=%d : %.4f\n', dk, real(num)/max(den,eps));
end

% ---------------------------------------------------------------- (5) ------
fprintf('\n=== (5) closure / conditioning / level for candidate designs ===\n');
% design list: Rp, Sp, Kv, Ko, lmin, lmax  (Lmax = 11 fixed: lags 0..11)
designs = [ ...
    1  1  6  5   0  10 ; ...
    1  1  8  6   0  10 ; ...
    1  2  6  5   1  10 ; ...
    2  1  6  5   0  10 ; ...
    1  1  6  5   0  10 ];   % last row repeated -> fixed reference point
for ides = 1:size(designs,1)
    Rp = designs(ides,1); Sp = designs(ides,2);
    Kv = designs(ides,3); Ko = designs(ides,4);
    lmin = designs(ides,5); lmax = designs(ides,6);
    Lmax = 11;
    Xdd = pilot_block(a_c, m_c, Rp, Sp, C.pilot_seed);
    Ydd = resp(Xdd);
    H   = mask_template(T, a_c, m_c, Kv, Lmax);
    cand_k = (-Kv:Kv).';  cand_l = (0:Lmax).';
    obs_k = (-Ko:Ko).';   obs_l = (lmin:lmax).';
    [kqg, lqg] = ndgrid(cand_k, cand_l);   % k fastest within lag block
    kq = kqg(:);  lq = lqg(:);
    Ym  = dd_corr(Xdd, H, a_c, m_c);
    e   = Ydd(obs_idx(obs_k, obs_l)) - Ym(obs_idx(obs_k, obs_l));
    m2  = mean(abs(e).^2);
    rel = norm(e)/norm(Ydd(obs_idx(obs_k, obs_l)));
    A   = build_A(Xdd, obs_k, obs_l, kq, lq);
    yv  = A * H(cand_idx(cand_k, cand_l));
    sv  = svd(A);
    fprintf(['  Rp=%d Sp=%d Kv=%2d Ko=%2d lags[%d:%d] : P=%4d Q=%4d  ' ...
             'rel %.3e  mean|e|^2 %.3e %s  cond %.3e  |y|rms %.4e  SNRobs@30dB %.2f dB\n'], ...
        Rp, Sp, Kv, Ko, lmin, lmax, size(A,1), size(A,2), rel, m2, pf(m2<=THR), ...
        sv(1)/max(sv(end),eps), sqrt(mean(abs(yv).^2)), ...
        10*log10(mean(abs(yv).^2)/C.sigma2_30dB));
end

fprintf('\n=== (5b) pilot count / energy inflation reference ===\n');
for Rp = [0 1 2 3]
    for Sp = [0 1 2]
        Xdd = pilot_block(a_c, m_c, Rp, Sp, C.pilot_seed);
        Ydd = resp(Xdd);
        fprintf('   Rp=%d Sp=%d : K=%2d pilots, total pilot energy %2d, ||Ydd||^2=%.4f\n', ...
            Rp, Sp, nnz(Xdd), nnz(Xdd), sum(abs(Ydd(:)).^2));
    end
end
end

% =======================================================================
function s = pf(ok)
    if ok, s = 'PASS'; else, s = 'FAIL'; end
end

function Y = resp(Xdd)
    C = ep5_config();
    L = ep5_link(C, Xdd, C.dev_chan_seeds(1));
    Y = L.Ydd;
end

function X = unit_pilot(a, m)
    C = ep5_config();
    X = complex(zeros(C.N, C.M));  X(a, m) = 1;
end

function X = pilot_block(a_c, m_c, Rp, Sp, seed)
    C = ep5_config();
    rs = RandStream('mt19937ar','Seed',seed);
    X = complex(zeros(C.N, C.M));
    ph = randi(rs, [0 3], 2*Rp+1, 2*Sp+1);
    for ir = 1:2*Rp+1
        for is = 1:2*Sp+1
            X(a_c-Rp+ir-1, m_c-Sp+is-1) = exp(1i*(pi/4 + pi/2*ph(ir,is)));
        end
    end
end

function Y = dd_corr(X, T, a_ref, m_ref)
    N = size(T,1); M = size(T,2);
    Y = complex(zeros(N, M));
    [sa, sm] = find(abs(X) > 0);
    for i = 1:numel(sa)
        Y = Y + X(sa(i), sm(i)) * circshift(T, [sa(i)-a_ref, sm(i)-m_ref]);
    end
end

function H = mask_template(T, a_c, m_c, Kv, Lmax)
    C = ep5_config(); N = C.N; M = C.M;
    H = complex(zeros(N, M));
    ia = mod(a_c + (-Kv:Kv), N) + 1;
    im = mod(m_c + (0:Lmax), M) + 1;
    H(ia, im) = T(ia, im);
end

function idx = obs_idx(ok, ol)
    C = ep5_config(); N = C.N; M = C.M;
    [ka, la] = ndgrid(ok(:), ol(:));
    ia = mod(64 + ka(:), N) + 1;
    im = mod(60 + la(:), M) + 1;
    idx = sub2ind([N M], ia, im);
end

function idx = cand_idx(ck, cl)
    C = ep5_config(); N = C.N; M = C.M;
    [ka, la] = ndgrid(ck(:), cl(:));
    ia = mod(64 + ka(:), N) + 1;
    im = mod(60 + la(:), M) + 1;
    idx = sub2ind([N M], ia, im);
end

function A = build_A(X, obs_k, obs_l, kq, lq)
% kq,lq : candidate coordinates in the SAME flat order as cand_idx (pairs)
N = size(X,1); M = size(X,2);
P = numel(obs_k); Q = numel(kq);
A = complex(zeros(P, Q));
for p = 1:P
    ra = mod(obs_k(p) - kq, N) + 1;
    rl = mod(obs_l(p) - lq, M) + 1;
    A(p,:) = X(sub2ind([N M], ra(:), rl(:))).';
end
end
