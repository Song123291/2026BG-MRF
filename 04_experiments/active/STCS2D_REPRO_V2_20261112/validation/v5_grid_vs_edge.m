function R = v5_grid_vs_edge()
%V5_GRID_EDGE  Validation 5: the 2D-grid BP and the generic edge-list BP must
% agree POINTWISE when they use the same initialisation, the same boundary
% handling, the same update order (a parallel sweep) and the same number of
% sweeps.
%
% The comparison covers the node beliefs AND the individual messages.
R = struct();
alpha = 0.4; beta = 0.4;
rng(20261115, 'twister');
cases = { {5,6}, {7,9}, {3,11} };
rows = struct('N',{},'M',{},'init',{},'damp',{},'sweeps',{}, ...
              'pi_maxdiff',{},'msg_maxdiff',{});
for c = 1:numel(cases)
    N = cases{c}{1}; M = cases{c}{2};
    [E, ~] = stcs_lattice_edges(N, M);
    for init = {'pi_out','uniform'}
        for damp = [0, 0.5, 0.9]   % the weight of the OLD message
            for sw = [1, 3, 25]
                pi_out = 0.05 + 0.9*rand(N*M,1);
                opt = struct('init',init{1},'sweeps',sw,'damp',damp, ...
                             'tol',0,'rule','derived');
                [pi_e, msg_e, ~] = stcs_bp_graph(pi_out, E, alpha, beta, opt);
                [pi_g, lam_g, ~]  = stcs_bp2d(reshape(pi_out,N,M), alpha, beta, opt);
                % put the grid messages into the edge order
                % edge (a,b) with a<b: msg(a->b) is the message INTO b from a
                msg_g = zeros(size(msg_e));
                for e = 1:size(E,1)
                    a = E(e,1); b = E(e,2);
                    ka = mod(a-1,N)+1; la = floor((a-1)/N)+1;
                    kb = mod(b-1,N)+1; lb = floor((b-1)/N)+1;
                    if la == lb          % same delay row: a is ABOVE b (k differs)
                        msg_g(e,1) = lam_g.T(kb,lb);   % a -> b
                        msg_g(e,2) = lam_g.B(ka,la);   % b -> a
                    else                 % same Doppler column: a is LEFT of b
                        msg_g(e,1) = lam_g.L(kb,lb);   % a -> b
                        msg_g(e,2) = lam_g.R(ka,la);   % b -> a
                    end
                end
                rows(end+1) = struct('N',N,'M',M,'init',init{1},'damp',damp, ...
                    'sweeps',sw,'pi_maxdiff',max(abs(pi_e - pi_g(:))), ...
                    'msg_maxdiff',max(abs(msg_e(:) - msg_g(:)))); %#ok<SAGROW>
            end
        end
    end
end
R.rows = rows;
fprintf('=== V5 grid BP vs edge-list BP (same init / boundary / order / sweeps) ===\n');
fprintf('%4s %4s %8s %6s %7s %13s %13s\n','N','M','init','damp','sweeps','pi_maxdiff','msg_maxdiff');
for k = 1:numel(rows)
    r = rows(k);
    fprintf('%4d %4d %8s %6.2f %7d %13.3e %13.3e\n', r.N, r.M, r.init, r.damp, ...
        r.sweeps, r.pi_maxdiff, r.msg_maxdiff);
end
R.pass = all([rows.pi_maxdiff] < 1e-12) && all([rows.msg_maxdiff] < 1e-12);
fprintf('V5 %s\n', pass_str(R.pass));
end
