function h = og_sha_file(fn)
%OG_SHA_FILE -- THE SHA-256 OF A FILE (LOWERCASE HEX).
%
% IDENTITY: EXP-20261122-NTN-OFFGRID
%
% THE JAVA DIGEST IS THE SAME ONE THE PROJECT's ARRAY HASH USES
% (nt6_sha_num.m), SO THE TWO ARE CONSISTENT. THE BYTES ARE READ IN
% CHUNKS, SO A LARGE FILE DOES NOT HAVE TO FIT IN MEMORY.
assert(exist(fn,'file')==2,'OG:SHA','the file %s is missing',fn);
md = java.security.MessageDigest.getInstance('SHA-256');
fid = fopen(fn,'r');
assert(fid>0,'OG:SHA','cannot open %s',fn);
cleanup = onCleanup(@() fclose(fid));
% THE SECOND ARGUMENT OF fread IS A **COUNT** (OR A [nrows,ncols] SIZE),
% NOT A PRE-ALLOCATED ARRAY: fread(fid, A, 'uint8') WITH A MATRIX A IS AN
% ERROR ("invalid argument"). THE CHUNK IS PASSED TO THE DIGEST AS A ROW
% VECTOR (MATLAB's JAVA DISPATCH CANNOT MATCH update() FOR A COLUMN).
while true
    b = fread(fid,1048576,'uint8');
    if isempty(b), break; end
    md.update(b(:).');
end
h = lower(reshape(dec2hex(typecast(md.digest(),'uint8'),2).',1,[]));
end
