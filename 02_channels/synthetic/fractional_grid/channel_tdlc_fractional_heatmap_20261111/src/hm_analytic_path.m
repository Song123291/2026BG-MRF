function r=hm_analytic_path(C,F,filt,fd_hz,gain)
% HM_ANALYTIC_PATH -- a controlled single-path time-varying channel.
%
%   r[n] = sum_r0 filt(r0+1) * gain * exp(j 2 pi f_D (n-r0)/fs) * tx[n-r0]
%
% The path gain is evaluated at the SOURCE sample index n-r0 (the
% toolbox's own convention, see wv_filter_model.m of the source round).
% A zero Doppler gives a static channel; a Doppler that is an exact
% multiple of dnu gives an integer number of cycles over the frame and
% therefore a point mass on the DD Doppler axis, while any other value
% leaks over the Doppler rows.
tx=F.tx;
N=numel(tx);
n=(0:N-1).';
r=zeros(N,1);
for r0=0:size(filt,1)-1
    h=filt(r0+1);
    if h==0, continue; end
    v=n-r0;
    ok=v>=0 & v<=N-1;
    ph=2*pi*fd_hz*v/C.fs_Hz;
    r(ok)=r(ok)+h*gain*exp(1i*ph(ok)).*tx(v(ok)+1);
end
end
