addpath('<WORKTREE>/00_research/runs/EXP-20261127-MD-EXP001/src');
C = md_config(); G = md_grid(C.K,C.L); S = md_states(G);
fprintf('has Theta01s: %d\n', isfield(S,'Theta01s'));
cases = {};
for ih = 1:numel(C.e2_uniform_fields)
    for ik = 1:numel(C.e2_uniform_kappas)
        cases{end+1} = struct('h', C.e2_uniform_fields(ih)*ones(G.Q,1), 'k', C.e2_uniform_kappas(ik));
    end
end
for ic = 1:numel(cases)
    h = cases{ic}.h; b01 = 4*cases{ic}.k;
    M0 = md_moments(S,G,[h;b01;b01],'01',true);
    pi = M0.marg;
    fprintf('case %d kap %.2f: pi in (0,1)? %d  min %.3e max %.3e\n', ic, cases{ic}.k, all(pi>0 & pi<1), min(pi), max(pi));
    M = md_moments(S,G,[log(pi./(1-pi)); b01; b01],'01',false,true,false,true);
    fprintf('   C finite: %d  min/max %.3e %.3e  cond %.3e\n', all(isfinite(M.C(:))), min(M.C(:)), max(M.C(:)), cond(M.C));
    r = pi - M.marg;
    d = M.C \ r;
    fprintf('   r finite %d  d finite %d  max|d| %.3e\n', all(isfinite(r)), all(isfinite(d)), max(abs(d)));
end
