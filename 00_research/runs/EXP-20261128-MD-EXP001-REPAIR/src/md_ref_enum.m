function R = md_ref_enum(G, h, b_nu, b_tau)
%MD_REF_ENUM  A DELIBERATELY SIMPLE reference enumerator, written to be
%              READ, not fast.  It is the verifier's INDEPENDENT
%              implementation of the moments that the production path
%              (md_states + md_moments: a precomputed 65536x18 table, a
%              BLAS gemm and an implicit-expansion weighting) computes.
%
% IT SHARES NO CODE WITH THE PRODUCTION PATH:
%   * the log-posterior is assembled ONE STATE AT A TIME in a plain loop,
%     with no precomputed table and no vectorised weighting;
%   * the state matrix is rebuilt with dec2bin (the production path uses
%     bitget);
%   * the normalisation is a plain sum.
% A bug in a vectorisation, a reshape or a transposition cannot survive
% both implementations at once.
%
% THE COST IS THE POINT: it is a second or so per call, so the verifier
% uses it on a handful of check points and not on the whole sweep.
%
% MODEL (0/1 scale): p(t) propto exp( sum_i h_i t_i + b_nu T_nu(t)
%                                       + b_tau T_tau(t) ).

h = h(:);
assert(numel(h) == G.Q, 'MD_REF:H', 'h must have Q entries');
nS = 2 ^ G.Q;
E = G.E;
n_nu = G.n_nu;
bvec = [b_nu * ones(n_nu, 1); b_tau * ones(G.nE - n_nu, 1)];
E1 = E(:, 1);
E2 = E(:, 2);

% ---- the log-posterior, one state at a time ------------------------------
logp = zeros(nS, 1);
for s = 1:nS
    v = s - 1;
    t = zeros(G.Q, 1);
    for i = 1:G.Q
        t(i) = bitand(v, 1);
        v = floor(v / 2);
    end
    logp(s) = sum(h .* t) + sum(bvec .* t(E1) .* t(E2));
end

mx = max(logp);
w = exp(logp - mx);
Zs = sum(w);
p = w / Zs;

% ---- the moments, from a state matrix rebuilt with dec2bin ---------------
B = dec2bin((0:(nS - 1)).', G.Q) - '0';
T = double(B);
marg = T' * p;
Te = T(:, E1) .* T(:, E2);
p11 = Te' * p;
C = T' * (T .* p) - marg * marg';

R = struct();
R.logZ = mx + log(Zs);
R.p = p;
R.marg = marg;
R.p11 = p11;
R.cov_edge = p11 - marg(E1) .* marg(E2);
R.ET = [sum(p11(1:n_nu)); sum(p11((n_nu + 1):end))];
R.C = C;
R.norm_err = abs(sum(p) - 1);
R.nS = nS;
end
