function G = stcs_gram_op(c, Ek, Em, pr, pc, cells)
%STCS_GRAM_OP  <a_p, a_q> for the selected cells.
A = stcs_select_op(c, Ek, Em, pr, pc, cells);
G = A'*A;
end
