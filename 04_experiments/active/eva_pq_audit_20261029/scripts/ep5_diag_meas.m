function ep5_diag_meas()
% EP5_DIAG_MEAS -- what does the DD-domain operator of this chain actually do?
%
% Two variants are measured with the SAME physical channel:
%   'cur'  : ep5_otfs_tx/ep5_otfs_rx as written (IFFT along dim1, no
%            Heisenberg transform).
%   'heis' : the standard CP-OTFS modulator (Heisenberg transform
%            e^{-j2pi l k/N} + Doppler-DFT along dim2) with the matching
%            receiver (inverse Doppler-DFT + un-Heisenberg e^{+j2pi l k/N}).
%
% Measured per variant:
%   (1) unit-impulse DD response T and its marginal profiles
%   (2) energy concentration of T  -> is the DD truth sparse?
%   (3) shift invariance along dim1 and dim2  -> is the operator a DD
%       convolution?
%   (4) leakage of a multi-pilot excitation into cells with no pilot
%       -> does the operator mix DD cells at all?
%
% 2026-10-29
here = fileparts(mfilename('fullpath'));
addpath(fullfile(here, '..', 'src'));
C = ep5_config(); N = C.N; M = C.M;
a_c = 64; m_c = 60;
seed = C.dev_chan_seeds(1);

for v = {'cur', 'heis'}
    var = v{1};
    fprintf('\n=================== VARIANT %s ===================\n', var);

    X0 = complex(zeros(N, M)); X0(a_c, m_c) = 1;
    T = dd_resp(var, C, X0, seed);

    % --- (1) marginal profiles -------------------------------------------
    p1 = sum(abs(T).^2, 2);          % energy vs dim-1 index (delay axis?)
    p2 = sum(abs(T).^2, 1);          % energy vs dim-2 index (doppler axis?)
    fprintf('  T energy %.6e   dim1-marg peak %d (off %+d)  dim2-marg peak %d (off %+d)\n', ...
        sum(abs(T(:)).^2), max_idx(p1), max_idx(p1)-a_c, max_idx(p2), max_idx(p2)-m_c);
    fprintf('  dim1-marg (top 8 idx:val): ');
    [~, i1] = sort(p1, 'descend');
    for t = 1:8, fprintf('%d:%.2e ', i1(t), p1(i1(t))); end
    fprintf('\n  dim2-marg (top 8 idx:val): ');
    [~, i2] = sort(p2, 'descend');
    for t = 1:8, fprintf('%d:%.2e ', i2(t), p2(i2(t))); end
    fprintf('\n');

    % --- (2) concentration of the DD response ------------------------------
    a = abs(T(:)); a = sort(a, 'descend');
    ee = cumsum(a.^2)/sum(a.^2);
    fprintf('  T: cells holding 50%%/90%%/99%% of energy : %d / %d / %d  (of %d)\n', ...
        find(ee >= 0.50, 1), find(ee >= 0.90, 1), find(ee >= 0.99, 1), numel(a));
    fprintf('  T: top 12 cells (dim1,dim2,|T|):\n');
    [~, ord] = sort(abs(T(:)), 'descend');
    for t = 1:12
        [k1, k2] = ind2sub([N M], ord(t));
        fprintf('     (%3d,%3d) off(%+3d,%+3d) |T| %.4e\n', ...
            k1, k2, k1-a_c, k2-m_c, abs(T(k1, k2)));
    end

    % --- (3) shift invariance --------------------------------------------
    for d = [1 2 4]
        X1 = complex(zeros(N, M)); X1(mod(a_c+d-1, N)+1, m_c) = 1;
        T1 = dd_resp(var, C, X1, seed);
        Tf = circshift(T,  d, 1); Tb = circshift(T, -d, 1);
        fprintf('  shift dim1 by %+d : rel err vs shifted template  +: %.3e   -: %.3e\n', ...
            d, norm(T1(:) - Tf(:))/norm(T1(:)), norm(T1(:) - Tb(:))/norm(T1(:)));
        X2 = complex(zeros(N, M)); X2(a_c, mod(m_c+d-1, M)+1) = 1;
        T2 = dd_resp(var, C, X2, seed);
        Tf = circshift(T,  d, 2); Tb = circshift(T, -d, 2);
        fprintf('  shift dim2 by %+d : rel err vs shifted template  +: %.3e   -: %.3e\n', ...
            d, norm(T2(:) - Tf(:))/norm(T2(:)), norm(T2(:) - Tb(:))/norm(T2(:)));
    end

    % --- (4) multi-pilot mixing -------------------------------------------
    rs = RandStream('mt19937ar', 'Seed', C.pilot_seed + 77);
    Xp = complex(zeros(N, M));
    idx = randperm(N*M, 30);
    Xp(idx) = exp(1i*2*pi*rand(rs, numel(idx), 1));
    Y = dd_resp(var, C, Xp, seed);
    occ = abs(Xp) > 0;
    emp = ~occ;
    lev_p = sqrt(mean(abs(Y(occ)).^2));
    fprintf('  multi-pilot: level on pilots %.4e ; leakage into empty cells max %.3e rms %.3e (ratio %.3e)\n', ...
        lev_p, max(abs(Y(emp))), sqrt(mean(abs(Y(emp)).^2)), ...
        sqrt(mean(abs(Y(emp)).^2))/lev_p);
    R = Y(occ)./Xp(occ);
    fprintf('  multi-pilot: ratio Y/X  |mean| %.4e  spread(max-min) %.3e  phase spread %.3e rad\n', ...
        abs(mean(R)), max(abs(R))-min(abs(R)), angle(max(R)*conj(min(R))));
    [k1, k2] = find(occ);
    fprintf('  multi-pilot: number of occupied cells %d ; distinct dim2 columns %d ; dim1 rows %d\n', ...
        numel(k1), numel(unique(k2)), numel(unique(k1)));
    fprintf('  multi-pilot: energy outside the pilot support: %.3e of pilot energy %.3e\n', ...
        sum(abs(Y(emp)).^2), sum(abs(Y(occ)).^2));
end
end

% =======================================================================
function [T, Y, chan] = dd_resp(var, C, Xdd, seed)
% one physical frame through the chain; returns the DD receive grid
N = C.N; M = C.M;
chan = comm.RayleighChannel( ...
    'SampleRate', C.Fs, ...
    'PathDelays', C.path_delay_ns*1e-9, ...
    'AveragePathGains', C.path_power_db, ...
    'NormalizePathGains', true, ...
    'MaximumDopplerShift', C.fd, ...
    'DopplerSpectrum', doppler('Jakes'), ...
    'PathGainsOutputPort', true, ...
    'RandomStream', 'mt19937ar with seed', ...
    'Seed', seed);
tx = tx_mod(var, Xdd, C);
y = chan(tx);
Y = rx_mod(var, y, C);
T = Y;
end

function tx = tx_mod(var, Xdd, C)
N = C.N; M = C.M;
switch var
    case 'cur'
        dt = sqrt(N) * ifft(Xdd, [], 1);
    case 'heis'
        k = (0:N-1); l = (0:M-1);
        K = repmat(k(:), 1, M); L = repmat(l, N, 1);
        Xh = Xdd .* exp(-1i*2*pi*L.*K/N);
        Xt = fft(Xh, [], 2)/sqrt(M);
        dt = ifft(Xt, [], 1)*sqrt(N);
    otherwise
        error('EP5:VARIANT');
end
x = dt.';
withcp = [x(end-C.cp+1:end, :); x];
tx = withcp(:);
end

function Ydd = rx_mod(var, rx, C)
N = C.N; M = C.M;
r = reshape(rx, C.M+C.cp, C.N);
rdt = r(C.cp+1:end, :).';
switch var
    case 'cur'
        Ydd = fft(rdt, [], 1)/sqrt(N);
    case 'heis'
        Xr = fft(rdt, [], 1)/sqrt(N);
        Xh2 = ifft(Xr, [], 2)*sqrt(M);
        k = (0:N-1); l = (0:M-1);
        K = repmat(k(:), 1, M); L = repmat(l, N, 1);
        Ydd = Xh2 .* exp(1i*2*pi*L.*K/N);
    otherwise
        error('EP5:VARIANT');
end
end

function i = max_idx(v)
[~, i] = max(v);
end
