addpath('<WORKTREE>/00_research/runs/EXP-20261127-MD-EXP001/src');
try
  md_checks();
catch err
  b = unicode2native(err.message, 'UTF-8');
  fid = fopen('<WORKTREE>/00_research/runs/EXP-20261127-MD-EXP001/logs/errmsg.bin','wb');
  fwrite(fid, b, 'uint8'); fclose(fid);
  fid = fopen('<WORKTREE>/00_research/runs/EXP-20261127-MD-EXP001/logs/errstack.txt','w');
  for k = 1:numel(err.stack)
    fprintf(fid, 'at %s line %d\n', err.stack(k).name, err.stack(k).line);
  end
  fclose(fid);
end
