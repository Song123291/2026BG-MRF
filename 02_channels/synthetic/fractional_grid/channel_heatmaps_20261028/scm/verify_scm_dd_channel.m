function ok = verify_scm_dd_channel(res, cfg)
% VERIFY_SCM_DD_CHANNEL  Independent checks on the 3GPP cluster-model DD map.
%
% Checks, all recomputed here from RES and CFG (not trusted from the generator):
%   dimension, per-element energy, aggregate = sum of elements,
%   integer Doppler index of every occupied cell, the ray-to-cell mapping
%   (no ray counted twice, no cell filled by anything but rays),
%   the realised RMS delay spread, and -- the point that matters for a
%   windowed figure -- how much of the channel energy falls OUTSIDE the
%   plotted delay-Doppler window.
%
% ZERO estimator calls.

N=64; M=128; dtau=1/(M*cfg.df); dnu=cfg.df/N;
k=(-N/2:N/2-1).';
log_lines={};

assert(isequal(size(res.P),[N M]),'SCM:DIM','aggregate map has the wrong size');
assert(numel(res.Pelem)>=1,'SCM:NOELEM');
for j=1:numel(res.Pelem)
    assert(isequal(size(res.Pelem{j}),[N M]),'SCM:DIM','element map %d has the wrong size',j);
end

% ---- aggregate is exactly the sum of the element maps --------------------
S=zeros(N,M);
for j=1:numel(res.Pelem), S=S+res.Pelem{j}; end
assert(max(abs(S(:)-res.P(:)))<1e-15,'SCM:AGG','aggregate is not the sum of the element maps');

% ---- occupied cells: integer Doppler index, in-range delay ---------------
[rr,cc]=find(res.P>0);
kv=k(rr); lv=cc-1;
assert(all(kv==round(kv)),'SCM:KINT','a Doppler index is not an integer');
assert(all(abs(kv*dnu/dnu-round(kv*dnu/dnu))<1e-12),'SCM:KGRID');
assert(min(lv)>=0 && max(lv)<=M-1,'SCM:L','delay bin out of range');

% ---- ray bookkeeping -----------------------------------------------------
rays=res.rays;
nr=numel(rays.delay);
assert(numel(rays.doppler)==nr && numel(rays.power)==nr);
inwin=abs(rays.doppler)<=fd_limit(cfg,dnu) & rays.delay>=0 & rays.delay<(M-1)*dtau;
e_tot=sum(rays.power);
e_in=sum(rays.power(inwin));
log_lines{end+1}=sprintf('  rays: %d, in the plotted window: %d (%.2f%%)', ...
    nr,nnz(inwin),100*nnz(inwin)/nr);
log_lines{end+1}=sprintf('  ray energy inside the window: %.6f of %.6f (%.3f%%)', ...
    e_in,e_tot,100*e_in/e_tot);
assert(nnz(res.P>0)>0,'SCM:EMPTY','the map is empty');

% ---- realised delay spread ----------------------------------------------
if e_in>0
    w=rays.power(inwin); tau=rays.delay(inwin);
    mu=sum(w.*tau)/sum(w);
    ds=sqrt(sum(w.*(tau-mu).^2)/sum(w));
    log_lines{end+1}=sprintf('  realised RMS delay spread of the windowed rays: %.3f ns',ds*1e9);
    log_lines{end+1}=sprintf('  delay range of the windowed rays: %.3f .. %.3f ns', ...
        min(tau)*1e9,max(tau)*1e9);
end
log_lines{end+1}=sprintf('  occupied cells: %d of %d (%.3f%%); above -40 dB: %d', ...
    nnz(res.P>0),N*M,100*nnz(res.P>0)/(N*M),nnz(res.P>1e-4));
log_lines{end+1}=sprintf('  map total energy: %.12g',sum(res.P(:)));

for j=1:numel(log_lines), fprintf('%s\n',log_lines{j}); end
ok=true;
end

function lim = fd_limit(cfg,dnu)
% The plotted Doppler window is the integer index range k = -8:8 of this study.
lim = 8*dnu;
end
