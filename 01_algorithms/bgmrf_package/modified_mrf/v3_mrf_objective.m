function [Q,lgZ,st,res,cons,n_neg,n_bp,n_bp_iter] = v3_mrf_objective(C,E,nd,nl,theta,Tpost,opts)
% V3_MRF_OBJECTIVE -- THE COMPLETE OBJECTIVE OF THE MRF LEARNING STEP, WITH
% THE INNER-SOLVER OPTIONS AND THE INSTRUMENT.
%
% IDENTITY: CONTINUOUS_REPAIR_V3_20261110 / MRF
%
% IT IS A FAITHFUL COPY OF av_mrf_objective_v2 (THE VALIDATION ROUND'S
% REPAIRED OBJECTIVE). **THE OBJECTIVE, THE GATES AND THE VALUE ARE
% UNCHANGED**; WHAT IS ADDED IS
%   * opts.bp   THE INNER-SOLVER OPTIONS (the warm start, the relative
%                stopping criterion) THAT ARE PASSED TO v3_mrf_bp;
%   * st.prior_res_traj, st.prior_scale, st.prior_iters, st.prior_stop_rule
%                THE INSTRUMENT: THE PRIOR BP'S RESIDUAL TRAJECTORY, THE
%                SCALE THE RELATIVE CRITERION WOULD USE, THE ITERATIONS
%                USED AND WHICH CRITERION FIRED.
%
% **WITH THE SAME OPTIONS THIS FUNCTION MUST RETURN BIT-IDENTICAL VALUES
% TO av_mrf_objective_v2.** probes/v3_probe_mrf_objective_equiv.m CHECKS
% THAT (IT IS THE REGRESSION GATE FOR THE INNER-SOLVER WORK).
if nargin < 7 || isempty(opts), opts = struct(); end
if ~isfield(opts,'bp'), opts.bp = struct(); end
if ~isfield(opts,'record_bp'), opts.record_bp = true; end

box=[C.learn_spec.eta_box; C.learn_spec.beta_box; C.learn_spec.beta_box];
b=min(max(theta(:),box(:,1)),box(:,2));
eta=b(1); bn=b(2); bd=b(3);
theta_used=b;
nE=size(E,1);
if nE~=nd+nl
    error('V3:OBJ_EDGES','the edge count %d does not match nd+nl = %d',nE,nd+nl);
end
kapE=[bn*ones(nd,1); bd*ones(nl,1)];
h0=-2*eta*ones(C.Q,1);
bp = v3_mrf_bp(zeros(C.Q,1),E,kapE,C.Q,h0, ...
    C.learn_spec.bp_damping_prior,C.learn_spec.prior_bp_maxit, ...
    C.learn_spec.prior_bp_tol, opts.bp);
n_bp=1; n_bp_iter=bp.iters; res=bp.final_res;
lgZ=NaN; Q=NaN; cons=NaN; n_neg=0;
st=struct('ok',false,'numerical_valid',false,'bp_converged',bp.converged, ...
    'reason','','theta_used',theta_used,'n_clamped_pair',0, ...
    'min_pair_prob',0,'numerical_reason','', ...
    'prior_res_traj',zeros(0,1),'prior_scale',0,'prior_iters',bp.iters, ...
    'prior_stop_rule',bp.stop_rule,'prior_final_res',bp.final_res);
if opts.record_bp
    st.prior_res_traj = bp.res_traj;
    st.prior_scale = bp.scale;
end
if ~bp.numerical_valid
    st.reason=['the prior belief is invalid: ' bp.invalid_reason];
    st.numerical_reason=bp.invalid_reason;
    return;
end
st.numerical_valid=true;
[~,cons,n_neg,~,pdiag]=av_mrf_pair_beliefs_v2(bp,E,kapE);
st.n_clamped_pair=pdiag.n_neg; st.min_pair_prob=pdiag.min_prob;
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
