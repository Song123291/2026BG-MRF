function [U,A,lambda]=tud_transform(Phi)
% Exact cache of the original full-SVD preprocessing; no basis substitution.
persistent PHIS US AS LS
if isempty(PHIS), PHIS={}; US={}; AS={}; LS={}; end
for j=1:numel(PHIS)
    if isequal(PHIS{j},Phi), U=US{j}; A=AS{j}; lambda=LS{j}; return; end
end
[U,S,~]=svd(Phi); A=U'*Phi; lambda=real(diag(S*S'));
if numel(PHIS)>=3, PHIS(1)=[]; US(1)=[]; AS(1)=[]; LS(1)=[]; end
PHIS{end+1}=Phi; US{end+1}=U; AS{end+1}=A; LS{end+1}=lambda;
end
