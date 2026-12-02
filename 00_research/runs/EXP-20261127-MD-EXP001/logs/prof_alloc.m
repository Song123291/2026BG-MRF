addpath('<WORKTREE>/00_research/runs/EXP-20261127-MD-EXP001/src');
G = md_grid(4,4); S = md_states(G);
Th = S.Theta01; th = [-2.2*ones(16,1);0.8;1.2];
n = 300;
t0=tic; for i=1:n
  lp = Th*th; mx = max(lp); W = exp(lp-mx); Zs = sum(W); P = W/Zs; mu = Th'*P;
end, fprintf('combined loop      : %.3f ms\n', toc(t0)/n*1000);
t0=tic; for i=1:n
  lp = Th*th; mx = max(lp); W = exp(lp-mx); Zs = sum(W); mu = Th'*(W/Zs);
end, fprintf('combined no P alloc : %.3f ms\n', toc(t0)/n*1000);
% with the single covariance
Ths = S.Theta01s;
t0=tic; for i=1:n
  lp = Th*th; mx = max(lp); W = exp(lp-mx); Zs = sum(W); P = W/Zs; mu = Th'*P;
  X = Ths .* single(P); Cov = double(Ths'*X) - mu*mu';
end, fprintf('combined + single cov: %.3f ms\n', toc(t0)/n*1000);
t0=tic; for i=1:n
  lp = Th*th; mx = max(lp); W = exp(lp-mx); Zs = sum(W); P = W/Zs; mu = Th'*P;
  X = Th .* P; Cov = double(X'*Th) - mu*mu';
end, fprintf('combined + double cov: %.3f ms\n', toc(t0)/n*1000);
