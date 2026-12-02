function ge=av_mrf_envelope_grad_v2(C,E,nd,nl,theta,Tpost)
% AV_MRF_ENVELOPE_GRAD_V2 -- the ENVELOPE gradient of the complete
% objective, as an INDEPENDENT check (it never drives the M step).
%
% IDENTITY: ALGO_VALIDATION_20261109 / MRF_CAND_V2
%
%     dQ/deta      = S_prior - S_post
%     dQ/dbeta_nu  = T_post_nu  - T_prior_nu
%     dQ/dbeta_del = T_post_del - T_prior_del
% with S_prior and T_prior the statistics of the PRIOR model (the BP
% with the field h0 = -2*eta and the current couplings).
%
% WHEN IS IT EXACT? The prior model is a tree: there the Bethe logZ IS
% the true logZ and the BP marginals ARE the true marginals, so
%     d/deta logZ = -sum_i m_i      and    d/dbeta logZ = sum_e E[s_i s_j]
% and the expression above is the EXACT partial derivative of Q. It is
% also exact at a stationary point of the BP (the message feedback term
% vanishes). ON A LOOPY GRAPH it is an APPROXIMATION: the difference is
% MEASURED and REPORTED, never claimed to vanish. A non-converged BP
% gives NaN here, which is NOT an analytic-gradient error.
b=min(max(theta(:),[C.learn_spec.eta_box(1);C.learn_spec.beta_box(1); ...
    C.learn_spec.beta_box(1)]),[C.learn_spec.eta_box(2); ...
    C.learn_spec.beta_box(2);C.learn_spec.beta_box(2)]);
eta=b(1); bn=b(2); bd=b(3);
kapE=[bn*ones(nd,1); bd*ones(nl,1)];
h0=-2*eta*ones(C.Q,1);
bp=av_mrf_learn_bp_v2(zeros(C.Q,1),E,kapE,C.Q,h0,C.learn_spec.bp_damping_prior, ...
    C.learn_spec.prior_bp_maxit,C.learn_spec.prior_bp_tol);
if ~bp.converged || isempty(bp.pair_mean) || ~bp.numerical_valid
    ge=[NaN;NaN;NaN]; return;
end
S_prior=sum(2*bp.rho-1);
T_prior_nu=sum(bp.pair_mean(1:nd));
T_prior_dl=sum(bp.pair_mean(nd+1:end));
ge=[S_prior-Tpost(1); Tpost(2)-T_prior_nu; Tpost(3)-T_prior_dl];
end
