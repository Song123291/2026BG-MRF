function h = nt6_sha_num(x)
%NT6_SHA_NUM -- SHA-256 OF A NUMERIC ARRAY (LOWERCASE HEX).
%
% THIS ROUND's OWN COPY OF THE SOURCE ROUND's tsr_sha_num.m, SO THE ROUND
% DOES NOT DEPEND ON ANOTHER ROUND's SOURCE DIRECTORY FOR A HASH.
%
% THE BYTE ARRAY IS PASSED TO THE JAVA DIGEST AS A ROW VECTOR (MATLAB's
% JAVA DISPATCH CANNOT MATCH update() FOR A SHORT COLUMN). THE DIGEST DOES
% NOT DEPEND ON THE SHAPE.
if ~isa(x,'double'), x=double(x); end
xr = real(x(:)); xi = imag(x(:));
b = [typecast(xr,'uint8'); typecast(xi,'uint8')];
b = uint8(b(:).');
md = java.security.MessageDigest.getInstance('SHA-256');
md.update(b);
h = lower(reshape(dec2hex(typecast(md.digest(),'uint8'),2).',1,[]));
end
