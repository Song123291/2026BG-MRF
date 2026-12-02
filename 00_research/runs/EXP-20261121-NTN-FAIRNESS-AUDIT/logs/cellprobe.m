A = {'the_participation_alpha','the_res_data','the_relh','the_kkt', ...
     'the_logev','the_mstep_sweeps'};
fprintf('variant A (dots inside braces): size=%s numel=%d\n', mat2str(size(A)), numel(A));
try
  B = {'a','b',
       'c','d'};
  fprintf('variant B (newline, NO trailing comma): size=%s numel=%d\n', mat2str(size(B)), numel(B));
catch err
  fprintf('variant B FAILED: %s\n', err.message);
end
try
  C = {'a','b',
       'c','d'};
  fprintf('variant C (trailing comma at the line end): size=%s numel=%d\n', mat2str(size(C)), numel(C));
catch err
  fprintf('variant C FAILED: %s\n', err.message);
end
