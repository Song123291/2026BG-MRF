function R = md_exact_ref(Q, E, edge_beta, alpha, ell)
%MD_EXACT_REF  VENDORED reference enumerator (upstream READ-ONLY).
%
% SOURCE
%   项目迁移/experiments/PRIOR_MATCH_DIAG_20261015/src/dex_exact.m
%   That file is NOT modified.  This copy exists because the P0 audit
%   (section 4.1) demands an INDEPENDENT implementation for the
%   cross-check, and because the upstream only accepts a SCALAR alpha while
%   this round needs a PER-NODE field.
%
% THE UPSTREAM MODEL (unchanged):
%     p(s | ell) propto exp[ sum_i (ell_i/2 - alpha) * s_i
%                            + sum_{(i,j)} beta_ij * s_i s_j ]
%   The exponent carries a linear WEIGHT u_i on s_i, so the logit is 2*u_i;
%   at zero coupling P(s_i = +1) = sigma(ell_i - 2*alpha).
%
% CHANGES WITH RESPECT TO THE UPSTREAM
%   C1  alpha may now be a Q-vector (the upstream asserts isscalar(alpha)).
%       The upstream's own advice was to smuggle a per-node field through
%       ell = -2*alpha_vec with alpha = 0; the audit forbids relying on that
%       trick, so the interface is made explicit here.
%   C2  The alpha/ell vectors are accepted in NODE-ID order and are not
%       reshaped.
%   C3  The energy term is recomputed for a vector alpha (the upstream's
%       energy formula only makes sense for a scalar alpha).
%
% THE MARGINAL CONVENTION (a documentation point of the upstream, recorded
% here so that the vendoring is honest): the upstream's R.marg is
%     (P.' * S + 1) / 2  =  E[(s+1)/2]  =  E[t] ,
% i.e. the **0/1** marginal, NOT P(s = +1).  A caller that wants the +-1
% marginal must form 2*R.marg - 1.  The upstream's logZ IS the +-1
% partition function of the model above.

if nargin < 5, ell = zeros(Q, 1); end
assert(isscalar(alpha) || numel(alpha) == Q, 'MD_EXACT_REF:ALPHA', ...
    'alpha must be a scalar or have Q entries');
ell = ell(:);
alpha = alpha(:);
assert(numel(ell) == Q, 'MD_EXACT_REF:ELL', 'ell must have Q entries');
assert(numel(alpha) == 1 || numel(alpha) == Q, 'MD_EXACT_REF:ALPHA2', ...
    'alpha must be a scalar or have Q entries');
nE = size(E, 1);
if isempty(edge_beta), edge_beta = zeros(nE, 1); end
edge_beta = edge_beta(:);
assert(numel(edge_beta) == nE, 'MD_EXACT_REF:EB', 'edge_beta length must equal the edge count');

nS = 2 ^ Q;
assert(nS <= 2 ^ 16, 'MD_EXACT_REF:BIG', 'Q=%d needs %d states', Q, nS);
idx = (0:(nS - 1)).';
bits = false(nS, Q);
for b = 1:Q, bits(:, b) = bitget(idx, b); end
S = 2 * double(bits) - 1;                       % nS x Q, +-1

u = 0.5 * ell - alpha;                          % per-node WEIGHT
LogPost = S * u;
if nE > 0
    LogPost = LogPost + sum(S(:, E(:, 1)) .* S(:, E(:, 2)) .* repmat(edge_beta.', nS, 1), 2);
end
shift = max(LogPost);
LogPost = LogPost - shift;
P = exp(LogPost);
Z = sum(P);
P = P / Z;

R = struct();
R.Q = Q; R.E = E; R.edge_beta = edge_beta; R.alpha = alpha; R.ell = ell;
R.states = S; R.post = P;
R.shift = shift;
R.Z_shifted = Z;
R.logZ = log(Z) + shift;
R.marg = (P.' * S + 1) / 2;
R.marg = R.marg(:);
R.energy = -(S * u) - sum(S(:, E(:, 1)) .* S(:, E(:, 2)) .* repmat(edge_beta.', nS, 1), 2);
R.sumS = sum(S, 2);
R.norm_err = abs(sum(P) - 1);
end
