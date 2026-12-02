function R = md_grad(S, G, h, b, q, opts)
%MD_GRAD  The CONSTRAINED COUPLING GRADIENT (analytic) and its correction
%         term, on the constraint manifold E_p[t] = pi_0.
%
% THE FORMULA (P0 audit section 3.6, derived twice independently: once by the
% implicit function theorem along the constraint manifold, once by a
% Lagrange multiplier; the two agree):
%
%   g_d = E_q[T_d] - E_p[T_d] - c_d' * C^{-1} * (E_q[t] - pi_0)
%
% with  C = Cov_p(t,t)  (16x16),  c_{d,i} = Cov_p(t_i, T_d)  (16x2) and
% pi_0 = E_p[t]  (the feasible point).
%
% EVERYTHING IS IN THE 0/1 SCALE: h is the 0/1 field, b_d = 4*kappa_d is the
% 0/1 coupling, T_d = sum_{e in E_d} t_a t_b.  The derivative that the
% formula reproduces is dJ/db_d, so the finite difference in md_grad_fd
% perturbs b_d.
%
% C IS ONLY EVER SOLVED (a linear system), never inverted explicitly.
%
% ARGUMENTS
%   h, b : the feasible point (the D-arm solution and its couplings)
%   q    : a control distribution from md_q
%
% RETURNS
%   R.g        : 2x1, the analytic constrained gradient [g_nu; g_tau]
%   R.g_plain  : 2x1, the UNCONSTRAINED gradient (E_q[T_d] - E_p[T_d])
%   R.lam      : 16x1, the Lagrange multiplier C^{-1}(E_q[t] - pi_0)
%   R.corr     : 2x1, the correction term c_d' * lam
%   R.lam_inf  : the infinity norm of lam
%   R.cond_C   : cond(C)
%   R.solve_method

if nargin < 6, opts = struct(); end
h = h(:); b = b(:);
assert(numel(h) == G.Q && numel(b) == 2, 'MD_GRAD:ARGS', 'bad h or b');

M = md_moments(S, G, [h; b], '01');
pi0 = M.marg;                       % the feasible point E_p[t] = pi_0
C = M.C;
c = M.c;                            % 16x2, Cov(t_i, T_d)

v = q.marg(:) - pi0;
[W, sinfo] = md_solve(C, c);        % W = C^{-1} c  (16x2), a SOLVE
[lam, linfo] = md_solve(C, v);      % lam = C^{-1}(E_q[t] - pi_0) (16x1)
corr = (W' * v);                    % c_d' * C^{-1} (E_q[t] - pi_0), 2x1
g_plain = q.T(:) - M.ET;
g = g_plain - corr(:);

R = struct();
R.g = g;
R.g_plain = g_plain;
R.lam = lam;
R.lam_inf = max(abs(lam));
R.corr = corr(:);
R.c = c;
R.C = C;
R.pi0 = pi0;
R.cond_C = cond(C);
R.solve_method = sinfo.method;
R.M = M;
R.q_name = '';
if isfield(q, 'note'), R.q_name = q.note; end
end
