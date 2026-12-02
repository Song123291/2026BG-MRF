s = 'abc';
fprintf('ischar: %d\n', ischar(s));
try
  b = unicode2native(s, 'UTF-8');
  fprintf('unicode2native ok, class=%s len=%d\n', class(b), numel(b));
catch err
  fprintf('unicode2native FAILED: %s\n', err.message);
end
try
  md = java.security.MessageDigest.getInstance('SHA-256');
  md.update(uint8(s));
  d = md.digest();
  fprintf('digest ok, class=%s numel=%d\n', class(d), numel(d));
  h = lower(reshape(dec2hex(typecast(d, 'uint8'), 2).', 1, []));
  fprintf('hash = %s\n', h);
catch err
  fprintf('digest FAILED: %s\n', err.message);
end
