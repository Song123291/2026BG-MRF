function OUT = md_e3(C, G, S)
%MD_E3  The constrained coupling gradient certificate (E3).
%
% THE CLAIM UNDER TEST (P0 audit section 3.6):
%     g_d = E_q[T_d] - E_p[T_d] - c_d' C^{-1} (E_q[t] - pi_0)
% on the constraint manifold E_p[t] = pi_0, where
%     C = Cov_p(t,t) (16x16) and c_{d,i} = Cov_p(t_i, T_d) (16x2).
%
% THE PROTOCOL (M10): for EVERY perturbed point b' = b +- eps the field
% h*(pi_0, b') IS RE-SOLVED; a finite difference that keeps h fixed would
% measure the UNCONSTRAINED gradient instead.
%
% THE SIX CONTROL DISTRIBUTIONS q (md_q): p (degenerate), bern_pi (the
% marginals are EXACTLY pi_0, so the correction must vanish), bern_off (the
% marginals are off target, so the correction must work), cluster (the
% couplings are doubled), mix (a non-product mixture with EXACTLY p's
% marginals), emp (an empirical distribution from exact samples).
%
% THE NEGATIVE CONTROL (E3-G6): c_d is replaced by c_d/2 (a missed factor)
% and the finite-difference check MUST FAIL.

grad_rows = {};
fd_rows = {};
nc_rows = {};
% REPAIR ROUND (2026-11-28): the PER-PERTURBATION RE-SOLVE RECORD.  The
% repair plan requires that every finite-difference point carries its
% re-solve status, its constraint residual, the base and the perturbed
% parameters and the condition number -- so that a disagreement can be
% attributed to the O(eps^2) truncation of the central difference or to a
% solve that did not converge.
solve_rows = {};
n_fail = 0;

cache = containers.Map('KeyType', 'char', 'ValueType', 'any');

for ik = 1:numel(C.kappa_scan)
    kap = C.kappa_scan(ik);
    b01 = C.beta01_scan(ik);
    b = [b01; b01];

    % ---- the feasible point: the D arm -----------------------------------
    Rd = md_match(S, G, C.pi0 * ones(G.Q, 1), b01, b01, struct('tol', C.tol_match));
    if ~Rd.converged, n_fail = n_fail + 1; end
    h = Rd.h;

    % ---- the six control distributions ----------------------------------
    qs = cell(6, 1);
    qs{1} = md_q('p', S, G, h, b);
    qs{2} = md_q('bern_pi', C.pi0, G);
    qs{3} = md_q('bern_off', C.pi0 / 2, G);
    qs{4} = md_q('cluster', S, G, h, b);
    qs{5} = md_q('mix', S, G, h, b, C.e3_mix_alpha);
    qs{6} = md_q('emp', S, G, h, b, C.e3_emp_N, C.e4_seed_base + 500000);

    for iq = 1:numel(qs)
        q = qs{iq};
        qname = C.e3_q_names{iq};
        Ga = md_grad(S, G, h, b, q);

        for id = 1:2
            dname = 'nu';
            if id == 2, dname = 'tau'; end
            grad_rows{end + 1} = {qname, kap, b01, dname, Ga.g(id), Ga.g_plain(id), ...
                Ga.corr(id), Ga.lam_inf, Ga.cond_C, Ga.solve_method, ...
                Ga.M.marg(1), C.pi0, q.exact_marginal_match}; %#ok<AGROW>
        end

        % ---- the finite difference (the h* solves are shared over q) ----
        F = md_grad_fd(S, G, b, C.pi0 * ones(G.Q, 1), q, C.e3_eps_list, cache);
        cache = F.cache;
        % REPAIR ROUND: record every perturbation's re-solve (the h* solves
        % are shared over the six q, so they are recorded once per kappa).
        if iq == 1
            for id = 1:2
                for ie = 1:numel(C.e3_eps_list)
                    for s = 1:2
                        k = (ie - 1) * 2 + s;
                        solve_rows{end + 1} = {qname, kap, b01, id, ...
                            C.e3_eps_list(ie), 2 * s - 3, ...
                            b(1), b(2), F.b_pert(id, k, 1), F.b_pert(id, k, 2), ...
                            F.solve_status{id, k}, F.solve_resid(id, k), ...
                            F.solve_iter(id, k), F.solve_cond(id, k)}; %#ok<AGROW>
                    end
                end
            end
        end
        for id = 1:2
            for ie = 1:numel(C.e3_eps_list)
                eps = C.e3_eps_list(ie);
                gfd = F.g_fd(id, ie);
                ga = Ga.g(id);
                abs_err = abs(gfd - ga);
                rel_err = abs_err / max(1, abs(gfd));
                fd_rows{end + 1} = {qname, kap, b01, id, eps, gfd, ga, abs_err, ...
                    rel_err, F.Jplus(ie), F.Jminus(ie), ...
                    ternary(isfinite(gfd), 'ok', 'FAILED')}; %#ok<AGROW>
            end
        end

        % ---- the NEGATIVE CONTROL: c_d halved ----------------------------
        Mbad = md_moments(S, G, [h; b], '01');
        cbad = Mbad.c / 2;
        v = q.marg(:) - Mbad.marg;
        Wbad = md_solve(Mbad.C, cbad);
        corr_bad = (Wbad' * v);
        g_bad = (q.T(:) - Mbad.ET) - corr_bad(:);
        F = md_grad_fd(S, G, b, C.pi0 * ones(G.Q, 1), q, C.e3_eps_list, cache);
        cache = F.cache;
        for id = 1:2
            for ie = 1:numel(C.e3_eps_list)
                eps = C.e3_eps_list(ie);
                gfd = F.g_fd(id, ie);
                ga = g_bad(id);
                abs_err = abs(gfd - ga);
                rel_err = abs_err / max(1, abs(gfd));
                nc_rows{end + 1} = {qname, kap, b01, id, eps, gfd, ga, abs_err, ...
                    rel_err}; %#ok<AGROW>
            end
        end
    end
end

P = md_paths();
md_write_csv(fullfile(P.results, 'e3_grad.csv'), ...
    {'q_name', 'kappa_prod', 'beta01', 'direction', 'g_analytic', 'g_plain', ...
     'correction', 'lam_inf', 'cond_C', 'solve_method', 'marg_node1', 'pi0', ...
     'exact_marginal_match'}, grad_rows);
md_write_csv(fullfile(P.results, 'e3_fd.csv'), ...
    {'q_name', 'kappa_prod', 'beta01', 'direction', 'eps', 'g_fd', 'g_analytic', ...
     'abs_err', 'rel_err', 'J_plus', 'J_minus', 'status'}, fd_rows);
md_write_csv(fullfile(P.results, 'e3_negctl.csv'), ...
    {'q_name', 'kappa_prod', 'beta01', 'direction', 'eps', 'g_fd', ...
     'g_analytic_halved_c', 'abs_err', 'rel_err'}, nc_rows);
% REPAIR ROUND: the per-perturbation re-solve record.
md_write_csv(fullfile(P.results, 'e3_solves.csv'), ...
    {'q_name', 'kappa_prod', 'beta01', 'direction', 'eps', 'sign', ...
     'b_base_nu', 'b_base_tau', 'b_pert_nu', 'b_pert_tau', 'solve_status', ...
     'solve_resid', 'solve_iter', 'solve_cond_C'}, solve_rows);

OUT = struct();
OUT.n_fail = n_fail;
OUT.n_grad_rows = numel(grad_rows);
OUT.n_fd_rows = numel(fd_rows);
OUT.n_nc_rows = numel(nc_rows);
end

% -------------------------------------------------------------------------
function s = ternary(c, a, b)
if c, s = a; else, s = b; end
end
