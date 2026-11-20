function R=rq_response(C,P,nu)
% RQ_RESPONSE -- the noise-free pilot-equivalent DD response of the ray
% model.
%
% Chain (no algorithm, no noise, no fading process):
%   pilot-only DD frame -> OTFS modulation -> cyclic prefix
%   -> explicit time-varying ray channel
%   -> de-CP -> OTFS demodulation -> the full 64 x 128 DD grid.
%
% nu is the per-ray frequency array to use: the CONTINUOUS nu_res for the
% main response, or the integerised version for the comparison.
F=rq_frame(C);
[r,info]=rq_ray_channel(C,F.tx,P.g_ray,P.l_n,nu);
assert(numel(r)==numel(F.tx),'RQ:RESP_LEN','the channel changed the signal length');
assert(all(isfinite(r)),'RQ:RESP_FINITE','a non-finite sample appeared');
Y=rq_demodulate(r(C.cp_samples+1:end),C.N,C.M);
R=struct('Y',Y,'r',r,'F',F,'info',info,'nu_used',nu);
R.P=abs(Y).^2;
end
