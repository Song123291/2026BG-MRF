function y = stcs_apply_op(c, Ek, Em, Dm, idx)
%STCS_APPLY_OP  The pilot-restricted DD->TF operator applied to a DD matrix.
H = c*(Ek*Dm*Em);
y = H(idx);
end
