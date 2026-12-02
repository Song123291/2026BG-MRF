function [g,info]=av_mrf_fd_grad_v2(Qfun,b,d,h,box)
% AV_MRF_FD_GRAD_V2 -- the REPAIRED finite difference of the complete
% objective in ONE coordinate.
%
% IDENTITY: ALGO_VALIDATION_20261109 / MRF_CAND_V2
% IT REPLACES (it does not modify) the frozen
% experiments/BGMRF_TDLC_OTFS_EQSNR_FULLADAPT_SNR_P_20261104/src/fa_fd_grad.m
%
% THE DEFECT (A) THAT IS REPAIRED HERE. The frozen code clips EVERY
% coordinate of b to the ONE box of the coordinate that is being
% differentiated:
%     b = min(max(b(:),box(1)),box(2));      % <-- the frozen line 20
% The caller passes box(d,:), so a box of [0,0.6] for the coordinate d
% also moves eta = 1.5 to 0.6. The difference is then taken between two
% DIFFERENT parameter vectors and the reported derivative is the
% derivative of the WRONG function.
%
% THE REPAIR. Only the coordinate d is clipped, and it is clipped to its
% OWN bounds; the other coordinates keep their values exactly. Two forms
% of the box argument are accepted:
%   box is 1x2  : the bounds of the coordinate d. The other coordinates
%                 are NOT clipped at all.
%   box is nx2  : the FULL per-coordinate bounds. Every coordinate is
%                 clipped to its OWN row, so a coordinate that is already
%                 inside its own bounds keeps its value exactly.
% The nx2 form is the one the candidate M step uses, because it makes
% the "the other coordinates do not move" property exact and checkable.
%
% THE SCHEME (kept from the frozen code because it is correct):
%   interior  : the three-point central difference with the ACTUAL
%               (possibly unequal) displacements dp and dm;
%   a face    : the one-sided second-order formula in the FEASIBLE
%               (inward) direction with the actual displacements.
% The frozen code already used the inward direction at the faces; the
% defect was the global clipping, not the scheme.
%
% THE FAILURE PROPAGATION. If any of the objective values is not finite
% the gradient is NaN AND info.invalid is true with a reason: an invalid
% objective is never returned as if it were a normal derivative.
%
% Qfun must be a handle on the complete objective; it returns
% [Q, n_bp, n_bp_iter] so that the BP calls are counted.
b=b(:);
if size(b,1)~=numel(b), b=b(:); end
n=numel(b);
if size(box,1)==1
    % only the coordinate d has bounds: the others are NOT clipped
    lo=repmat(-Inf,n,1); hi=repmat(+Inf,n,1);
    lo(d)=box(1,1); hi(d)=box(1,2);
else
    assert(size(box,1)==n,'AV:FD_BOX','the box has %d rows and b has %d entries', ...
        size(box,1),n);
    lo=box(:,1); hi=box(:,2);
end
b=min(max(b,lo),hi);
bp=b; bp(d)=min(b(d)+h,hi(d));
bm=b; bm(d)=max(b(d)-h,lo(d));
dp=bp(d)-b(d);        % >= 0
dm=bm(d)-b(d);        % <= 0
info=struct('scheme','','dp',dp,'dm',dm,'h',h,'h1',NaN,'h2',NaN, ...
    'Q0',NaN,'Qp',NaN,'Qm',NaN,'n_bp',0,'n_bp_iter',0,'invalid',false, ...
    'invalid_reason','','base',b,'clipped_other',false);
[Q0,nb,ni]=Qfun(b); info.Q0=Q0; info.n_bp=info.n_bp+nb; info.n_bp_iter=info.n_bp_iter+ni;
if ~isfinite(Q0)
    info.scheme='invalid (the base objective is not finite)';
    info.invalid=true; info.invalid_reason='the base objective is not finite';
    g=NaN; return;
end
if dp>0 && dm<0
    % the interior: the central difference with the actual steps
    h1=-dm; h2=dp;                 % x0-x- and x+-x0
    [Qp,nb,ni]=Qfun(bp); [Qm,nb2,ni2]=Qfun(bm);
    info.n_bp=info.n_bp+nb+nb2; info.n_bp_iter=info.n_bp_iter+ni+ni2;
    info.scheme='central (the actual steps)'; info.h1=h1; info.h2=h2;
    info.Qp=Qp; info.Qm=Qm;
    if ~isfinite(Qp) || ~isfinite(Qm)
        info.scheme='invalid (a difference side is not finite)';
        info.invalid=true; info.invalid_reason='a difference side is not finite';
        g=NaN; return;
    end
    g=(-h2/(h1*(h1+h2)))*Qm + ((h2-h1)/(h1*h2))*Q0 + (h1/(h2*(h1+h2)))*Qp;
elseif dp>0
    % the lower bound: the one-sided forward difference, second order
    b2=b; b2(d)=min(b(d)+2*h,hi(d));
    [Qp,nb,ni]=Qfun(bp); [Qp2,nb2,ni2]=Qfun(b2);
    info.n_bp=info.n_bp+nb+nb2; info.n_bp_iter=info.n_bp_iter+ni+ni2;
    s1=dp; s2=b2(d)-bp(d);
    info.scheme='one-sided forward (second order)'; info.h1=s1; info.h2=s2;
    info.Qp=Qp;
    if ~isfinite(Qp) || ~isfinite(Qp2)
        info.scheme='invalid (a difference side is not finite)';
        info.invalid=true; info.invalid_reason='a difference side is not finite';
        g=NaN; return;
    end
    if s2>0
        g=-(2*s1+s2)/(s1*(s1+s2))*Q0 + (s1+s2)/(s1*s2)*Qp - s1/((s1+s2)*s2)*Qp2;
    else
        g=(Qp-Q0)/s1;
        info.scheme='one-sided forward (first order: the second point is on the bound)';
    end
elseif dm<0
    % the upper bound: the one-sided backward difference, second order
    b2=b; b2(d)=max(b(d)-2*h,lo(d));
    [Qm,nb,ni]=Qfun(bm); [Qm2,nb2,ni2]=Qfun(b2);
    info.n_bp=info.n_bp+nb+nb2; info.n_bp_iter=info.n_bp_iter+ni+ni2;
    s1=-dm; s2=bm(d)-b2(d);
    info.scheme='one-sided backward (second order)'; info.h1=s1; info.h2=s2;
    info.Qm=Qm;
    if ~isfinite(Qm) || ~isfinite(Qm2)
        info.scheme='invalid (a difference side is not finite)';
        info.invalid=true; info.invalid_reason='a difference side is not finite';
        g=NaN; return;
    end
    if s2>0
        g=(2*s1+s2)/(s1*(s1+s2))*Q0 - (s1+s2)/(s1*s2)*Qm + s1/((s1+s2)*s2)*Qm2;
    else
        g=(Q0-Qm)/s1;
        info.scheme='one-sided backward (first order: the second point is on the bound)';
    end
else
    % the box of the coordinate d is degenerate (lo == hi)
    info.scheme='degenerate (the box of the coordinate has no interior)';
    info.invalid=true; info.invalid_reason='the box of the coordinate is degenerate';
    g=NaN; return;
end
if ~isfinite(g)
    info.invalid=true; info.invalid_reason='the gradient is not finite';
end
end
