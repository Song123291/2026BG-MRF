try
  ep5_diag_basis('b');
catch err
  fprintf('ID: %s\n', err.identifier);
  fprintf('MSG: %s\n', err.message);
  for k=1:numel(err.stack)
    fprintf('  at %s line %d\n', err.stack(k).name, err.stack(k).line);
  end
end
