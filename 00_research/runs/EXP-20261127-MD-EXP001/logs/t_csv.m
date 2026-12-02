addpath('<WORKTREE>/00_research/runs/EXP-20261127-MD-EXP001/src');
P = md_paths();
EF = md_read_csv(fullfile(P.results, 'e2_fields.csv'));
fprintf('case_id class: %s size: %s\n', class(EF.case_id), mat2str(size(EF.case_id)));
fprintf('first values: %s\n', mat2str(EF.case_id(1:5)'));
u = unique(EF.case_id);
fprintf('unique class: %s size %s\n', class(u), mat2str(size(u)));
ut = u';
fprintf('unique'' class: %s size %s\n', class(ut), mat2str(size(ut)));
try
  x = [u'(1:2)];
  fprintf('index (1:2) ok, class %s size %s\n', class(x), mat2str(size(x)));
catch err
  fprintf('index (1:2) FAILED\n');
end
