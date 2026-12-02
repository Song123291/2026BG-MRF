addpath('<WORKTREE>/00_research/runs/EXP-20261127-MD-EXP001/src');
C = md_config(); G = md_grid(C.K,C.L); S = md_states(G);
h_t = md_prior('h_from_eta', G, C.e4_eta_true, C.e4_kappa_nu_true, C.e4_kappa_tau_true);
b_n = 4*C.e4_kappa_nu_true; b_t = 4*C.e4_kappa_tau_true;
Mt = md_moments(S,G,[h_t;b_n;b_t],'01',true);
inits_v = {[log(0.05/(1-0.05))*ones(G.Q,1); 0; 0], [log(0.30/(1-0.30))*ones(G.Q,1); 0.6; 1.6], [log(0.02/(1-0.02))*ones(G.Q,1); 1.4; 0.4]};
init_specs = {[0.0;0.0;0.0], [0.9;0.15;0.50], [-0.5;0.45;0.10]};
for rep = 1:3
  Pq = md_sample_exact(Mt.P, 10000, 261128000+rep);
  s01 = S.Theta01(:,1:G.Q)'*(Pq*10000); Tnu=S.Tnu'*(Pq*10000); Ttau=S.Ttau'*(Pq*10000);
  suff = struct('s01',s01,'Tnu01',Tnu,'Ttau01',Ttau,'N',10000);
  ths=[]; ths2=[];
  for k=1:3
    t0=tic; Ri = md_mle(S,G,'bvector',suff,struct('theta0',inits_v{k}));
    ths=[ths;Ri.theta(:)']; fprintf('  rep%d bvec init%d: %.2f s it=%d conv=%d res=%.2e stop=%s\n', rep,k,toc(t0),Ri.iter,Ri.converged,Ri.res_inf,Ri.stop_rule);
  end
  for k=1:3
    Ri = md_mle(S,G,'bscalar',suff,struct('theta0',init_specs{k}));
    ths2=[ths2;Ri.theta(:)']; fprintf('  rep%d bsca init%d: it=%d conv=%d res=%.2e\n', rep,k,Ri.iter,Ri.converged,Ri.res_inf);
  end
  fprintf('  rep%d SPREAD bvector %.3e  bscalar %.3e\n', rep, max(max(ths)-min(ths)), max(max(ths2)-min(ths2)));
end
