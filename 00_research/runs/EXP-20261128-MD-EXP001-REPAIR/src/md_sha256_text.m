function h = md_sha256_text(s)
%MD_SHA256_TEXT  SHA-256 of a TEXT string, as a lowercase hex string.
%
% The string is encoded as UTF-8 before hashing, so that the digest of a
% manifest line is well defined whatever the characters in it.  The digest
% is byte-identical to hashlib.sha256(s.encode('utf-8')).

if ischar(s)
    b = unicode2native(s, 'UTF-8');
elseif isuint8(s)
    b = s;
else
    error('MD:SHA:TEXT', 'the input must be a char array or a uint8 array');
end
md = java.security.MessageDigest.getInstance('SHA-256');
md.update(b);
d = md.digest();
h = lower(reshape(dec2hex(typecast(d, 'uint8'), 2).', 1, []));
end
