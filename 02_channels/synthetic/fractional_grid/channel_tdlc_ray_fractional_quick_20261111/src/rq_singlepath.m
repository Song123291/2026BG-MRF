function S=rq_singlepath(C)
% RQ_SINGLEPATH -- the single-path cases that fix the axes, the origin and
% the sign of the DD response.
%
% Every case is ONE ray with unit gain, so the response must be a point
% mass (or, for a half-integer Doppler cell, a Dirichlet leakage pattern
% centred on the same row).  Nothing else is in the picture.
%
%   zero   delay 0 samples,  nu = 0              -> (row 33, col 65)
%   delay  delay 7 samples,  nu = 0              -> (row 33, col 72)
%   int    delay 0 samples,  nu = +4 dnu         -> (row 37, col 65)
%   half   delay 0 samples,  nu = +4.5 dnu       -> centred on row 37
%   neg    delay 0 samples,  nu = -4 dnu         -> (row 29, col 65)
%
% THE SIGNS ARE THE POINT OF THE CASES 'delay' AND 'neg':
%   'delay' checks that a LATER arrival sits to the RIGHT of the pilot
%   (the delay axis is not mirrored), and 'neg' checks that a NEGATIVE
%   Doppler sits BELOW the pilot (the Doppler axis is not mirrored and the
%   sign of the rotation is the registered one).
F=rq_frame(C);
nu_int=C.sp_integer_k*C.dnu_hz;
nu_half=(C.sp_integer_k+C.sp_half_offset)*C.dnu_hz;
cases=struct('name',{},'delay',{},'nu',{},'expect_row',{},'expect_col',{},'desc',{});
cases(1)=struct('name','zero','delay',0,'nu',0,'expect_row',33,'expect_col',65, ...
    'desc','one ray, zero delay, zero Doppler: the coordinate reference');
cases(2)=struct('name','delay','delay',C.sp_test_delay_samples,'nu',0,'expect_row',33, ...
    'expect_col',65+C.sp_test_delay_samples,'desc','one ray, 7 samples of delay, zero Doppler: the delay axis');
cases(3)=struct('name','int','delay',0,'nu',nu_int,'expect_row',33+C.sp_integer_k, ...
    'expect_col',65,'desc','one ray, an integer Doppler cell: a point mass on the Doppler axis');
cases(4)=struct('name','half','delay',0,'nu',nu_half,'expect_row',33+C.sp_integer_k, ...
    'expect_col',65,'desc','one ray, a half-integer Doppler cell: the Dirichlet leakage');
cases(5)=struct('name','neg','delay',0,'nu',-nu_int,'expect_row',33-C.sp_integer_k, ...
    'expect_col',65,'desc','one ray, a negative integer Doppler cell: the sign of the axis');
S=struct('cases',cases,'nu_int',nu_int,'nu_half',nu_half);
for i=1:numel(cases)
    a=1; l=cases(i).delay; nu=cases(i).nu;
    [r,info]=rq_ray_channel(C,F.tx,a,l,nu);
    Y=rq_demodulate(r(C.cp_samples+1:end),C.N,C.M);
    P=abs(Y).^2;
    [pk,idx]=max(P(:)); [pr,pc]=ind2sub([C.N C.M],idx);
    rowE=sum(P,2); colE=sum(P,1);
    [~,rpk]=max(rowE);
    S.cases(i).Y=Y; S.cases(i).P=P; S.cases(i).r=r;
    S.cases(i).peak_value=pk; S.cases(i).peak_row=pr; S.cases(i).peak_col=pc;
    S.cases(i).total_energy=sum(P(:));
    S.cases(i).outside_peak=1-pk/sum(P(:));
    S.cases(i).row_energy=rowE(:);
    S.cases(i).col_energy=colE(:);
    S.cases(i).row_peak=rpk;
    S.cases(i).rows_above_0p1pct=sum(rowE>1e-3*max(rowE));
    S.cases(i).cols_above_0p1pct=sum(colE>1e-3*max(colE));
    S.cases(i).energy_in_peak_row=rowE(rpk)/sum(rowE);
    S.cases(i).n_exact_zero_cells=sum(P(:)==0);
end
end
