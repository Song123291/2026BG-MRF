function out = v3_hb_model(action, varargin)
% V3_HB_MODEL -- THE CLOSED PROJECT MODEL OF THE HB ARM: THE JOINT
% DENSITY, THE DETERMINISTIC RELATIONS AND EVERY CONDITIONAL.
%
% IDENTITY: CONTINUOUS_REPAIR_V3_20261110 / HB
%
% =====================================================================
% THE RANDOM VARIABLES
%   h      C^Q            the channel coefficients
%   alpha  R_+^{nL x nK}  the per-cell weight hyper-parameters
%   gamma  R_+^{nL}       the per-row scale hyper-parameters
%   zeta   R_+^{nL}       the per-row rate hyper-parameters of alpha
%   lambda R_+            the rate hyper-parameter of gamma
% THE POINT PARAMETERS
%   chi = 0.5, beta = 0.5, nL, nK = Q/nL, the known noise variance tau,
%   init = 0.25.
%
% =====================================================================
% THE DETERMINISTIC RELATIONS (NOT RANDOM FACTORS)
%   num_lk   = (C_beta*alpha)_lk = alpha_lk + beta*(alpha_{l,k-1}+alpha_{l,k+1})
%              (ZERO FILL, NO WRAP, ON THE k AXIS)
%   mu_lm_lk = h2_lk + beta*(h2_{l,k-1} + h2_{l,k+1})      (h2 = |h|^2)
%   Omega_lk = gamma_l / num_lk                          (the prior VARIANCE)
%
% **NU IS NOT A RANDOM VARIABLE IN THIS MODEL.** num IS A RELATION. THE
% FROZEN CODE AGREES: fun4_hbprior_uamp_v2.m:56-57 BUILDS num FROM alpha
% AND THERE IS NO RANDOM BLOCK FOR nu ANYWHERE IN THE FROZEN CODE. THE
% INCOHERENCE IS NOT THERE; IT IS IN THE **gamma** STEP (SEE 'gig_params').
%
% =====================================================================
% THE JOINT DENSITY (THE CHAIN-RULE FACTORISATION)
%   p(h, alpha, gamma, zeta, lambda)
%     = prod_lk CN(h_lk ; 0, gamma_l/num_lk)                    (the h block)
%     * prod_lk Gamma(alpha_lk ; 3chi+1, mu_lm_lk/gamma_l + zeta_l) (alpha)
%     * prod_l  Gamma(zeta_l ; nK+1, sum_k alpha_lk)             (zeta)
%     * prod_l  Exp(gamma_l ; rate = lambda)                     (gamma)
%     * 1                                                        (p(lambda))
%
% TWO SUBTLETIES THAT THE PREVIOUS ROUND GOT WRONG, AND THAT ARE
% RE-DERIVED HERE (THEY ARE THE REASON THE OBJECTIVE BELOW IS NOT THE
% PREVIOUS ROUND'S OBJECTIVE):
%   (1) THE SHAPE OF THE ALPHA BLOCK IS 3chi+1, SO ITS MODE (THE MAP) IS
%       3chi/rate. THE FROZEN UPDATE 3chi/(mulm/gamma+zeta) IS THEREFORE
%       THE MAP OF THE **DECLARED** BLOCK. BUT THE LOG DENSITY OF THAT
%       BLOCK IS (3chi+1)*log(alpha), **NOT** 3chi*log(alpha): THE
%       PREVIOUS ROUND WROTE 3chi*log(alpha) IN ITS OBJECTIVE, WHICH
%       CHANGES THE MAXIMISER.
%   (2) THE ZETA BLOCK IS A **PROPER** Gamma(zeta_l ; nK+1, sum_k
%       alpha_lk), SO ITS LOG DENSITY CONTAINS (nK+1)*log(sum_k
%       alpha_lk). THAT TERM **DEPENDS ON ALPHA** AND IS THEREFORE PART
%       OF THE MODEL'S OWN CONDITIONAL OF ALPHA. THE PREVIOUS ROUND'S
%       OBJECTIVE DROPPED IT.
% =====================================================================
switch action
    case 'num'
        % num = C_beta*alpha (the block coupling on the k axis)
        alpha = varargin{1}; beta = varargin{2};
        out = alpha + beta*[zeros(size(alpha,1),1), alpha(:,1:end-1)] ...
                  + beta*[alpha(:,2:end), zeros(size(alpha,1),1)];
    case 'mulm'
        % mu_lm = the coupled second moment (the SAME operator on h2).
        % THE EXPRESSION IS THE FROZEN SOURCE'S OWN (fun4_hbprior_uamp_v2.m
        % :66-68), SO THAT THE ARITHMETIC IS BIT-FOR-BIT THE SAME.
        h2 = varargin{1}; beta = varargin{2};
        out = h2 + beta*([zeros(size(h2,1),1), h2(:,1:end-1)] + ...
                         [h2(:,2:end), zeros(size(h2,1),1)]);
    case 'cshift'
        % C'*X FOR THE BANDED C = I + beta*(SHIFT_{+1} + SHIFT_{-1})
        % (ZERO FILL). C IS SYMMETRIC, SO C' = C.
        X = varargin{1}; beta = varargin{2};
        out = X + beta*[zeros(size(X,1),1), X(:,1:end-1)] ...
                 + beta*[X(:,2:end), zeros(size(X,1),1)];
    case 'omega'
        % Omega = gamma./num, RESHAPED TO THE Q VECTOR (l FASTEST)
        gamma = varargin{1}; num = varargin{2}; Q = varargin{3};
        out = reshape(gamma(:)./num, Q, 1);
    case 'log_joint'
        % THE LOG OF THE JOINT DENSITY (EVERY TERM IS WRITTEN OUT; THE
        % TERMS THAT DO NOT DEPEND ON THE ARGUMENTS ARE KEPT, SO THAT
        % THE GAMMA-CONDITIONAL CAN BE READ OFF BY DIFFERENCING).
        h = varargin{1}; alpha = varargin{2}; gamma = varargin{3};
        zeta = varargin{4}; lambda = varargin{5};
        chi = varargin{6}; beta = varargin{7};
        Q = numel(h); nL = numel(gamma); nK = Q/nL;
        num = v3_hb_model('num',alpha,beta);
        h2 = abs(h).^2;
        h2lk = reshape(h2,nL,nK);
        mulm = v3_hb_model('mulm',h2lk,beta);
        gam = reshape(gamma,nL,1);
        zeta = reshape(zeta,nL,1);
        % --- the h block: sum_lk [ log num_lk - log(pi*gamma_l)
        %                            - num_lk*|h_lk|^2/(2*gamma_l) ]
        % (THE 1/2 IS THE ONE OF THE COMPLEX NORMAL DENSITY: OMEGA_lk =
        % gamma_l/num_lk IS THE PRIOR **VARIANCE** (THAT IS HOW THE
        % FROZEN CODE USES IT IN THE CONJUGATE STEP, fun4_hbprior_uamp_v2
        % .m:59-61), SO THE DENSITY CARRIES THE FACTOR 1/2.)
        t1 = sum(sum(log(num)));
        t2 = -nK*sum(log(gam));
        t3 = 0;
        for l=1:nL
            t3 = t3 - sum(num(l,:).*h2lk(l,:))/(2*gam(l));
        end
        % --- the alpha block: sum_lk [ (3chi+1)*log alpha_lk
        %                               - alpha_lk*(mulm_lk/gamma_l+zeta_l) ]
        t4 = (3*chi+1)*sum(sum(log(alpha)));
        t5 = 0;
        for l=1:nL
            t5 = t5 - sum(alpha(l,:).*(mulm(l,:)/gam(l) + zeta(l)));
        end
        % --- the zeta block: sum_l [ nK*log zeta_l + (nK+1)*log(sum_k
        %                            alpha_lk) - zeta_l*sum_k alpha_lk ]
        t6 = nK*sum(log(zeta));
        t7 = sum((nK+1)*log(sum(alpha,2)));
        t8 = -sum(zeta.*sum(alpha,2));
        % --- the gamma block: sum_l [ log lambda - lambda*gamma_l ]
        t9 = nL*log(lambda) - lambda*sum(gamma);
        out = t1+t2+t3+t4+t5+t6+t7+t8+t9;
    case 'alpha_map'
        % THE MAP OF THE ALPHA BLOCK **ALONE** (THE FROZEN SURROGATE):
        %   alpha_lk ~ Gamma(3chi+1, rate = mulm_lk/gamma_l + zeta_l)
        %   => the mode = 3chi / (mulm_lk/gamma_l + zeta_l).
        % THE RATE IS mulm_lk/gamma_l + zeta_l; GAMMA AND ZETA ARE INDEXED
        % BY THE ROW l, SO THEY ARE **COLUMNS** [nL,1] AND MULTIPLY ROW l.
        gam = varargin{1}; zeta = varargin{2}; mulm = varargin{3}; chi = varargin{4};
        gam = reshape(gam,[],1); zeta = reshape(zeta,[],1);
        out = (3*chi) ./ (mulm./gam + zeta);
    case 'zeta_mean'
        alpha = varargin{1}; nK = varargin{2};
        out = (nK+1)./sum(alpha,2);
    case 'lambda_mean'
        gam = varargin{1}; nL = varargin{2};
        out = (nL+1)./sum(gam);
    case 'gig_params'
        % THE CONDITIONAL OF THE GAMMA BLOCK, IN THE MODEL'S OWN JOINT.
        %
        %   log q(gamma_l | h, alpha, zeta, lambda)
        %     = sum_k [ log num_lk - log gamma_l - num_lk*|h_lk|^2/(2*gamma_l) ]
        %       + log lambda - lambda*gamma_l
        %       - sum_k alpha_lk*mulm_lk/gamma_l                (the alpha block)
        %     = const - nK*log gamma_l - (S_l/2 + T_l)/gamma_l - lambda*gamma_l
        %   WITH S_l = sum_k num_lk*|h_lk|^2 AND T_l = sum_k alpha_lk*mulm_lk.
        % IN THE STANDARD GIG f(x) propto x^(p-1) exp(-(a*x + b/x)/2) THIS IS
        %   p = 1-nK, a = 2*lambda, b = S_l + 2*T_l.
        % TWO READINGS, BOTH REGISTERED:
        %   the_b  = S_l + 2*T_l   THE **COMPLETE-DATA** CONDITIONAL
        %                             (gamma given h AND alpha).
        %   the_b_mf = S_l         THE **MEAN-FIELD** CONDITIONAL (the
        %                             alpha block's rate is evaluated at
        %                             E[1/gamma], which is CONSTANT in
        %                             gamma, so T_l does not enter).
        % IN BOTH CASES THE EXPONENT IS gamma^{-nK}, SO
        %   p = 1-nK, a = 2*lambda,
        % AND THE FROZEN CODE'S gamma = sqrt(S_l/lambda) IS THE MODE OF
        % THE **p = 1** GIG WITH b = 2*S_l (WHICH ALSO DROPS THE FACTOR
        % 1/2 OF THE COMPLEX NORMAL DENSITY), NOT OF THIS ONE.
        num = varargin{1}; e = varargin{2}; nK = varargin{3}; lambda = varargin{4};
        alpha = varargin{5}; mulm = varargin{6};
        Q = numel(e); nL = size(num,1);
        elk = reshape(e,nL,nK);
        S = sum(num.*elk,2);
        T = sum(alpha.*mulm,2);
        out = struct('the_p',1-nK,'the_a',2*lambda, ...
                     'the_b',S+2*T,'the_b_mf',S, ...
                     'the_S',S,'the_T',T,'the_nL',nL,'the_nK',nK, ...
                     'the_mode_p1_frozen',sqrt(max(S,0)./lambda), ...
                     'the_mode_p1_model',v3_hb_gig_mode(1,2*lambda,2*S), ...
                     'the_mode_declared',v3_hb_gig_mode(1-nK,2*lambda,S+2*T), ...
                     'the_mode_declared_mf',v3_hb_gig_mode(1-nK,2*lambda,S));
    case 'gig_mode'
        % THE MODE OF THE **DENSITY** OF THE STANDARD GIG (SEE THE LOCAL
        % FUNCTION BELOW). IT IS A PUBLIC ACTION SO THAT THE PROBES AND
        % THE ARM USE **ONE** IMPLEMENTATION.
        out = v3_hb_gig_mode(varargin{1}, varargin{2}, varargin{3});
    case 'h_post'
        % THE PER-COORDINATE CONJUGATE OF THE PRIOR CN(0,Omega_lk) WITH
        % THE UAMP EXTRINSIC MESSAGE CN(q_hat,vq).
        Om = varargin{1}; qhat = varargin{2}; vq = varargin{3};
        var = Om.*vq./(Om+vq);
        mu = (Om./(Om+vq)).*qhat;
        out = struct('mu',mu,'var',var);
    otherwise
        error('V3:HB_MODEL_API','the unknown v3_hb_model action %s', action);
end
end
% =========================================================================
function x = v3_hb_gig_mode(p, a, b)
% THE MODE OF THE **DENSITY** OF THE STANDARD GIG
%     f(x) propto x^(p-1) exp(-(a*x + b/x)/2),
% I.E. THE STATIONARY POINT OF log f:
%     x* = [(p-1) + sqrt((p-1)^2 + a*b)] / a.
% IT IS sqrt(b/a) **ONLY IF p = 1**. THE FORM IS RATIONALISED FOR p < 1
% (THE DIRECT FORM CANCELS TO ZERO FOR |p-1| >> sqrt(a*b)).
assert(all(a>0 & b>0), 'V3:HB_MODE_AB','a and b must be positive');
q = p-1; d = sqrt(q*q + a*b);
if q >= 0
    x = (q+d)/a;
else
    x = b./(d-q);
end
end
