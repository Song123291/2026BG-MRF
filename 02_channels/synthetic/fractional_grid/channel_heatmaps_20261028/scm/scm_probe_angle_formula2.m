function tab = scm_probe_angle_formula2(ndraw, fc_mhz)
% SCM_PROBE_ANGLE_FORMULA2  Robust comparison of the candidate readings of
% (7.5-9) / (7.5-14).
%
% Statistic: for every draw, the power-weighted rms spread of the REALISED
% ray angles (cluster means + the Table 7.5-3 intra-cluster offsets + the
% random sign of (7.5-11)) divided by the drawn ASA.  The median over draws
% is reported (the mean is useless: the drawn ASA is log-normal with a very
% wide spread and a few draws have ASA below the intra-cluster spread).
%
% A reading that reproduces the model must give a median ratio near 1.
%
% ZERO estimator calls.

if nargin<1, ndraw=500; end
if nargin<2, fc_mhz=3900; end

r_delay=2.1; cASA=22; cZSA=7; N=19; Mr=20;
cnlos_az=1.273; cnlos_zen=1.184;
Cphi=sqrt(cnlos_az); Ctheta=sqrt(cnlos_zen);
asa_mean=@(f) -0.08*log10(1+f)+1.81;
asa_std =@(f)  0.05*log10(1+f)+0.30;
zsa_mean=@(f) -0.04*log10(1+f)+0.92;
zsa_std =@(f)  0.20;

% Table 7.5-3 offsets, rms 1 (values verified in the repository's extraction)
am=[0.0447 0.0447 0.1413 0.1413 0.2492 0.2492 0.3715 0.3715 0.5129 0.5129 ...
    0.6797 0.6797 0.8844 0.8844 1.1481 1.1481 1.5195 1.5195 2.1551 2.1551];
sg=[1 -1 1 -1 1 -1 1 -1 1 -1 1 -1 1 -1 1 -1 1 -1 1 -1];

names={ ...
 'A1 [2*sqrt(ASA/1.4) - ln(P*maxP)]/Cphi'; ...
 'A2 [2*sqrt(ASA/1.4) + ln(P/maxP)]/Cphi'; ...
 'A3 [2*sqrt(ASA/1.4)]/Cphi (no log)'; ...
 'A4 [2*sqrt(ASA/(1.4*Cphi)) - ln(P*maxP)]'; ...
 'A5 [2*sqrt(ASA*1.4*Cphi) - ln(P*maxP)]'; ...
 'A6 erfcinv quantile, sigma_m=sqrt(ASA^2-cASA^2)'; ...
 'A7 [2*sqrt(ASA/1.4)*(-ln(P/maxP))]/Cphi'; ...
 'A8 [2*sqrt(ASA/(1.4*Cphi))*(-ln(P/maxP))]'};
acc=zeros(ndraw,numel(names));

for s=1:ndraw
    rs=RandStream('mt19937ar','Seed',900000+s);
    ASA=10^(asa_mean(fc_mhz)+asa_std(fc_mhz)*randn(rs));
    ZSA=10^(zsa_mean(fc_mhz)+zsa_std(fc_mhz)*randn(rs));
    DS=10^(-0.24*log10(1+fc_mhz)-6.83+(0.16*log10(1+fc_mhz)+0.28)*randn(rs));
    X=rand(rs,N,1);
    tau=-r_delay*DS*log(X); tau=sort(tau-min(tau));
    Pn=exp(-tau/(r_delay*DS))*((r_delay-1)/r_delay).*10.^(3*randn(rs,N,1));
    Pn=Pn/sum(Pn);
    keep=10*log10(Pn/max(Pn))>=-25; Pn=Pn(keep); tau=tau(keep);
    ncl=numel(Pn); q=Pn/max(Pn); L=-log(q);
    sgn=2*(rand(rs,ncl,1)>=0.5)-1;
    jitter=(ASA/7)*randn(rs,ncl,1);
    need=sqrt(max(ASA^2-cASA^2,1));
    cand={ ...
      (2*sqrt(ASA/1.4)-log(Pn.*max(Pn)))/Cphi, ...
      (2*sqrt(ASA/1.4)+log(q))/Cphi, ...
      (2*sqrt(ASA/1.4))/Cphi*ones(ncl,1), ...
      2*sqrt(ASA/(1.4*Cphi))-log(Pn.*max(Pn)), ...
      2*sqrt(ASA*1.4*Cphi)-log(Pn.*max(Pn)), ...
      need*erfcinv(2*q), ...
      (2*sqrt(ASA/1.4)*L)/Cphi, ...
      2*sqrt(ASA/(1.4*Cphi))*L };
    for j=1:numel(cand)
        mu=sgn.*cand{j}+jitter;
        need2=sqrt(max(ASA^2-cASA^2,1));
        ww=repmat(Pn/Mr,ncl,1);
        allray=[]; allw=[];
        for n=1:ncl
            allray=[allray; mu(n)+cASA*sg(:)]; %#ok<AGROW>
            allw=[allw; ww(n)*ones(Mr,1)]; %#ok<AGROW>
        end
        m=sum(allw.*allray)/sum(allw);
        rmsa=sqrt(sum(allw.*(allray-m).^2)/sum(allw));
        acc(s,j)=rmsa/ASA;
    end
end
r=median(acc,1).';
q1=quantile(acc,0.25,1).'; q3=quantile(acc,0.75,1).';
tab=table(string(names(:)),r,q1,q3, ...
    'VariableNames',{'Candidate','Median_realised_over_ASA','Q1','Q3'});
disp(tab);
end
