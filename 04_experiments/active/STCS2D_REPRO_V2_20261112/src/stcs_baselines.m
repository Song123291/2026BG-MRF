function [Dhat, info] = stcs_baselines(method, Y, X, sigma2_V, D_true, p)
%STCS_BASELINES  The baselines of the paper's Fig.5, each implemented on the
% SAME delay-Doppler observation model, with the FFT structure used by the
% proposed method (no explicit NM x NM sensing matrix is ever formed).
%
%   Observation:  Y[n,m] = H[n,m]*X[n,m] + V[n,m],  H = ISFFT(D)
%                V ~ CN(0, sigma2_V I)   (E|V|^2 = sigma2_V)
%   The pilots are the positions where X = 1.
%
%   method:
%     'OMP'     orthogonal matching pursuit on the DD grid
%     'COSAMP'  CoSaMP
%     'AMP'     vector AMP with a Bernoulli-Gaussian denoiser
%     'DSAMP'   the damped variant of AMP
%     'TURBOCS' the unstructured Turbo-CS of the paper (Module A + BG Module B)
%
%   p fields: .N .M .isfft_mode .K (support size for OMP/CoSaMP)
%             .rho .sigma_d2 .iter_max .alpha .beta .bp_sweeps
%             .amp_damp (for DSAMP) .amp_tol
%
%   The score is computed by the caller with stcs_nmse.

[N, M] = size(Y);
EK = stcs_isfft(N, M, p.isfft_mode);
c = EK.coef;
n = (0:N-1)'; k = (0:N-1);
mm = (0:M-1)'; l = (0:M-1);
Ek = exp(1i*2*pi*(n*k)/N);
Em = exp(-1i*2*pi*(mm*l)/M);
[pr, pc] = find(X > 0);
idx = sub2ind([N,M], pr, pc);
P = numel(idx);

Dhat = complex(zeros(N,M));
info = struct('iters',0,'stop','');

switch upper(method)
    case 'OMP'
        [Dhat, info] = local_omp(Y, idx, c, Ek, Em, pr, pc, p);
    case 'COSAMP'
        [Dhat, info] = local_cosamp(Y, idx, c, Ek, Em, pr, pc, p);
    case 'AMP'
        [Dhat, info] = local_amp(Y, idx, c, Ek, Em, pr, pc, sigma2_V, p, false);
    case 'DSAMP'
        [Dhat, info] = local_amp(Y, idx, c, Ek, Em, pr, pc, sigma2_V, p, true);
    case 'TURBOCS'
        cfg = struct('N',N,'M',M,'isfft_mode',p.isfft_mode,'alpha',p.alpha, ...
            'beta',p.beta,'sigma_d2',p.sigma_d2,'rho',p.rho, ...
            'prior_mode','BG','bg_mode','independent','iter_max',p.iter_max, ...
            'bp_sweeps',p.bp_sweeps,'D_true',D_true);
        o = stcs_turbo_cs(Y, X, sigma2_V, cfg);
        Dhat = o.Dhat; info.iters = o.iters; info.guard_count = o.guard_count;
    otherwise
        error('STCS:BASELINE','unknown method %s', method);
end
end


% =========================================================================
function [Dhat, info] = local_omp(Y, idx, c, Ek, Em, pr, pc, p)
%LOCAL_OMP  OMP on the DD grid.  The matched filter over the whole grid is
% one SFFT of the pilot-masked observation (no explicit sensing matrix).
[N, M] = size(Y);
y = Y(idx);
K = p.K;
S = zeros(N,M);
Dhat = complex(zeros(N,M));
t = 0;
for t = 1:K
    r = y - stcs_apply_op(c, Ek, Em, Dhat, idx);
    R = zeros(N,M); R(idx) = r;
    mf = c*(Ek'*(R*Em'));   % the matched filter: A_op^H r
    aa = abs(mf(:));
    aa(S(:) == 1) = -Inf;        % mask the ALREADY SELECTED cells (mask the
                            % magnitudes: masking with -Inf and then taking
                            % abs() would give +Inf and reselect them)
    [~, ii] = max(aa);
    S(ii) = 1;
    cells = find(S);
    A_S = stcs_select_op(c, Ek, Em, pr, pc, cells);
    d = pinv(A_S)*y;
    Dhat = complex(zeros(N,M));
    Dhat(cells) = d;
    if norm(A_S*d - y)/max(norm(y),eps) < p.amp_tol, break; end
end
info.iters = t; info.stop = 'omp';
end


% =========================================================================
function [Dhat, info] = local_cosamp(Y, idx, c, Ek, Em, pr, pc, p)
%LOCAL_COSAMP  CoSaMP on the DD grid.
[N, M] = size(Y);
y = Y(idx);
K = p.K;
S = zeros(N,M);
Dhat = complex(zeros(N,M));
t = 0;
for t = 1:ceil(K/2)
    r = y - stcs_apply_op(c, Ek, Em, Dhat, idx);
    R = zeros(N,M); R(idx) = r;
    mf = c*(Ek'*(R*Em'));   % the matched filter: A_op^H r
    aa = abs(mf(:));
    aa(S(:) == 1) = -Inf;
    [~, sv] = sort(aa, 'descend');
    kk1 = sv(1:min(2*K,numel(sv)));
    if ~isempty(kk1), S(kk1) = 1; end
    cells = find(S);
    A_S = stcs_select_op(c, Ek, Em, pr, pc, cells);
    d = pinv(A_S)*y;
    Dhat = complex(zeros(N,M)); Dhat(cells) = d;
    [~, keep] = sort(abs(d), 'descend');
    kk2 = cells(keep(1:min(K,numel(keep))));
    S = zeros(N,M);
    if ~isempty(kk2), S(kk2) = 1; end
    cells = find(S);
    A_S = stcs_select_op(c, Ek, Em, pr, pc, cells);
    d = pinv(A_S)*y;
    Dhat = complex(zeros(N,M)); Dhat(cells) = d;
end
info.iters = t; info.stop = 'cosamp';
end


% =========================================================================
function [Dhat, info] = local_amp(Y, idx, c, Ek, Em, pr, pc, sigma2_V, p, damped)
%LOCAL_AMP  Vector AMP with a Bernoulli-Gaussian denoiser.
%
%   The signal-domain pseudo-data is
%       z^t = xhat^t + (1/||A||_F^2) * A^H ( y - A xhat^t )
%   whose noise variance is tau/||A||_F^2 = tau*N*M/P (the AMP scaling for
%   an NM/P oversampled operator with unit-norm rows).  The denoiser is the
%   Bernoulli-Gaussian posterior at that pseudo-data.
%   DSAMP applies a damping factor lambda to the estimate update.
[N, M] = size(Y);
y = Y(idx);
P = numel(idx);
Anorm2 = P * c^2;          % the energy of one pilot row (=1 for the unitary ISFFT)
rho = p.rho; sd2 = p.sigma_d2;
v_eff = sigma2_V / Anorm2;          % the noise seen by the denoiser (= tau*N*M/P for the unitary ISFFT)
xhat = complex(zeros(N,M));
lam = 1.0;
if damped, lam = p.amp_damp; end
t = 0;
trace = nan(p.iter_max,1);
have_truth = isfield(p,'D_true') && ~isempty(p.D_true);
for t = 1:p.iter_max
    r = y - stcs_apply_op(c, Ek, Em, xhat, idx);
    z = xhat + (1/Anorm2)*stcs_apply_opH(c, Ek, Em, r, idx);   % the pseudo-data
    % the Bernoulli-Gaussian denoiser, evaluated in LOG space
    lz = log(max(rho,eps)) + (-abs(z).^2/(v_eff+sd2) - log(pi*(v_eff+sd2)));
    l0 = log(max(1-rho,eps)) + (-abs(z).^2/v_eff - log(pi*v_eff));
    mx = max(lz, l0);
    w = exp(lz-mx)./(exp(lz-mx)+exp(l0-mx));
    m1 = (sd2/(v_eff+sd2))*z;
    xnew = w.*m1;
    vpost_terms = w*(sd2*v_eff/(v_eff+sd2)) + w.*(1-w).*abs(m1).^2;
    vpost = mean(vpost_terms(:));   % mean of a MATRIX returns a ROW VECTOR: use (:)
    xold = xhat;
    xhat = (1-lam)*xhat + lam*xnew;
    % The pseudo-data noise level v_eff is FIXED by the state evolution
    % (tau*N*M/P); it must NOT be replaced by the posterior variance
    % (doing so makes the denoiser believe the noise vanished).
    if have_truth, trace(t) = stcs_nmse(xhat, p.D_true); end
    if norm(xnew-xold,'fro')/max(norm(xnew,'fro'),eps) < p.amp_tol, break; end
end
Dhat = xhat;
info.iters = t; info.stop = 'amp'; info.trace = trace;
end
