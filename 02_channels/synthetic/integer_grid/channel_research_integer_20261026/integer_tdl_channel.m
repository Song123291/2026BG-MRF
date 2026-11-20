function [Hh, meta] = integer_tdl_channel(profile, ds_ns, fd_hz, seed, normalise_realisation)
% INTEGER_TDL_CHANNEL Standard PDP + explicitly on-grid Jakes approximation.
% This is NOT an unmodified continuous-time 3GPP/MathWorks TDL channel.
% Delay taps are rounded to the nearest delay bin; collided tap powers add.
% The continuous Jakes spectrum is integrated over nearest-bin intervals.
% Each occupied DD bin has one independent circular complex Gaussian gain.
% All Dopplers are EXACTLY k*df/N. No fractional-Doppler leakage is used.
% Normalisation=true matches the old generator's unit-realisation energy.
% Set false for Gaussian coefficients with unit EXPECTED total energy.
% Source: 3GPP TR 38.901 V18.0.0, 7.7.2 and 7.7.3;
%         3GPP TS 36.101 V8.5.1, B.2.1 (EVA/ETU PDP).
if nargin < 5, normalise_realisation = true; end
N=64; M=128; df=15e3; dtau=1/(M*df); dnu=df/N;
switch upper(profile)
    case 'TDL-B'
        delay=[0 .1072 .2155 .2095 .2870 .2986 .3752 .5055 .3681 ...
            .3697 .5700 .5283 1.1021 1.2756 1.5474 1.7842 2.0169 ...
            2.8294 3.0219 3.6187 4.1067 4.2790 4.7834]*ds_ns*1e-9;
        pdb=[0 -2.2 -4 -3.2 -9.8 -1.2 -3.4 -5.2 -7.6 -3 -8.9 -9 ...
            -4.8 -5.7 -7.5 -1.9 -7.6 -12.2 -9.8 -11.4 -14.9 -9.2 -11.3];
    case 'TDL-C'
        delay=[0 .2099 .2219 .2329 .2176 .6366 .6448 .6560 .6584 ...
            .7935 .8213 .9336 1.2285 1.3083 2.1704 2.7105 4.2589 ...
            4.6003 5.4902 5.6077 6.3065 6.6374 7.0427 8.6523]*ds_ns*1e-9;
        pdb=[-4.4 -1.2 -3.5 -5.2 -2.5 0 -2.2 -3.9 -7.4 -7.1 -10.7 ...
            -11.1 -5.1 -6.8 -8.7 -13.2 -13.9 -13.9 -15.8 -17.1 ...
            -16 -15.7 -21.6 -22.8];
    case 'EVA'
        delay=[0 30 150 310 370 710 1090 1730 2510]*1e-9;
        pdb=[0 -1.5 -1.4 -3.6 -.6 -9.1 -7 -12 -16.9];
    case 'ETU'
        delay=[0 50 120 200 230 500 1600 2300 5000]*1e-9;
        pdb=[-1 -1 -1 0 0 0 -3 -5 -7];
    otherwise
        error('INTEGER_TDL:profile','Use TDL-B, TDL-C, EVA or ETU');
end
assert(isfinite(fd_hz) && fd_hz>=0 && fd_hz<(N/2-.5)*dnu);
assert(isfinite(ds_ns) && ds_ns>0);
power=10.^(pdb/10); power=power/sum(power);
l=round(delay/dtau);
assert(all(l>=0 & l<M),'Delay exceeds full grid');
pl=accumarray(l(:)+1,power(:),[M 1],@sum,0);
k=(-N/2:N/2-1).';
if fd_hz==0
    wk=double(k==0);
else
    lo=max(-1,min(1,(k-.5)*dnu/fd_hz));
    hi=max(-1,min(1,(k+.5)*dnu/fd_hz));
    wk=(asin(hi)-asin(lo))/pi;
end
assert(all(wk>=0) && abs(sum(wk)-1)<1e-12);
expected_power=wk*pl.';
stream=RandStream('mt19937ar','Seed',seed);
Hsigned=sqrt(expected_power/2).*(randn(stream,N,M)+1i*randn(stream,N,M));
Hraw=ifftshift(Hsigned,1);
scale=1;
if normalise_realisation, scale=norm(Hraw(:)); end
Hh=Hraw/scale;
assert(nnz(Hh)==nnz(expected_power));
active_k=k(wk>0); active_l=find(pl>0).'-1;
mean_tau=sum(power.*delay);
mean_tau_q=sum(power.*(l*dtau));
meta=struct('profile',profile,'ds_requested_ns',ds_ns,'fd_hz',fd_hz, ...
    'N',N,'M',M,'df',df,'T',1/df,'delta_tau_s',dtau,'delta_nu_hz',dnu, ...
    'seed',seed,'tap_delay_s',delay,'tap_power_db',pdb,'tap_delay_bins',l, ...
    'active_k',active_k,'active_l',active_l,'delay_power',pl, ...
    'doppler_power',wk,'expected_power_signed',expected_power, ...
    'normalise_realisation',normalise_realisation,'raw_norm',norm(Hraw(:)), ...
    'scale',scale,'Hraw',Hraw,'support_count',nnz(expected_power), ...
    'rms_original_ns',sqrt(sum(power.*(delay-mean_tau).^2))*1e9, ...
    'rms_quantised_ns',sqrt(sum(power.*(l*dtau-mean_tau_q).^2))*1e9);
end
