function [r,info]=rq_ray_channel(C,tx,alpha,l_n,nu)
% RQ_RAY_CHANNEL -- the explicit time-varying scalar multipath channel.
%
% IDENTITY: channel_tdlc_ray_fractional_quick_20261111
%
% THE MODEL (the registered time reference, sign and order):
%
%   r[n] = sum over the clusters n and the rays m of
%              alpha_nm * exp(j 2 pi nu_nm (n - l_n) / fs) * tx[n - l_n]
%
%   * n runs over the transmitted stream tx[0 .. J+cp-1], with n = 0 at
%     the first sample of the cyclic prefix.  THE RECEIVED STREAM HAS THE
%     SAME ABSOLUTE INDEX AS THE TRANSMITTED ONE.
%   * THE GAIN IS EVALUATED AT THE SOURCE INDEX (n - l_n): the sample that
%     was actually delayed.
%   * nu > 0 IS ABOVE THE CARRIER and the rotation is +exp(j 2 pi nu n / fs).
%   * DELAY FIRST (an integer number of samples), THEN THE ROTATION.
%
%   The only time variation is the geometric Doppler rotation.  Every ray
%   has a FIXED initial phase (in alpha_nm) and a FIXED in-frame complex
%   amplitude: there is no Jakes envelope, no fading process and no noise.
%
%   THE RQ 38.901 FORM r(t) = sum H_nm(t) x(t - tau_nm) EVALUATES THE GAIN
%   AT THE RECEIVE TIME; it differs from the rule above by the constant
%   per-ray phase exp(+j 2 pi nu_nm l_n / fs) and is registered as such.
%   It moves no energy, so every figure of this round is identical under
%   either rule.
%
% INPUTS
%   tx    the transmitted stream (column vector, with the cyclic prefix)
%   alpha (n_clusters x n_rays) the per-ray complex gain
%   l_n   (n_clusters) the integer delay of every cluster, in samples
%   nu    (n_clusters x n_rays) the per-ray Doppler in Hz
Ntot=numel(tx);
assert(size(alpha,1)==numel(l_n),'RQ:CH:SHAPE','alpha and l_n disagree');
assert(size(alpha,2)==size(nu,2),'RQ:CH:SHAPE2','alpha and nu disagree');
n=(0:Ntot-1).';
r=zeros(Ntot,1);
per_ray_energy=zeros(size(alpha));
for ic=1:numel(l_n)
    l=l_n(ic);
    g=zeros(Ntot,1);
    for m=1:size(alpha,2)
        a=alpha(ic,m);
        if a==0, continue; end
        src=n-l;                        % the SOURCE index of the delayed sample
        ok=src>=0;
        g(ok)=g(ok)+a*exp(1i*2*pi*nu(ic,m)*src(ok)/C.fs_hz);
    end
    xd=zeros(Ntot,1);
    xd(l+1:end)=tx(1:Ntot-l);           % the delayed transmitted stream
    r=r+g.*xd;
end
for ic=1:numel(l_n)
    for m=1:size(alpha,2)
        per_ray_energy(ic,m)=abs(alpha(ic,m))^2;
    end
end
info=struct('n_samples',Ntot,'per_ray_energy',per_ray_energy, ...
    'ray_power_sum',sum(per_ray_energy(:)), ...
    'time_reference',C.time_reference,'doppler_sign',C.doppler_sign, ...
    'delay_rotation_order',C.delay_rotation_order, ...
    'model','r[n] = sum alpha_nm exp(j 2 pi nu_nm (n-l_n)/fs) tx[n-l_n]');
end
