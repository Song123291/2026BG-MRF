function focus_run(mode)
% Reproducible, exploratory MRF MECHANISM experiment (not Fig4/5 alignment).
if nargin<1, mode='full'; end
here=fileparts(mfilename('fullpath')); root=fileparts(here);
addpath(fullfile(here,'src'));
res=fullfile(here,['results_' mode]); if ~exist(res,'dir'), mkdir(res); end
diary(fullfile(res,'run.log')); cleaner=onCleanup(@()diary('off'));
validate_focus();
ntrain=16; nval=16;
if strcmp(mode,'smoke'), ntrain=2; nval=2; end
scenes={'SYNTH_CLUSTER','SYNTH_SHUFFLED','ETU9_SPECULAR_GRID', ...
    'ETU9_SPECULAR_FRAC','ETU9_CLASSICAL_TF','PROJECT_PATCH','PROJECT_SHUFFLED'};
snrs=[-10,0,10]; methods={'AWGN','TURBO'};
samples={}; features={}; configs={}; nslot=0; t0=tic;
for ss=1:numel(scenes)
    s=scenes{ss}; trho=[]; tv=[];
    for ic=1:ntrain
        cs=10000+ic;
        if startsWith(s,'PROJECT'), cs=110+ic; end
        D=focus_channel(s,cs,root); f=focus_features(D);
        trho(end+1)=f.rho; tv(end+1)=f.sd2;
    end
    rho=mean(trho); sd=mean(tv); sz=size(D);
    arms=make_arms(sz,rho,sd);
    for a=1:numel(arms)
        aa=arms(a);
        configs(end+1,:)={s,aa.name,aa.alpha,aa.beta,aa.sd2,rho,mean(aa.pin(:))};
    end
    fprintf('\nSCENE %s train_rho=%.5g train_sd2=%.5g alpha_cal=%.5g\n', ...
        s,rho,sd,arms(5).alpha);
    for ic=1:nval
        cs=20000+ic;
        if startsWith(s,'PROJECT'), cs=150+ic; end
        [D,captured]=focus_channel(s,cs,root); f=focus_features(D);
        features(end+1,:)={s,ic,cs,f.K99,f.rho,f.cond_k,f.cond_l,f.excess_k,f.excess_l,captured};
        [N,M]=size(D); Q=numel(D);
        F=@(x)fft(ifft(x,[],1),[],2)*sqrt(N/M);
        rng(cs+900000,'twister'); X=double(rand(N,M)<.5);
        H=F(D); sig=H.*X;
        rng(cs+800000,'twister'); Z=(randn(N,M)+1i*randn(N,M))/sqrt(2);
        for is=1:numel(snrs)
            snr=snrs(is);
            for mm=1:numel(methods)
                meth=methods{mm};
                if mm==1
                    tau=sum(abs(D(:)).^2)/Q*10^(-snr/10); Y=D+sqrt(tau)*Z;
                else
                    tau=sum(abs(sig(:)).^2)/nnz(X)*10^(-snr/10); Y=sig+sqrt(tau)*Z;
                end
                for ia=1:numel(arms)
                    rejected=0; nonconv=0; failed=false; msg=''; wtime=tic;
                    try
                        if mm==1
                            [Dh,~,~,bi]=focus_denoise(Y,tau,arms(ia)); nonconv=~bi.bp_converged;
                        else
                            o=focus_turbo(Y,X,tau,arms(ia)); Dh=o.hat;
                            rejected=o.rejected; nonconv=o.nonconv; failed=o.failed;
                        end
                        nmse=sum(abs(Dh(:)-D(:)).^2)/sum(abs(D(:)).^2);
                        if ~isfinite(nmse), failed=true; end
                    catch ex
                        nmse=NaN; failed=true; msg=ex.message;
                    end
                    nslot=nslot+1;
                    samples(end+1,:)={s,ic,cs,meth,snr,arms(ia).name,tau,nmse, ...
                        10*log10(nmse),rejected,nonconv,failed,toc(wtime),msg};
                end
            end
        end
        save(fullfile(res,'checkpoint.mat'),'samples','features','configs');
        fprintf('  %d/%d slots=%d elapsed=%.1fs\n',ic,nval,nslot,toc(t0));
        drawnow;
    end
end
T=cell2table(samples,'VariableNames',{'scene','ci','seed','experiment','snr_db','arm','tau', ...
    'nmse','nmse_db','rejected','bp_not_converged','failed','seconds','message'});
G=cell2table(features,'VariableNames',{'scene','ci','seed','K99','rho99','p11_k','p11_l', ...
    'excess_k','excess_l','captured_full_energy'});
C=cell2table(configs,'VariableNames',{'scene','arm','alpha','beta','sd2','train_rho','prior_mean'});
writetable(T,fullfile(res,'samples.csv')); writetable(G,fullfile(res,'channel_features.csv'));
writetable(C,fullfile(res,'configs.csv'));
summarize(T,G,res);
fprintf('\nDONE slots=%d failures=%d wall=%.1fs\n',height(T),sum(T.failed),toc(t0));
save(fullfile(res,'all.mat'),'T','G','C','scenes','snrs','ntrain','nval');
end

function a=make_arms(sz,rho,sd)
base=struct('name','','kind','BG','alpha',.4,'beta',.4,'sd2',1,'pin',[], ...
    'perm',[],'bp_steps',30);
a=repmat(base,1,6);
opts=struct('init','uniform','sweeps',100,'damp',0,'tol',1e-12,'rule','derived');
neutral=.5*ones(sz); p=focus_bp2d(neutral,.4,.4,opts);
a(1).name='PAPER_MRF'; a(1).kind='MRF'; a(1).pin=p;
a(2).name='BG_SAME_UNARY'; a(2).pin=ones(sz)/(1+exp(.8));
a(3).name='BG_MARGINAL_MATCH'; a(3).pin=p;
a(4).name='BG_TRAIN_CAL'; a(4).pin=rho*ones(sz); a(4).sd2=sd;
lo=0; hi=5;
for i=1:32
    mid=(lo+hi)/2; pm=focus_bp2d(neutral,mid,.4,opts);
    if mean(pm(:))>rho, lo=mid; else, hi=mid; end
end
al=(lo+hi)/2;
for k=5:6
    a(k).alpha=al; a(k).sd2=sd; a(k).pin=focus_bp2d(neutral,al,.4,opts);
    a(k).kind='MRF';
end
a(5).name='MRF_TRAIN_CAL'; a(6).name='MRF_WRONG_EDGES';
rng(731004,'twister'); a(6).perm=randperm(prod(sz));
end

function validate_focus()
rng(1109,'twister'); D=randn(7,9)+1i*randn(7,9); N=7; M=9;
F=@(x)fft(ifft(x,[],1),[],2)*sqrt(N/M);
FH=@(x)ifft(fft(x,[],1),[],2)*sqrt(M/N);
assert(norm(FH(F(D))-D,'fro')/norm(D,'fro')<1e-12);
assert(abs(norm(F(D),'fro')/norm(D,'fro')-1)<1e-12);
a=struct('kind','MRF','alpha',.4,'beta',0,'sd2',.08,'pin',[], ...
    'perm',[],'bp_steps',30);
[m1,v1]=focus_denoise(D,.1,a); a.kind='BG'; a.pin=ones(size(D))/(1+exp(.8));
[m2,v2]=focus_denoise(D,.1,a);
assert(max(abs(m1(:)-m2(:)))<1e-12 && max(abs(v1(:)-v2(:)))<1e-12);
% Exact 1x3 tree: cavity prior excludes own evidence, exact posterior includes once.
po=[.15 .61 .89]; alpha=.4; beta=.4;
opt=struct('init','uniform','sweeps',60,'damp',0,'tol',1e-12,'rule','derived');
pin=focus_bp2d(po,alpha,beta,opt);
states=2*(dec2bin(0:7,3)-'0')-1;
for k=1:3
    logw=-alpha*sum(states,2)+beta*(states(:,1).*states(:,2)+states(:,2).*states(:,3));
    for j=setdiff(1:3,k)
        logw=logw+log(po(j))*(states(:,j)==1)+log(1-po(j))*(states(:,j)==-1);
    end
    w=exp(logw-max(logw)); exact=sum(w(states(:,k)==1))/sum(w);
    assert(abs(pin(k)-exact)<1e-12);
end
% Equal coefficient multisets in the synthetic pair.
root=fileparts(fileparts(mfilename('fullpath')));
A=focus_channel('SYNTH_CLUSTER',101,root); B=focus_channel('SYNTH_SHUFFLED',101,root);
assert(max(abs(sort(abs(A(:)))-sort(abs(B(:)))))<1e-14);
fprintf('CHECK PASS: unitary transform, beta0=BG, tree cavity enumeration, paired multiset.\n');
end

function summarize(T,G,res)
scenes=unique(T.scene,'stable'); methods=unique(T.experiment,'stable');
snrs=unique(T.snr_db); contrasts={ ...
    'BG_SAME_UNARY','PAPER_MRF','paper_vs_unary'; ...
    'BG_MARGINAL_MATCH','PAPER_MRF','paper_adjacency'; ...
    'BG_TRAIN_CAL','MRF_TRAIN_CAL','calibrated_adjacency'; ...
    'MRF_WRONG_EDGES','MRF_TRAIN_CAL','correct_neighbors'; ...
    'PAPER_MRF','MRF_TRAIN_CAL','calibration_total'};
out={};
for s=1:numel(scenes)
 for m=1:numel(methods)
  for j=1:numel(snrs)
   sub=T(strcmp(T.scene,scenes{s})&strcmp(T.experiment,methods{m})&T.snr_db==snrs(j),:);
   for c=1:size(contrasts,1)
    x=sub(strcmp(sub.arm,contrasts{c,1}),:); y=sub(strcmp(sub.arm,contrasts{c,2}),:);
    assert(isequal(x.ci,y.ci));
    valid=~x.failed&~y.failed&isfinite(x.nmse)&isfinite(y.nmse);
    % Never summarize a subset after failure; a failed condition stays failed.
    if all(valid)
      gain=10*log10(mean(x.nmse)/mean(y.nmse));
      rng(300812,'twister'); ii=randi(height(x),height(x),2000);
      b=10*log10(mean(x.nmse(ii),1)./mean(y.nmse(ii),1)); b=sort(b);
      low=b(50); high=b(1950);
    else
      gain=NaN; low=NaN; high=NaN;
    end
    out(end+1,:)={scenes{s},methods{m},snrs(j),contrasts{c,3},gain,low,high, ...
      height(x),sum(~valid),mean(x.nmse),mean(y.nmse)};
   end
  end
 end
end
S=cell2table(out,'VariableNames',{'scene','experiment','snr_db','contrast','gain_db', ...
    'ci_low_db','ci_high_db','channels','failed_pairs','mean_control','mean_treatment'});
writetable(S,fullfile(res,'paired_gains.csv'));
disp(S(strcmp(S.experiment,'TURBO') & S.snr_db==0,:));
rows={};
for s=1:numel(scenes)
 q=G(strcmp(G.scene,scenes{s}),:);
 rows(end+1,:)={scenes{s},mean(q.K99),mean(q.rho99),mean(q.excess_k),mean(q.excess_l),min(q.captured_full_energy)};
end
F=cell2table(rows,'VariableNames',{'scene','K99','rho99','excess_k','excess_l','min_capture'});
writetable(F,fullfile(res,'feature_summary.csv')); disp(F);
end
