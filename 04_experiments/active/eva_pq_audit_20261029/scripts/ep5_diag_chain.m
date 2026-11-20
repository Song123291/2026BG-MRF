function ep5_diag_chain()
% EP5_DIAG_CHAIN -- decisive operator / model-closure diagnostics for the
% standard CP-OTFS chain (Heisenberg + Doppler-DFT + per-symbol CP).
%
%  (A) physical link: FIR alignment, reconstruction identity, CP coverage
%  (B) DD operator of the chain: unit-impulse response, concentration,
%      shift invariance on both axes
%  (C) DD noise: variance ratio and lag-1 correlations
%  (D) single path: the DD footprint (delay placement, Jakes Doppler spread)
%  (E) MODEL-ERROR FLOOR: capture fraction of a channel-independent tone
%      dictionary vs the physical response, as a function of the Doppler
%      grid resolution
%
% 2026-10-29
here = fileparts(mfilename('fullpath'));
addpath(fullfile(here, '..', 'src'));
C = ep5_config(); N = C.N; M = C.M;

fprintf('=== frame: ns=%d samples  frame_s=%.6f s  dnu_bin=%.4f Hz  fd_bins=%.4f  dtau_bin=%.4f ns\n', ...
    C.ns, C.frame_s, C.dnu_bin, C.fd_bins, C.dtau_bin*1e9);
fprintf('=== max path delay %.4f samples ; CP %d samples\n', C.max_delay_samples, C.cp);

Xdd = ep5_pilot(C, C.pilot_seed);
fprintf('=== pilot grid: %d cells, unit modulus, DD energy %.1f, per-sample power %.4f\n', ...
    numel(Xdd), sum(abs(Xdd(:)).^2), sum(abs(Xdd(:)).^2)/C.ns);

% ===================================================================== (A)
fprintf('\n=== (A) physical link ===\n');
L = ep5_link(C, Xdd, C.dev_chan_seeds(1));
chan9 = L.chan;
fprintf('  reconstruction identity err = %.3e\n', L.phys_recon_err);
coeff = L.coeff;
fprintf('  FIR rows %d, taps per row %d ; CP covers FIR tail: %d (cp=%d)\n', ...
    size(coeff,1), size(coeff,2), size(coeff,2)-1 <= C.cp, C.cp);
for il = 1:size(coeff,1)
    c = coeff(il,:); a = abs(c);
    if sum(a) > 0
        idx = (0:numel(a)-1);
        cen = sum(a.*idx)/sum(a);
    else
        cen = NaN;
    end
    fprintf('    path %d: delay %7.1f ns = %7.4f samples ; FIR centroid %7.4f samples ; FIR |max| %.4f\n', ...
        il, C.path_delay_ns(il), C.path_delay_ns(il)*1e-9*C.Fs, cen, max(abs(c)));
end

% ===================================================================== (B)
fprintf('\n=== (B) DD operator (unit impulse at cell 64,128) ===\n');
a_c = 64; m_c = 128;
X0 = complex(zeros(N, M)); X0(a_c, m_c) = 1;
T = resp_of(C, X0, chan9);
p1 = sum(abs(T).^2, 2); p1 = p1(:);
p2 = sum(abs(T).^2, 1); p2 = p2(:);
[~, i1] = max(p1); [~, i2] = max(p2);
fprintf('  energy %.6e ; dim1(delay) peak %d (off %+d) ; dim2(doppler) peak %d (off %+d)\n', ...
    sum(abs(T(:)).^2), i1, i1-a_c, i2, i2-m_c);
fprintf('  dim1 marginal top 8 : ');
[~, s1] = sort(p1, 'descend');
for t = 1:8, fprintf('%d:%.2e ', s1(t), p1(s1(t))); end
fprintf('\n  dim2 marginal top 8 : ');
[~, s2] = sort(p2, 'descend');
for t = 1:8, fprintf('%d:%.2e ', s2(t), p2(s2(t))); end
fprintf('\n');
av = sort(abs(T(:)), 'descend');
ee = cumsum(av.^2)/sum(av.^2);
fprintf('  cells holding 50/90/99/99.9%% of the impulse energy : %d / %d / %d / %d (of %d)\n', ...
    find(ee>=0.50,1), find(ee>=0.90,1), find(ee>=0.99,1), find(ee>=0.999,1), numel(av));
fprintf('  top cells (dim1,dim2,|T|):\n');
[~, ord] = sort(abs(T(:)), 'descend');
for t = 1:8
    [k1,k2] = ind2sub([N M], ord(t));
    fprintf('     (%3d,%3d) off(%+3d,%+3d) |T| %.4e\n', k1, k2, k1-a_c, k2-m_c, abs(T(k1,k2)));
end
for d = [1 2 4]
    X1 = complex(zeros(N, M)); X1(mod(a_c+d-1,N)+1, m_c) = 1;
    T1 = resp_of(C, X1, chan9);
    Tf = circshift(T, d, 1); Tb = circshift(T, -d, 1);
    f1 = norm(T1(:)-Tf(:))/norm(T1(:)); f2 = norm(T1(:)-Tb(:))/norm(T1(:));
    X2 = complex(zeros(N, M)); X2(a_c, mod(m_c+d-1,M)+1) = 1;
    T2 = resp_of(C, X2, chan9);
    Tf = circshift(T, d, 2); Tb = circshift(T, -d, 2);
    f3 = norm(T2(:)-Tf(:))/norm(T2(:)); f4 = norm(T2(:)-Tb(:))/norm(T2(:));
    fprintf('  shift dim1 %+d : fwd %.3e bwd %.3e  |  shift dim2 %+d : fwd %.3e bwd %.3e\n', ...
        d, f1, f2, d, f3, f4);
end

% ===================================================================== (C)
fprintf('\n=== (C) DD-domain noise ===\n');
sig2 = C.sigma2_of(30);
rs = RandStream('mt19937ar','Seed',C.dev_noise_base+1);
nseq = (randn(rs,C.ns,1) + 1i*randn(rs,C.ns,1))/sqrt(2);
nseq = nseq*sqrt(sig2);
Yn = ep5_otfs_rx(L.yPhys + nseq, C) - L.Ydd;
fprintf('  DD noise variance / sigma2 = %.5f (target 1)\n', mean(abs(Yn(:)).^2)/sig2);
c1 = 0; c2 = 0;
for i = 1:N-1, c1 = c1 + sum(Yn(i,2:end).*conj(Yn(i+1,1:end-1))); end
for j = 1:M-1, c2 = c2 + sum(Yn(2:end,j).*conj(Yn(1:end-1,j))); end
den = sum(abs(Yn(:)).^2);
fprintf('  lag-1 correlation dim1 %.3e  dim2 %.3e\n', real(c1)/den, real(c2)/den);

% ===================================================================== (D)
fprintf('\n=== (D) single-path DD footprint (Jakes Doppler) ===\n');
for tau_s = [0 1.5/C.Fs 4.0/C.Fs]
    Y = single_path_resp(C, Xdd, tau_s, C.dev_chan_seeds(3));
    m1 = sum(abs(Y).^2, 2); m1 = m1(:);
    m2 = sum(abs(Y).^2, 1); m2 = m2(:);
    i1 = (1:N).'; i2 = (1:M).';
    cen1 = sum(i1.*m1)/sum(m1); cen2 = sum(i2.*m2)/sum(m2);
    sd2 = sqrt(sum((i2-cen2).^2.*m2)/sum(m2));
    fprintf('  tau=%6.3f samp : dim1 centroid %8.3f (delay index) ; dim2 centroid %8.3f (sd %.2f cells)\n', ...
        tau_s, cen1, cen2, sd2);
    fprintf('      dim1 marginal (around centroid): ');
    lo = max(1,round(cen1)-8); hi = min(N,round(cen1)+8);
    for t = lo:hi, fprintf('%d:%.2e ', t, m1(t)); end
    fprintf('\n      dim2 marginal (around centroid): ');
    lo = max(1,round(cen2)-6); hi = min(M,round(cen2)+6);
    for t = lo:hi, fprintf('%d:%.2e ', t, m2(t)); end
    fprintf('\n');
end
fprintf('  theoretical Jakes spread in DD cells: fd*Tframe = %.3f cells (full width +-%.2f)\n', ...
    C.fd*C.frame_s, C.fd*C.frame_s/2);

% ===================================================================== (E)
fprintf('\n=== (E) MODEL-ERROR FLOOR: capture fraction of a channel-independent ===\n');
fprintf('        tone dictionary vs the physical response (full 9-path channel) ===\n');
Yp = L.Ydd;                       % noiseless physical DD response
[~, v0] = max(sum(abs(single_path_resp(C, Xdd, 0, C.dev_chan_seeds(3))).^2, 1));
fprintf('  nu=0 Doppler cell (from single path): %d\n', v0);
for dnu = [1.0 0.5 0.25]
    nu_bins = (-3:dnu:3).';
    tau_s = (0:13).'/C.Fs;
    [nu_g, tau_g] = meshgrid(nu_bins, tau_s);
    nu_list = nu_g(:); tau_list = tau_g(:);
    Q = numel(nu_list);
    Phi = build_dict(C, Xdd, tau_list, nu_list);
    A = reshape(Phi, [], Q);           % (N*M) x Q  -- full-grid LS
    y = Yp(:);
    hfit = pinv(A)*y;
    e = y - A*hfit;
    cap = 1 - sum(abs(e).^2)/sum(abs(y).^2);
    hh = abs(hfit); hs = sort(hh, 'descend');
    act1 = find(cumsum(hs.^2)/sum(hs.^2) >= 0.99, 1);
    act5 = find(cumsum(hs.^2)/sum(hs.^2) >= 0.95, 1);
    fprintf('  dnu=%.2f cell : Q=%4d  capture %8.5f  ->  residual/energy %.3e   cells for 95%%/99%% of fit energy %d/%d\n', ...
        dnu, Q, cap, 1-cap, act5, act1);
end

fprintf('\n=== done ===\n');
end

% =======================================================================
function Y = resp_of(C, Xdd, chan)
tx = ep5_otfs_tx(Xdd, C);
y  = chan(tx);
Y  = ep5_otfs_rx(y, C);
end

function Y = single_path_resp(C, Xdd, tau_s, seed)
ch = comm.RayleighChannel('SampleRate', C.Fs, 'PathDelays', tau_s, ...
    'AveragePathGains', 0, 'NormalizePathGains', true, ...
    'MaximumDopplerShift', C.fd, 'DopplerSpectrum', doppler('Jakes'), ...
    'PathGainsOutputPort', true, 'RandomStream','mt19937ar with seed','Seed',seed);
tx = ep5_otfs_tx(Xdd, C);
y  = ch(tx);
Y  = ep5_otfs_rx(y, C);
end

function Phi = build_dict(C, Xdd, tau_list_s, nu_list_bins)
% Dictionary columns: the physical response of a tap at (tau, nu):
% the fractional-delay FIR of that delay times a Doppler tone at nu bins.
tu = unique(round(tau_list_s*1e9));
dch = comm.RayleighChannel('SampleRate', C.Fs, 'PathDelays', tu*1e-9, ...
    'AveragePathGains', zeros(size(tu)), 'NormalizePathGains', true, ...
    'MaximumDopplerShift', 0.01, 'DopplerSpectrum', doppler('Jakes'));
cc = info(dch).ChannelFilterCoefficients;
tx = ep5_otfs_tx(Xdd, C);
Q = numel(tau_list_s);
Phi = complex(zeros(C.N, C.M, Q));
n = (0:C.ns-1).';
for q = 1:Q
    [~, j] = min(abs(tu*1e-9 - tau_list_s(q)));
    xi = filter(cc(j,:), 1, tx);
    xi = xi(1:C.ns);
    b = xi .* exp(1i*2*pi*nu_list_bins(q)*n/C.ns);
    Phi(:,:,q) = ep5_otfs_rx(b, C);
end
end
