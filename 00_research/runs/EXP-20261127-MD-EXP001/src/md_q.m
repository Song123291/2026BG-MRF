function q = md_q(mode, varargin)
%MD_Q  The six control distributions q used by E3 (the constrained-gradient
%      certificate).
%
% EVERY q CARRIES THE SAME TWO SUMMARIES:
%     q.marg : 16 x 1, E_q[t_i]
%     q.T    : 2 x 1, [E_q[T_nu]; E_q[T_tau]]
% and, where it is cheap, the full 65536-vector of state probabilities, so
% that a check can verify the summaries against the distribution itself.
%
% THE SIGNATURE IS md_q(mode, varargin); EACH MODE DECLARES ITS OWN
% ARGUMENTS (the earlier fixed (mode,S,G,varargin) signature silently bound
% the per-mode arguments to the wrong slots -- caught by the smoke test).
%
%   'p'        md_q('p', S, G, h, b)
%              q IS p.  Then E_q[t] = pi_0 and E_q[T_d] = E_p[T_d], so the
%              constrained gradient must be identically zero (property P2).
%   'bern_pi'  md_q('bern_pi', pi0, G)
%              INDEPENDENT Bernoulli with marginal pi_0.  E_q[t] = pi_0
%              EXACTLY, while E_q[T_d] = n_d * pi_0^2 differs from E_p[T_d] as
%              soon as there is coupling.  This is the property-P1 control:
%              the correction term must vanish while the gradient does NOT.
%   'bern_off' md_q('bern_off', p0, G)
%              INDEPENDENT Bernoulli with marginal p0 != pi_0, so the
%              correction term must DO WORK.
%   'cluster'  md_q('cluster', S, G, h, b)
%              p with the couplings DOUBLED and the field unchanged: a
%              CLUSTERED q whose marginals differ from pi_0.
%   'mix'      md_q('mix', S, G, h, b, alpha)
%              q = (1-alpha) p + alpha * Bernoulli(p's own marginals).  The
%              per-node marginals are preserved EXACTLY (a convex
%              combination of two equal vectors) while the direction
%              statistics T_d change.  This is a second, NON-PRODUCT-FORM
%              property-P1 control: it cannot be mistaken for the
%              independent case.  (A first attempt -- swapping the
%              probabilities of two states -- was WRONG and is documented in
%              the case body: it preserves the SUM of two marginals, not
%              the marginals themselves.)
%   'emp'      md_q('emp', S, G, h, b, N, seed)
%              the empirical distribution of N samples drawn EXACTLY from p
%              (the full pmf is formed first and sampled from its cumulative
%              distribution -- no MCMC).

mode = lower(mode);
switch mode
    case 'p'
        S = varargin{1}; G = varargin{2}; h = varargin{3}; b = varargin{4};
        M = md_moments(S, G, [h(:); b(:)], '01', true);
        q = struct('marg', M.marg, 'T', M.ET, 'P', M.P, ...
            'exact_marginal_match', true, 'note', 'q = p');
    case 'bern_pi'
        pi0 = varargin{1}; G0 = varargin{2};
        marg = pi0 * ones(G0.Q, 1);
        q = struct('marg', marg, 'T', [G0.n_nu; G0.n_tau] * pi0 ^ 2, ...
            'P', [], 'exact_marginal_match', true, ...
            'note', 'independent Bernoulli with marginal pi_0');
    case 'bern_off'
        p0 = varargin{1}; G0 = varargin{2};
        marg = p0 * ones(G0.Q, 1);
        q = struct('marg', marg, 'T', [G0.n_nu; G0.n_tau] * p0 ^ 2, ...
            'P', [], 'exact_marginal_match', false, ...
            'note', 'independent Bernoulli with marginal p0 (off target)');
    case 'cluster'
        S = varargin{1}; G = varargin{2}; h = varargin{3}; b = varargin{4};
        M = md_moments(S, G, [h(:); 2 * b(:)], '01', true);
        q = struct('marg', M.marg, 'T', M.ET, 'P', M.P, ...
            'exact_marginal_match', false, 'note', 'p with doubled couplings');
    case 'mix'
        % THE EXACT PROPERTY-P1 CONTROL, SECOND FORM (NON-PRODUCT).
        %
        % A FIRST ATTEMPT WAS WRONG AND IS RECORDED HERE: swapping the
        % probabilities of two states that differ in exactly two
        % coordinates (1,0) <-> (0,1) preserves the SUM of the two
        % marginals but NOT the marginals themselves (the coordinate that
        % was 1 becomes 0 and vice versa), so the "correction term"
        % lambda = C^{-1}(E_q[t] - pi_0) came out at 6.8e-4 instead of 0.
        %
        % THE CORRECT CONSTRUCTION: let r be the INDEPENDENT Bernoulli
        % distribution whose per-node marginals are p's OWN marginals (they
        % are all pi_0 at the feasible point, but the construction does not
        % assume that), and put
        %     q = (1-alpha) p + alpha r .
        % Then E_q[t] = E_p[t] EXACTLY (a convex combination of two equal
        % vectors), while E_q[T_d] = (1-alpha) E_p[T_d] + alpha E_r[T_d]
        % differs from E_p[T_d] as soon as there is coupling.  q is NOT a
        % product form, so it cannot be confused with the bern_pi control.
        S = varargin{1}; G = varargin{2}; h = varargin{3}; b = varargin{4};
        alpha = varargin{5};
        M = md_moments(S, G, [h(:); b(:)], '01', true);
        mp = M.marg;
        Pr = zeros(G.Q, 1);
        for e = 1:G.nE
            Pr(e) = mp(G.E(e, 1)) * mp(G.E(e, 2));
        end
        Tr = [sum(Pr(1:G.n_nu)); sum(Pr((G.n_nu + 1):end))];
        Pq = (1 - alpha) * M.P;
        Prs = ones(size(M.P));
        % the independent Bernoulli product pmf, formed exactly:
        % P(t) = prod_i [ (1-mp_i) + (2*mp_i - 1) * t_i ]
        for i = 1:G.Q
            Prs = Prs .* ((1 - mp(i)) + (2 * mp(i) - 1) * S.T(:, i));
        end
        Pq = Pq + alpha * Prs;
        Pq = Pq / sum(Pq);
        marg = S.Theta01(:, 1:G.Q)' * Pq;
        Tq = [S.Tnu' * Pq; S.Ttau' * Pq];
        q = struct('marg', marg, 'T', Tq, 'P', Pq, ...
            'exact_marginal_match', max(abs(marg - mp)) < 1e-14, ...
            'marg_match_err', max(abs(marg - mp)), ...
            'alpha', alpha, 'T_r', Tr, ...
            'note', 'mixture (1-alpha)*p + alpha*Bernoulli(p''s own marginals)');
    case 'emp'
        S = varargin{1}; G = varargin{2}; h = varargin{3}; b = varargin{4};
        N = varargin{5}; seed = varargin{6};
        M = md_moments(S, G, [h(:); b(:)], '01', true);
        Pq = md_sample_exact(M.P, N, seed);
        marg = S.Theta01(:, 1:G.Q)' * Pq;
        Tq = [S.Tnu' * Pq; S.Ttau' * Pq];
        q = struct('marg', marg, 'T', Tq, 'P', Pq, ...
            'exact_marginal_match', false, 'N', N, 'seed', seed, ...
            'note', 'empirical distribution of N exact samples from p');
    otherwise
        error('MD_Q:MODE', 'unknown q mode "%s"', mode);
end
end
