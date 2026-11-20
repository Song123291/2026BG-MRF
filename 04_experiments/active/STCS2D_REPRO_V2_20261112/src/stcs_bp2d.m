function [pi_in, lam, info] = stcs_bp2d(pi_out, alpha, beta, opt)
%STCS_BP2D  Sum-product message passing on the 2D Ising lattice of Eq.(11),
% GRID implementation (explicit array shifts).  Independent of stcs_bp_graph
% (edge-list implementation) so that the two can be cross-checked.
%
%   Message convention (the RECEIVER indexes the message):
%       lam.L(k,l) = the message from the LEFT  neighbour (k,l-1) INTO (k,l)
%       lam.R(k,l) = from (k,l+1);  lam.T(k,l) = from (k-1,l);  lam.B(k,l) = from (k+1,l)
%   A message INTO (k,l) from direction d is produced by the SOURCE node,
%   using the source's belief and the source's incoming messages from every
%   direction OTHER than d (and only those that exist at the source).
%
%   The message rule is the one derived in stcs_bp_graph (== Eq.(19)).
%
%   opt fields: .init ('pi_out' | 'uniform'), .sweeps, .damp, .tol, .rule
%   NOTE on the 'pi_out' initialisation: the message INTO (k,l) from
%   direction d is initialised with the pi_out OF THE SOURCE node (not of
%   (k,l)); this is what makes the grid and edge-list implementations
%   comparable bit-for-bit.

if nargin < 4, opt = struct(); end
if ~isfield(opt,'init'),   opt.init = 'pi_out'; end
if ~isfield(opt,'sweeps'), opt.sweeps = 50; end
if ~isfield(opt,'damp'),   opt.damp = 0; end   % weight of the OLD message: 0 = no damping (the paper)
if ~isfield(opt,'tol'),    opt.tol = 1e-12; end
if ~isfield(opt,'rule'),   opt.rule = 'derived'; end

[N, M] = size(pi_out);
EPSL = 1e-300;
logc = log(exp(beta) + exp(-beta));

% existence of each direction AT a node
exL = false(N,M); exL(:, 2:M)   = true;
exR = false(N,M); exR(:, 1:M-1) = true;
exT = false(N,M); exT(2:N, :)   = true;
exB = false(N,M); exB(1:N-1, :) = true;

switch lower(opt.init)
    case 'uniform'
        lam.L = 0.5*ones(N,M); lam.R = 0.5*ones(N,M);
        lam.T = 0.5*ones(N,M); lam.B = 0.5*ones(N,M);
    case 'pi_out'
        % the message INTO a node from direction d starts at the SOURCE's pi_out
        lam.L = 0.5*ones(N,M); lam.L(:, 2:M)   = pi_out(:, 1:M-1);
        lam.R = 0.5*ones(N,M); lam.R(:, 1:M-1) = pi_out(:, 2:M);
        lam.T = 0.5*ones(N,M); lam.T(2:N, :)   = pi_out(1:N-1, :);
        lam.B = 0.5*ones(N,M); lam.B(1:N-1, :) = pi_out(2:N, :);
    otherwise
        error('STCS:BP_INIT','unknown init %s', opt.init);
end
lam.L = max(min(lam.L,1-EPSL),EPSL); lam.R = max(min(lam.R,1-EPSL),EPSL);
lam.T = max(min(lam.T,1-EPSL),EPSL); lam.B = max(min(lam.B,1-EPSL),EPSL);

sweeps_done = 0; conv = false; res = Inf;
for sw = 1:opt.sweeps
    oldL = lam.L; oldR = lam.R; oldT = lam.T; oldB = lam.B;
    % ---- the source triples (indexed by the SOURCE node) -----------------
    % LEFT source (k,l-1): its 'R' points at us; keep {L,T,B} that exist
    [a1L, a2L] = stcs_masked_logsum(oldL(:,1:M-1), exL(:,1:M-1), ...
                                     oldT(:,1:M-1), exT(:,1:M-1), ...
                                     oldB(:,1:M-1), exB(:,1:M-1));
    % RIGHT source (k,l+1): its 'L' points at us; keep {R,T,B} that exist
    [a1R, a2R] = stcs_masked_logsum(oldR(:,2:M), exR(:,2:M), ...
                                     oldT(:,2:M), exT(:,2:M), ...
                                     oldB(:,2:M), exB(:,2:M));
    % TOP source (k-1,l): its 'B' points at us; keep {T,L,R} that exist
    [a1T, a2T] = stcs_masked_logsum(oldT(1:N-1,:), exT(1:N-1,:), ...
                                     oldL(1:N-1,:), exL(1:N-1,:), ...
                                     oldR(1:N-1,:), exR(1:N-1,:));
    % BOTTOM source (k+1,l): its 'T' points at us; keep {B,L,R} that exist
    [a1B, a2B] = stcs_masked_logsum(oldB(2:N,:), exB(2:N,:), ...
                                     oldL(2:N,:), exL(2:N,:), ...
                                     oldR(2:N,:), exR(2:N,:));
    newL = 0.5*ones(N,M); newR = 0.5*ones(N,M);
    newT = 0.5*ones(N,M); newB = 0.5*ones(N,M);
    if M >= 2
        newL(:, 2:M)   = stcs_msg_value(pi_out(:,1:M-1), a1L, a2L, alpha, beta, opt.rule, logc);
        newR(:, 1:M-1) = stcs_msg_value(pi_out(:,2:M),   a1R, a2R, alpha, beta, opt.rule, logc);
    end
    if N >= 2
        newT(2:N, :)   = stcs_msg_value(pi_out(1:N-1,:), a1T, a2T, alpha, beta, opt.rule, logc);
        newB(1:N-1, :) = stcs_msg_value(pi_out(2:N,:),   a1B, a2B, alpha, beta, opt.rule, logc);
    end
    lam.L = opt.damp*oldL + (1-opt.damp)*newL;
    lam.R = opt.damp*oldR + (1-opt.damp)*newR;
    lam.T = opt.damp*oldT + (1-opt.damp)*newT;
    lam.B = opt.damp*oldB + (1-opt.damp)*newB;
    lam.L = max(min(lam.L,1-EPSL),EPSL); lam.R = max(min(lam.R,1-EPSL),EPSL);
    lam.T = max(min(lam.T,1-EPSL),EPSL); lam.B = max(min(lam.B,1-EPSL),EPSL);
    sweeps_done = sw;
    res = max([max(abs(lam.L(:)-oldL(:))), max(abs(lam.R(:)-oldR(:))), ...
               max(abs(lam.T(:)-oldT(:))), max(abs(lam.B(:)-oldB(:)))]);
    if res <= opt.tol, conv = true; break; end
end

% ---- Eq.(21): node belief from all existing incoming messages -------------
[~, ~] = stcs_masked_logsum(lam.L, exL, lam.R, exR, lam.T, exT);   % placeholder
s1 = zeros(N,M); s2 = zeros(N,M);
[t1,t2] = stcs_masked_logsum(lam.L, exL, lam.R, exR, lam.T, exT); s1 = t1; s2 = t2;
[t1,t2] = stcs_masked_logsum(lam.B, exB, zeros(N,M), false(N,M), zeros(N,M), false(N,M));
s1 = s1 + t1; s2 = s2 + t2;
la = s1 - alpha;
lb = s2 + alpha;
mx = max(la, lb);
pi_in = exp(la-mx)./(exp(la-mx) + exp(lb-mx));
pi_in = max(min(pi_in, 1-EPSL), EPSL);
info = struct('sweeps', sweeps_done, 'converged', conv, 'res', res, ...
              'rule', opt.rule, 'init', opt.init, 'damp', opt.damp);
end


% =========================================================================
function [s1, s2] = stcs_masked_logsum(lamA, mA, lamB, mB, lamC, mC)
%STCS_MASKED_LOGSUM  Log-products over a set of directions, skipping the
% directions that do not exist (mask false).  s1 = sum log(lambda),
% s2 = sum log(1-lambda); a missing direction contributes to NEITHER.
s1 = zeros(size(lamA)); s2 = zeros(size(lamA));
idx = mA; if any(idx(:)), s1(idx) = log(lamA(idx)); s2(idx) = log(1-lamA(idx)); end
idx = mB; if any(idx(:)), s1(idx) = s1(idx) + log(lamB(idx)); s2(idx) = s2(idx) + log(1-lamB(idx)); end
idx = mC; if any(idx(:)), s1(idx) = s1(idx) + log(lamC(idx)); s2(idx) = s2(idx) + log(1-lamC(idx)); end
end


% =========================================================================
function lam = stcs_msg_value(pi_out_n, logA1, logA2, alpha, beta, rule, logc)
%STCS_MSG_VALUE  One neighbour -> receiver message; IDENTICAL formula to the
% one in stcs_bp_graph (kept as a separate copy so that the two
% implementations stay independent; validation v4 checks that the two copies
% and the printed Eq.(19) all agree).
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
