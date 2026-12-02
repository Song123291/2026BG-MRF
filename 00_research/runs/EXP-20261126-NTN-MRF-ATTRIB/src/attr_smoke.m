% identity_group: ORCH

function R = attr_smoke(C, case_id, snr)
%ATTR_SMOKE -- ONE SLOT, ALL SEVEN ARMS, AND THE FOUR STRUCTURAL ASSERTS.
%
% IDENTITY: EXP-20261126-NTN-MRF-ATTRIB
%
% THE SMOKE PROVES, BEFORE THE LONG RUN, THAT:
%   * THE CHANNEL FILE LOADS AND THE CANDIDATE GRID IS THE EXPECTED ONE;
%   * ALL SEVEN ARMS RUN WITHOUT AN EXCEPTION AND EVERY ESTIMATE IS FINITE;
%   * **THE PRODUCTION ARM IS THE PRODUCTION ARM**: THIS ROUND's MCL ARM
%     AND THE **UPSTREAM** `nt6_mcl_arm` (A BYTE-IDENTICAL COPY OF THE
%     SIX-ARM ROUND's FILE, IN tests/) AGREE **BIT FOR BIT** ON h_hat;
%   * THE TWO COUPLING-OFF ARMS REALLY HAVE beta == 0 (THE LEARNED THETA's
%     COUPLING COMPONENTS ARE EXACTLY ZERO) AND THE FIXED-MARGINAL ARM
%     REALLY HAS eta == 0.4 (NOTHING WAS LEARNED);
%   * THE PERMUTATION IS A BIJECTION OF THE CANDIDATE CELLS.
R = struct();
R.n_fail = 0;
S = nt6_scene_ntn(C,case_id,snr);
R.Q = S.Q; R.P = S.P;
R.n_paths = S.n_paths; R.n_occupied = S.n_occupied;
R.energy_coverage = S.energy_coverage;
assert(S.Q==C.ntn.Q,'ATTR:SMOKE:Q','the candidate count is %d, expected %d',S.Q,C.ntn.Q);
assert(S.P==C.ntn.P,'ATTR:SMOKE:P','the measurement count is %d, expected %d',S.P,C.ntn.P);
obs = struct('A',S.A,'y',S.y,'tau',S.tau);
% ---- THE PERMUTATION (THE SAME ONE THE RUN USES) -----------------------
rng(C.perm_seed,'twister');
perm = randperm(C.ntn.Q);
assert(numel(unique(perm))==C.ntn.Q,'ATTR:SMOKE:PERM','the permutation is not a bijection');
R.perm_ok = true;
obs_p = struct('A',S.A(:,perm),'y',S.y,'tau',S.tau);
for ia = 1:numel(C.arm_ids)
    id = C.arm_ids{ia};
    if strcmp(id,'MCL_CLOSED_LOOP_V1_PERM'), o_use = obs_p; else, o_use = obs; end
    t0 = tic;
    try
        Ra = attr_arms(C,S.G,o_use,id);
        ok = ~isempty(Ra.h_hat) && numel(Ra.h_hat)==S.Q && all(isfinite(Ra.h_hat(:)));
        if ~ok, R.n_fail = R.n_fail + 1; end
        fprintf('    %-32s %-28s %7.2f s  finite=%d\n',C.arm_names{ia},id,toc(t0),ok);
        % ---- THE TWO COUPLING-OFF ARMS ------------------------------
        if strcmp(id,'MCL_NOCPL_LEARN') || strcmp(id,'MCL_NOCPL_FIXED')
            th = reshape(Ra.theta,1,3);
            assert(th(2)==0 && th(3)==0,'ATTR:SMOKE:BETA0', ...
                'the coupling-off arm %s has theta = (%.17g, %.17g, %.17g)',id,th(1),th(2),th(3));
            fprintf('        the coupling is off: theta = (%.6g, %g, %g)\n',th(1),th(2),th(3));
        end
        if strcmp(id,'MCL_NOCPL_FIXED')
            th = reshape(Ra.theta,1,3);
            assert(th(1)==0.4,'ATTR:SMOKE:ETAFIX', ...
                'the fixed-marginal arm %s learned eta = %.17g (expected 0.4)',id,th(1));
            fprintf('        nothing was learned: eta = %.6g\n',th(1));
        end
    catch err
        R.n_fail = R.n_fail + 1;
        fprintf('    %-32s %-28s FAILED: %s\n',C.arm_names{ia},id,err.message);
    end
end
% ---- THE FAITHFULNESS GATE: THE PRODUCTION ARM IS THE PRODUCTION ARM ---
Mc = mcl_config();
cfg = C.mrf_cfg;
cfg.mstep = Mc.mstep_opts;
cfg.ntn_Q = S.Q;
cfg.ntn_G = S.G;
o_new = attr_mcl_arm(obs,cfg);
o_ref = nt6_mcl_arm(obs,cfg);
same = isequal(o_new.h_hat,o_ref.h_hat) && isequal(o_new.theta,o_ref.theta);
if ~same
    d = max(abs(o_new.h_hat(:)-o_ref.h_hat(:)));
    R.n_fail = R.n_fail + 1;
    fprintf('    FAITHFULNESS FAILED: max|h_new - h_ref| = %.3e\n',d);
else
    fprintf('    FAITHFULNESS: this round''s production MCL arm == the upstream nt6_mcl_arm, BIT FOR BIT\n');
end
R.faithful = same;
end
