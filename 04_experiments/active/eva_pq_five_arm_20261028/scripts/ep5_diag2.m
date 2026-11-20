function ep5_diag2()
% EP5_DIAG2 -- decisive DD-operator diagnostics for the CP-OTFS chain.
%
%  (A) chain round trip with NO channel (must be the identity)
%  (B) effective path delays of the physical EVA channel (impulse test)
%  (C) DD operator, TIME-INVARIANT channel (fd = 0)   <- control
%  (D) DD operator, JAKES channel (fd = C.fd)        <- the physical case
%  (E) shift invariance of the DD operator, both channels
%  (F) single-path DD footprint, time-invariant (delay placement)
%  (G) single-path DD footprint, Jakes (Doppler spread vs theory)
%
% All pilots are single DD impulses so that the measured footprint IS the
% operator's response (a dense pilot convolves it with the grid).
%
% 2026-10-29
here = fileparts(mfilename('fullpath'));
addpath(fullfile(here, '..', 'src'));
C = ep5_config(); N = C.N; M = C.M; nPath = numel(C.path_delay_ns);

a_c = 64; m_c = 128;
X0 = complex(zeros(N, M)); X0(a_c, m_c) = 1;

% ===================================================================== (A)
fprintf('=== (A) chain round trip, no channel ===\n');
tx = ep5_otfs_tx(X0, C);
rx = ep5_otfs_rx(tx, C);
fprintf('  ||Rx(Tx(X))-X||/||X|| = %.3e   (identity expected ~1e-15)\n', ...
    norm(rx(:)-X0(:))/norm(X0(:)));

% ===================================================================== (B)
fprintf('\n=== (B) effective path delays (impulse through the physical channel) ===\n');
chTI = mkchan(C, 0, C.dev_chan_seeds(1));
xd = zeros(C.ns, 1); xd(1) = 1;
[~, pgd] = chTI(xd);
coeff = info(chTI).ChannelFilterCoefficients;
nf = size(coeff, 2);
for il = 1:nPath
    v = pgd(:, il).*filter(coeff(il, :), 1, xd);
    [~, im] = max(abs(v));
    a = abs(coeff(il, :)); idx = (0:nf-1);
    cen = sum(a.*idx)/sum(a);
    ef = sum(a.^2); ef2 = sum(a.^4)/ef;      % fraction of energy in the main tap
    fprintf(['  path %2d: spec %7.3f samp | FIR centroid %7.3f | impulse peak %4d samp' ...
             ' | main-tap energy frac %.3f\n'], ...
        il, C.path_delay_ns(il)*1e-9*C.Fs, cen, im-1, ef2);
end

% ===================================================================== (C)
fprintf('\n=== (C) DD operator, TIME-INVARIANT channel (fd = 0) ===\n');
Tti = resp_of(C, X0, 0, C.dev_chan_seeds(1));
report_T(C, Tti, a_c, m_c, 'TI');

% ===================================================================== (D)
fprintf('\n=== (D) DD operator, JAKES channel (fd = %.4f Hz) ===\n', C.fd);
Tjk = resp_of(C, X0, C.fd, C.dev_chan_seeds(1));
report_T(C, Tjk, a_c, m_c, 'JK');

% ===================================================================== (E)
fprintf('\n=== (E) shift invariance of the DD operator ===\n');
for d = [1 2 4]
    X1 = complex(zeros(N, M)); X1(mod(a_c+d-1, N)+1, m_c) = 1;
    T1 = resp_of(C, X1, 0, C.dev_chan_seeds(1));
    Tf = circshift(Tti, d, 1); Tb = circshift(Tti, -d, 1);
    f1 = norm(T1(:)-Tf(:))/norm(T1(:)); f2 = norm(T1(:)-Tb(:))/norm(T1(:));
    X2 = complex(zeros(N, M)); X2(a_c, mod(m_c+d-1, M)+1) = 1;
    T2 = resp_of(C, X2, 0, C.dev_chan_seeds(1));
    Tf = circshift(Tti, d, 2); Tb = circshift(Tti, -d, 2);
    f3 = norm(T2(:)-Tf(:))/norm(T2(:)); f4 = norm(T2(:)-Tb(:))/norm(T2(:));
    fprintf(['  TI  shift dim1 %+d : fwd %.3e bwd %.3e | dim2 %+d : fwd %.3e bwd %.3e' ...
             '  (0 => shift invariant)\n'], d, f1, f2, d, f3, f4);
end
for d = [1 2 4]
    X1 = complex(zeros(N, M)); X1(mod(a_c+d-1, N)+1, m_c) = 1;
    T1 = resp_of(C, X1, C.fd, C.dev_chan_seeds(1));
    Tf = circshift(Tjk, d, 1);
    f1 = norm(T1(:)-Tf(:))/norm(T1(:));
    X2 = complex(zeros(N, M)); X2(a_c, mod(m_c+d-1, M)+1) = 1;
    T2 = resp_of(C, X2, C.fd, C.dev_chan_seeds(1));
    Tf = circshift(Tjk, d, 2);
    f3 = norm(T2(:)-Tf(:))/norm(T2(:));
    fprintf('  JK  shift dim1 %+d : fwd %.3e | dim2 %+d : fwd %.3e\n', d, f1, d, f3);
end

% ===================================================================== (F)
fprintf('\n=== (F) single-path DD footprint, TIME-INVARIANT ===\n');
for tau_s = [0 1.19 4.19 9.6384]
    Y = single_path_resp(C, X0, tau_s, 0, C.dev_chan_seeds(1));
    fprintf('  -- tau = %.3f samples --\n', tau_s);
    report_T(C, Y, a_c, m_c, 'TI1');
end

% ===================================================================== (G)
fprintf('\n=== (G) single-path DD footprint, JAKES ===\n');
for tau_s = [0 9.6384]
    Y = single_path_resp(C, X0, tau_s, C.fd, C.dev_chan_seeds(1));
    fprintf('  -- tau = %.3f samples --\n', tau_s);
    report_T(C, Y, a_c, m_c, 'JK1');
end
fprintf('  theoretical Jakes support: fd*Tframe = %.3f cells (+-%.2f)\n', ...
    C.fd*C.frame_s, C.fd*C.frame_s/2);
fprintf('  candidate-grid Doppler span needed: |nu| <= %.2f cells\n', ...
    C.fd*C.frame_s);

fprintf('\n=== done ===\n');
end

% =======================================================================
function report_T(C, T, a_c, m_c, tag)
p1 = sum(abs(T).^2, 2); p1 = p1(:);
p2 = sum(abs(T).^2, 1); p2 = p2(:);
[~, i1] = max(p1); [~, i2] = max(p2);
fprintf('  [%s] energy %.6e | dim1 peak %d (off %+d) | dim2 peak %d (off %+d)\n', ...
    tag, sum(abs(T(:)).^2), i1, i1-a_c, i2, i2-m_c);
av = sort(abs(T(:)), 'descend');
ee = cumsum(av.^2)/sum(av.^2);
fprintf('  [%s] cells holding 50/90/99/99.9%% of the energy: %d / %d / %d / %d (of %d)\n', ...
    tag, find(ee>=0.50,1), find(ee>=0.90,1), find(ee>=0.99,1), find(ee>=0.999,1), numel(av));
[~, ord] = sort(abs(T(:)), 'descend');
fprintf('  [%s] top 10 cells (dim1,dim2,off1,off2,|T|):\n', tag);
for t = 1:10
    [k1, k2] = ind2sub([C.N C.M], ord(t));
    fprintf('     (%3d,%3d) off(%+3d,%+3d) |T| %.4e\n', k1, k2, k1-a_c, k2-m_c, abs(T(k1,k2)));
end
fprintf('  [%s] dim1 marginal non-negligible (>1%% of peak): ', tag);
for t = 1:numel(p1)
    if p1(t) > 0.01*max(p1), fprintf('%d(%.2e) ', t, p1(t)); end
end
fprintf('\n  [%s] dim2 marginal non-negligible (>1%% of peak): ', tag);
for t = 1:numel(p2)
    if p2(t) > 0.01*max(p2), fprintf('%d(%.2e) ', t, p2(t)); end
end
fprintf('\n');
end

% =======================================================================
function Y = resp_of(C, Xdd, fd, seed)
ch = mkchan(C, fd, seed);
tx = ep5_otfs_tx(Xdd, C);
y  = ch(tx);
Y  = ep5_otfs_rx(y, C);
end

% =======================================================================
function Y = single_path_resp(C, Xdd, tau_s, fd, seed)
ch = comm.RayleighChannel('SampleRate', C.Fs, 'PathDelays', tau_s, ...
    'AveragePathGains', 0, 'NormalizePathGains', true, ...
    'MaximumDopplerShift', fd, 'DopplerSpectrum', doppler('Jakes'), ...
    'PathGainsOutputPort', true, 'RandomStream','mt19937ar with seed','Seed',seed);
tx = ep5_otfs_tx(Xdd, C);
y  = ch(tx);
Y  = ep5_otfs_rx(y, C);
end

% =======================================================================
function ch = mkchan(C, fd, seed)
ch = comm.RayleighChannel('SampleRate', C.Fs, ...
    'PathDelays', C.path_delay_ns*1e-9, ...
    'AveragePathGains', C.path_power_db, ...
    'NormalizePathGains', true, ...
    'MaximumDopplerShift', fd, ...
    'DopplerSpectrum', doppler('Jakes'), ...
    'PathGainsOutputPort', true, ...
    'RandomStream','mt19937ar with seed','Seed',seed);
end
