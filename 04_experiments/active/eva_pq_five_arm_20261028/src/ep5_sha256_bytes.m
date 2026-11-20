function h = ep5_sha256_bytes(b)
% EP5_SHA256_BYTES -- SHA-256 of a byte vector (lowercase hex).
%
% Two traps, both hit here:
%   1. The digest comes back from Java as a SIGNED byte array (int8): bytes
%      >= 128 arrive as negative numbers.  typecast back to uint8 to get the
%      raw bytes.
%   2. sprintf('%02x', ...) concatenates the per-element results into ONE
%      string, whereas dec2hex returns an N-by-2 MATRIX whose columns
%      fprintf('%s') then interleaves -- dec2hex therefore yields garbage.
%
% 2026-10-29
md = java.security.MessageDigest.getInstance('SHA-256');
if isempty(b)
    d = md.digest();
else
    d = md.digest(b(:).');          % Java byte[] -> int8 column
end
u = typecast(d, 'uint8');
h = lower(sprintf('%02x', u));
end
