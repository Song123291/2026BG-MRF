function R = v4_bp_enum()
%V4_BP_ENUM  Validation 4: the BP messages against exact enumeration.
%
%   (a) on a TREE the BP marginals must equal the exact marginals obtained
%       by enumerating all 2^N states of
%           p(s) ~ exp( beta*sum_E s_i s_j - alpha*sum_i s_i ) * prod_i lik_i(s_i)
%       with lik_i(+1) = pi_out_i, lik_i(-1) = 1-pi_out_i;
%   (b) the DERIVED message rule must equal Eq.(19) as printed, to machine
%       precision, on the same tree and on a cyclic 2D graph;
%   (c) on a CYCLIC 2D graph the BP result differs from the exact marginals;
%       the difference is reported as an APPROXIMATION ERROR ONLY.
R = struct();
alpha = 0.4; beta = 0.4;
rng(20261114, 'twister');

% ---------------- (a)+(b) a small tree -----------------------------------
E = [1 2; 1 3; 2 4; 3 5; 4 6];
Q = 6;
pi_out = 0.15 + 0.7*rand(Q,1);
opt = struct('init','pi_out','sweeps',200,'damp',0,'tol',1e-14,'rule','derived');
[pi_bp, msg, info] = stcs_bp_graph(pi_out, E, alpha, beta, opt);
% Eq.(21) is a CAVITY belief: the node's OWN likelihood message
% nu_{f_kl->s_kl} is not part of it.  The exact comparison is therefore the
% cavity marginal (the node's own likelihood removed), not the full marginal.
pi_cav = stcs_exact_marginals(pi_out, E, alpha, beta, 'cavity');
pi_full = stcs_exact_marginals(pi_out, E, alpha, beta, 'full');
e_tree = max(abs(pi_bp - pi_cav));
e_cav_vs_full = max(max(abs(pi_cav - pi_full)));
% the printed Eq.(19) form
opt2 = opt; opt2.rule = 'paper_literal';
[pi_bp_lit, ~, ~] = stcs_bp_graph(pi_out, E, alpha, beta, opt2);
e_lit_tree = max(abs(pi_bp - pi_bp_lit));
% ---------------- (b) on a cyclic 2D graph -------------------------------
% (i) rule identity on a 5x6 lattice (no enumeration: 2^30 states)
N = 5; M = 6;
[E2, ~] = stcs_lattice_edges(N, M);
pi_out2 = 0.15 + 0.7*rand(N*M,1);
[o1, ~, info1] = stcs_bp_graph(pi_out2, E2, alpha, beta, opt);
[o2, ~, ~] = stcs_bp_graph(pi_out2, E2, alpha, beta, opt2);
e_lit_cyc = max(abs(o1 - o2));
% (ii) the cyclic-vs-exact APPROXIMATION error on a 3x3 lattice (2^9 states)
Ns = 3; Ms = 3;
[Es, ~] = stcs_lattice_edges(Ns, Ms);
pi_outs = 0.15 + 0.7*rand(Ns*Ms,1);
[os_, ~, ~] = stcs_bp_graph(pi_outs, Es, alpha, beta, opt);
pi_cav2 = stcs_exact_marginals(pi_outs, Es, alpha, beta, 'cavity');
pi_full2 = stcs_exact_marginals(pi_outs, Es, alpha, beta, 'full');
e_cyc = max(abs(os_ - pi_cav2));
e_cyc_vs_full = max(max(abs(pi_cav2 - pi_full2)));
% ---------------- (c) the grid implementation, same init ------------------
[pig, lamg, infog] = stcs_bp2d(reshape(pi_out2, N, M), alpha, beta, opt);
e_grid_vs_edge = max(abs(pig(:) - o1));
R = struct('tree_bp_vs_exact', e_tree, 'cavity_vs_full_tree', e_cav_vs_full, ...
           'cavity_vs_full_cyclic', e_cyc_vs_full, ...
           'rule_literal_vs_derived_tree', e_lit_tree, ...
           'rule_literal_vs_derived_cyclic', e_lit_cyc, ...
           'cyclic_bp_vs_exact', e_cyc, 'grid_vs_edge', e_grid_vs_edge, ...
           'tree_converged', info.converged, 'tree_sweeps', info.sweeps, ...
           'cyclic_converged', info1.converged);
fprintf('=== V4 BP vs exact enumeration ===\n');
fprintf('tree  : BP vs exact enumeration      max|diff| = %.3e  (converged=%d, %d sweeps)\n', ...
    e_tree, info.converged, info.sweeps);
fprintf('tree  : derived rule vs printed (19)  max|diff| = %.3e\n', e_lit_tree);
fprintf('cyclic: derived rule vs printed (19)  max|diff| = %.3e\n', e_lit_cyc);
fprintf('cyclic: BP vs exact (approximation)   max|diff| = %.3e\n', e_cyc);
fprintf('cyclic: grid BP vs edge-list BP      max|diff| = %.3e\n', e_grid_vs_edge);
R.pass = e_tree < 1e-9 && e_lit_tree < 1e-12 && e_lit_cyc < 1e-12 && ...
         e_grid_vs_edge < 1e-12;
fprintf('V4 %s  (the cyclic-vs-exact difference is an approximation error, not a FAIL)\n', ...
    pass_str(R.pass));
end


% =========================================================================
function pi_ex = stcs_exact_marginals(pi_out, E, alpha, beta, mode)
%STCS_EXACT_MARGINALS  Exact marginals by enumerating all 2^Q states.
%   mode = 'full'   : the full marginal P(s_i=+1 | all likelihoods)
%   mode = 'cavity' : the CAVITY marginal P(s_i=+1 | all likelihoods EXCEPT
%                      node i's own) -- this is what Eq.(21) computes.
if nargin < 5, mode = 'full'; end
Q = numel(pi_out);
s = 2*ones(Q,1) - 1;                 % start at all +1
logw = zeros(2^Q,1);
idx = (0:2^Q-1)';
for r = 1:2^Q
    bits = bitget(idx(r), 1:Q);       % bit 1 -> +1, bit 0 -> -1
    ss = 2*bits - 1;
    e = beta*sum(ss(E(:,1)).*ss(E(:,2))) - alpha*sum(ss);
    l = sum(log([pi_out(ss>0); 1-pi_out(ss<0)]));
    logw(r) = e + l;
end
mx = max(logw); w = exp(logw-mx); w = w/sum(w);
pi_ex = zeros(Q,1);
pi_cav = zeros(Q,1);
for r = 1:2^Q
    bits = bitget(idx(r), 1:Q);
    ss = 2*bits - 1;
    pi_ex = pi_ex + w(r)*(ss>0);
end
% the cavity marginal of node i: recompute the joint with lik_i removed
for i = 1:Q
    po = pi_out; po(i) = 0.5;        % a FLAT likelihood: it removes lik_i
    %   (po(i)=1 would make it a delta on s_i=+1, not a flat likelihood)
    lw = zeros(2^Q,1);
    for r = 1:2^Q
        bits = bitget(idx(r), 1:Q);
        ss = 2*bits - 1;
        e = beta*sum(ss(E(:,1)).*ss(E(:,2))) - alpha*sum(ss);
        l = sum(log([po(ss>0); 1-po(ss<0)]));
        lw(r) = e + l;
    end
    mm = max(lw); ww = exp(lw-mm); ww = ww/sum(ww);
    for r = 1:2^Q
        bits = bitget(idx(r), 1:Q);
        ss = 2*bits - 1;
        pi_cav(i) = pi_cav(i) + ww(r)*(ss(i)>0);
    end
end
if strcmpi(mode,'cavity')
    pi_ex = pi_cav;
end
end


