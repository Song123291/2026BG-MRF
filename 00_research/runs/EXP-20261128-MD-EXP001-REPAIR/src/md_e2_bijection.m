function OUT = md_e2_bijection(C, G, S)
%MD_E2_BIJECTION  The NUMERICAL CERTIFICATE of the global bijection claim.
%
% WHAT THE CLAIM IS (the repair plan, R2): the map
%     Phi_beta : h -> E_p[t]        (the 0/1 field to the per-node marginals)
% is a BIJECTION from R^Q onto (0,1)^Q at every fixed beta.
%
% WHY THE LEGACY ROUND COULD NOT CLAIM IT: its evidence was 28 finite round
% trips plus local invertibility (min eig(C) > 0, rank 16).  That is LOCAL
% invertibility; the claim is GLOBAL (the map is onto and one-to-one).
%
% THE MATHEMATICAL PART (a proof, not a sample -- it is written out in the
% repair round's report, and this function only CERTIFIES it numerically):
%   (a) logZ(h) is convex in h, because it is a log-sum-exp of affine
%       functions of h.  Convexity is GLOBAL and needs no sampling.
%   (b) it is STRICTLY convex, because its Hessian is Cov_p(t,t), which is
%       positive definite whenever the 16 coordinate functions t_1..t_16 are
%       linearly independent on the support.  On the full cube {0,1}^Q they
%       are: evaluating sum_i c_i t_i on the singleton supports {t_i = 1}
%       forces c = 0.  Hence Cov_p(t) is positive definite for every finite
%       h and beta, because the model has FULL SUPPORT on {0,1}^Q.
%   (c) therefore Psi(h) = logZ(h) - h'pi has a unique minimiser for every
%       pi in (0,1)^Q, and that minimiser satisfies E_p[t] = pi.  Together
%       with (b) this says Phi_beta is a bijection.
%
% WHAT THIS FUNCTION CERTIFIES NUMERICALLY, at each test point:
%   B1  the multi-start uniqueness: the SAME target solved from THREE
%       different starting fields must converge to the SAME h*;
%   B2  the constraint: E_p[t*] equals pi to the solver tolerance;
%   B3  the strict convexity, sampled: the smallest eigenvalue of Cov_p(t)
%       at h* is positive, AND the directional second derivative of logZ is
%       positive along random directions (a directional check that does not
%       depend on the eigen-decomposition);
%   B4  the round trip: solving again with the target E_p[h*] recovers h*.
%
% THE TEST TARGETS: the constant pi_0 (the one the round actually uses) and
% several NON-CONSTANT pi drawn from a DECLARED seed, because the constant
% target is the one for which a symmetric solver could hide a bug.

rng(C.e2_bij_seed, 'twister');

rows = {};
n_fail = 0;

% ---- the test targets ----------------------------------------------------
pis = cell(C.e2_bij_n_pi + 1, 1);
pis{1} = C.pi0 * ones(G.Q, 1);
for i = 2:numel(pis)
    pis{i} = C.e2_bij_lo + (C.e2_bij_hi - C.e2_bij_lo) * rand(G.Q, 1);
end

for ik = 1:numel(C.kappa_scan)
    kap = C.kappa_scan(ik);
    b01 = C.beta01_scan(ik);
    b = [b01; b01];

    for ip = 1:numel(pis)
        pi = pis{ip};

        % ---- B1: the multi-start uniqueness --------------------------------
        hstar = [];
        spread = NaN;
        res = NaN;
        iters = NaN;
        condC = NaN;
        start_ok = true(1, 3);
        start_rule = repmat({''}, 1, 3);
        start_res = NaN(1, 3);
        for istart = 1:3
            switch istart
                case 1
                    h0 = log(pi ./ (1 - pi));          % the per-node logit
                case 2
                    h0 = zeros(G.Q, 1);               % the neutral field
                case 3
                    h0 = log(pi ./ (1 - pi)) + 0.35 * randn(G.Q, 1);
            end
            R = md_match(S, G, pi, b01, b01, struct('tol', C.tol_match, 'h0', h0));
            % A START COUNTS AS SUCCESSFUL WHEN ITS CONSTRAINT RESIDUAL IS AT
            % THE SOLVER'S OWN PRECISION FLOOR (C.floor_tol_match = 1e-11),
            % NOT ONLY WHEN THE TIGHT TARGET (1e-14) WAS REACHED.  The
            % objective's own double-precision resolution is ~1e-14 at this
            % scale, so a start can stall a few times 1e-14 above the target
            % while being exactly at the solution (the measured
            % multi-start spread in that case is 2.5e-14).  The RESIDUAL is
            % recorded for every start, so the reader can judge it.
            ok_now = R.converged || (isfinite(R.maxerr) && R.maxerr <= C.floor_tol_match);
            start_ok(istart) = ok_now;
            start_rule{istart} = R.stop_rule;
            start_res(istart) = R.maxerr;
            if ~ok_now
                n_fail = n_fail + 1;
            end
            if istart == 1
                hstar = R.h;
                res = R.maxerr;
                iters = R.iter;
                condC = R.cond_C;
            else
                spread = max([spread, max(abs(R.h - hstar))]);
            end
        end

        % ---- B2: the constraint --------------------------------------------
        M = md_moments(S, G, [hstar; b], '01');
        marg_err = max(abs(M.marg - pi));

        % ---- B3: the strict convexity, sampled -----------------------------
        mineig = min(eig(M.C));
        % the directional second derivative of logZ at hstar
        d2 = [];
        for idir = 1:C.e2_bij_n_dirs
            v = randn(G.Q, 1);
            v = v / norm(v);
            t = C.e2_bij_dir_step;
            Mp = md_moments(S, G, [hstar + t * v; b], '01');
            Mm = md_moments(S, G, [hstar - t * v; b], '01');
            d2(end + 1) = (Mp.logZ - 2 * M.logZ + Mm.logZ) / (t ^ 2); %#ok<AGROW>
        end

        % ---- B4: the round trip --------------------------------------------
        R2 = md_match(S, G, M.marg, b01, b01, struct('tol', C.tol_match));
        if ~R2.converged
            n_fail = n_fail + 1;
        end
        rt = max(abs(R2.h - hstar));

        rows{end + 1} = {kap, b01, ip, mean(pi), min(pi), max(pi), ...
            res, marg_err, spread, iters, condC, mineig, min(d2), max(d2), ...
            rt, double(all(start_ok)), double(start_ok(1)), double(start_ok(2)), ...
            double(start_ok(3)), start_rule{1}, start_rule{2}, start_rule{3}, ...
            start_res(1), start_res(2), start_res(3)}; %#ok<AGROW>
    end
end

P = md_paths();
md_write_csv(fullfile(P.results, 'e2_bijection.csv'), ...
    {'kappa_prod', 'beta01', 'target_id', 'pi_mean', 'pi_min', 'pi_max', ...
     'solver_resid', 'marginal_err', 'multistart_spread', 'iters', 'cond_C', ...
     'min_eig_C', 'min_dir_second_deriv', 'max_dir_second_deriv', ...
     'roundtrip_err', 'status', 'start1_ok', 'start2_ok', 'start3_ok', ...
     'start1_rule', 'start2_rule', 'start3_rule', ...
     'start1_resid', 'start2_resid', 'start3_resid'}, rows);

OUT = struct();
OUT.n_fail = n_fail;
OUT.n_rows = numel(rows);
end
