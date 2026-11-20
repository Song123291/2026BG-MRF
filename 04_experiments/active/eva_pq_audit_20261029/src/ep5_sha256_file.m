function h = ep5_sha256_file(path)
% EP5_SHA256_FILE -- SHA-256 of a file's bytes (lowercase hex).
%
% Used to register the frozen sources and the round's own assets before and
% after the formal run, and to feed the anisotropy engine's matrix gate.
%
% 2026-10-29
fid = fopen(path, 'rb');
assert(fid >= 0, 'EP5:SHA_OPEN', 'cannot open %s', path);
c = onCleanup(@() fclose(fid));
raw = fread(fid, Inf, '*uint8');
h = ep5_sha256_bytes(raw);
end
