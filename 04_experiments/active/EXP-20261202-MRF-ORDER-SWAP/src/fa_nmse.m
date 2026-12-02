function nm=fa_nmse(C,G,hhat,Htrue)
% EL_NMSE -- the FULL 64 x 128 grid NMSE of an estimate.
%
% The estimate lives on the 840-cell candidate grid; outside it the
% estimate is zero by construction. The score is recomputed here (it does
% not use the frozen scoring module) so that the new arms are scored by
% exactly the same rule as the inherited ones.
hhat=hhat(:);
assert(numel(hhat)==C.Q,'EL:NMSE','the estimate has %d entries, expected %d',numel(hhat),C.Q);
HH=zeros(C.N,C.M); HH(G.hidx)=hhat;
assert(isequal(size(Htrue),[C.N C.M]),'EL:NMSE','the truth must be the full %dx%d grid',C.N,C.M);
nm=norm(HH(:)-Htrue(:))^2/norm(Htrue(:))^2;
end
