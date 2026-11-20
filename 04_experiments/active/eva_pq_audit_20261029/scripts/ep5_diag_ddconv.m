function ep5_diag_ddconv()
% EP5_DIAG_DDCONV -- decide the DD-domain sensing design from measurements.
%
% Model under test (DD correlation model):
%   pilot pattern Xdd (N x M, |X|=1 on the pilot cells), reference cell (a_c,m_c)
%   channel DD template T = physical DD response to a unit pilot at (a_c,m_c)
%   physical response:   Y[a,m] = sum_s Xdd[s] * T[a-s]
%   candidate h[q] = T[q] on the candidate grid (offsets from the reference)
%   => y_obs[p] = sum_q A[p,q] h[q],  A[p,q] = Xdd[p-q]        (TRUTH-FREE)
%
% Errors: (i) non-stationarity of T across pilot positions (LTV),
%         (ii) truncation of T to the candidate grid.
%
% Closure metric (pre-registered): mean |e|^2 over observed cells <= 1e-4
%   ( = 10% of sigma2 at 30 dB = 0.10 * 1e-3 ).
%
% 2026-10-29
here = fileparts(mfilename('fullpath'));
addpath(fullfile(here, '..', 'src'));
C = ep5_config(); N = C.N; M = C.M;

a_c = 64;  m_c = 60;          % reference cell (dim1 = Doppler, dim2 = delay)
THR = C.closure_abs_thresh;   % 1e-4
fprintf('EP5 diag: reference cell (%d,%d), seed %d, closure thr %.2e\n', ...
    a_c, m_c, C.dev_chan_seeds(1), THR);

% ---------------------------------------------------------------- T ------
T = resp(unit_pilot(a_c, m_c));
mx = max(abs(T(:)));
fprintf('\n=== template ||T||^2 = %.6e   peak |T| = %.4f\n', sum(abs(T(:)).^2), mx);
ia = find(any(abs(T) > 1e-9*mx, 2)).';
im = find(any(abs(T) > 1e-9*mx, 1)).';
fprintf('  support: a = %d..%d , m = %d..%d\n', ia(1), ia(end), im(1), im(end));

fprintf('\n=== (1) stationarity of the DD template ===\n');
for d = [1 2 3 6]
    T2 = resp(unit_pilot(a_c+d, m_c));
    Tc = circshift(T, [d, 0]);
    e  = norm(T2(:)-Tc(:))/norm(T2(:));
    fprintf('  Doppler shift d=%2d : rel resid %.4e\n', d, e);
end
for d = [1 2 4 8]
    T2 = resp(unit_pilot(a_c, m_c+d));
    Tc = circshift(T, [0, d]);
    e  = norm(T2(:)-Tc(:))/norm(T2(:));
    fprintf('  Delay   shift d=%2d : rel resid %.4e\n', d, e);
end

fprintf('\n=== (2) multi-pilot model residual (full template, no truncation) ===\n');
fprintf('  Rp  Sp  cells :  rel resid (all DD cells)\n');
for Rp = [0 1 2]
    for Sp = [0 1 2 4]
        Xdd = pilot_block(a_c, m_c, Rp, Sp, C.pilot_seed);
        Ydd = resp(Xdd);
        Ym  = dd_corr(Xdd, T, a_c, m_c);
        e   = norm(Ydd(:)-Ym(:))/norm(Ydd(:));
        fprintf('   %d   %d   %4d :  %.4e\n', Rp, Sp, nnz(Xdd), e);
    end
end

fprintf('\n=== (3) truncation residual on the OBSERVED cells ===\n');
fprintf('  (Ko = observation Doppler half-range, obs lag range = [lmin,lmax])\n');
for Rp = [0 1]
  for Sp = [1 2]
    Xdd = pilot_block(a_c, m_c, Rp, Sp, C.pilot_seed);
    Ydd = resp(Xdd);
    for Kv = [4 6 8 10 12]
      for Ko = [Kv]
        for Lmax = [12 16 24]
          for lmin = [Sp]
            lmax = Lmax - Sp;
            if lmax < lmin, continue; end
            H = mask_template(T, a_c, m_c, Kv, Lmax);
            obs = obs_cells(a_c, m_c, Ko, lmin, lmax);
            Ym = dd_corr(Xdd, H, a_c, m_c);
            e  = Ydd(obs) - Ym(obs);
            m2 = mean(abs(e).^2);
            rel = norm(e)/norm(Ydd(obs));
            fprintf('   Rp=%d Sp=%d Kv=%2d Ko=%2d Lmax=%2d obs=%3d : rel %.3e  mean|e|^2 %.3e  %s\n', ...
                Rp, Sp, Kv, Ko, Lmax, numel(obs), rel, m2, pf(m2<=THR));
          end
        end
      end
    end
  end
end

fprintf('\n=== (4) truth activity profile on the candidate grid ===\n');
for Kv = [6 8 12]
    for Lmax = [16 24]
        H = mask_template(T, a_c, m_c, Kv, Lmax);
        hv = H(:);
        thr = 1e-2 * max(abs(hv));
        fprintf('  Kv=%2d Lmax=%2d Q=%4d : energy kept %.4f%%  active(1%%) %d/%d (%.1f%%)  active(0.1%%) %d (%.1f%%)\n', ...
            Kv, Lmax, numel(hv), 100*sum(abs(hv).^2)/sum(abs(T(:)).^2), ...
            nnz(abs(hv)>thr), numel(hv), 100*nnz(abs(hv)>thr)/numel(hv), ...
            nnz(abs(hv)>0.1e-2*max(abs(hv))), 100*nnz(abs(hv)>0.1e-2*max(abs(hv)))/numel(hv));
    end
end

fprintf('\n=== (5) A conditioning and observed level (single pilot cell check) ===\n');
Xdd = pilot_block(a_c, m_c, 0, 2, C.pilot_seed);
for Ko = [4 6 8 12]
    for Lmax = [16 24]
        Kv = Ko;  lmin = 2;  lmax = Lmax-2;
        if lmax < lmin, continue; end
        H = mask_template(T, a_c, m_c, Kv, Lmax);
        A = build_A(Xdd, Ko, lmin, lmax, Kv, Lmax);
        sv = svd(A);
        yv = A*H(:);
        fprintf('   Ko=%2d Lmax=%2d P=%4d Q=%4d : cond %.3e  rank %d  |y| rms %.4e  SNR@30dB %.2f dB\n', ...
            Ko, Lmax, size(A,1), size(A,2), sv(1)/max(sv(end),eps), rank(A, sv(end)*1e-10), ...
            sqrt(mean(abs(yv).^2)), 10*log10(mean(abs(yv).^2)/C.sigma2_30dB));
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
% Y[a,m] = sum_s X[s] * R_s[a,m],  R_s[a,m] = T[a-(s.a-a_ref), m-(s.m-m_ref)]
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
    H(mod(a_c + (-Kv:Kv), N) + 1, mod(m_c + (0:Lmax), M) + 1) = ...
        T(mod(a_c + (-Kv:Kv), N) + 1, mod(m_c + (0:Lmax), M) + 1);
end

function idx = obs_cells(a_c, m_c, Ko, lmin, lmax)
    C = ep5_config(); N = C.N; M = C.M;
    [ka, ma] = ndgrid(-Ko:Ko, lmin:lmax);
    ia = mod(a_c + ka(:), N) + 1;
    im = mod(m_c + ma(:), M) + 1;
    idx = sub2ind([N M], ia, im);
end

function A = build_A(X, Ko, lmin, lmax, Kv, Lmax)
    N = size(X,1); M = size(X,2);
    [kp, lp] = ndgrid(-Ko:Ko, lmin:lmax);
    kp = kp(:);  lp = lp(:);
    P = numel(kp);
    [kq, lq] = ndgrid(-Kv:Kv, 0:Lmax);
    kq = kq(:);  lq = lq(:);
    Q = numel(kq);
    A = complex(zeros(P, Q));
    for p = 1:P
        ra = mod(kp(p) - kq, N) + 1;
        rm = mod(lp(p) - lq, M) + 1;
        A(p, :) = X(ra, rm).';
    end
end
