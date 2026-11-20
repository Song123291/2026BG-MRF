function out = tud_bp(logLR, E, kapE, Q, h0, damping, maxit, tol)
% VERBATIM copy of the production bp_core_field_local (read-only harness;
% source: fig2_bg_mrf_v531_mrf_contribution.m). NOT modified.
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
    Afw = logLR(src)+h0(src)+msum(src)-mbk;
    Abk = logLR(dst)+h0(dst)+msum(dst)-mfw;
    nfw = lse2_local(kapE+Afw, -kapE)-lse2_local(Afw-kapE, kapE);
    nbk = lse2_local(kapE+Abk, -kapE)-lse2_local(Abk-kapE, kapE);
    nfw = min(max(nfw, -40), 40); nbk = min(max(nbk, -40), 40);
    nfw = damping*mfw+(1-damping)*nfw;
    nbk = damping*mbk+(1-damping)*nbk;
    final_res = max(abs([nfw-mfw; nbk-mbk]));
    msum = msum+accumarray(dst, nfw-mfw, [Q 1])+accumarray(src, nbk-mbk, [Q 1]);
    mfw = nfw; mbk = nbk;
    if final_res <= tol, converged = true; iters = it; break; end
end
rho = sigmoid_local(logLR+h0+msum);
out = struct('rho', rho, 'converged', converged, 'iters', iters, 'final_res', final_res);
end

function s = sigmoid_local(x)
    s = 1./(1 + exp(-x));
end

function s = lse2_local(a, b)
    m = max(a, b);
    s = m + log(exp(a-m) + exp(b-m));
end
