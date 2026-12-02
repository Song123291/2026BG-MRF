function R = sf_smoke(C, case_id, snr)
%SF_SMOKE -- ONE SLOT, ALL NINE ARMS.
%
% IDENTITY: EXP-20261122-NTN-SECOND-FAMILY
%
% THE SMOKE PROVES, BEFORE THE LONG RUN, THAT:
%   * THE SECOND FAMILY's CHANNEL FILE LOADS AND THE CANDIDATE GRID IS THE
%     EXPECTED ONE (Q, P);
%   * ALL NINE ARMS RUN WITHOUT AN EXCEPTION;
%   * EVERY ESTIMATE IS FINITE AND OF THE RIGHT LENGTH;
%   * THE TWO NEW `beta = 0` BUILDS TAKE THE **CLOSED-FORM SEPARABLE
%     BRANCH** (ZERO COORDINATE SWEEPS) AND ARE **REALLY DECOUPLED**
%     (eta(t) == alpha(t-1) BIT FOR BIT).
R = struct();
R.n_fail = 0;
S = nt6_scene_ntn(C,case_id,snr);
R.Q = S.Q; R.P = S.P;
R.n_paths = S.n_paths; R.n_occupied = S.n_occupied;
R.energy_coverage = S.energy_coverage;
assert(S.Q==C.ntn.Q,'SF:SMOKE:Q','the candidate count is %d, expected %d',S.Q,C.ntn.Q);
assert(S.P==C.ntn.P,'SF:SMOKE:P','the measurement count is %d, expected %d',S.P,C.ntn.P);
obs = struct('A',S.A,'y',S.y,'tau',S.tau);
for ia = 1:numel(C.arm_ids)
    id = C.arm_ids{ia};
    t0 = tic;
    try
        Ra = sf_arms(C,S.G,obs,id);
        ok = ~isempty(Ra.h_hat) && numel(Ra.h_hat)==S.Q && all(isfinite(Ra.h_hat(:)));
        if ~ok, R.n_fail = R.n_fail + 1; end
        fprintf('    %-32s %-28s %7.2f s  finite=%d\n',C.arm_names{ia},id,toc(t0),ok);
        if isfield(Ra,'o')
            sw = Ra.o.traj.mstep_sweeps;
            nsw = sum(sw(isfinite(sw)));
            if isfield(Ra.cfg,'beta') && Ra.cfg.beta==0
                assert(nsw==0,'SF:SMOKE:NOCPL', ...
                    'the beta=0 build %s took %d coordinate sweeps',id,nsw);
                resid = 0;
                for k = 1:numel(Ra.o.saved)
                    if k==1, ap = ones(S.Q,1); else, ap = Ra.o.saved{k-1}.alpha(:); end
                    resid = max(resid,max(abs(Ra.o.saved{k}.eta(:)-ap)));
                end
                assert(resid==0,'SF:SMOKE:DECOUPLE', ...
                    'the beta=0 build %s is not decoupled (max|eta-alpha| = %.3e)',id,resid);
                fprintf('        the beta=0 branch: 0 coordinate sweeps, max|eta-alpha| = 0\n');
            else
                assert(nsw>0,'SF:SMOKE:SWEEP', ...
                    'the coupled build %s took no coordinate sweep',id);
            end
        end
    catch err
        R.n_fail = R.n_fail + 1;
        fprintf('    %-32s %-28s FAILED: %s\n',C.arm_names{ia},id,err.message);
    end
end
end
