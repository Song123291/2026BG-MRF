function h = stcs_sha_text(s)
%STCS_SHA_TEXT  SHA-256 of a char string, lowercase hex.
% The bytes are passed to the Java digest as a ROW vector (MATLAB's Java
% dispatch cannot match update() for a short column).  The digest does not
% depend on the shape.
b = uint8(reshape(unicode2native(s, 'UTF-8'), 1, []));
md = java.security.MessageDigest.getInstance('SHA-256');
md.update(b);
h = lower(reshape(dec2hex(typecast(md.digest(),'uint8'),2).',1,[]));
end
