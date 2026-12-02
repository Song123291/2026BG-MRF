function R = md_grad_fd(S, G, b, target, q, eps_list, cache, opts)
%MD_GRAD_FD  Central finite difference of the CONSTRAINED objective along
%            the constraint manifold E_p[t] = pi_0.
%
% THE PROTOCOL (P0 audit section 3.6, item M10) -- AND IT IS THE WHOLE POINT:
%     for every perturbed point b' = b +- eps:
%         h*(pi_0, b')  <-  RE-SOLVED (damped Newton, residual <= 1e-12)
%         J' = E_q[log p_{h*(b'),b'}] - logZ(h*(b'),b')
%     g_FD = (J'(b+eps) - J(b-eps)) / (2 eps)
%
% NOT re-solving h* would give the UNCONSTRAINED gradient, not the
% constrained one.  The two differ exactly by the correction term that the
% certificate is about.
%
% q IS HELD FIXED while b moves, so E_q[log p] = sum_i h_i E_q[t_i] + sum_d
% b_d E_q[T_d] is a linear functional of (h, b) and the objective is smooth.
%
% The h* solves do NOT depend on q, so they are CACHED across the six
% control distributions.  THE CACHE KEY MUST CONTAIN THE eps VALUE ITSELF:
% keying it by the POSITION of eps in a list (a first attempt) makes the
% cache return a solve for a DIFFERENT step size, and the finite difference
% then degrades like 1/eps instead of eps^2.

if nargin < 7, cache = []; end
if nargin < 8, opts = struct(); end
tol = 1e-12;
if isfield(opts, 'tol'), tol = opts.tol; end
if isempty(cache) || isstruct(cache)
    cache = containers.Map('KeyType', 'char', 'ValueType', 'any');
end

b = b(:);
R = struct();
R.g_fd = NaN(2, numel(eps_list));
R.eps = eps_list(:)';
R.Jplus = NaN(1, numel(eps_list));
R.Jminus = NaN(1, numel(eps_list));
R.h_solves = cell(2, numel(eps_list) * 2);
% REPAIR ROUND (2026-11-28): the PER-PERTURBATION RECORD.  The repair plan
% requires that every finite-difference point carries its re-solve status,
% its constraint residual and the base and perturbed parameters -- so that a
% reader can tell a TRUNCATION-limited disagreement from a solve that did
% not converge.
R.solve_status = repmat({'not_run'}, 2, numel(eps_list) * 2);
R.solve_resid = NaN(2, numel(eps_list) * 2);
R.solve_iter = NaN(2, numel(eps_list) * 2);
R.solve_cond = NaN(2, numel(eps_list) * 2);
R.b_pert = NaN(2, numel(eps_list) * 2, 2);

for d = 1:2
    for ie = 1:numel(eps_list)
        eps = eps_list(ie);
        for s = 1:2
            sgn = 2 * s - 3;                 % -1 then +1
            % THE KEY MUST CONTAIN THE BASE POINT AS WELL AS THE STEP SIZE.
            % A key that carries only (direction, eps, sign) makes the cache
            % return the h* solve of a DIFFERENT coupling point, and the
            % finite difference then measures nothing at all.
            key = sprintf('h_b%.17e_%.17e_d%d_e%.17e_s%d', b(1), b(2), d, eps, s);
            if isKey(cache, key)
                sol = cache(key);
            else
                bp = b;
                bp(d) = bp(d) + sgn * eps;
                sol = [];
                % A NEGATIVE COUPLING IS ADMITTED HERE ON PURPOSE: the
                % finite difference is a mathematical derivative of the
                % model, and the model is well defined for every real
                % coupling.  (At kappa = 0 the minus perturbation is
                % negative, and refusing it would leave the finite
                % difference undefined at the first point of the sweep.)
                sol = md_match(S, G, target, bp(1), bp(2), struct('tol', tol));
                cache(key) = sol;
            end
            R.h_solves{d, (ie - 1) * 2 + s} = sol;
            bp = b;
            bp(d) = bp(d) + sgn * eps;
            % REPAIR ROUND: record the perturbed parameters and the re-solve
            % status / residual / iteration count / condition number.
            R.b_pert(d, (ie - 1) * 2 + s, :) = bp(:)';
            if isempty(sol)
                R.solve_status{d, (ie - 1) * 2 + s} = 'empty';
            elseif sol.converged
                R.solve_status{d, (ie - 1) * 2 + s} = sol.stop_rule;
            else
                R.solve_status{d, (ie - 1) * 2 + s} = ['NOT_CONVERGED_' sol.stop_rule];
            end
            if ~isempty(sol) && isfield(sol, 'maxerr')
                R.solve_resid(d, (ie - 1) * 2 + s) = sol.maxerr;
            end
            if ~isempty(sol) && isfield(sol, 'iter')
                R.solve_iter(d, (ie - 1) * 2 + s) = sol.iter;
            end
            if ~isempty(sol) && isfield(sol, 'cond_C')
                R.solve_cond(d, (ie - 1) * 2 + s) = sol.cond_C;
            end
            J = NaN;
            if ~isempty(sol) && isfield(sol, 'converged') && sol.converged
                lp = sum(sol.h .* q.marg(:)) + bp(1) * q.T(1) + bp(2) * q.T(2);
                M = md_moments(S, G, [sol.h; bp], '01');
                J = lp - M.logZ;
            end
            if s == 1
                R.Jminus(ie) = J;
            else
                R.Jplus(ie) = J;
            end
        end
        R.g_fd(d, ie) = (R.Jplus(ie) - R.Jminus(ie)) / (2 * eps);
    end
end
R.cache = cache;
end
