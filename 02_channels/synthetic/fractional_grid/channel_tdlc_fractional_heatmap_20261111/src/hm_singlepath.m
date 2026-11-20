function S=hm_singlepath(C,F,pf)
% HM_SINGLEPATH -- controlled single-path diagnostic.
%
% PURPOSE.  The full TDL-C response mixes three spreading mechanisms:
% the fractional path delay (the toolbox's 16-tap fractional-delay FIR),
% the continuous per-path Doppler and the time-correlated Jakes envelope.
% This module isolates the two structural ones with a single path whose
% parameters are known exactly.
%
% MODEL.  A single path with delay kernel `filt` (a column of the
% toolbox's own path filters of the SAME nrTDLChannel object used for the
% main figure), constant complex gain and an imposed Doppler rotation:
%
%   r[n] = sum_r0 filt(r0+1) * gain * exp(j 2 pi f_D (n-r0)/fs) * tx[n-r0]
%
% The gain is evaluated at the SOURCE sample index n-r0, which is the
% toolbox's own convention (see wv_filter_model.m of the source round:
% pg[n-r] multiplies tx[n-r]).
%
% CASES.
%   zero_delay : single tap at delay 0, f_D = 0.  Must be a point mass at
%                the pilot's own DD cell (row 33, col 65).
%   id_delay   : the toolbox filter of path 1 (ONE tap, at the bulk delay
%                of 7 samples), f_D = 0.  Must be a point mass at
%                (row 33, col 72).
%   frac_delay : the toolbox filter of path 2 (16 taps, fractional delay
%                7.403 samples), f_D = 0.  Spreads over the delay axis.
%   dop_int    : the toolbox filter of path 1, f_D = 4 * dnu (integer
%                Doppler cell).  Must be a point mass at (row 37, col 72).
%   dop_frac   : the toolbox filter of path 1, f_D = 4.5 * dnu (fractional
%                Doppler cell).  Spreads over the Doppler axis.

% ---- identity channel (no channel at all) ------------------------------
r_id=F.tx;
Y_id=hm_demodulate(r_id(C.cp_samples+1:end),C.N,C.M);

tap_int=pf(:,C.sp_integer_delay_path);       % path 1: one tap, delay 7 samples
tap_frac=pf(:,C.sp_fractional_delay_path);   % path 2: 16 taps, delay 7.403
delta_tap=zeros(size(tap_int)); delta_tap(1)=1;   % single tap at delay 0

fd_int=C.sp_integer_k*C.delta_nu_hz;                       % 937.5 Hz
fd_frac=(C.sp_integer_k+C.sp_fractional_offset)*C.delta_nu_hz;  % 1054.6875 Hz

cases=struct('name',{},'filt',{},'fd_hz',{},'gain',{},'desc',{});
cases(1)=struct('name','zero_delay','filt',delta_tap,'fd_hz',0,'gain',1, ...
    'desc','single tap at delay 0, no Doppler: the coordinate reference');
cases(2)=struct('name','id_delay','filt',tap_int,'fd_hz',0,'gain',1, ...
    'desc','toolbox path 1 filter (one tap at the 7-sample bulk delay), no Doppler');
cases(3)=struct('name','frac_delay','filt',tap_frac,'fd_hz',0,'gain',1, ...
    'desc','toolbox path 2 filter (16-tap fractional delay 7.403 samples), no Doppler');
cases(4)=struct('name','dop_int','filt',tap_int,'fd_hz',fd_int,'gain',1, ...
    'desc','toolbox path 1 filter, integer Doppler cell f_D = 4*dnu');
cases(5)=struct('name','dop_frac','filt',tap_int,'fd_hz',fd_frac,'gain',1, ...
    'desc','toolbox path 1 filter, fractional Doppler cell f_D = 4.5*dnu');

S=struct('cases',cases,'Y_identity',Y_id);
for i=1:numel(cases)
    r=hm_analytic_path(C,F,cases(i).filt,cases(i).fd_hz,cases(i).gain);
    Y=hm_demodulate(r(C.cp_samples+1:end),C.N,C.M);
    S.cases(i).r=r;
    S.cases(i).Y=Y;
    S.cases(i).P=abs(Y).^2;
    rowE=sum(S.cases(i).P,2); colE=sum(S.cases(i).P,1);
    [pk,ip]=max(S.cases(i).P(:));
    [pr,pc]=ind2sub([C.N C.M],ip);
    S.cases(i).peak_value=pk;
    S.cases(i).peak_row=pr; S.cases(i).peak_col=pc;
    S.cases(i).total_energy=sum(S.cases(i).P(:));
    S.cases(i).row_energy=rowE(:);
    S.cases(i).col_energy=colE(:);
    S.cases(i).row_peak=ip_row(rowE);
    S.cases(i).col_peak=ip_col(colE);
end
S.fd_int=fd_int; S.fd_frac=fd_frac;
end

% ---------------------------------------------------------------------
function k=ip_row(rowE)
[~,k]=max(rowE(:));
end
function k=ip_col(colE)
[~,k]=max(colE(:));
end
