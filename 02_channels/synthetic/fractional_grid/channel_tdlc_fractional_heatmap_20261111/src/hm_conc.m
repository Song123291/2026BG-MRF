function [out_frac,pr,pc,nr,nc]=hm_conc(P)
% HM_CONC -- the concentration of a DD response.
%
%   out_frac : the share of the energy outside the peak cell
%   pr, pc   : the peak cell (row = Doppler, column = delay)
%   nr, nc   : the number of Doppler rows / delay columns that carry more
%              than 0.1 percent of the peak row / column energy
[pk,idx]=max(P(:)); [pr,pc]=ind2sub(size(P),idx);
out_frac=1-pk/sum(P(:));
rowE=sum(P,2); colE=sum(P,1);
nr=sum(rowE>1e-3*max(rowE)); nc=sum(colE>1e-3*max(colE));
end
