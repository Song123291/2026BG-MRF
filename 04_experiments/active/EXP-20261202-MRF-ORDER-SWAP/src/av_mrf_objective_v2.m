function [Q,lgZ,st,res,cons,n_neg,n_bp,n_bp_iter]=av_mrf_objective_v2(C,E,nd,nl,theta,Tpost)
% AV_MRF_OBJECTIVE_V2 -- the REPAIRED complete objective of the MRF arm.
%
% IDENTITY: ALGO_VALIDATION_20261109 / MRF_CAND_V2
% IT REPLACES (it does not modify) the frozen
% experiments/BGMRF_TDLC_OTFS_EQSNR_FULLADAPT_SNR_P_20261104/src/fa_objective.m
%
% THE OBJECTIVE IS UNCHANGED:
%   Q(theta;Tpost) = -eta*S_post + beta_nu*Tpost_nu + beta_delay*Tpost_delay
%                    - logZ(theta)
% with the normalised prior
%   log p(z;theta) = -eta*sum_i z_i + beta_nu*sum_(E_nu) z_i z_j
%                    + beta_delay*sum_(E_delay) z_i z_j - logZ(theta),
% the BP spin field h0 = -2*eta, and the projected parameters used in
% BOTH the linear term and the logZ.
%
% THE REPAIRS.
%   (1) The prior BP is the repaired av_mrf_learn_bp_v2, so the logZ, the
%       pair moments and the acceptance diagnostics come from ONE belief.
%   (2) The acceptance uses the SAME joint that the objective's logZ
%       uses (the frozen code used two different tables).
%   (3) THE FAILURE STATUS IS EXPLICIT AND SEPARATED. The frozen routine
%       returned ok=true with a NaN Q whenever the E-step statistics were
%       not finite, so a NaN could reach the gradient and the line
%       search. The candidate returns a status struct:
%         st.numerical_valid  the objective is a finite number and the
%                            belief it was built from is valid
%         st.bp_converged     the prior BP reached its fixed point
%         st.ok              numerical_valid AND the acceptance gates
%         st.reason          the explicit reason of the failure
%       A prior BP that did NOT converge but that is numerically valid is
%       reported as such (bp_converged = false, numerical_valid = true);
%       it is not silently mixed with an invalid objective.
%   (4) The negative-probability diagnostic is a GATE (the frozen code
%       computed n_neg and then ignored it in favour of a consistency
%       check on a possibly NaN table). The registered floor is
%       C.gates.pair_probability_floor.
%
% The output signature is deliberately different from the frozen one so
% that the two can never be confused: the frozen returned a logical `ok`
% in the third position, this one returns the STATUS STRUCT.

box=[C.learn_spec.eta_box; C.learn_spec.beta_box; C.learn_spec.beta_box];
b=min(max(theta(:),box(:,1)),box(:,2));
eta=b(1); bn=b(2); bd=b(3);
theta_used=b;
nE=size(E,1);
if nE~=nd+nl
    error('AV:OBJ_EDGES','the edge count %d does not match nd+nl = %d',nE,nd+nl);
end
kapE=[bn*ones(nd,1); bd*ones(nl,1)];
h0=-2*eta*ones(C.Q,1);
bp=av_mrf_learn_bp_v2(zeros(C.Q,1),E,kapE,C.Q,h0, ...
    C.learn_spec.bp_damping_prior,C.learn_spec.prior_bp_maxit,C.learn_spec.prior_bp_tol);
n_bp=1; n_bp_iter=bp.iters; res=bp.final_res;
lgZ=NaN; Q=NaN; cons=NaN; n_neg=0;
st=struct('ok',false,'numerical_valid',false,'bp_converged',bp.converged, ...
    'reason','','theta_used',theta_used,'n_clamped_pair',0, ...
    'min_pair_prob',0,'numerical_reason','');
if ~bp.numerical_valid
    st.reason=['the prior belief is invalid: ' bp.invalid_reason];
    st.numerical_reason=bp.invalid_reason;
    return;
end
% THE NUMERICAL VALIDITY IS ESTABLISHED HERE: every number of the
% belief is finite and the belief is a probability table. The
% ACCEPTANCE criteria below are DIFFERENT criteria: they may refuse a
% numerically valid belief, and they never make it "numerically
% invalid".
st.numerical_valid=true;
[~,cons,n_neg,~,pdiag]=av_mrf_pair_beliefs_v2(bp,E,kapE);
st.n_clamped_pair=pdiag.n_neg; st.min_pair_prob=pdiag.min_prob;
% THE VALUE IS COMPUTED FIRST, WHENEVER THE BELIEF IS NUMERICALLY
% VALID. The acceptance gates below may refuse the belief, but the
% function Q(theta) is still a well-defined number there, and the
% finite difference needs it. The FROZEN objective returned NaN in that
% situation, so the frozen finite difference silently produced NaN
% gradients. Here the value and the acceptance are separated.
if ~isfinite(cons)
    st.numerical_valid=false;
    st.reason='the pair/node consistency is not finite';
    st.numerical_reason='the pair/node consistency is not finite';
    return;
end
if ~isfinite(bp.logZ)
    st.numerical_valid=false;
    st.reason='the prior logZ is not finite';
    st.numerical_reason='the prior logZ is not finite';
    return;
end
lgZ=bp.logZ;
Q=-eta*Tpost(1) + bn*Tpost(2) + bd*Tpost(3) - lgZ;
if ~isfinite(Q)
    st.numerical_valid=false;
    st.reason='the objective is not finite (the E-step statistics are not finite)';
    st.numerical_reason='the objective is not finite';
    return;
end
% ---- the ACCEPTANCE gates (they do not change the value) ----
if cons>C.gates.pair_node_consistency
    st.ok=false;
    st.reason=sprintf(['the pair/node consistency is %.3e (> %.1e): the ' ...
        'belief is numerically valid but INCONSISTENT'], ...
        cons,C.gates.pair_node_consistency);
    return;
end
if n_neg>0 && pdiag.min_prob < C.gates.pair_probability_floor
    st.ok=false;
    st.reason=sprintf(['%d edges have a negative reconstructed pair probability ' ...
        '(the most negative is %.3e): the clamping is not accepted'],n_neg,pdiag.min_prob);
    return;
end
st.ok=true;
if ~bp.converged
    st.reason='the prior BP did not converge (the belief is numerically valid)';
end
end
