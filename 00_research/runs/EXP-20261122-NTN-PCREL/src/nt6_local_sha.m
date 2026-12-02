function h = nt6_local_sha(f)
%NT6_LOCAL_SHA -- THE SHA-256 OF A FILE (LOWERCASE HEX).
%
% THE FILE IS READ IN CHUNKS AND FED TO THE JAVA DIGEST, WHICH IS THE
% SAME CONSTRUCTION AS THE PROJECT's OTHER SHA HELPERS.
%
% ⚠️ THE BYTES MUST BE FED **UNSIGNED**. MATLAB's JAVA DISPATCH TURNS A
% uint8 ROW INTO AN int8[] (THE MEMORY NOTE "Java byte[] IS CONVERTED TO
% AN int8 ARRAY" IS ABOUT THE *TYPE*, NOT ABOUT THE BITS): THE DIGEST IS
% OVER THE **BIT PATTERN**, SO THE TWO MUST AGREE WITH THE FROZEN CSV.
f = char(f);
fid = fopen(f,'r');
assert(fid>0,'NT6:SHA','cannot open %s',f);
cleanup = onCleanup(@() fclose(fid));
md = java.security.MessageDigest.getInstance('SHA-256');
n = 4096;
while true
    k = fread(fid,n,'uint8=>uint8');
    if numel(k)==0, break; end
    md.update(k);
end
h = lower(reshape(dec2hex(typecast(md.digest(),'uint8'),2).',1,[]));
end
