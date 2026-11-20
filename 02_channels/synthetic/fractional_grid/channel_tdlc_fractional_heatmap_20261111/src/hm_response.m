function R=hm_response(C)
% HM_RESPONSE -- the noise-free pilot-equivalent DD response of the
% physical TDL-C link.
%
% Chain (identical to the source round, no algorithm is run):
%   pilot-only DD frame -> OTFS modulation -> cyclic prefix
%   -> time-varying multipath filter of nrTDLChannel (fractional delays,
%   continuous per-path Doppler, time-correlated path gains)
%   -> de-CP -> OTFS demodulation -> the full 64 x 128 DD grid.
%
% The returned Y is the COMPLEX response.  The plotting functions work on
% a COPY of it; the truncation to the display floor never touches Y.
[ch,pf,meta]=hm_channel(C,C.ci);
F=hm_frame(C);
tx=F.tx;
[r,pg]=ch(tx);
assert(numel(r)==numel(tx),'HM:RESP_LEN','Channel changed the signal length');
assert(all(isfinite(r)),'HM:RESP_FINITE','Nonfinite received signal');
Y=hm_demodulate(r(C.cp_samples+1:end),C.N,C.M);
R=struct('Y',Y,'r',r,'pg',pg,'pf',pf,'meta',meta,'F',F, ...
    'ci',C.ci,'seed',meta.seed,'identity',C.identity);
R.P=abs(Y).^2;
end
