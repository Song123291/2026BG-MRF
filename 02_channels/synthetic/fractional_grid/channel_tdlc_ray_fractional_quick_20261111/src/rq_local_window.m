function loc=rq_local_window(C,P)
% RQ_LOCAL_WINDOW -- the local zoom window of the heat map.
%
% RULE (registered before the figure was drawn):
%   1. on each axis take the SHORTEST contiguous interval that carries
%      C.local_energy_fraction (99 percent) of that axis' energy;
%   2. grow the interval symmetrically about its centre until it reaches
%      the minimum size (11 Doppler rows, 15 delay columns), so that the
%      weak neighbours of the strong energy are visible;
%   3. add C.local_pad_cells (2) more cells on each side;
%   4. extend the delay side to the left so that the TRANSMITTED PILOT
%      cell is inside the window (it is the reader's reference point).
% The window is clipped to the 64 x 128 grid.
%
% THE INDEX VECTORS row_idx / col_idx ARE STORED EXPLICITLY: a slice must
% never be written as A([a b],[c d]), because MATLAB reads that as the
% 2 x 2 pair of cells (a,c) and (b,d), not as the rectangle.
rowE=sum(P,2); colE=sum(P,1);
[r1,r2]=rq_min_window(rowE,C.local_energy_fraction);
[c1,c2]=rq_min_window(colE,C.local_energy_fraction);
[r1,r2]=grow(r1,r2,C.local_min_rows,C.N);
[c1,c2]=grow(c1,c2,C.local_min_cols,C.M);
r1=max(1,r1-C.local_pad_cells); r2=min(C.N,r2+C.local_pad_cells);
c1=max(1,c1-C.local_pad_cells); c2=min(C.M,c2+C.local_pad_cells);
c1=min(c1,C.pilot_col0+1);
loc=struct('rows',[r1 r2],'cols',[c1 c2], ...
    'row_idx',r1:r2,'col_idx',c1:c2, ...
    'rule','shortest contiguous interval with 99 percent of the axis energy, grown to 11 rows / 15 columns, padded by 2 cells, extended to the transmitted pilot cell');
end

function [a,b]=grow(a,b,minsz,n)
while (b-a+1)<minsz
    if a>1 && b<n
        a=a-1; b=b+1;
    elseif a>1
        a=a-1;
    else
        b=b+1;
    end
end
end
