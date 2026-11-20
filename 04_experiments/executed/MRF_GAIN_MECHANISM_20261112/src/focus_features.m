function f=focus_features(D)
e=abs(D).^2; [v,idx]=sort(e(:),'descend');
k=find(cumsum(v)>=.99*sum(v),1);
S=false(size(D)); S(idx(1:k))=true;
f.K99=k; f.rho=k/numel(D); f.sd2=sum(v(1:k))/k;
f.cond_k=nnz(S(1:end-1,:)&S(2:end,:))/max(nnz(S(1:end-1,:)),1);
f.cond_l=nnz(S(:,1:end-1)&S(:,2:end))/max(nnz(S(:,1:end-1)),1);
f.excess_k=f.cond_k-f.rho; f.excess_l=f.cond_l-f.rho;
end
