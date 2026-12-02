% identity_group: ORCH

function hex = ns_sha256_file(path)
%NS_SHA256_FILE  SHA-256 of a file on disk, lowercase hex.
%   hex = ns_sha256_file(path)
%
%   Uses the JVM MessageDigest available in this MATLAB install. The result
%   for a byte sequence is identical to the reference SHA-256 (self-checked
%   against the published digest of "hello" in tests/ns_test_identity.m).

if exist(path,'file') ~= 2
    error('NS:SHA256:NOFILE', 'File not found: %s', path);
end

fid = fopen(path,'rb');
if fid < 0
    error('NS:SHA256:OPEN', 'Cannot open: %s', path);
end
cleaner = onCleanup(@() fclose(fid));

md = java.security.MessageDigest.getInstance('SHA-256');
while true
    block = fread(fid, 65536, 'uint8');
    if isempty(block)
        break;
    end
    % The argument must stay uint8: the Java bridge converts a MATLAB
    % int8[] to a Java byte[] by VALUE, which corrupts every byte above
    % 127 (measured: the digest of a 9-byte file with bytes >= 128 differs
    % between the uint8 and the int8 argument). uint8[] is converted
    % bit-for-bit.
    md.update(block);
    if numel(block) < 65536
        break;
    end
end
digest = md.digest();
hex = lower(reshape(dec2hex(typecast(digest,'uint8'), 2).', 1, []));
end
