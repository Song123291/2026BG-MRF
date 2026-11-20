function out = v3_pc_model(alpha, A, ybar, tau_eff, info, pm)
% V3_PC_MODEL -- THE ONE DECLARED PC MODEL AND EVERYTHING DERIVED FROM IT.
%
% IDENTITY: CONTINUOUS_REPAIR_V3_20261110 / PC
%
% THIS FUNCTION IS THE SINGLE SOURCE OF TRUTH FOR THE PC MODEL IN THIS
% ROUND. THE E STEP, THE M STEP, THE OBJECTIVE, THE GRADIENT AND THE
% EVIDENCE ARE ALL DERIVED FROM THE DENSITY WRITTEN HERE, NOT FROM A
% STORY ABOUT WHAT THE FROZEN CODE "PROBABLY MEANT".
%
% ========================== THE DECLARED MODEL ==========================
%   p(y | h)     = CN(ybar ; A*h , tau_eff*I_P)
%   p(h | alpha) = prod_k CN(h_k ; 0 , 1/eta_k),     eta = C*alpha
%   p(alpha)     = prod_k alpha_k^a * exp(-b*alpha_k) / Gamma(a)
%   C = I + beta*(L+R): the one-sided shifts by nD, ZERO FILL, NO WRAP.
%   C IS SYMMETRIC (L' = R).
%
% NOTE ON THE PRIOR: eta = C*alpha IS A **VECTOR**, SO p(h|alpha) IS A
% **DIAGONAL** PRIOR WHOSE PER-COORDINATE PRECISION IS THE SPATIALLY
% SMOOTHED FIELD (C*alpha)_k. THIS IS EXACTLY WHAT THE FROZEN E STEP
% USES (s_k = 1/eta_k). THE PREVIOUS ROUND EXPLAINED THE FROZEN M STEP
% WITH A DIFFERENT MODEL (A FULL PRECISION MATRIX sym(C*diag(alpha))).
% THAT EXPLANATION IS **NOT USED HERE**: IT IS TREATED AS A SEPARATE
% MODEL VARIANT, NOT AS THE MODEL UNDER TEST.
%
% ======================= THE POSTERIOR (E STEP) =======================
%   G     = A'*A/tau_eff + diag(eta)                (the posterior precision)
%   mu    = G^{-1} * (A'*ybar/tau_eff)             (the posterior mean)
%   var_k = (G^{-1})_{kk}                           (the posterior variance)
%   e_k   = |mu_k|^2 + var_k                        (the second moment)
%
% THE MARGINAL VARIANCES ARE THE **COLUMN** SUMS OF |L^{-1}|^2 (SEE
% v3_pc_exact_estep.m FOR THE DERIVATION AND FOR THE V1 DEFECT).
%
% ================== THE COMPLETE-DATA OBJECTIVE (M STEP) ==============
%   Q_c(alpha) = sum_k [ log(eta_k) - eta_k*e_k ] + sum_k [ a*log(alpha_k) - b*alpha_k ]
% with e HELD FIXED during the M step. (The minus sign and the shape a
% follow the DECLARED p(h|alpha): the complete-data log density of h is
% -0.5*sum_k [ log(eta_k) + eta_k*|h_k|^2 ], so the CONSTANT -0.5 and
% the FACTOR 1/2 ARE DROPPED and the shape becomes a, NOT a-0.5. The
% a-0.5 of the previous round's "coupled model" belongs to THAT model.)
%
% ================== THE FISHER (KKT) GRADIENT ========================
%   dQ_c/dalpha_j = [ C' * (1./eta - e) ]_j + a/alpha_j - b
% (the chain rule through eta = C*alpha). THIS IS COMPUTED INDEPENDENTLY
% OF THE M STEP'S INTERNAL 1-D DERIVATIVE, SO IT IS A REAL CROSS-CHECK
% OF THE M STEP, NOT A RESTATEMENT OF IT.
%
% ======================= THE MARGINAL EVIDENCE ========================
%   Sigma_y = tau_eff*I + A*diag(1/eta)*A'
%   log det Sigma_y = P*log(tau_eff) + log det G - sum_k log(eta_k)
%   y'*Sigma_y^{-1}*y = ||y - A*mu||^2/tau_eff + mu'*diag(eta)*mu
% (THE SECOND IDENTITY IS NOT OPTIONAL: A*G^{-1}A'/tau IS **NOT**
% IDEMPOTENT, SO THE NAIVE FORM IS WRONG.)
%   log p(y|alpha) = const - [ log det G - sum_k log(eta_k)
%                                 + ||y-A*mu||^2/tau_eff + mu'*diag(eta)*mu ]
% (THE **COMPLEX** CONVENTION: NO FACTOR 1/2. THE COMPLEX GAUSSIAN
%  DENSITY IS exp(-eta*|h|^2)/(pi*eta); THE REAL ONE CARRIES THE 1/2.
%  USING THE REAL CONVENTION HERE WHILE Q_c USES THE COMPLEX ONE MAKES
%  THE PAIR INCONSISTENT AND THE EVIDENCE NEED NOT INCREASE.)
%
% ====================== THE EVIDENCE GRADIENT =========================
% WITH r = y - A*mu, p = G^{-1}*A'*r/tau_eff, q = G^{-1}*(eta.*mu):
%   dL/dalpha_j = -[ C' * diag(G^{-1}) ]_j + (C*(1./eta))_j
%                 - 2*Re[ C'*(conj(p).*mu) ]_j - [C'*|mu|^2]_j
%                 + 2*Re( [C'*(q.*conj(mu))]_j )
% (THE TRACE TERM IS **[C'*diag(G^{-1})]_j**, NOT (G^{-1}C)_{jj}: THE
% TRACE OF G^{-1} TIMES A **DIAGONAL** MATRIX ONLY SEES THE DIAGONAL OF
% G^{-1}. **THE SUMMARY EQUATION ABOVE WAS STALE IN THE V2 HEADER** (IT
% STILL SHOWED THE DEFECTIVE (G^{-1}C)_{jj} FORM) WHILE THE CODE WAS
% ALREADY CORRECT; THE EQUATION IS CORRECTED HERE. RE-DERIVED AND
% RE-VERIFIED IN THIS ROUND: reports/PC_V3_ZH.md ; THE CHECK IS
% probes/v3_probe_pc_evidence_grad.m.)
%
% THE OPTIONS pm:
%   pm.beta, pm.nD, pm.a, pm.b      the model constants
%   pm.want_evidence_gradient       false by default (it costs O(Q^3))
if nargin < 6 || isempty(pm), pm = struct(); end
if ~isfield(pm,'beta'), pm.beta = 0.5; end
if ~isfield(pm,'nD'),   pm.nD = 40;   end
if ~isfield(pm,'a'),    pm.a = 1;     end
if ~isfield(pm,'b'),    pm.b = 0.01;  end
if ~isfield(pm,'want_evidence_gradient'), pm.want_evidence_gradient = false; end

alpha = alpha(:); Q = numel(alpha);
beta = pm.beta; nD = pm.nD; a = pm.a; b = pm.b;
assert(isscalar(beta) && beta>=0 && isfinite(beta), 'V3:MODEL_BETA', ...
    'beta must be a finite nonnegative scalar');
assert(isscalar(nD) && nD==fix(nD) && nD>=1 && nD<=Q-1, 'V3:MODEL_ND', ...
    'nD must be an integer in 1..Q-1');
assert(isscalar(a) && a>0 && isfinite(a), 'V3:MODEL_A', 'a must be positive');
assert(isscalar(b) && b>0 && isfinite(b), 'V3:MODEL_B', 'b must be positive');
assert(all(alpha>0) && all(isfinite(alpha)), 'V3:MODEL_ALPHA', ...
    'alpha must be finite and positive');

% ---- eta = C*alpha (the banded operator, never a dense C) ---------------
am = [zeros(nD,1); alpha(1:end-nD)];
ap = [alpha(nD+1:end); zeros(nD,1)];
eta = alpha + beta*(am+ap);
assert(all(eta>0), 'V3:MODEL_ETA','eta must be strictly positive');

% ---- the exact posterior -------------------------------------------------
G = info.AtA/tau_eff + diag(eta);
G = (G+G')/2;
[L,flag] = chol(G,'lower');
assert(flag==0, 'V3:MODEL_CHOL','the posterior precision is not positive definite');
B = L\eye(Q);                       % B = L^{-1} (a solve, NOT an inverse)
Sinv_diag = real(sum(abs(B).^2,1)).';   % the COLUMN sums  (see the header)
mu = L'\(L\(info.Aty/tau_eff));
var = Sinv_diag;
e = abs(mu).^2 + var;

% ---- the complete-data objective and the Fisher gradient -----------------
w = e + beta*([zeros(nD,1); e(1:end-nD)] + [e(nD+1:end); zeros(nD,1)]);  % w = C'*e
Qc = sum(log(eta)) - sum(alpha.*w) + sum(a*log(alpha) - b*alpha);
% THE FISHER GRADIENT (an INDEPENDENT computation of dQ_c/dalpha)
one_eta = 1./eta;
r1 = one_eta - e;                   % r1 = 1./eta - e
g1 = r1;                            % C'*r1 by the banded operator
g1(nD+1:end) = g1(nD+1:end) + beta*r1(1:end-nD);
g1(1:end-nD) = g1(1:end-nD) + beta*r1(nD+1:end);
gQc = g1 + a./alpha - b;

% ---- the marginal evidence ----------------------------------------------
r = ybar - A*mu;
quad = real(r'*r)/tau_eff + sum(eta.*abs(mu).^2);
logdetG = 2*sum(log(diag(L)));
% THE **COMPLEX** CONVENTION: THE COMPLEX GAUSSIAN DENSITY IS
    % exp(-eta*|h|^2)/(pi*eta) -- THERE IS **NO FACTOR 1/2** IN EITHER
    % TERM (THE REAL GAUSSIAN HAS ONE). THE PREVIOUS ROUND (AND THE
    % FIRST VERSION OF THIS FILE) USED THE **REAL** CONVENTION HERE
    % WHILE THE COMPLETE-DATA OBJECTIVE Q_c USED THE COMPLEX ONE, SO
    % THE TWO WERE INCONSISTENT: THE "EM" WAS NOT AN EM OF ANY SINGLE
    % MODEL AND THE EVIDENCE DECREASED INSTEAD OF INCREASING (MEASURED:
    % 28 DECREASES OUT OF 29 ROUNDS ON THE FIXTURE).
    logev = -(logdetG - sum(log(eta)) + quad);         % the alpha-dependent part

out = struct();
out.alpha = alpha; out.eta = eta; out.mu = mu; out.var = var; out.e = e;
out.Qc = Qc; out.gQc = gQc; out.w = w;
% THE HYPERPRIOR LOG DENSITY (THE CONSTANT -Q*log Gamma(a) IS DROPPED):
%   log p(alpha) = sum_k [ a*log(alpha_k) - b*alpha_k ]
% IT IS NEEDED BECAUSE **THE EM OBJECTIVE IS THE JOINT**, NOT THE
% MARGINAL LIKELIHOOD: THE M STEP MAXIMISES THE JOINT LOG POSTERIOR
%   log p(y|alpha) + log p(alpha),
% AND THE M STEP MAY **TRADE** THE DATA FIT AGAINST THE HYPERPRIOR. THE
% MARGINAL LIKELIHOOD ALONE IS **NOT** MONOTONE. (THE PREVIOUS ROUND
% CHECKED THE MARGINAL LIKELIHOOD AND CALLED IT "THE EVIDENCE"; THAT IS
% THE WRONG QUANTITY, AND IT IS WHY ITS "MONOTONE EVIDENCE" CLAIM
% COULD NOT HOLD.)
loghyper = sum(a*log(alpha) - b*alpha);
out.loghyper = loghyper;
out.logjoint = logev + loghyper;   % THE QUANTITY THE EM MUST NOT DECREASE
out.logev = logev; out.quad = quad; out.logdetG = logdetG;
out.G = G; out.L = L; out.B = B;

% ---- the evidence gradient (optional, O(Q^3) extra) ----------------------
if pm.want_evidence_gradient
    % (i) THE LOG-DETERMINANT TERM:
    %     d log det G / d alpha_j = tr(G^{-1} * diag(C(:,j)))
    %                             = sum_k G^{-1}_{kk} C(k,j)
    %                             = [ C' * diag(G^{-1}) ]_j .
    % **THE OFF-DIAGONALS OF G^{-1} DO NOT ENTER**: THE TRACE OF
    % G^{-1} TIMES A **DIAGONAL** MATRIX ONLY SEES THE DIAGONAL OF
    % G^{-1}. (THE PREVIOUS ROUND'S EVIDENCE GRADIENT USED
    % (G^{-1}C)_{jj}, A DIFFERENT QUANTITY. THAT GRADIENT WAS NEVER
    % VERIFIED; THIS IS THE THIRD DEFECT FOUND IN IT.)
    dg = Sinv_diag;                                  % real, by construction
    sC = dg;
    sC(nD+1:end) = sC(nD+1:end) + beta*dg(1:end-nD);
    sC(1:end-nD) = sC(1:end-nD) + beta*dg(nD+1:end);
    cc = one_eta;                                   % C*(1./eta)
    cc(nD+1:end) = cc(nD+1:end) + beta*one_eta(1:end-nD);
    cc(1:end-nD) = cc(1:end-nD) + beta*one_eta(nD+1:end);
    pp = G\(A'*r)/tau_eff;                          % p = G^{-1} A' r / tau
    qq = G\(eta.*mu);                                % q = G^{-1} (eta.*mu)
    % (iii) THE DATA TERM. THE CHAIN RULE GIVES
    %     f3' = (2/tau)*Re[ r'*A*G^{-1}*diag(C(:,j))*mu ]
    % AND r'*A*G^{-1}/tau = **p'** (THE **CONJUGATE** TRANSPOSE OF p,
    % BECAUSE p = G^{-1}*A'*r/tau AND (A'*r)' = r'*A). SO THE SUM IS OVER
    % **conj(p)**: THE FIRST VERSION OF THIS FILE USED p (WITHOUT THE
    % CONJUGATE) AND WAS **WRONG BY 10% ON THIS TERM** (IT WAS CAUGHT BY
    % THE CENTRAL DIFFERENCE; THE SAME TRAP APPEARS IN THE OTHER
    % TRANSPOSE-SENSITIVE QUANTITIES OF THIS PROJECT).
    pm_ = conj(pp).*mu;
    g3 = pm_;                                        % C'*(conj(p).*mu)
    g3(nD+1:end) = g3(nD+1:end) + beta*pm_(1:end-nD);
    g3(1:end-nD) = g3(1:end-nD) + beta*pm_(nD+1:end);
    % (iii) THE DATA TERM: ||r||^2 IS REAL, SO ITS DERIVATIVE IS THE REAL
    % PART OF THE ONE-SIDED DERIVATIVE. (WITHOUT THE Re() THE GRADIENT
    % WOULD BE COMPLEX -- A COMPLEX GRADIENT OF A REAL OBJECTIVE MEANS A
    % MISSING CONJUGATE.)
    g3 = real(g3);
    m2 = abs(mu).^2;
    g4 = m2;                                         % C'*|mu|^2
    g4(nD+1:end) = g4(nD+1:end) + beta*m2(1:end-nD);
    g4(1:end-nD) = g4(1:end-nD) + beta*m2(nD+1:end);
    qm = qq.*conj(mu);
    g5 = qm;                                         % C'*(q.*conj(mu))
    g5(nD+1:end) = g5(nD+1:end) + beta*qm(1:end-nD);
    g5(1:end-nD) = g5(1:end-nD) + beta*qm(nD+1:end);
    % THE FACTORS: L = -0.5*[f1 - f2 + f3 + f4] WITH
    %   f1' = sC,  f2' = cc,  f3' = 2*g3 (THE DATA TERM'S DERIVATIVE
    %   IS **TWICE** g3, BECAUSE ||r||^2 IS REAL AND ITS DERIVATIVE
    %   IS 2*Re[...]),  f4' = g4 - 2*Re(g5).
    % => (iii) IS -0.5*f3' = **-g3**, NOT -0.5*g3.
    % WITH L = -(f1 - f2 + f3 + f4) (THE COMPLEX CONVENTION, NO 1/2):
    %   dL/dalpha_j = -f1' + f2' - f3' - f4'
    %               = -sC + cc - 2*g3 - g4 + 2*Re(g5)
    % (f3' = 2*g3 AND f4' = g4 - 2*Re(g5), AS BEFORE.)
    gEv = -sC + cc - 2*g3 - g4 + 2*real(g5);
    out.gEv = gEv;
    out.ev_parts = struct('sC',sC,'cc',cc,'g3',g3,'g4',g4,'g5',g5, ...
        'p',pp,'q',qq);
else
    out.gEv = [];
end
end
