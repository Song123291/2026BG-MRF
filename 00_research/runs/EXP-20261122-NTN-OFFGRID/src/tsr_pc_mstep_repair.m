function [anew, q_before, q_after, nsw, info] = tsr_pc_mstep_repair(alpha, e, a, b, beta, nD, maxsweeps, tol)
% TSR_PC_MSTEP_REPAIR -- THE EXACT M STEP ON THE DECLARED COMPLETE-DATA
% OBJECTIVE (THIS ROUNDS OWN COPY, WITH THE **beta == 0 PATH FIX**).
%
% IDENTITY: TDLC_SIX_ARM_REPAIRED_RERUN_20261111 / EXT_BTSGM
%
% THE OBJECTIVE (from v3_pc_model.m):
%   Q_c(alpha) = sum_k [ log(eta_k) - eta_k*e_k ] + sum_k [ a*log(alpha_k) - b*alpha_k ]
% with eta = C*alpha, C = I + beta*(L+R), and e HELD FIXED.
%
% Q_c IS CONCAVE ON THE POSITIVE ORTHANT (the log of a positive affine
% function is concave, a*sum log(alpha) is strictly concave for a > 0, and
% the data term is linear), AND THE ONE-DIMENSIONAL SUB-PROBLEM IS
% STRICTLY CONCAVE, SO THE CYCLIC COORDINATE ASCENT WITH EXACT 1-D
% MAXIMISATIONS CONVERGES TO THE UNIQUE GLOBAL MAXIMISER. EVERY SINGLE
% COORDINATE UPDATE NEVER DECREASES Q_c.
%
% THE 1-D SUB-PROBLEM (all the other coordinates fixed), with t = alpha_j:
%   f(t) = log(t+c1) + [lo]*log(c2+beta*t) + [hi]*log(c3+beta*t)
%          - w_j*t + a*log(t) - b*t
%   f'(t) = 1/(t+c1) + [lo]*beta/(c2+beta*t) + [hi]*beta/(c3+beta*t)
%           - w_j + a/t - b                       (STRICTLY DECREASING)
%   f''(t) = -1/(t+c1)^2 - [lo]*beta^2/(c2+beta*t)^2
%            - [hi]*beta^2/(c3+beta*t)^2 - a/t^2  (STRICTLY NEGATIVE)
% so the sub-problem is solved by a SAFEGUARDED NEWTON ITERATION.
%
% ONLY THREE ENTRIES OF eta DEPEND ON alpha_j (eta_j, eta_{j-nD},
% eta_{j+nD}), WHICH IS WHY THE SUB-PROBLEM IS 1-D AND WHY THE C
% COUPLING DOES NOT APPEAR ELSEWHERE.
%
% THE KKT RESIDUAL OF THE RESULT IS **NOT** COMPUTED HERE: it is computed
% INDEPENDENTLY by v3_pc_grad_res.m FROM THE FISHER IDENTITY
% dQ_c/dalpha_j = [C'*(1./eta - e)]_j + a/alpha_j - b, WHICH IS A
% DIFFERENT DERIVATION. THAT IS WHAT MAKES IT A CROSS-CHECK.
%
% **DEFECT FOUND AND FIXED ON 2026-11-15 (THE beta == 0 PATH)**: the
% separable branch returned WITHOUT ASSIGNING THE OUTPUT nsw, SO THE CALLER
% DIED WITH "Output argument nsw (and possibly others) not assigned a
% value". THE BRANCH WAS **NEVER EXERCISED** BY THE V3 ROUND (EVERY
% CONFIGURATION USED beta = 0.5), WHICH IS WHY IT SURVIVED THE AUDIT.
% THE FIX ONLY ADDS THE MISSING ASSIGNMENT; **THE beta > 0 PATH IS
% BYTE-FOR-BYTE UNCHANGED**, SO THE V3 ROUND's RESULTS STILL REPRODUCE.
if nargin < 8 || isempty(maxsweeps), maxsweeps = 200; end
if nargin < 9 || isempty(tol), tol = 1e-13; end
assert(isvector(alpha) && numel(alpha)>1, 'V3:MSTEP_DIM','alpha must be a vector');
assert(isscalar(beta) && isfinite(beta) && beta>=0, 'V3:MSTEP_BETA', ...
    'beta must be a finite nonnegative scalar');
assert(isscalar(a) && isfinite(a) && a>0, 'V3:MSTEP_A','a must be positive');
assert(isscalar(b) && isfinite(b) && b>0, 'V3:MSTEP_B','b must be positive');
assert(numel(e)==numel(alpha), 'V3:MSTEP_DIM','e and alpha must have the same length');

Q = numel(alpha);
alpha = alpha(:); e = e(:);
assert(all(alpha>0) && all(isfinite(alpha)), 'V3:MSTEP_ALPHA', ...
    'alpha must be finite and positive');

% ---- the coefficients that do not change during the M step ----------------
% w = C'*e (C is symmetric), and the shift structure of eta.
w = e + beta*([zeros(nD,1); e(1:end-nD)] + [e(nD+1:end); zeros(nD,1)]);
eta = alpha + beta*([zeros(nD,1); alpha(1:end-nD)] + [alpha(nD+1:end); zeros(nD,1)]);
q_before = v3_pc_qc(alpha, eta, w, a, b);

if beta==0
    % THE SEPARABLE CASE: THE EXACT CLOSED FORM alpha_k = (a+1)/(e_k+b)
    anew = (a+1) ./ (w + b);
    q_after = v3_pc_qc(anew, anew, w, a, b);
    nsw = 0;       % THE SEPARABLE CASE TAKES NO COORDINATE SWEEP
    info = struct('sweeps',0,'closed_form',true,'max_rel_step',0, ...
        'q_decrease', q_after<q_before);
    return
end

nsw = 0; maxrel = Inf; qdec = false;
for sw = 1:maxsweeps
    dmax = 0; qprev = v3_pc_qc(alpha, eta, w, a, b);
    for j = 1:Q
        c1 = 0; c2 = 0; c3 = 0; haslo = false; hashi = false;
        if j > nD
            c1 = c1 + beta*alpha(j-nD);
            c2 = alpha(j-nD);
            if j-nD > nD, c2 = c2 + beta*alpha(j-2*nD); end
            haslo = true;
        end
        if j <= Q-nD
            c1 = c1 + beta*alpha(j+nD);
            c3 = alpha(j+nD);
            if j+2*nD <= Q, c3 = c3 + beta*alpha(j+2*nD); end
            hashi = true;
        end
        told = alpha(j);
        tnew = v3_pc_coord(told, c1, c2, c3, haslo, hashi, w(j), a, b, beta);
        if tnew ~= told
            dt = tnew - told;
            alpha(j) = tnew;
            eta(j) = eta(j) + dt;
            if haslo, eta(j-nD) = eta(j-nD) + beta*dt; end
            if hashi, eta(j+nD) = eta(j+nD) + beta*dt; end
            dmax = max(dmax, abs(dt)/max(abs(tnew),eps));
        end
    end
    nsw = sw; maxrel = dmax;
    qnow = v3_pc_qc(alpha, eta, w, a, b);
    if qnow < qprev - 1e-12*max(abs(qprev),1)
        qdec = true;      % A COORDINATE ASCENT MUST NEVER DECREASE Q_c
    end
    if dmax <= tol, break; end
end
q_after = v3_pc_qc(alpha, eta, w, a, b);
anew = alpha;
info = struct('sweeps',nsw,'closed_form',false,'max_rel_step',maxrel, ...
    'q_decrease',qdec);
end
% =========================================================================
function t = v3_pc_coord(t0, c1, c2, c3, haslo, hashi, wj, a, b, beta)
% THE EXACT 1-D MAXIMISER (A SAFEGUARDED NEWTON ITERATION).
t = t0;
lo = 0; hi = [];
for it = 1:100
    fp = 1/(t+c1) + a/t - b - wj;
    if haslo, fp = fp + beta/(beta*t+c2); end
    if hashi, fp = fp + beta/(beta*t+c3); end
    if fp > 0
        if t > lo, lo = t; end
    else
        hi = t;
    end
    fpp = -1/(t+c1)^2 - a/t^2;
    if haslo, fpp = fpp - beta^2/(beta*t+c2)^2; end
    if hashi, fpp = fpp - beta^2/(beta*t+c3)^2; end
    tn = t - fp/fpp;
    if ~(isfinite(tn) && tn>0 && (isempty(hi) || tn<hi) && tn>lo)
        if isempty(hi), tn = 2*t; else, tn = 0.5*(lo+hi); end
    end
    if abs(tn-t) <= 1e-15*max(abs(tn),1)
        t = tn; break;
    end
    t = tn;
end
end
% =========================================================================
function Q = v3_pc_qc(alpha, eta, w, a, b)
% THE DECLARED COMPLETE-DATA OBJECTIVE, WITH THE SHIFT STRUCTURE
% (NO DENSE C):  sum log(eta) - alpha'*(C'*e) + sum(a*log(alpha) - b*alpha)
Q = sum(log(eta)) - sum(alpha.*w) + sum(a*log(alpha) - b*alpha);
end
