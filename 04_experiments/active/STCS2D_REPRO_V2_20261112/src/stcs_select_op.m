function A_S = stcs_select_op(c, Ek, Em, pr, pc, cells)
%STCS_SELECT_OP  The columns of the pilot-restricted operator for the given
% DD cells (the cell index is the MATLAB linear index of the N x M matrix).
N = size(Ek,1); M = size(Em,1);
A_S = complex(zeros(numel(pr), numel(cells)));
for j = 1:numel(cells)
    id = cells(j);
    kk = mod(id-1,N)+1; ll = floor((id-1)/N)+1;
    A_S(:,j) = c*(Ek(pr,kk).*Em(pc,ll));
end
end
