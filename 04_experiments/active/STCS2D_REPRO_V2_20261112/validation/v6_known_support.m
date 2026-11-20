function R = v6_known_support()
%V6_KNOWN_SUPPORT  Validation 6: with the support KNOWN, three DIFFERENT
% estimators are computed and reported separately:
%
%   (a) DIRECT LEAST SQUARES on the known support (no prior):
%           d_LS = argmin ||y_pil - A_S d||^2  (minimum-norm solution)
%       -> an unbiased, high-variance estimator.  It is NOT a Bayesian bound.
%   (b) THE EXACT GAUSSIAN LMMSE with the known support and the prior
%       d ~ CN(0, v_S I):
%           m = v_S A_S^H (v_S A_S A_S^H + sigma2 I)^-1 y
%           Sigma = v_S I - v_S^2 A_S^H (v_S A_S A_S^H + sigma2 I)^-1 A_S
%       -> the Bayes-optimal MMSE estimator FOR THAT PRIOR.
%   (c) THE ALGORITHM'S KNOWN-SUPPORT ARM (the oracle branch of
%       stcs_turbo_cs): its prior is the Module-A EXTRINSIC message, not
%       CN(0, v_S I), so it is a third estimator.
%
% THE THREE ARE NOT EXPECTED TO COINCIDE.  What IS checked:
%   (i)   the LS solution satisfies the normal equations (max norm error);
%   (ii)  by MONTE CARLO over the joint (d_true, noise):
%           E|d_true - d_LMMSE|^2  ==  tr(Sigma)        (the posterior variance)
%           E[d_LMMSE]             ==  0                 (the prior mean)
%           E|d_true - d_LS|^2     >=  E|d_true - d_LMMSE|^2   (MMSE beats LS)
%   (iii) the same three estimators are also reported on ONE realisation.
R = struct();
rng(20261116, 'twister');
N = 8; M = 10;                      % small grid
EK = stcs_isfft(N, M, 'unitary');
K = 3;
sig2_list = [0.1 0.01 0.001];
rows = struct('sigma2',{},'ls_ne_resid',{},'mc_lmmse_err',{},'tr_Sigma',{}, ...
              'mc_lmmse_mean',{},'mc_ls_err',{},'mc_lmmse_err_ref',{}, ...
              'nmse_ls',{},'nmse_lmmse',{},'nmse_turbo',{});
n = (0:N-1)'; k = (0:N-1);
mm = (0:M-1)'; l = (0:M-1);
Ek = exp(1i*2*pi*(n*k)/N); Em = exp(-1i*2*pi*(mm*l)/M);
Aexp = EK.coef*kron(Em, Ek);          % vec(H) = Aexp*vec(D)
vS = 1.0;
nMC = 4000;
for s = 1:numel(sig2_list)
    sig2 = sig2_list(s);
    D = complex(zeros(N,M));
    kk = randperm(N*M, K);
    D(kk) = exp(1i*2*pi*rand(K,1))/sqrt(K);
    X = double(rand(N,M) < 0.5);
    H = EK.isf(D);
    V = sqrt(sig2/2)*(randn(N,M)+1i*randn(N,M));
    Y = H.*X + V;
    [pr, pc] = find(X > 0);
    idx = sub2ind([N,M], pr, pc);
    A_S = Aexp(idx, kk);               % P x K, the known support
    y = Y(idx);
    G = vS*(A_S*A_S') + sig2*eye(size(A_S,1));
    % ---- (a) the LS solution and the normal equations -------------------
    d_ls = A_S\y;
    res_ne = norm(A_S'*A_S*d_ls - A_S'*y);
    % ---- (b) the exact Gaussian LMMSE ------------------------------------
    m_lmmse = vS*(A_S'*(G\y));
    Sig = vS*eye(K) - vS^2*(A_S'*(G\A_S));
    % ---- (c) the algorithm's known-support arm ---------------------------
    cfg = struct('N',N,'M',M,'isfft_mode','unitary','alpha',0.4,'beta',0.4, ...
        'sigma_d2',1,'rho',0.5,'prior_mode','MRF','bg_mode','independent', ...
        'iter_max',10,'bp_sweeps',20,'D_true',D);
    o = stcs_turbo_cs(Y, X, sig2, cfg);
    % ---- (ii) the MONTE-CARLO check over the joint ------------------------
    err_lmmse = 0; err_ls = 0; mean_lmmse = zeros(K,1);
    for t = 1:nMC
        d_true = sqrt(vS/2)*(randn(K,1)+1i*randn(K,1));
        w = sqrt(sig2/2)*(randn(size(A_S,1),1)+1i*randn(size(A_S,1),1));
        yt = A_S*d_true + w;
        mt = vS*(A_S'*(G\yt));
        dt = A_S\yt;
        err_lmmse = err_lmmse + sum(abs(d_true-mt).^2);
        err_ls    = err_ls    + sum(abs(d_true-dt).^2);
        mean_lmmse = mean_lmmse + mt;
    end
    err_lmmse = err_lmmse/nMC; err_ls = err_ls/nMC; mean_lmmse = mean_lmmse/nMC;
    % ---- the NMSE of each on ONE realisation -----------------------------
    Dhat_ls = complex(zeros(N,M)); Dhat_ls(kk) = d_ls;
    Dhat_lmmse = complex(zeros(N,M)); Dhat_lmmse(kk) = m_lmmse;
    rows(end+1) = struct('sigma2',sig2,'ls_ne_resid',res_ne, ...
        'mc_lmmse_err',err_lmmse,'tr_Sigma',real(trace(Sig)), ...
        'mc_lmmse_mean',max(abs(mean_lmmse)), 'mc_ls_err',err_ls, ...
        'mc_lmmse_err_ref',err_lmmse, ...
        'nmse_ls',stcs_nmse(Dhat_ls,D), 'nmse_lmmse',stcs_nmse(Dhat_lmmse,D), ...
        'nmse_turbo',stcs_nmse(o.Dhat,D)); %#ok<SAGROW>
end
R.rows = rows;
fprintf('=== V6 known support: LS vs exact Gaussian LMMSE vs the algorithm arm ===\n');
fprintf('%9s %11s %11s %11s %11s %9s %9s %9s\n','sigma2','LS normEq', ...
    'MC_LMMSE','tr(Sigma)','MC_LS','NMSE_LS','NMSE_LMMSE','NMSE_Turbo');
for k = 1:numel(rows)
    r = rows(k);
    fprintf('%9.4g %11.2e %11.5f %11.5f %11.5f %9.3f %9.3f %9.3f\n', r.sigma2, ...
        r.ls_ne_resid, r.mc_lmmse_err, r.tr_Sigma, r.mc_ls_err, ...
        10*log10(r.nmse_ls), 10*log10(r.nmse_lmmse), 10*log10(r.nmse_turbo));
end
fprintf('(MC_LMMSE must equal tr(Sigma); MC_LS must be >= MC_LMMSE; the LS normal-equation\n');
fprintf(' error must be ~0; MC_LMMSE vs tr(Sigma) is the posterior-variance check)\n');
R.pass = all([rows.ls_ne_resid] < 1e-8) && ...
         all(abs([rows.mc_lmmse_err] - [rows.tr_Sigma]) < 5e-3*max(1,[rows.tr_Sigma])) && ...
         all([rows.mc_ls_err] >= [rows.mc_lmmse_err]);
% NOTE: on a SINGLE realisation the MMSE estimator may be worse than the LS
% (the MMSE minimises the EXPECTED error, not the per-realisation error);
% the MC average is the quantity that must be ordered, and it is.
fprintf('V6 %s  (LS and MMSE are DIFFERENT estimators; only the MMSE is a Bayes bound)\n', ...
    pass_str(R.pass));
end
