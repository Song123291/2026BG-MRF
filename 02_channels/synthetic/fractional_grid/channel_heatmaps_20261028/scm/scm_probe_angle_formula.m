function tab = scm_probe_angle_formula(ndraw, fc_mhz)
% SCM_PROBE_ANGLE_FORMULA  Find the reading of (7.5-9) that makes the model
% self-consistent.
%
% Requirement of the model: the composite PAS of all clusters is a wrapped
% Gaussian with standard deviation ASA.  The ray angles carry the intra-cluster
% spread cASA, so the CLUSTER MEANS must have rms
%       sigma_m = sqrt(ASA^2 - cASA^2)
% for the composite to have rms ASA.  This function computes, for each
% candidate reading, the ratio
%       rms(cluster means of the candidate) / sqrt(ASA^2 - cASA^2)
% over many draws.  The correct reading gives 1.0.
%
% It also reports the implied scale of the "-ln(q)" form, i.e.
%       s = rms(candidate) / rms(-ln(q)),
% so the structure of the true formula can be read off.
%
% ZERO estimator calls.

if nargin<1, ndraw=400; end
if nargin<2, fc_mhz=3900; end

r_delay=2.1; cASA=22; cnlos=1.273; C=sqrt(cnlos);
asa_mean=@(f) -0.08*log10(1+f)+1.81;
asa_std =@(f)  0.05*log10(1+f)+0.30;
N=19; Mr=20;

names={'A1 2*sqrt(ASA/(1.4C))-ln(q)'; ...
       'A2 2*sqrt(ASA/(1.4C))*(-ln q)'; ...
       'A3 2*sqrt(ASA*1.4C)*(-ln q)'; ...
       'A4 2*sqrt(ASA/1.4)*C*(-ln q)'; ...
       'A5 sqrt(ASA/1.4)*2*C*(-ln q)'; ...
       'A6 erfcinv quantile, sigma_m'; ...
       'A7 2*sqrt(ASA/(1.4C))*sqrt(-ln q)'; ...
       'A8 sqrt(2*ASA/1.4)*(-ln q)'};
acc=zeros(numel(names),3);   % ratio, implied scale / sqrt(ASA), implied scale/ASA

for s=1:ndraw
    rs=RandStream('mt19937ar','Seed',621000001+s);
    ASA=10^(asa_mean(fc_mhz)+asa_std(fc_mhz)*randn(rs));
    DS=10^(-0.24*log10(1+fc_mhz)-6.83+(0.16*log10(1+fc_mhz)+0.28)*randn(rs));
    X=rand(rs,N,1);
    tau=-r_delay*DS*log(X); tau=sort(tau-min(tau));
    Zc=3*randn(rs,N,1);
    Pn=exp(-tau/(r_delay*DS))*((r_delay-1)/r_delay).*10.^(Zc/10);
    Pn=Pn/sum(Pn);
    keep=10*log10(Pn/max(Pn))>=-25; Pn=Pn(keep);
    q=Pn/max(Pn); L=-log(q);
    need=sqrt(max(ASA^2-cASA^2,1e-6));
    cand={ ...
      2*sqrt(ASA/(1.4*C))-L, ...
      2*sqrt(ASA/(1.4*C))*L, ...
      2*sqrt(ASA*1.4*C)*L, ...
      2*sqrt(ASA/1.4)*C*L, ...
      sqrt(ASA/1.4)*2*C*L, ...
      need*erfcinv(2*q), ...
      2*sqrt(ASA/(1.4*C))*sqrt(L), ...
      sqrt(2*ASA/1.4)*L };
    for j=1:numel(cand)
        a=cand{j}; a=a(:);
        m=sum(Pn.*a)/sum(Pn);
        rmsa=sqrt(sum(Pn.*(a-m).^2)/sum(Pn));
        acc(j,1)=acc(j,1)+rmsa/need;
        rmsL=sqrt(sum(Pn.*(L-mean(L)).^2)/sum(Pn));
        acc(j,2)=acc(j,2)+rmsa/rmsL/sqrt(ASA);
        acc(j,3)=acc(j,3)+rmsa/rmsL/ASA;
    end
end
acc=acc/ndraw;
tab=table(string(names(:)),acc(:,1),acc(:,2),acc(:,3), ...
    'VariableNames',{'Candidate','Ratio_to_required','Scale_over_sqrtASA','Scale_over_ASA'});
disp(tab);
end
