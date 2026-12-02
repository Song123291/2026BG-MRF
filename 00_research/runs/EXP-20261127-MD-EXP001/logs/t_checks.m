addpath('<WORKTREE>/00_research/runs/EXP-20261127-MD-EXP001/src');
try
  md_checks();
catch err
  fprintf('ERROR MESSAGE: %s\n', err.message);
  for k = 1:numel(err.stack)
    fprintf('  at %s line %d\n', err.stack(k).name, err.stack(k).line);
  end
end
