function h = bp_sha256(f)
% BP_SHA256  THE SHA256 OF ONE FILE (JAVA, NO EXTERNAL TOOL).
%
% IDENTITY: channel_tdlc_B_physical_20261111

if exist(f,'file')~=2
    h = ['MISSING:' f];
    return;
end
fid = fopen(f,'rb');
if fid<0
    h = ['UNREADABLE:' f];
    return;
end
d0 = dir(f);
data = fread(fid,d0.bytes,'*uint8');
fclose(fid);
md = java.security.MessageDigest.getInstance('SHA-256');
md.update(data);
d = typecast(md.digest(),'uint8');
h = lower(reshape(dec2hex(d,2).',1,[]));
end
