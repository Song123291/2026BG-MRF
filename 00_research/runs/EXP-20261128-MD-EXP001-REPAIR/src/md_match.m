function R = md_match(S, G, target, b_nu, b_tau, opts)
%MD_MATCH  Solve for the 0/1 field h so that E_p[t_i] == target_i for ALL i.
%
% THIS IS THE "D" ARM (exact per-node marginal matching).  The solver is a
% DAMPED NEWTON with a BACKTRACKING LINE SEARCH, and C is only ever SOLVED
% (never inverted explicitly).  The objective that the line search decreases
% is the DUAL one,
%     Phi(h) = logZ(h) - target' * h ,
% whose gradient is E_p[t] - target and whose Hessian is Cov_p(t,t) = C
% (strictly positive definite in the interior, P0 audit proposition 1).
%
% THREE DEVELOPMENT BUGS ARE GUARDED AGAINST HERE (all were caught by the
% smoke test and are recorded in the round's report):
%   B1  THE PARAMETER VECTOR MUST BE REBUILT FROM THE CURRENT h INSIDE THE
%       LOOP.  With a stale theta the residual, the Newton step and the
%       line-search reference are all constant, the line search then accepts
%       ever larger steps and the solver walks away instead of converging.
%   B2  THE LINE SEARCH NEEDS A SECOND ACCEPTANCE CRITERION.  Near the
%       solution the true decrease of Phi is ~res^2, which falls BELOW the
%       double-precision resolution of Phi (~1e-16 * |Phi|) long before the
%       residual reaches the 1e-14 target.  A strict "Phi_try < Phi" test
%       then fails for a step that would have been perfect.  The fallback
%       accepts a step whose RESIDUAL decreases.
%   B3  THE REPORTED FIELD MUST BE THE FIELD OF THE ITERATE THAT WAS
%       EVALUATED.  An earlier version returned the field of the PREVIOUS
%       iterate when the solver stopped at the top of the loop, which showed
%       up as a 9.6 error on a case whose residual was exactly zero.
%
% A NEARLY DEGENERATE MODEL (the target marginals close to 0 or to 1) makes
% the covariance numerically singular (cond(C) ~ 1e18 on this grid).  The
% solve is then REGULARISED (a ridge -- still a linear solve, never an
% explicit inverse) and, if the step is still unusable, the solver
% RESTARTS from the neutral field h = 0, from which the conditioning is far
% better.  Both events are recorded in the output.
%
% ARGUMENTS
%   target : Q x 1, the desired per-node marginals; every entry in (0,1).
%   opts   : optional struct with fields
%              tol      (default 1e-14) the residual tolerance
%              floor_tol(default 1e-11) the precision floor at which a
%                        stalled solve is accepted
%              maxit    (default 200)
%              maxls    (default 60)   the line-search budget
%              h0       (default logit(target))
%              verbose  (default false)
%
% RETURNS a struct with h, the residual history, the iteration count, the
%   stop rule, cond(C), the solve method, the non-finite flag and the
%   normalisation error.  A FAILURE IS REPORTED, NEVER SWALLOWED: the caller
%   writes a FAILED row and nfail > 0 forces all_pass = false.

if nargin < 6, opts = struct(); end
tol = getfield_def(opts, 'tol', 1e-14);
floor_tol = getfield_def(opts, 'floor_tol', 1e-11);
maxit = getfield_def(opts, 'maxit', 200);
maxls = getfield_def(opts, 'maxls', 60);
verbose = getfield_def(opts, 'verbose', false);

target = target(:);
assert(numel(target) == G.Q, 'MD_MATCH:TARGET', 'target must have Q entries');
assert(all(target > 0 & target < 1), 'MD_MATCH:TRANGE', 'target must lie strictly inside (0,1)');
assert(all(isfinite(target)), 'MD_MATCH:TNAN', 'target has a non-finite entry');

if isfield(opts, 'h0')
    h = opts.h0(:);
    assert(numel(h) == G.Q, 'MD_MATCH:H0', 'h0 must have Q entries');
else
    h = log(target ./ (1 - target));
end

b = [b_nu; b_tau];

R = struct();
R.h = h;
R.target = target;
R.b = b;
R.iter = 0;
R.stop_rule = 'maxit_reached';
R.converged = false;
R.nonfinite = false;
R.res_hist = [];
R.phi_hist = [];
R.cond_C = NaN;
R.solve_method = '';
R.norm_err = NaN;
R.maxerr = NaN;
R.final_logZ = NaN;
R.n_phi_accept = 0;
R.n_res_accept = 0;
R.restarted = false;
R.regularization = 0;

for it = 1:maxit
    % B1: the parameter vector is rebuilt from the CURRENT h
    theta = [h; b];
    M = md_moments(S, G, theta, '01', false, true, false, true);
    R.norm_err = M.norm_err;
    C = M.C;
    R.cond_C = cond(C);
    r = target - M.marg;
    res = max(abs(r));
    R.res_hist(end + 1) = res; %#ok<AGROW>
    R.final_logZ = M.logZ;
    R.maxerr = res;
    R.h = h;                      % B3: the field of the evaluated iterate
    if res <= tol
        R.converged = true;
        R.stop_rule = 'residual_below_tol';
        R.iter = it - 1;
        break;
    end
    if ~all(isfinite(M.marg))
        R.nonfinite = true;
        R.stop_rule = 'nonfinite_marginal';
        R.iter = it;
        break;
    end

    [d, sinfo] = md_solve(C, r);
    R.solve_method = sinfo.method;

    % THE NEARLY DEGENERATE MODEL: a non-finite or astronomically large
    % step means the covariance is numerically singular at this iterate.
    if ~all(isfinite(d)) || max(abs(d)) > 1e3
        if ~R.restarted
            R.restarted = true;
            h = zeros(G.Q, 1);
            R.stop_rule = 'restart_from_the_neutral_field';
            continue;
        end
        lam = max(eps, trace(C) / G.Q * 1e-12);
        d = (C + lam * eye(G.Q)) \ r;
        d(~isfinite(d)) = 0;
        R.regularization = lam;
        R.solve_method = [sinfo.method '_regularised'];
    end

    % damping: cap the step so that a nearly singular C cannot throw the
    % iterate into a region where the log-sum-exp overflows
    dmax = max(abs(d));
    if dmax > 2
        d = d * (2 / dmax);
    end

    Phi = M.logZ - target' * h;
    R.phi_hist(end + 1) = Phi; %#ok<AGROW>

    % ---- the line search: Phi decrease first, residual decrease as fallback
    step = 1;
    accepted = false;
    best_res = Inf;
    best_h = h;
    best_ls = 0;
    for ls = 1:maxls
        h_try = h + step * d;
        theta_try = [h_try; b];
        Mtry = md_moments(S, G, theta_try, '01', false, false, false);
        Phi_try = Mtry.logZ - target' * h_try;
        res_try = max(abs(target - Mtry.marg));
        % B2: a step is accepted when the objective decreases OR when the
        % residual decreases
        if isfinite(Phi_try) && (Phi_try < Phi || res_try < res)
            accepted = true;
            R.n_phi_accept = R.n_phi_accept + 1;
            h = h_try;
            break;
        end
        if isfinite(res_try) && res_try < best_res
            best_res = res_try;
            best_h = h_try;
            best_ls = ls;
        end
        step = step / 2;
        % the backtracking stops once the step is too small to change the
        % residual (a step of 1e-6 in h moves the residual by ~1e-7, below
        % the precision floor); without this cap a stalled iteration pays
        % for maxls (60) full model evaluations, which dominated the run time
        if step < 1e-6, break; end
    end
    if ~accepted
        % B2 fallback: accept a step whose residual decreases
        if isfinite(best_res) && best_res < res
            accepted = true;
            R.n_res_accept = R.n_res_accept + 1;
            h = best_h;
            if verbose
                fprintf('  md_match it=%d accepted on the residual fallback (ls=%d)\n', it, best_ls);
            end
        else
            % THE PRECISION FLOOR: the line search cannot find a further
            % decrease because the objective's decrease is below its own
            % double-precision resolution.  If the residual is already at
            % that floor the point is ACCEPTED (with the achieved residual
            % recorded); otherwise it is a genuine failure.
            if res <= floor_tol
                R.converged = true;
                R.stop_rule = 'precision_floor';
            else
                R.stop_rule = 'line_search_failed';
            end
            R.iter = it;
            R.h = h;
            break;
        end
    end
    R.h = h;
    R.iter = it;
    if verbose
        fprintf('  md_match it=%d res=%.3e step=%.4g condC=%.3e\n', it, res, step, R.cond_C);
    end
end

if R.maxerr == NaN
    M = md_moments(S, G, [R.h; b], '01');
    R.maxerr = max(abs(target - M.marg));
    R.norm_err = M.norm_err;
    R.final_logZ = M.logZ;
end
if R.converged && strcmp(R.stop_rule, 'maxit_reached')
    R.stop_rule = 'residual_below_tol';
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
