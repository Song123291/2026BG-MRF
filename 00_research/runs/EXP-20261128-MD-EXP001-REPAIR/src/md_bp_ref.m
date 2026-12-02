function out = md_bp_ref(logLR, E, kapE, Q, h0, damping, maxit, tol)
%MD_BP_REF  VENDORED belief propagation for the ISING prior (upstream READ-ONLY).
%
% SOURCE
%   项目迁移/experiments/BGMRF_TDLC_UAMP_BP_EM_DIAG_20261029/src/tud_bp.m
%   which is itself a verbatim copy of the production bp_core_field_local.
%   The upstream file is NOT modified.
%
% WHAT IT IS.  The production BP on the +-1 Ising model
%     p(s) propto exp[ sum_i a_i s_i + sum_e kappa_e s_i s_j ],
%     a_i = (logLR_i + h0_i) / 2 ,
%   returning rho_i = P(s_i = +1) under the belief iteration
%       nfw = lse2(kapE+Afw, -kapE) - lse2(Afw-kapE, kapE).
%
% CHANGES WITH RESPECT TO THE UPSTREAM
%   C1  The two local helpers are renamed to *_local and the file is renamed
%       so that this round's src/ can never import another round's src/.
%       The helper BODIES are byte-for-byte the upstream's.
%   C2  The upstream keeps the SAME field convention.  Nothing else changed.
%
% WHY THIS ROUND NEEDS IT.  The production matched-marginal control arm
% (attr_arms.m:102-112) uses the BP prior marginal, and the P0 audit
% requires the BP-versus-exact prior-marginal gap to be measured as a first
% class deliverable (M6): on a graph with cycles BP is NOT exact.

if isempty(h0), h0 = zeros(Q, 1); end
nE = size(E, 1);
if nE == 0
    rho = sigmoid_local(logLR + h0);
    out = struct('rho', rho, 'converged', true, 'iters', 0, 'final_res', 0);
    return;
end
src = E(:, 1); dst = E(:, 2);
mfw = zeros(nE, 1); mbk = zeros(nE, 1); msum = zeros(Q, 1);
converged = false; final_res = Inf; iters = maxit;
for it = 1:maxit
    Afw = logLR(src) + h0(src) + msum(src) - mbk;
    Abk = logLR(dst) + h0(dst) + msum(dst) - mfw;
    nfw = lse2_local(kapE + Afw, -kapE) - lse2_local(Afw - kapE, kapE);
    nbk = lse2_local(kapE + Abk, -kapE) - lse2_local(Abk - kapE, kapE);
    nfw = min(max(nfw, -40), 40); nbk = min(max(nbk, -40), 40);
    nfw = damping * mfw + (1 - damping) * nfw;
    nbk = damping * mbk + (1 - damping) * nbk;
    final_res = max(abs([nfw - mfw; nbk - mbk]));
    msum = msum + accumarray(dst, nfw - mfw, [Q 1]) + accumarray(src, nbk - mbk, [Q 1]);
    mfw = nfw; mbk = nbk;
    if final_res <= tol, converged = true; iters = it; break; end
end
rho = sigmoid_local(logLR + h0 + msum);
out = struct('rho', rho, 'converged', converged, 'iters', iters, 'final_res', final_res);
end

function s = sigmoid_local(x)
    s = 1 ./ (1 + exp(-x));
end

function s = lse2_local(a, b)
    m = max(a, b);
    s = m + log(exp(a - m) + exp(b - m));
end
