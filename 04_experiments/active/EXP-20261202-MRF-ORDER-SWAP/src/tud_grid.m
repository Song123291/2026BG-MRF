function G=tud_grid(C)
% Coordinates use the user-specified delay-fast q directly; no hidden reshape.
[ll,kk]=ndgrid(0:C.Lg-1,-10:10);
G.k=kk(:); G.l=ll(:);
G.hidx=sub2ind([C.N C.M],mod(G.k,C.N)+1,G.l+1);
ed=zeros(C.n_doppler,2); el=zeros(C.n_delay,2); nd=0; nl=0;
for k=1:C.K
    for l=1:C.Lg
        q=(k-1)*C.Lg+l;
        if k<C.K, nd=nd+1; ed(nd,:)=[q,q+C.Lg]; end
        if l<C.Lg, nl=nl+1; el(nl,:)=[q,q+1]; end
    end
end
G.doppler_edges=ed; G.delay_edges=el;
G.n_doppler=nd; G.n_delay=nl;
assert(nd==800 && nl==819 && numel(unique(G.hidx))==840,'TPE:GRID','Bad graph');
assert(isequal((G.k+10)*40+G.l+1,(1:840)'),'TPE:ORDER','Bad delay-fast order');
end
