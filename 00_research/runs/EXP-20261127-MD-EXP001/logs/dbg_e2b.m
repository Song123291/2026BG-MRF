addpath('<WORKTREE>/00_research/runs/EXP-20261127-MD-EXP001/src');
C = md_config(); G = md_grid(C.K,C.L); S = md_states(G);
cases = {};
for ih = 1:numel(C.e2_uniform_fields)
    for ik = 1:numel(C.e2_uniform_kappas)
        cases{end+1} = struct('h', C.e2_uniform_fields(ih)*ones(G.Q,1), 'k', C.e2_uniform_kappas(ik));
    end
end
for ih = 1:size(C.e2_degree_fields,1)
    for ik = 1:numel(C.e2_degree_kappas)
        h = C.e2_degree_fields(ih,1)*ones(G.Q,1) + C.e2_degree_fields(ih,2)*(G.deg-3);
        cases{end+1} = struct('h', h, 'k', C.e2_degree_kappas(ik));
    end
end
for ic = 1:numel(cases)
    h = cases{ic}.h; b01 = 4*cases{ic}.k;
    M0 = md_moments(S,G,[h;b01;b01],'01',true);
    pi = M0.marg;
    t0=tic; R = md_match(S,G,pi,b01,b01,struct('tol',C.tol_match)); el=toc(t0);
    M1 = md_moments(S,G,[R.h;b01;b01],'01',true);
    fprintf('case %2d kap %.2f: conv=%d it=%3d res=%.2e dh=%.3e dp=%.3e cond=%.2e restart=%d stop=%s (%.2f s)\n', ...
      ic, cases{ic}.k, R.converged, R.iter, R.maxerr, max(abs(R.h-h)), max(abs(M1.P-M0.P)), R.cond_C, R.restarted, R.stop_rule, el);
end
