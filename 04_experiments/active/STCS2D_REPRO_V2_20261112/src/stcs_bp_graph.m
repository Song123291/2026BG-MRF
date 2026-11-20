function [pi_in, msg, info] = stcs_bp_graph(pi_out, E, alpha, beta, opt)
%STCS_BP_GRAPH  Sum-product message passing on the Ising MRF of Eq.(11),
% generic edge-list implementation.
%
%   Prior (Eq.(11)):  log p(S) = beta*sum_{(i,j) in E} s_i s_j - alpha*sum_i s_i
%   Pairwise factor (Eq.(16)):  exp(beta*s_i*s_j)
%   Unary factor    (Eq.(17)):  exp(-alpha*s_i)
%   Node belief     (Eq.(21)):  pi_in_i = P(s_i=+1 | neighbours)
%
%   THE MESSAGE, DERIVED FROM Eq.(11) + THE SUM-PRODUCT RULE (not transcribed
%   from the paper):
%     For node i sending to node j, with the belief on i's own state
%         P_i(+1) = pi_out_i * A1,   P_i(-1) = (1-pi_out_i) * A2
%         A1 = prod_{k in N(i)\{j}} lambda_{k->i}
%         A2 = prod_{k in N(i)\{j}} (1 - lambda_{k->i})
%     the (unnormalised) message to j is
%         m(+1) = P_i(+1)*e^{-alpha+beta} + P_i(-1)*e^{+alpha-beta}
%         m(-1) = P_i(+1)*e^{-alpha-beta} + P_i(-1)*e^{+alpha+beta}
%     (m(s_us) = sum_{s'} P_i(s') e^{-alpha s'} e^{beta s_us s'})
%     and the normalised message is  lambda_{i->j} = m(+1)/(m(+1)+m(-1)).
%
%   CHECK:  m(+1)+m(-1) = (e^beta+e^{-beta}) [pi_out A1 e^{-alpha}
%                                    + (1-pi_out) A2 e^{+alpha}]
%   because 2*cosh(beta*s') = 2*cosh(beta) for s' = +/-1.  That is EXACTLY
%   the denominator printed in Eq.(19), so Eq.(19) and this derivation are
%   the same rule.  opt.rule='paper_literal' evaluates the printed form
%   directly and the two must agree to machine precision (validation v4).
%
%   opt fields
%     .init    'pi_out' (default) | 'uniform'   initial lambda
%     .sweeps  max sweeps (default 50)
%     .damp    damping in (0,1] (default 1 = no damping)
%     .tol     convergence tolerance on max|delta lambda| (default 1e-12)
%     .rule    'derived' (default) | 'paper_literal'
%
%   msg(e,1) = message E(e,1) -> E(e,2);  msg(e,2) = the reverse.

if nargin < 5, opt = struct(); end
if ~isfield(opt,'init'),   opt.init = 'pi_out'; end
if ~isfield(opt,'sweeps'), opt.sweeps = 50; end
if ~isfield(opt,'damp'),   opt.damp = 0; end   % weight of the OLD message: 0 = no damping (the paper)
if ~isfield(opt,'tol'),    opt.tol = 1e-12; end
if ~isfield(opt,'rule'),   opt.rule = 'derived'; end

Q = numel(pi_out); nE = size(E,1);
EPSL = 1e-300;
inc = cell(Q,1);
for e = 1:nE
    inc{E(e,1)} = [inc{E(e,1)}, e];
    inc{E(e,2)} = [inc{E(e,2)}, e];
end
switch lower(opt.init)
    case 'pi_out'
        % msg(e,1) is the message E(e,1) -> E(e,2): it starts at the SOURCE's
        % pi_out, exactly like the grid implementation.
        pv = min(max(pi_out(:),EPSL), 1-EPSL);
        msg = zeros(nE,2);
        msg(:,1) = pv(E(:,1));
        msg(:,2) = pv(E(:,2));
    case 'uniform', msg = 0.5*ones(nE,2);
    otherwise, error('STCS:BP_INIT','unknown init %s', opt.init);
end
msg = max(min(msg, 1-EPSL), EPSL);

logc = log(exp(beta) + exp(-beta));      % log(e^beta + e^{-beta})
sweeps_done = 0; conv = false; res = Inf;
for sw = 1:opt.sweeps
    newmsg = msg;
    for i = 1:Q
        incE = inc{i};
        deg = numel(incE);
        if deg == 0, continue; end
        inLam = zeros(deg,1);
        for t = 1:deg
            e = incE(t);
            if E(e,1) == i, inLam(t) = msg(e,2); else, inLam(t) = msg(e,1); end
        end
        totL  = sum(log(inLam));
        totL1 = sum(log(1 - inLam));
        for t = 1:deg
            e = incE(t);
            if deg == 1
                logA1 = 0; logA2 = 0;      % no other neighbour: empty product
            else
                logA1 = totL  - log(inLam(t));
                logA2 = totL1 - log(1 - inLam(t));
            end
            lam = stcs_msg_value(pi_out(i), logA1, logA2, alpha, beta, opt.rule, logc);
            if E(e,1) == i, newmsg(e,1) = lam; else, newmsg(e,2) = lam; end
        end
    end
    prev = msg;
    msg = opt.damp*prev + (1-opt.damp)*newmsg;
    msg = max(min(msg, 1-EPSL), EPSL);
    sweeps_done = sw;
    res = max(abs(msg(:) - prev(:)));
    if res <= opt.tol, conv = true; break; end
end

% ---- Eq.(21): the node belief from ALL incoming messages ------------------
pi_in = zeros(Q,1);
for i = 1:Q
    incE = inc{i};
    if isempty(incE)
        pi_in(i) = 1/(1+exp(2*alpha));
        continue;
    end
    inLam = zeros(numel(incE),1);
    for t = 1:numel(incE)
        e = incE(t);
        if E(e,1) == i, inLam(t) = msg(e,2); else, inLam(t) = msg(e,1); end
    end
    la = sum(log(inLam)) - alpha;
    lb = sum(log(1-inLam)) + alpha;
    m0 = max(la, lb);
    pi_in(i) = exp(la-m0)/(exp(la-m0) + exp(lb-m0));
end
pi_in = max(min(pi_in, 1-EPSL), EPSL);
info = struct('sweeps', sweeps_done, 'converged', conv, 'res', res, ...
              'rule', opt.rule, 'init', opt.init, 'damp', opt.damp);
end


% =========================================================================
function lam = stcs_msg_value(pi_out_n, logA1, logA2, alpha, beta, rule, logc)
%STCS_MSG_VALUE  One neighbour -> receiver message (see the header).
logP1 = log(pi_out_n) + logA1;
logP2 = log(1-pi_out_n) + logA2;
log_m_plus  = stcs_lse2(logP1 + (-alpha+beta), logP2 + (alpha-beta));
log_m_minus = stcs_lse2(logP1 + (-alpha-beta), logP2 + (alpha+beta));
switch lower(rule)
    case 'derived'
        den = stcs_lse2(log_m_plus, log_m_minus);
    case 'paper_literal'
        den = logc + stcs_lse2(logP1 + (-alpha), logP2 + (alpha));
    otherwise
        error('STCS:BP_RULE','unknown rule %s', rule);
end
lam = exp(log_m_plus - den);
lam = max(min(lam, 1-1e-300), 1e-300);
end


% =========================================================================
function s = stcs_lse2(a, b)
m = max(a, b);
s = m + log(exp(a-m) + exp(b-m));
end
