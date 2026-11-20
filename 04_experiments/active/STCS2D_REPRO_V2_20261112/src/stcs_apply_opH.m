function Dm = stcs_apply_opH(c, Ek, Em, r, idx)
%STCS_APPLY_OPH  The Hermitian transpose of the pilot-restricted operator,
% applied to a pilot-domain vector; returns the DD matrix.
%   A_op = c*(Em (x) Ek)  (because vec(Ek*D*Em) = (Em^T (x) Ek)*vec(D)),
%   so A_op^H = c*(Em' (x) Ek') and
%       (Em' (x) Ek')*vec(r) = vec(Ek' * R * Em').
% The pilot-domain vector is FIRST scattered into the full TF grid (the
% non-pilot positions carry no observation).
R = zeros(size(Ek,1), size(Em,1));
R(idx) = r;
Dm = c*(Ek'*(R*Em'));
end
