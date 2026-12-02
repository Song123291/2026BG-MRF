function [q, consistency, n_neg, joint, diag] = av_mrf_pair_beliefs_v2(bp, E, kapE)
% AV_MRF_PAIR_BELIEFS_V2 -- the REPAIRED pair belief diagnostic.
%
% IDENTITY: ALGO_VALIDATION_20261109 / MRF_CAND_V2
% IT REPLACES (it does not modify) the frozen
% experiments/BGMRF_TDLC_OTFS_EQSNR_FULLADAPT_SNR_P_20261104/src/fa_pair_beliefs.m
%
% THE DEFECT (C). The frozen routine recovers the cavity fields with
%     a = atanh(bp.cavity_src),  c = atanh(bp.cavity_dst)
% from cavity_src = tanh(Afw/2). In double precision tanh SATURATES to
% exactly +-1, so atanh(tanh(Afw/2)) = +-Inf for |Afw/2| >~ 19 and the
% joint logarithm becomes Inf-Inf = NaN. The frozen joint is then NaN and
% the consistency is NaN, while the count of negative probabilities is
% still 0 (NaN never compares as negative).
%
% THE REPAIR. The BP state carries the CAVITY FIELDS themselves
% (cav_field_src = Afw/2, cav_field_dst = Abk/2), so no inverse
% hyperbolic tangent is evaluated at all and the joint is finite for any
% finite field.
%
% THE SINGLE BELIEF. The joint returned here is the SAME object that the
% objective's entropy and pair moments use (it is stored in the BP
% state), so the acceptance check and the objective can never be
% computed from two different beliefs.
%
% THE OUTPUTS.
%   q           the pair moment E[s_i s_j] of that joint
%   consistency the largest deviation between the node marginals OF THE
%               JOINT and the node marginals rho that the same BP
%               returned
%   n_neg       the number of edges whose table (reconstructed from the
%               node marginals and the pair moment) has a negative entry
%   joint       the nE x 4 table (the rows sum to 1)
%   diag        a struct with the counters and the reason strings

[nE,~]=size(E);
if nE==0
    q=zeros(0,1); consistency=0; n_neg=0; joint=zeros(0,4);
    diag=struct('n_neg',0,'min_prob',0,'all_finite',true, ...
        'reconstruct_max_dev',0,'reason','no edges');
    return;
end
if ~isfield(bp,'joint') || isempty(bp.joint)
    error('AV:PB_NOJOINT', ...
        'the BP state carries no joint: it was not produced by av_mrf_learn_bp_v2');
end
joint=bp.joint;
if size(joint,1)~=nE || size(joint,2)~=4
    error('AV:PB_SHAPE','the joint has %dx%d entries and %d edges are expected', ...
        size(joint,1),size(joint,2),nE);
end
q=joint(:,1)+joint(:,4)-joint(:,2)-joint(:,3);
rho1=bp.rho(E(:,1)); rho2=bp.rho(E(:,2));
m_j_src = 2*(joint(:,1)+joint(:,2))-1;
m_j_dst = 2*(joint(:,1)+joint(:,3))-1;
consistency=max(max(abs(m_j_src-(2*rho1-1))), max(abs(m_j_dst-(2*rho2-1))));
% the reconstruction diagnostic (the frozen n_clamped_pair): how far the
% node marginals and the pair moments are from a consistent table.
m_i = 2*rho1-1; m_j = 2*rho2-1;
P = [ (1+m_i+m_j+q)/4, (1+m_i-m_j-q)/4, ...
      (1-m_i+m_j-q)/4, (1-m_i-m_j+q)/4 ];
min_prob=min(P(:));
n_neg=sum(min(P,[],2)<0);
% the deviation between the reconstruction and the joint (the two must
% agree when the BP is at its fixed point)
Prec = max(P,0); s=sum(Prec,2); s(s==0)=1; Prec=Prec./s;
recon_dev=max(max(abs(Prec-joint)));
all_fin=all(isfinite(joint(:))) && all(isfinite(q)) && isfinite(consistency);
reason='';
if ~all_fin
    reason='the joint is not finite';
elseif min_prob < -1e-12
    reason=sprintf('the reconstruction has an entry of %.3e (< -1e-12)',min_prob);
end
diag=struct('n_neg',n_neg,'min_prob',min_prob,'all_finite',all_fin, ...
    'reconstruct_max_dev',recon_dev,'reason',reason);
end
