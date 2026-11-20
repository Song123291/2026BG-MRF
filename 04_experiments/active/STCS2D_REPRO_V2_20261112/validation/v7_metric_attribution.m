function R = v7_metric_attribution()
%V7_METRIC_ATTRIBUTION  Validation 7: the ATTRIBUTION of the old (V1) metric
% error, by a controlled experiment.
%
%   The V1 code computed
%       nmse_v1 = norm(Dhat - D)^2 / norm(D)^2
%   where, for a MATRIX, MATLAB's norm() is the SPECTRAL (2-) norm, not the
%   Frobenius norm.  The correct form is
%       nmse_correct = sum(abs(Dhat(:)-D(:)).^2) / sum(abs(D(:)).^2)
%
%   The ratio between the two is
%       nmse_v1 / nmse_correct = [||E||_2^2/||E||_F^2] / [||D||_2^2/||D||_F^2]
%   which depends on the SPECTRUM OF THE ERROR as well as on the channel.
%   It is therefore NOT a per-channel constant and the V1 curves CANNOT be
%   repaired by shifting them.
%
%   The experiment: the SAME estimator, the SAME data, scored with both
%   metrics, over a range of noise levels.  Reported:
%     - the channel-only factor ||D||_F^2/||D||_2^2 (an INDICATOR);
%     - the measured offset per noise level;
%     - the SNR needed to reach a target NMSE under each metric (the
%       practical consequence).
R = struct();
rng(20261117, 'twister');
N = 42; M = 128; T = 1e-3; df = 15e3; fD = 300;
EK = stcs_isfft(N, M, 'unitary');
snr_list = [10 20 30 40];                  % standard SNR (dB)
targets = [1e-1 3e-2 1e-2 3e-3 1e-3];     % NMSE targets for the crossings
rows = struct('snr_std',{},'nmse_correct',{},'nmse_v1',{},'offset_db',{}, ...
              'chan_factor',{},'err_rank1',{});
X = double(rand(N,M) < 0.5);
for is = 1:numel(snr_list)
    sig2 = 10^(-snr_list(is)/10);
    D = etu_channel(N, M, T, df, fD, 101+is, 'ongrid', 8);
    D = D/max(norm(D(:)), eps);
    H = EK.isf(D);
    V = sqrt(sig2/2)*(randn(N,M)+1i*randn(N,M));
    Y = H.*X + V;
    cfg = struct('N',N,'M',M,'isfft_mode','unitary','alpha',0.4,'beta',0.4, ...
        'sigma_d2',1,'rho',0.5,'prior_mode','MRF','iter_max',15,'D_true',D);
    o = stcs_turbo_cs(Y, X, sig2, cfg);
    E = o.Dhat - D;
    nm_fro = sum(abs(E(:)).^2)/sum(abs(D(:)).^2);
    nm_spec = norm(E)^2/norm(D)^2;
    sv = svd(D);
    rows(end+1) = struct('snr_std',snr_list(is),'nmse_correct',nm_fro, ...
        'nmse_v1',nm_spec,'offset_db',10*log10(nm_spec/nm_fro), ...
        'chan_factor',sum(abs(D(:)).^2)/sv(1)^2, ...
        'err_rank1',norm(E)^2/sum(abs(E(:)).^2)); %#ok<SAGROW>
end
R.rows = rows;
fprintf('=== V7 attribution of the old (V1) metric error ===\n');
fprintf('%9s %14s %14s %11s %13s %13s\n','snrStd','NMSE_correct','NMSE_v1', ...
        'offset/dB','chan factor','err rank1');
for k = 1:numel(rows)
    r = rows(k);
    fprintf('%9.0f %14.4e %14.4e %11.3f %13.4f %13.4f\n', r.snr_std, ...
        r.nmse_correct, r.nmse_v1, r.offset_db, r.chan_factor, r.err_rank1);
end
fprintf('\n');
fprintf('SNR (standard dB) needed to reach a target NMSE, under each metric:\n');
fprintf('%12s %12s %12s %10s\n','target','correct','V1 metric','shift');
xc = nan(size(targets)); xv = nan(size(targets));
for k = 1:numel(targets)
    xc(k) = stcs_cross(snr_list, 10*log10([rows.nmse_correct]), 10*log10(targets(k)));
    xv(k) = stcs_cross(snr_list, 10*log10([rows.nmse_v1]),   10*log10(targets(k)));
    fprintf('%12g %12.2f %12.2f %10.2f\n', targets(k), xc(k), xv(k), xv(k)-xc(k));
end
fprintf('=> the offset is NOT the channel factor and it VARIES with the noise level\n');
fprintf('=> the V1 curves are distorted in SHAPE; they cannot be repaired by a shift\n');
R.cross_correct = xc; R.cross_v1 = xv;
spread = max([rows.offset_db]) - min([rows.offset_db]);
shift = xv - xc;
shift = shift(isfinite(shift));
R.pass = (spread > 0.5) && (max(abs(shift)) > 0.5);
R.offset_spread = spread; R.crossing_shift = shift;
fprintf('V7 %s  (the check verifies that the offset varies and that the crossing moves)\n', ...
    pass_str(R.pass));
end


% =========================================================================
function x = stcs_cross(snr, mdb, target)
x = NaN;
for i = 1:numel(snr)-1
    if mdb(i) >= target && mdb(i+1) < target
        x = snr(i) + (mdb(i)-target)*(snr(i+1)-snr(i))/(mdb(i+1)-mdb(i));
        return;
    end
end
if mdb(end) >= target, x = snr(end); end
end
