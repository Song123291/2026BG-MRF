addpath('<WORKTREE>/00_research/runs/EXP-20261127-MD-EXP001/src');
G = md_grid(4,4); S = md_states(G);
m0 = memory;
fprintf('after the state tables: the MATLAB process uses %.1f MB\n', m0.MemUsedMATLAB/1e6);
C = md_config();
h = md_prior('h_from_eta', G, C.eta, 0.3, 0.3);
M = md_moments(S, G, [h; 1.2; 1.2], '01', true);
m1 = memory;
fprintf('after a full moment evaluation: the MATLAB process uses %.1f MB\n', m1.MemUsedMATLAB/1e6);
fprintf('the state tables: Theta01 %.1f MB, ThetaIs %.1f MB, the single copies %.1f MB, Te %.1f MB, T %.1f MB\n', ...
  numel(S.Theta01)*8/1e6, numel(S.ThetaIs)*8/1e6, (numel(S.Theta01s)+numel(S.ThetaIss))*4/1e6, numel(S.Te)*8/1e6, numel(S.T)*8/1e6);
