function ep5_diag_design3()
% EP5_DIAG_DESIGN3 -- freeze the sensing geometry for the P<Q five-arm round.
%
% DESIGN FAMILY (derived from the measured DD-template properties)
%   The DD template T (response of a unit pilot at the reference cell) is
%   EXACTLY circularly shift-invariant in the DOPPLER direction
%   (rel resid 3e-16) and only approximately so in DELAY
%   (3.2e-4 per sample, from the CP cut).
%
%   => model:  y[p] = sum_q A[p,q] h[q],  A[p,q] = Xdd(ref + p - q)
%      with h[q] = T(candidate cell).
%   => "no leakage": every template point seen by an observed cell must lie
%      inside the candidate rectangle:
%            Kv = Ko + Dpa ,  o0 = Dpm ,  o1 = Lmax - Dpm
%      with the pilot offset set  Pi = [-Dpa,Dpa] x [-Dpm,Dpm]  (dense).
%      Then every candidate is observable and no template energy outside the
%      candidate grid reaches the observed cells, so the ONLY model error is
%      the delay-direction non-stationarity.
%
% CLOSURE METRIC (pre-registered): mean |e|^2 over the observed cells
%   <= 1e-4  = 10% of sigma2 at 30 dB.
%
% 2026-10-29
here = fileparts(mfilename('fullpath'));
addpath(fullfile(here, '..', 'src'));
C = ep5_config(); N = C.N; M = C.M;
a_c = 64;  m_c = 60;
THR = C.closure_abs_thresh;
fprintf('EP5 design3: ref cell (%d,%d)  closure thr %.2e  sigma2@30dB %.1e\n', ...
    a_c, m_c, THR, C.sigma2_30dB);

X0 = complex(zeros(N, M)); X0(a_c, m_c) = 1;
L0 = ep5_link(C, X0, C.dev_chan_seeds(1));
T = L0.Ydd;

%% -------------------------------------------------------------- (1) -------
% design rows: Ko Dpa Dpm Lmax
designs = [ ...
    8  1  4  16 ; ...
    6  1  4  16 ; ...
    8  2  4  16 ; ...
    8  3  4  16 ; ...
    8  4  4  16 ; ...
    8  1  3  16 ; ...
    8  1  6  16 ; ...
    8  2  6  16 ; ...
    8  1  4  12 ; ...
    8  2  4  20 ; ...
   10  1  4  16 ; ...
   12  1  4  16 ; ...
    4  1  4  16 ; ...
    8  0  4  16 ; ...
   14  2  4  16 ];
fprintf('\n=== (1) design sweep (chan seed %d) ===\n', C.dev_chan_seeds(1));
fprintf(['  id Ko Dpa Dpm Lmax |   P    Q  npil P/Q  | rel     m|e|^2  ok  | ' ...
         'cond    rank | mean|y|^2  SNRobs@30 | keep%%  act1%%  act10%%\n']);
for id = 1:size(designs,1)
    D = designs(id,:);
    [A, Xdd, cq, op, icq] = build_design(C, a_c, m_c, D, C.pilot_seed);
    h = T(icq);
    Lp = ep5_link(C, Xdd, C.dev_chan_seeds(1));
    Ydd = Lp.Ydd;
    [ia, im] = obs_cells(a_c, m_c, D(1), D(3):(D(4)-D(3)));
    yobs = Ydd(sub2ind([N M], ia, im));
    ymod = A * h;
    e = yobs - ymod;
    m2 = mean(abs(e).^2);
    rel = norm(e)/max(norm(yobs), eps);
    sv = svd(A);
    nrm = sum(sv > sv(1)*1e-10);
    cap = sum(abs(h).^2)/sum(abs(T(:)).^2);
    mx = max(abs(h));
    a1 = nnz(abs(h) > 0.01*mx); a10 = nnz(abs(h) > 0.10*mx);
    y2 = mean(abs(yobs).^2);
    fprintf(['  %2d %2d %3d %3d %4d | %4d %4d %4d %.2f | %.2e %.2e %s | ' ...
             '%.2e %4d | %.4e  %6.2f | %5.2f %5.1f %5.1f\n'], ...
        id, D(1), D(2), D(3), D(4), size(A,1), size(A,2), nnz(Xdd), ...
        size(A,1)/size(A,2), rel, m2, pf(m2 <= THR), ...
        sv(1)/max(sv(end), eps), nrm, y2, ...
        10*log10(y2/C.sigma2_30dB), 100*cap, ...
        100*a1/numel(h), 100*a10/numel(h));
end

%% -------------------------------------------------------------- (2) -------
% the truth profile and the autocorrelation on the D1 candidate grid
fprintf('\n=== (2) truth profile on the D1 candidate grid ===\n');
D = designs(1,:);
[A, Xdd, cq, op, icq] = build_design(C, a_c, m_c, D, C.pilot_seed);
h = T(icq);
mx = max(abs(h));
fprintf('  Q=%d  energy kept %.3f%%  |h|>1%%peak %d (%.1f%%)  |h|>10%%peak %d (%.1f%%)  |h|>50%%peak %d\n', ...
    numel(h), 100*sum(abs(h).^2)/sum(abs(T(:)).^2), ...
    nnz(abs(h)>0.01*mx), 100*nnz(abs(h)>0.01*mx)/numel(h), ...
    nnz(abs(h)>0.10*mx), 100*nnz(abs(h)>0.10*mx)/numel(h), nnz(abs(h)>0.50*mx));
% magnitude profile: fraction of the truth energy carried by the strongest cells
[~, ord] = sort(abs(h), 'descend');
cum = cumsum(abs(h(ord)).^2)/sum(abs(h).^2);
for fr = [0.01 0.05 0.10 0.20 0.50]
    nneed = find(cum >= fr, 1, 'first');
    fprintf('  %.0f%% of the truth energy needs %d cells (%.1f%% of Q)\n', ...
        100*fr, nneed, 100*nneed/numel(h));
end
kk = cq(:,1); ll = cq(:,2);
fprintf('  autocorrelation along DELAY (fixed Doppler row, lag shift):\n');
for dl = 1:4
    n1 = 0; d1 = 0;
    for k = unique(kk).'
        idx = find(kk == k);
        v = h(idx); v = v - mean(v);
        if numel(v) > dl
            n1 = n1 + abs(v(1:end-dl) * v(dl+1:end).');
            d1 = d1 + sum(abs(v).^2);
        end
    end
    fprintf('    lag %d : %.4f\n', dl, real(n1)/max(d1,eps));
end
fprintf('  autocorrelation along DOPPLER (fixed lag column, Doppler shift):\n');
for dk = 1:4
    n1 = 0; d1 = 0;
    for l = unique(ll).'
        idx = find(ll == l);
        v = h(idx); v = v - mean(v);
        if numel(v) > dk
            n1 = n1 + abs(v(1:end-dk).' * v(dk+1:end));
            d1 = d1 + sum(abs(v).^2);
        end
    end
    fprintf('    shift %d : %.4f\n', dk, real(n1)/max(d1,eps));
end

%% -------------------------------------------------------------- (3) -------
% the model error decomposition: truncation (must be 0) vs stationarity
fprintf('\n=== (3) model error decomposition on D1 ===\n');
[A, Xdd, cq, op, icq, off] = build_design(C, a_c, m_c, D, C.pilot_seed);
h = T(icq);
Lp = ep5_link(C, Xdd, C.dev_chan_seeds(1));
[ia, im] = obs_cells(a_c, m_c, D(1), D(3):(D(4)-D(3)));
yobs = Lp.Ydd(sub2ind([N M], ia, im));
% full-template prediction (no candidate truncation at all)
yfull = complex(zeros(size(yobs)));
for i = 1:size(off,1)
    ra = mod(a_c + op(:,1) - off(i,1), N) + 1;
    rl = mod(m_c + op(:,2) - off(i,2), M) + 1;
    yfull = yfull + Xdd(sub2ind([N M], ra, rl)) .* T(sub2ind([N M], ra, rl));
end
fprintf('  truncation error  (A*h vs full-template model): rel %.3e  mean|e|^2 %.3e\n', ...
    norm(A*h - yfull)/norm(yfull), mean(abs(A*h - yfull).^2));
fprintf('  stationarity error(full-template model vs physics): rel %.3e  mean|e|^2 %.3e %s\n', ...
    norm(yobs - yfull)/norm(yobs), mean(abs(yobs - yfull).^2), ...
    pf(mean(abs(yobs - yfull).^2) <= THR));

%% -------------------------------------------------------------- (4) -------
fprintf('\n=== (4) closure stability of D1 over 5 channel seeds ===\n');
for cs = C.dev_chan_seeds(1:5)
    Lp = ep5_link(C, Xdd, cs);
    yobs = Lp.Ydd(sub2ind([N M], ia, im));
    e = yobs - A*h;
    fprintf('  chan seed %d : rel %.3e  mean|e|^2 %.3e %s\n', cs, ...
        norm(e)/norm(yobs), mean(abs(e).^2), pf(mean(abs(e).^2) <= THR));
end

%% -------------------------------------------------------------- (5) -------
% diagnostic controls: how well can ANY estimator do on this geometry?
fprintf('\n=== (5) diagnostic controls (clean physical observation, D1) ===\n');
Lp = ep5_link(C, Xdd, C.dev_chan_seeds(1));
yobs = Lp.Ydd(sub2ind([N M], ia, im));
sig = abs(h) > 0.01*max(abs(h));            % "true" support (1% of peak)
fprintf('  support size %d of Q=%d\n', nnz(sig), numel(h));
for snr = [10 20 30]
    s2 = C.sigma2_of(snr);
    rs = RandStream('mt19937ar','Seed',C.dev_noise_base+snr);
    w = sqrt(s2/2)*(randn(rs, numel(yobs), 1) + 1i*randn(rs, numel(yobs), 1));
    yn = yobs + w;
    % (a) oracle support LS
    Ao = A(:, sig);
    ho = Ao \ yn;
    hh = zeros(size(h)); hh(sig) = ho;
    nm_or = norm(hh - h)^2/norm(h)^2;
    % (b) min-norm LS over all columns (no prior)
    hm = A' * ((A*A') \ yn);
    nm_mn = norm(hm - h)^2/norm(h)^2;
    fprintf('  SNR_ref %2d dB : oracle-support LS NMSE %8.2f dB | min-norm LS NMSE %8.2f dB\n', ...
        snr, 10*log10(nm_or), 10*log10(nm_mn));
end
end

% =======================================================================
function s = pf(ok)
    if ok, s = 'PASS'; else, s = 'FAIL'; end
end

function [A, Xdd, cq, op, icq, off] = build_design(C, a_c, m_c, D, seed)
% D = [Ko Dpa Dpm Lmax]   ->  Kv = Ko+Dpa, obs lags [Dpm, Lmax-Dpm]
N = C.N; M = C.M;
Ko = D(1); Dpa = D(2); Dpm = D(3); Lmax = D(4);
Kv = Ko + Dpa;

% ---- pilot offsets: dense rectangle -------------------------------------
off = [];
for da = -Dpa:Dpa
    for dm = -Dpm:Dpm
        off = [off; da dm]; %#ok<AGROW>
    end
end
rs = RandStream('mt19937ar','Seed',seed);
ph = randi(rs, [0 3], size(off,1), 1);
Xdd = complex(zeros(N, M));
for i = 1:size(off,1)
    a = mod(a_c + off(i,1), N) + 1;
    m = mod(m_c + off(i,2), M) + 1;
    Xdd(a, m) = exp(1i*(pi/4 + pi/2*ph(i)));
end

% ---- candidate coordinates: PRODUCTION order (k slow, lag fast) --------
ck = (-Kv:Kv).';  cl = (0:Lmax).';
[lq, kq] = ndgrid(cl, ck);
cq = [kq(:) lq(:)];
Q = size(cq,1);

% ---- observation coordinates (offsets) ----------------------------------
ok_ = (-Ko:Ko).';  ol = (Dpm:(Lmax-Dpm)).';
[lo, ko] = ndgrid(ol, ok_);
op = [ko(:) lo(:)];
P = size(op,1);

% ---- A[p,q] = Xdd(ref + obs_offset - cand_offset) ----------------------
A = complex(zeros(P, Q));
for p = 1:P
    ra = mod(a_c + op(p,1) - cq(:,1), N) + 1;
    rl = mod(m_c + op(p,2) - cq(:,2), M) + 1;
    A(p,:) = Xdd(sub2ind([N M], ra(:), rl(:))).';
end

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
