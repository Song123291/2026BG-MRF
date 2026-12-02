function h = md_sha256_file(filename)
%MD_SHA256_FILE  SHA-256 of a file, as a lowercase hex string.
%
% VENDORED/ADAPTED FROM (upstream READ-ONLY):
%   00_research/runs/EXP-20261126-NTN-MRF-ATTRIB/src/attr_sha256_file.m
%   which is itself the project's standard implementation.
%
% The file is read in chunks so that a large file does not have to be held
% in memory.  The digest is byte-identical to
% hashlib.sha256(open(f,'rb').read()).

fid = fopen(filename, 'rb');
if fid < 0
    error('MD:SHA:OPEN', 'Cannot open %s for reading.', filename);
end
cleaner = onCleanup(@() fclose(fid));

md = java.security.MessageDigest.getInstance('SHA-256');
chunk = 65536;
while true
    b = fread(fid, chunk, 'uint8=>uint8');
    if isempty(b)
        break;
    end
    md.update(b);
end
d = md.digest();
h = lower(reshape(dec2hex(typecast(d, 'uint8'), 2).', 1, []));
end
