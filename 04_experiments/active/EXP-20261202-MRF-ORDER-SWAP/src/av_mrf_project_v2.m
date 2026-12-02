function [pg,info]=av_mrf_project_v2(g,theta,box,learn)
% AV_MRF_PROJECT_V2 -- the REPAIRED projected gradient of a MAXIMISATION
% over the box.
%
% IDENTITY: ALGO_VALIDATION_20261109 / MRF_CAND_V2
% IT REPLACES the private fa_project of the frozen
% experiments/BGMRF_TDLC_OTFS_EQSNR_FULLADAPT_SNR_P_20261104/src/fa_mstep.m
% (that file is NOT modified).
%
% THE SIGN CONVENTION. The step is a MAXIMISATION step and the trial is
% built as
%     trial(d) = theta(d) + step * gn(d),   gn = pg/||pg||,
% so a NEGATIVE component of pg moves the coordinate DOWN.
%
% AT THE LOWER BOUND (theta(d) = lo) the only feasible direction is UP.
% The objective increases along +e_d iff g(d) > 0, so the usable
% component is  pg(d) = max(g(d),0).
%
% AT THE UPPER BOUND (theta(d) = hi) the only feasible direction is DOWN.
% The objective increases along -e_d iff -g(d) > 0, i.e. iff g(d) < 0,
% so the usable component is the INWARD (negative) one:
%     pg(d) = min(g(d),0).
%
% THE DEFECT (B) THAT IS REPAIRED HERE. The frozen expression was
%     pg(d) = max(-g(d),0)      at the upper bound,
% i.e. the OUTWARD component. With theta(d) = hi and g(d) < 0 the frozen
% expression produces a POSITIVE pg(d), the trial is pushed further up,
% the box projection puts it back onto hi, and the step does nothing:
% the minimiser of the objective at the upper bound is never reached.
% The minimal counterexample (theta = 0.6, g = -1, step = 0.1) must move
% to 0.5; the frozen expression stays at 0.6.
%
% THE INTERIOR. A coordinate strictly inside its box keeps its whole
% gradient.
%
% info records, per coordinate, whether the coordinate is on a bound and
% which component was kept, so that the actual displacement can be
% checked.
if nargin<4 || isempty(learn), learn=true(size(g)); end
g=g(:); theta=theta(:);
pg=zeros(size(g));
info=struct();
info.at_bound=false(size(g));
info.kept=repmat({''},size(g));
info.step_dir=zeros(size(g));
for d=1:numel(g)
    if ~learn(d), info.kept{d}='not learned'; continue; end
    if theta(d)<=box(d,1)+1e-15
        pg(d)=max(g(d),0);
        info.at_bound(d)=true; info.kept{d}='lower';
        info.step_dir(d)=sign(pg(d));
    elseif theta(d)>=box(d,2)-1e-15
        pg(d)=min(g(d),0);
        info.at_bound(d)=true; info.kept{d}='upper';
        info.step_dir(d)=sign(pg(d));
    else
        pg(d)=g(d);
        info.kept{d}='free';
        info.step_dir(d)=sign(pg(d));
    end
end
end
