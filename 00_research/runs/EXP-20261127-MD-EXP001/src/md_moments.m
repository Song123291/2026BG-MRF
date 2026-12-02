function M = md_moments(S, G, theta, scale, want_probs, need_cov, need_edge, cov_single)
%MD_MOMENTS  Exact moments of the pairwise MRF on this round's grid, by
%             enumeration over all 2^Q states.
%
% MODEL (0/1 scale):
%     p(t) propto exp( sum_i h_i t_i + b_nu T_nu(t) + b_tau T_tau(t) ),
%     t in {0,1}^Q,  T_d(t) = sum_{e in E_d} t_a t_b .
% MODEL (Ising scale): the same family written with s = 2t - 1,
%     p(s) propto exp( sum_i a_i s_i + kappa_nu Ts_nu(s) + kappa_tau Ts_tau(s) ),
%     with h_i = 2 a_i - 2 d^kappa_i and b_d = 4 kappa_d.
%
% ARGUMENTS
%   theta : 18 x 1, [field(16); coupling_nu; coupling_tau] IN THE REQUESTED
%           SCALE.  '01'   -> [h(16); b_nu; b_tau]
%                   'ising'-> [a(16); kappa_nu; kappa_tau]
%   scale : '01' or 'ising'
%   want_probs : default false.  When true the full 65536-vector of state
%           probabilities is returned (the E2 distribution comparison).
%   need_cov : default true.  When false the 18x18 covariance is NOT formed
%           (it is the dominant cost of the evaluation); the fields M.C,
%           M.c and M.Gg are then NaN matrices of the right size, so that a
%           caller which forgets to ask for the covariance gets a VISIBLE
%           NaN instead of a stale number.
%   need_edge : default true.  When false the per-edge joint probabilities
%           and the entropy are not computed (they are needed only by E1).
%
% NUMERICS: the log-posterior is shifted by its maximum before
% exponentiating (log-sum-exp), so no overflow is possible for any finite
% parameter.  The covariance is formed as E[Theta Theta'] - mu mu'.
%
% RETURNS
%   M.logZ, M.mu (18x1), M.Cov (18x18), M.marg (16x1), M.ET (2x1),
%   M.C (16x16), M.c (16x2) = Cov(node, direction statistic),
%   M.Gg (2x2)   = Cov(direction statistic, direction statistic),
%   M.p11_01 (nE x 1) = E[t_a t_b] per edge, M.cov01 (nE x 1),
%   M.p11, M.cov_edge  (the same quantities in the requested scale),
%   M.entropy, M.norm_err, M.max_logpost, M.P (optional).

if nargin < 5, want_probs = false; end
if nargin < 6, need_cov = true; end
if nargin < 7, need_edge = true; end
if nargin < 8, cov_single = false; end
theta = theta(:);
assert(numel(theta) == G.Q + 2, 'MD_MOMENTS:THETA', 'theta must have Q+2 entries');
scale = lower(scale);
if strcmp(scale, '01')
    Th = S.Theta01;
elseif strcmp(scale, 'ising')
    Th = S.ThetaIs;
else
    error('MD_MOMENTS:SCALE', 'scale must be ''01'' or ''ising''');
end
assert(all(isfinite(theta)), 'MD_MOMENTS:NONFINITE', 'theta contains a non-finite entry');

lp = Th * theta;
mx = max(lp);
W = exp(lp - mx);
Zs = sum(W);
P = W / Zs;
logZ = log(Zs) + mx;

mu = Th' * P;

M = struct();
M.scale = scale;
M.theta = theta;
M.logZ = logZ;
M.mu = mu;
M.marg = mu(1:G.Q);
M.ET = mu((G.Q + 1):(G.Q + 2));

if need_cov
    % THE COVARIANCE IS THE DOMINANT COST OF AN EVALUATION (it is a
    % 65536 x 18 weighted second-moment form).  THE cov_single OPTION
    % COMPUTES IT FROM THE SINGLE-PRECISION TABLES; IT IS FOR THE NEWTON
    % ITERATION ONLY (the step's fixed point does not depend on the
    % precision of the Jacobian), and every DELIVERED moment stays in
    % DOUBLE precision.
    use_single = cov_single;
    if use_single && strcmp(scale, '01')
        X = S.Theta01s .* single(P);
        Cov = double(S.Theta01s' * X) - mu * mu';
    elseif use_single && strcmp(scale, 'ising')
        X = S.ThetaIss .* single(P);
        Cov = double(S.ThetaIss' * X) - mu * mu';
    else
        X = Th .* P;
        Cov = X' * Th - mu * mu';
    end
    M.Cov = Cov;
    M.C = Cov(1:G.Q, 1:G.Q);
    M.c = Cov(1:G.Q, (G.Q + 1):(G.Q + 2));
    M.Gg = Cov((G.Q + 1):(G.Q + 2), (G.Q + 1):(G.Q + 2));
    M.cov_precision = 'single';
else
    M.Cov = NaN(G.Q + 2, G.Q + 2);
    M.C = NaN(G.Q, G.Q);
    M.c = NaN(G.Q, 2);
    M.Gg = NaN(2, 2);
    M.cov_precision = 'none';
end

u = M.marg;
if need_edge
    % ---- per-edge quantities, always in the 0/1 scale first --------------
    p11_01 = S.Te' * P;
    m_a = u(G.E(:, 1));
    m_b = u(G.E(:, 2));
    cov01 = p11_01 - m_a .* m_b;
    M.p11_01 = p11_01;
    M.cov01 = cov01;
    if strcmp(scale, '01')
        M.p11 = p11_01;
        M.cov_edge = cov01;
    else
        % s_a s_b = 4 t_a t_b - 2 t_a - 2 t_b + 1
        M.p11 = 4 * p11_01 - 2 * m_a - 2 * m_b + 1;
        M.cov_edge = 4 * cov01;
    end
    pp = P(P > 0);
    M.entropy = -sum(pp .* log(pp));
else
    M.p11_01 = [];
    M.cov01 = [];
    M.p11 = [];
    M.cov_edge = [];
    M.entropy = NaN;
end

M.norm_err = abs(sum(P) - 1);
M.max_logpost = mx;
M.min_logpost = min(lp);
if want_probs
    M.P = P;
end
end
