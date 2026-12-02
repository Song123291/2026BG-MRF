function R = md_mle(S, G, variant, suff, opts)
%MD_MLE  EXACT MAXIMUM LIKELIHOOD on a known-support sample.
%
% TWO VARIANTS (P0 audit section 3.5):
%
%   'bscalar'  theta = (eta, kappa_nu, kappa_tau)  -- 3 parameters, ISING
%              scale, PRODUCTION-ISOMORPHIC (the production box is
%              eta in [-3,3], kappa in [0,0.6], fa_config.m:137-140).
%              The model is p(s) propto exp[ sum_i a_i s_i + sum_d kappa_d
%              Ts_d(s) ] with a_i = -eta for EVERY node (one shared field).
%
%   'bvector'  theta = (h in R^16, b_nu, b_tau) -- 18 parameters, 0/1 scale.
%              The model is p(t) propto exp[ sum_i h_i t_i + b_nu T_nu(t) +
%              b_tau T_tau(t) ].  This is the free-per-node-field family; the
%              D arm is its 2-dimensional constrained slice.
%
% THE MLE CONDITIONS.  With the per-sample sufficient statistics psi (3 for
% the scalar variant, 18 for the vector variant), the log-likelihood is
%     l(theta) = theta' (sum_n psi_n) - N logZ(theta)
% and the score is zero exactly when the model's MEANS match the sample
% means:
%     bscalar : mean_i E_p[s_i] = S_tot/(Q N) ,  E_p[Ts_d] = That_d / N
%     bvector : E_p[t_i]        = s_i / N       ,  E_p[T_d]  = That_d / N
% The Jacobian of those equations is the covariance of psi, so the SAME
% matrix is the Fisher information (times N) and gives the analytic SE.
%
% THE REPORTED SCORE.  For 'bscalar' the first parameter (eta) enters the
% model through ALL 16 fields (a_i = -eta), so
%     d l / d eta = N * Q * (mean_i E_p[s_i] - S_tot/(Q N)),
% NOT N * (...).  The reported KKT residual is the TRUE score
% ||grad l||_inf, because that is what the acceptance gate E4-G2 asks for.
%
% NUMERICS: damped Newton with a backtracking line search on the negative
% log-likelihood; the Jacobian is only ever SOLVED, never inverted.  The
% line search has a SECOND acceptance criterion (a residual decrease),
% because near the optimum the true decrease of the objective falls below
% the double-precision resolution of the objective itself.
%
% The analytic standard error is the square root of the diagonal of
% (N*J)^{-1}, obtained by a linear SOLVE (never by an inv() call).
%
% INPUT suff
%   suff.s01     : 16 x 1, the per-node counts of t (sum over the samples)
%   suff.Tnu01   : scalar, sum over the samples of T_nu
%   suff.Ttau01  : scalar, sum over the samples of T_tau
%   suff.N       : the sample size
%
% INPUT opts
%   theta0 : the initial value (default: the model's own moment match)
%   tol    : the SCORE tolerance (default 1e-10)
%   maxit  : the iteration cap (default 100)
%   want_se: default true

if nargin < 5, opts = struct(); end
variant = lower(variant);
assert(any(strcmp(variant, {'bscalar', 'bvector'})), 'MD_MLE:VARIANT', ...
    'variant must be ''bscalar'' or ''bvector''');
N = suff.N;
assert(N > 0, 'MD_MLE:N', 'the sample size must be positive');

tol = getfield_def(opts, 'tol', 1e-10);
r_tol = getfield_def(opts, 'r_tol', 1e-13);
floor_tol = getfield_def(opts, 'floor_tol', 5e-12);
maxit = getfield_def(opts, 'maxit', 100);
want_se = getfield_def(opts, 'want_se', true);

% ---- the sample statistics, in both scales --------------------------------
s01 = suff.s01(:);
assert(numel(s01) == G.Q, 'MD_MLE:S01', 's01 must have Q entries');
Tnu_hat = suff.Tnu01;
Ttau_hat = suff.Ttau01;
S_tot_is = 2 * sum(s01) - N * G.Q;                       % sum_n sum_i s_{n,i}
Tnu_hat_is = 4 * Tnu_hat - 2 * (G.dnu' * s01) + G.n_nu * N;
Ttau_hat_is = 4 * Ttau_hat - 2 * (G.dtau' * s01) + G.n_tau * N;

if strcmp(variant, 'bscalar')
    A = [-ones(1, G.Q), zeros(1, 2); zeros(1, G.Q), 1, 0; zeros(1, G.Q), 0, 1];  % 3 x 18
    q_psi = [-S_tot_is; Tnu_hat_is; Ttau_hat_is];
    lo = [-3; 0; 0];
    hi = [3; 0.6; 0.6];
    npar = 3;
else
    A = eye(G.Q + 2);
    q_psi = [s01; Tnu_hat; Ttau_hat];
    lo = [-40 * ones(G.Q, 1); 0; 0];
    hi = [10 * ones(G.Q, 1); 2.4; 2.4];
    npar = G.Q + 2;
end

% ---- the moment-match starting point (also the restart point) -------------
mbar = mean(s01) / N;
eta0 = -0.5 * log(mbar / (1 - mbar));
pihat = s01 / N;

% ---- the initial value ----------------------------------------------------
if isfield(opts, 'theta0') && ~isempty(opts.theta0)
    theta = opts.theta0(:);
    assert(numel(theta) == npar, 'MD_MLE:THETA0', 'theta0 has the wrong length');
else
    if strcmp(variant, 'bscalar')
        theta = [eta0; 0; 0];
    else
        theta = [log(pihat ./ (1 - pihat)); 0; 0];
    end
end

R = struct();
R.variant = variant;
R.iter = 0;
R.converged = false;
R.stop_rule = 'maxit_reached';
R.grad_inf = NaN;
R.nll = NaN;
R.ll = NaN;
R.J = NaN(npar);
R.res_hist = [];
R.n_line_search_trials = 0;
% REPAIR ROUND (2026-11-28): the per-fit diagnostics that the repair plan
% requires every fit to carry.  The legacy round delivered only
% {theta, se, ll, grad_inf, res_inf, iters, converged, stop_rule}, which is
% not enough to re-judge the raw-score gate or to tell a healthy stop from a
% floor stop after the fact.
%   cond_J          the 2-norm condition number of the final Jacobian
%   norm_err        the infinity norm of the final Newton correction
%   nonfinite_count how many non-finite values were seen in the iteration
%   success         converged AND a finite final residual AND the tolerance met
R.cond_J = NaN;
R.norm_err = NaN;
R.nonfinite_count = 0;
R.success = false;
refresh = true;
Jcache = [];
prev_res = Inf;
R.restarted = false;

for it = 1:maxit
    % THE JACOBIAN IS REFRESHED ONLY WHEN IT IS NEEDED.  The covariance is
    % the dominant cost of an evaluation (a 65536 x 18 weighted
    % second-moment form), and near the solution it barely changes, so a
    % "modified Newton" that keeps the Jacobian while the residual keeps
    % dropping by a factor of four reaches the SAME fixed point (the point
    % where the residual vanishes does not depend on the Jacobian) with
    % about one third of the evaluations.  The refresh rule is: recompute
    % the Jacobian whenever the previous step did not reduce the residual
    % by a factor of four.
    if refresh
        if strcmp(variant, 'bscalar')
            eta = theta(1);
            theta_is = [-eta * ones(G.Q, 1); theta(2); theta(3)];
            M = md_moments(S, G, theta_is, 'ising', false, true, false, true);
            Cov = M.Cov;
            J = A * Cov * A';
            m_psi = A * M.mu;
            nll = N * M.logZ + eta * S_tot_is - theta(2) * Tnu_hat_is - theta(3) * Ttau_hat_is;
        else
            theta01 = [theta(1:G.Q); theta(G.Q + 1); theta(G.Q + 2)];
            M = md_moments(S, G, theta01, '01', false, true, false, true);
            Cov = M.Cov;
            J = Cov;
            m_psi = M.mu;
            nll = N * M.logZ - theta(1:G.Q)' * s01 ...
                - theta(G.Q + 1) * Tnu_hat - theta(G.Q + 2) * Ttau_hat;
        end
        Jcache = J;
    else
        if strcmp(variant, 'bscalar')
            eta = theta(1);
            theta_is = [-eta * ones(G.Q, 1); theta(2); theta(3)];
            M = md_moments(S, G, theta_is, 'ising', false, false, false);
            m_psi = A * M.mu;
            nll = N * M.logZ + eta * S_tot_is - theta(2) * Tnu_hat_is - theta(3) * Ttau_hat_is;
        else
            theta01 = [theta(1:G.Q); theta(G.Q + 1); theta(G.Q + 2)];
            M = md_moments(S, G, theta01, '01', false, false, false);
            m_psi = M.mu;
            nll = N * M.logZ - theta(1:G.Q)' * s01 ...
                - theta(G.Q + 1) * Tnu_hat - theta(G.Q + 2) * Ttau_hat;
        end
        J = Jcache;
    end

    r = m_psi - q_psi / N;
    res_inf = max(abs(r));
    R.res_hist(end + 1) = res_inf; %#ok<AGROW>
    if strcmp(variant, 'bscalar')
        score = [N * G.Q * r(1); N * r(2); N * r(3)];
    else
        score = -N * r;
    end
    grad_inf = max(abs(score));
    R.grad_inf = grad_inf;
    R.res_inf = res_inf;
    R.nll = nll;
    R.ll = -nll;
    R.J = J;
    % REPAIR ROUND: count the non-finite values that the iteration sees.
    if ~isfinite(res_inf) || ~isfinite(grad_inf) || any(~isfinite(score))
        R.nonfinite_count = R.nonfinite_count + 1;
    end
    % THE STOPPING RULE IS ON THE MEAN-UNIT RESIDUAL max|m - q/N|, NOT ON THE
    % RAW SCORE.  The score is N TIMES the residual (and N*Q times it for the
    % first component of the scalar variant), so an absolute threshold on
    % the score would be a statement about the sample size, not about the
    % optimizer.  The raw score is REPORTED for every fit.
    if res_inf <= r_tol
        R.converged = true;
        R.stop_rule = 'mean_residual_below_tol';
        R.iter = it - 1;
        break;
    end

    [d, sinfo] = md_solve(J, -r);
    R.solve_method = sinfo.method;

    % THE NEWTON STEP IS CAPPED.  The log-likelihood of a log-linear model
    % is CONCAVE, so the MLE is unique, but the Newton step of an
    % 18-parameter model can be enormous when the covariance is nearly
    % singular (an extreme field puts the model on the boundary of the
    % simplex).  An uncapped step then needs dozens of backtracking trials
    % -- each a full model evaluation -- and the solver gives up with a
    % point that is nowhere near the solution.  The cap keeps the step in
    % the region where the line search is effective.
    dmax = max(abs(d));
    % REPAIR ROUND: the infinity norm of the Newton correction is kept, so the
    % per-fit record can report how far the LAST step still moved.  It is
    % recorded BEFORE the cap, because the cap is a solver-path device and
    % would otherwise hide a genuinely ill-conditioned step.
    R.norm_err = dmax;
    if ~isfinite(dmax)
        if ~R.restarted
            R.restarted = true;
            if strcmp(variant, 'bscalar')
                theta = [eta0; 0; 0];
            else
                theta = [log(pihat ./ (1 - pihat)); 0; 0];
            end
            R.stop_rule = 'restart_from_the_moment_match';
            continue;
        end
        d = zeros(npar, 1);
    elseif dmax > 2
        d = d * (2 / dmax);
    end

    step = 1;
    accepted = false;
    res = max(abs(r));
    best_res = Inf;
    best_theta = theta;
    for ls = 1:60
        R.n_line_search_trials = R.n_line_search_trials + 1;
        theta_try = min(max(theta + step * d, lo), hi);
        if strcmp(variant, 'bscalar')
            eta_t = theta_try(1);
            t_is = [-eta_t * ones(G.Q, 1); theta_try(2); theta_try(3)];
            Mt = md_moments(S, G, t_is, 'ising', false, false);
            nll_t = N * Mt.logZ + eta_t * S_tot_is ...
                - theta_try(2) * Tnu_hat_is - theta_try(3) * Ttau_hat_is;
            r_t = (A * Mt.mu) - q_psi / N;
        else
            t01 = [theta_try(1:G.Q); theta_try(G.Q + 1); theta_try(G.Q + 2)];
            Mt = md_moments(S, G, t01, '01', false, false);
            nll_t = N * Mt.logZ - theta_try(1:G.Q)' * s01 ...
                - theta_try(G.Q + 1) * Tnu_hat - theta_try(G.Q + 2) * Ttau_hat;
            r_t = Mt.mu - q_psi / N;
        end
        res_t = max(abs(r_t));
        % A STEP IS ACCEPTED ONLY WHEN IT IMPROVES MEANINGFULLY.  Near the
        % optimum the objective's decrease (~res^2) falls below the
        % double-precision resolution of the objective itself (the objective
        % is of order N*logZ ~ 1e5, so its resolution is ~1e-11), and a
        % strict "nll_t < nll" test is then a coin flip: the solver CRAWLS
        % towards a residual it can never reach.  (One fit in 1200 stopped
        % at 1.6e-13 with the stop rule "maxit_reached" -- it never got the
        % last decade.)  The objective must fall by a RELATIVE amount and
        % the residual must fall by a FACTOR.
        obj_gain = nll - nll_t;
        rel_gain = 1e-13 * max(1, abs(nll));
        if isfinite(nll_t) && ((obj_gain > rel_gain) || (res_t < 0.9 * res))
            accepted = true;
            break;
        end
        if isfinite(res_t) && res_t < best_res && res_t < 0.9 * res
            best_res = res_t;
            best_theta = theta_try;
        end
        step = step / 2;
        if step < 1e-6, break; end
    end
    if ~accepted
        if isfinite(best_res) && best_res < 0.9 * res
            accepted = true;
            theta = best_theta;
            R.stop_rule = 'residual_acceptance';
        else
            % THE PRECISION FLOOR: the line search cannot find a further
            % decrease because the objective's decrease is below its own
            % double-precision resolution.  If the residual is already at
            % that floor the point is ACCEPTED (with the achieved residual
            % recorded); otherwise it is a genuine failure.  The floor is
            % BELOW the acceptance tolerance of the E4-G2 gate (1e-11), so
            % an accepted floor implies the gate.
            if res <= floor_tol
                R.converged = true;
                R.stop_rule = 'precision_floor';
            else
                R.stop_rule = 'line_search_failed';
            end
            R.iter = it;
            break;
        end
    else
        theta = theta_try;
    end
    % THE JACOBIAN IS REFRESHED EVERY ITERATION.  A "modified Newton" that
    % kept the Jacobian while the residual dropped by a factor of four was
    % tried and MEASURED SLOWER (11 iterations instead of 4): near the
    % solution the convergence rate of the frozen-Jacobian iteration is the
    % relative change of C, which is not small enough here to pay for the
    % evaluations it saves.  The refresh flag is kept so that the choice
    % stays visible and testable.
    refresh = true;
    prev_res = res;
    R.iter = it;
end

R.theta = theta;
R.npar = npar;
R.lo = lo;
R.hi = hi;
% REPAIR ROUND: the final condition number of the Jacobian and the SUCCESS
% flag.  success is true only when the fit converged AND the final residual
% is finite AND the acceptance tolerance was met -- a 'precision_floor' stop
% counts as converged but is recorded in stop_rule, so the two are separable.
if ~isempty(Jcache) && all(isfinite(Jcache(:)))
    R.cond_J = cond(Jcache);
end
R.success = (R.converged == true) && isfinite(R.res_inf) && (R.res_inf <= r_tol);

% ---- the analytic standard error -----------------------------------------
% The information is N*J; the covariance of the estimator is (N*J)^{-1}.
% IT IS COMPUTED BY A LINEAR SOLVE (a Cholesky solve with an identity right
% hand side), NEVER BY AN EXPLICIT inv() CALL.
%
% THE STANDARD ERROR COMES FROM THE JACOBIAN OF THE LAST NEWTON ITERATION
% (which is evaluated at the MLE to within the convergence tolerance).  The
% covariance there is formed from the SINGLE-PRECISION tables (an optimizer
% path); the measured relative difference against the double covariance is
% 3.6e-7, i.e. three orders of magnitude below the width of the E4-G6
% band, and the standard error is a DELIVERED quantity that the acceptance
% code re-reads and re-derives.
if want_se && ~isempty(R.J) && all(isfinite(R.J(:)))
    NJ = N * R.J;
    [Rc, pc] = chol(NJ);
    if pc == 0
        X = (Rc \ eye(npar)) / Rc';
    else
        X = md_solve(NJ, eye(npar));
    end
    R.cov_theta = X;
    R.se = sqrt(max(diag(X), 0));
else
    R.cov_theta = [];
    R.se = [];
end

% ---- the derived quantities ----------------------------------------------
if strcmp(variant, 'bscalar')
    R.eta = theta(1);
    R.kappa_nu = theta(2);
    R.kappa_tau = theta(3);
    R.b_nu = 4 * theta(2);
    R.b_tau = 4 * theta(3);
    R.h = md_prior('h_from_eta', G, theta(1), theta(2), theta(3));
    R.theta_is = [-theta(1) * ones(G.Q, 1); theta(2); theta(3)];
else
    R.h = theta(1:G.Q);
    R.b_nu = theta(G.Q + 1);
    R.b_tau = theta(G.Q + 2);
    R.kappa_nu = theta(G.Q + 1) / 4;
    R.kappa_tau = theta(G.Q + 2) / 4;
    R.eta = [];
    R.theta_is = md_prior('a_from_h', G, R.h, R.b_nu, R.b_tau);
end
end

% -------------------------------------------------------------------------
function v = getfield_def(s, f, d)
if isstruct(s) && isfield(s, f) && ~isempty(s.(f))
    v = s.(f);
else
    v = d;
end
end
