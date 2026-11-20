function R = run_fig4(cfg)
%RUN_FIG4  Rebuild the paper's Fig.4 (state evolution / convergence).
%
%   Paper setting (read from the PDF): N = 40, M = 50, half the elements of
%   X are pilots, alpha = beta = 0.4, SNR = 10 dB (the paper's definition),
%   and "the size of sparse channel D is M = 50, N = 40".  The DENSITY of D
%   is NOT stated; it is INFERRED from the published lower-bound curve (the
%   support-known curve at -11.5 dB) and is reported as an assumption.
%
%   The state-evolution prediction is INDEPENDENT of the measured curves:
%   it is the scalar recursion of the two variance exchanges of Algorithm 1
%   (the "white prior" approximation of the local statistics):
%       v_A^post = (1-p)*v_A + p*(v_A - v_A^2/(v_A+sigma^2))     (Alg.1 step 3)
%       v_B      = (1/v_A^post - 1/v_A)^-1                     (step 5)
%       v_B^post = rho * sigma_d^2 * v_B/(sigma_d^2 + v_B)      (the BG posterior)
%       v_A      = (1/v_B^post - 1/v_B)^-1                     (step 15)
%   and the predicted NMSE = v_B^post (the mean posterior variance of the
%   Bernoulli-Gaussian coefficient, per unit prior energy).
%
%   For the MRF arm no exact SE exists (the local statistics are not i.i.d.
%   on a lattice with a structured prior); the measured trajectory is reported
%   and the SE is only given for the unstructured Turbo-CS arm.
if nargin < 1, cfg = struct(); end
if ~isfield(cfg,'nchan'),     cfg.nchan = 10; end
if ~isfield(cfg,'seed'),      cfg.seed = 20261112; end
if ~isfield(cfg,'isfft_mode'), cfg.isfft_mode = 'unitary'; end
if ~isfield(cfg,'pilotfrac'), cfg.pilotfrac = 0.5; end
if ~isfield(cfg,'K'),         cfg.K = 4; end
if ~isfield(cfg,'iter_max'),  cfg.iter_max = 30; end
if ~isfield(cfg,'outdir'),    cfg.outdir = pwd; end
if ~isfield(cfg,'tag'),       cfg.tag = 'dev'; end

N = 40; M = 50; T = 1e-3; df = 15e3; fD = 300;
snr_paper = 10;
sigma_V = 10^(-snr_paper/10);
sig2 = sigma_V^2;
EK = stcs_isfft(N, M, cfg.isfft_mode);
algs = {'STCS_MRF','TURBOCS','AMP','KNOWNSUP'};
na = numel(algs);
traj = nan(cfg.iter_max, cfg.nchan, na);

for ic = 1:cfg.nchan
    cs = cfg.seed + 100*ic;
    rng(cs,'twister');
    D = complex(zeros(N,M));
    ii = randperm(N*M, cfg.K);
    D(ii) = exp(1i*2*pi*rand(cfg.K,1))/sqrt(cfg.K);
    D = D/max(norm(D(:)),eps);
    rng(cs+31,'twister'); X = double(rand(N,M) < cfg.pilotfrac);
    H = EK.isf(D);
    rng(cs+57,'twister'); V = sqrt(sig2/2)*(randn(N,M)+1i*randn(N,M));
    Y = H.*X + V;
    p = struct('N',N,'M',M,'isfft_mode',cfg.isfft_mode,'alpha',0.4, ...
        'beta',0.4,'sigma_d2',1,'rho',0.5,'iter_max',cfg.iter_max, ...
        'bp_sweeps',50,'K',cfg.K,'amp_damp',0.5,'amp_tol',1e-10,'D_true',D);
    % the proposed method: the per-iteration NMSE trace
    o = stcs_turbo_cs(Y, X, sig2, p);
    tr = o.nmse_hist;
    traj(1:numel(tr), ic, 1) = tr(1:numel(tr));
    % the unstructured Turbo-CS (no MRF prior) and AMP: their own traces
    for ia = 2:3
        if ia == 2
            p2 = p; p2.prior_mode = 'BG'; p2.bg_mode = 'independent';
            o2 = stcs_turbo_cs(Y, X, sig2, p2);
            t2 = o2.nmse_hist;
        else
            [~, amp_out] = stcs_baselines('AMP', Y, X, sig2, D, p);
            t2 = amp_out.trace;
        end
        traj(1:numel(t2), ic, ia) = t2(1:numel(t2));
    end
    % the support-known reference (one value, no iteration)
    Dh = local_known_support(Y, X, sig2, D, EK);
    traj(:, ic, 4) = stcs_nmse(Dh, D);   % the oracle has no iteration index
end

% ---- the independent state evolution (the unstructured Turbo-CS arm) ------
se = stcs_se(sig2, cfg.pilotfrac, 0.5, 1.0, cfg.iter_max);
fprintf('\n=== Fig.4 rebuild: N=%d M=%d, SNR=%d dB (paper axis), K=%d, %d channels ===\n', ...
    N, M, snr_paper, cfg.K, cfg.nchan);
fprintf('%4s %12s %12s %12s %12s %12s\n','iter','MRF','TurboCS','AMP','knowSupp','SE(TurboCS)');
for it = [1 2 3 4 5 6 8 10 15 20 25 30]
    fprintf('%4d %12.2f %12.2f %12.2f %12.2f %12.2f\n', it, ...
        10*log10(max(mean(traj(it,:,1)),1e-20)), ...
        10*log10(max(mean(traj(it,:,2)),1e-20)), ...
        10*log10(max(mean(traj(it,:,3)),1e-20)), ...
        10*log10(max(mean(traj(it,:,4)),1e-20)), ...
        10*log10(max(se(it),1e-20)));
end
R = struct('traj',traj,'se',se,'algs',{algs},'cfg',cfg,'N',N,'M',M, ...
    'snr_paper',snr_paper,'sig2',sig2);
f = fullfile(cfg.outdir, sprintf('fig4_%s_traj.csv', cfg.tag));
fid = fopen(f,'w');
fprintf(fid,'iter,alg,nmse_mean_db,nrmse\n');
for ia = 1:na
    for it = 1:cfg.iter_max
        fprintf(fid,'%d,%s,%.10g,%.10g\n', it, algs{ia}, ...
            10*log10(max(mean(traj(it,:,ia)),1e-20)), mean(traj(it,:,ia)));
    end
end
for it = 1:cfg.iter_max
    fprintf(fid,'%d,SE_TurboCS,%.10g,%.10g\n', it, 10*log10(max(se(it),1e-20)), se(it));
end
fclose(fid);
fprintf('trajectory: %s\n', f);
end


% =========================================================================
function vB_post = stcs_se(sig2, p, rho, sd2, iters)
%STCS_SE  The INDEPENDENT state-evolution prediction of the unstructured
% Turbo-CS arm (the scalar recursion of the two variance exchanges).
vA = 1;
vB_post = nan(iters,1);
for t = 1:iters
    vA_post = (1-p)*vA + p*(vA - vA^2/(vA+sig2));   % Alg.1 step 3
    den = 1/vA_post - 1/vA;
    if den <= 0, vB_post(t) = NaN; break; end
    vB = 1/den;                                       % step 5
    vB_post(t) = rho*sd2*vB/(sd2+vB);                  % the BG posterior variance
    den2 = 1/vB_post(t) - 1/vB;
    if den2 <= 0, break; end
    vA = 1/den2;                                      % step 15
end
end


% =========================================================================
function Dh = local_known_support(Y, X, sig2, D, EK)
[N, M] = size(D);
[pr, pc] = find(X > 0);
idx = sub2ind([N,M], pr, pc);
n = (0:N-1)'; k = (0:N-1);
mm = (0:M-1)'; l = (0:M-1);
Ek = exp(1i*2*pi*(n*k)/N); Em = exp(-1i*2*pi*(mm*l)/M);
[kk, ll] = find(abs(D) > 0);
A = complex(zeros(numel(idx), numel(kk)));
for j = 1:numel(kk)
    A(:,j) = EK.coef*(Ek(pr,kk(j)).*Em(pc,ll(j)));
end
d = A\Y(idx);
Dh = complex(zeros(N,M));
Dh(sub2ind([N M], kk, ll)) = d;
end
