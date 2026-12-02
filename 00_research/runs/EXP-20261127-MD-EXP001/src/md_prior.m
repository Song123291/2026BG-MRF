function out = md_prior(op, varargin)
%MD_PRIOR  The parameterisation conversions of this round, in ONE place.
%
% CANONICAL MODEL OF THIS ROUND (0/1 scale):
%     p(t) propto exp( sum_i h_i t_i + b_nu * T_nu(t) + b_tau * T_tau(t) ),
%     t in {0,1}^Q,  T_d(t) = sum_{e in E_d} t_a t_b .
%
% THE PRODUCTION MODEL (Ising scale, from the P0 audit section 2.1):
%     p(s) propto exp( sum_i a_i s_i + sum_e kappa_e s_i s_j ),
%     s in {-1,+1}^Q,  a_i = -eta ,  kappa_e = beta_nu (nu edges) or
%     beta_tau (tau edges).
%
% THE CONVERSION (s = 2t - 1), derived and then numerically certified by
% tests/t_conv_factor.m:
%     h_i     = 2 a_i - 2 d^kappa_i ,
%     b_d     = 4 kappa_d ,
%     d^kappa_i = dnu_i * kappa_nu + dtau_i * kappa_tau   (WEIGHTED degree),
%     logZ_01 = logZ_Is + sum_i a_i - sum_d n_d * kappa_d .
%
% OPERATIONS ('op'):
%   'd_kappa'        (G, kap_nu, kap_tau)            -> 16x1 weighted degree
%   'h_from_a'       (G, a, kap_nu, kap_tau)         -> 16x1  (0/1 field)
%   'a_from_h'       (G, h, b_nu, b_tau)            -> 16x1  (Ising field)
%   'h_from_eta'     (G, eta, kap_nu, kap_tau)      -> 16x1  (production)
%   'eta_from_pi0'   (pi0)                           -> scalar
%   'beta01'         (kappa)                         -> 4*kappa
%   'kappa_from_b'   (b)                             -> b/4
%   'logit'          (p)                             -> log(p/(1-p))

op = lower(op);
switch op
    case 'd_kappa'
        G = varargin{1}; kap_nu = varargin{2}; kap_tau = varargin{3};
        out = G.dnu * kap_nu + G.dtau * kap_tau;
    case 'h_from_a'
        G = varargin{1}; a = varargin{2}(:); kap_nu = varargin{3}; kap_tau = varargin{4};
        assert(numel(a) == G.Q, 'MD_PRIOR:A', 'a must have Q entries');
        out = 2 * a - 2 * (G.dnu * kap_nu + G.dtau * kap_tau);
    case 'a_from_h'
        G = varargin{1}; h = varargin{2}(:); b_nu = varargin{3}; b_tau = varargin{4};
        assert(numel(h) == G.Q, 'MD_PRIOR:H', 'h must have Q entries');
        kap_nu = b_nu / 4; kap_tau = b_tau / 4;
        out = h / 2 + (G.dnu * kap_nu + G.dtau * kap_tau);
    case 'h_from_eta'
        G = varargin{1}; eta = varargin{2}; kap_nu = varargin{3}; kap_tau = varargin{4};
        out = -2 * eta - 2 * (G.dnu * kap_nu + G.dtau * kap_tau);
    case 'eta_from_pi0'
        p0 = varargin{1};
        assert(p0 > 0 && p0 < 1, 'MD_PRIOR:PI0', 'pi_0 must lie strictly inside (0,1)');
        out = -0.5 * log(p0 / (1 - p0));
    case 'beta01'
        out = 4 * varargin{1};
    case 'kappa_from_b'
        out = varargin{1} / 4;
    case 'logit'
        p = varargin{1};
        assert(all(p > 0 & p < 1), 'MD_PRIOR:LOGIT', 'logit needs p strictly inside (0,1)');
        out = log(p ./ (1 - p));
    otherwise
        error('MD_PRIOR:OP', 'unknown operation "%s"', op);
end
end
