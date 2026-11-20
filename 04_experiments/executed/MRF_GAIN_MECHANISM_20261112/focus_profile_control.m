function focus_profile_control()
% SECONDARY exploratory control: learn static activity PROFILE from training.
% Same scalar rate/active variance; no neighbor messages. Never use val truth.
here=fileparts(mfilename('fullpath')); root=fileparts(here); addpath(fullfile(here,'src'));
res=fullfile(here,'profile_control'); if ~exist(res,'dir'), mkdir(res); end
scenes={'SYNTH_CLUSTER','SYNTH_SHUFFLED','ETU9_SPECULAR_GRID', ...
    'ETU9_SPECULAR_FRAC','ETU9_CLASSICAL_TF','PROJECT_PATCH','PROJECT_SHUFFLED'};
snrs=[-10,0,10]; samples={}; configs={};
for ss=1:numel(scenes)
    s=scenes{ss}; masks=[]; rho=[]; sd=[];
    for ic=1:16
        cs=10000+ic; if startsWith(s,'PROJECT'), cs=110+ic; end
        D=focus_channel(s,cs,root); f=focus_features(D);
        [~,idx]=sort(abs(D(:)).^2,'descend'); mask=zeros(size(D)); mask(idx(1:f.K99))=1;
        masks(:,:,ic)=mask; rho(ic)=f.rho; sd(ic)=f.sd2;
    end
    % Two pseudocount channels, centered on the SAME scalar training rate.
    prior=(sum(masks,3)+2*mean(rho))/18;
    assert(abs(mean(prior(:))-mean(rho))<1e-12);
    a=struct('name','BG_TRAIN_PROFILE','kind','BG','alpha',NaN,'beta',0, ...
        'sd2',mean(sd),'pin',prior,'perm',[],'bp_steps',0);
    configs{ss}=a;
    for ic=1:16
        cs=20000+ic; if startsWith(s,'PROJECT'), cs=150+ic; end
        D=focus_channel(s,cs,root); [N,M]=size(D); Q=numel(D);
        F=@(x)fft(ifft(x,[],1),[],2)*sqrt(N/M);
        rng(cs+900000,'twister'); X=double(rand(N,M)<.5); H=F(D); sig=H.*X;
        rng(cs+800000,'twister'); Z=(randn(N,M)+1i*randn(N,M))/sqrt(2);
        for snr=snrs
            for mm=1:2
                if mm==1
                    meth='AWGN'; tau=1/Q*10^(-snr/10); Y=D+sqrt(tau)*Z;
                    Dh=focus_denoise(Y,tau,a); failed=false; rejected=0;
                else
                    meth='TURBO'; tau=sum(abs(sig(:)).^2)/nnz(X)*10^(-snr/10);
                    Y=sig+sqrt(tau)*Z; o=focus_turbo(Y,X,tau,a); Dh=o.hat;
                    failed=o.failed; rejected=o.rejected;
                end
                nmse=sum(abs(Dh(:)-D(:)).^2)/sum(abs(D(:)).^2);
                samples(end+1,:)={s,ic,cs,meth,snr,a.name,tau,nmse,failed,rejected};
            end
        end
    end
    fprintf('Profile control %s completed.\n',s);
end
T=cell2table(samples,'VariableNames',{'scene','ci','seed','experiment','snr_db', ...
    'arm','tau','nmse','failed','rejected'});
writetable(T,fullfile(res,'samples.csv')); save(fullfile(res,'profile.mat'),'T','configs');
end
