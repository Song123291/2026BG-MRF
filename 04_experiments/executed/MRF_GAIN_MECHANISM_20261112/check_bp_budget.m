function check_bp_budget()
% Secondary sensitivity, not a retuned estimator: first 4 eval cases per scene.
here=fileparts(mfilename('fullpath')); root=fileparts(here); addpath(fullfile(here,'src'));
C=readtable(fullfile(here,'results_full','configs.csv'),'TextType','string');
scenes={'SYNTH_CLUSTER','ETU9_CLASSICAL_TF','PROJECT_PATCH'}; rows={};
for s=1:numel(scenes)
    scene=scenes{s}; c=C(C.scene==scene&C.arm=="MRF_TRAIN_CAL",:);
    a=struct('kind','MRF','alpha',c.alpha,'beta',c.beta,'sd2',c.sd2,'pin',[], ...
        'perm',[],'bp_steps',30);
    for ic=1:4
        cs=20000+ic; if startsWith(scene,'PROJECT'), cs=150+ic; end
        D=focus_channel(scene,cs,root); [N,M]=size(D);
        F=@(x)fft(ifft(x,[],1),[],2)*sqrt(N/M);
        rng(cs+900000,'twister'); X=double(rand(N,M)<.5); H=F(D); sig=H.*X;
        tau=sum(abs(sig(:)).^2)/nnz(X);
        rng(cs+800000,'twister'); Z=(randn(N,M)+1i*randn(N,M))/sqrt(2);
        Y=sig+sqrt(tau)*Z;
        a.bp_steps=30; o1=focus_turbo(Y,X,tau,a);
        a.bp_steps=150; o2=focus_turbo(Y,X,tau,a);
        m1=sum(abs(o1.hat(:)-D(:)).^2); m2=sum(abs(o2.hat(:)-D(:)).^2);
        rows(end+1,:)={scene,cs,m1,m2,10*log10(m2/m1),o1.nonconv,o2.nonconv,o1.failed,o2.failed};
        fprintf('%s ci=%d: 150 vs30 BP NMSE change=%+.6f dB nonconv=%d -> %d\n', ...
            scene,cs,10*log10(m2/m1),o1.nonconv,o2.nonconv);
    end
end
T=cell2table(rows,'VariableNames',{'scene','seed','nmse_30','nmse_150', ...
    'change_db','nonconv_30','nonconv_150','failed_30','failed_150'});
writetable(T,fullfile(here,'equivalence','bp_budget_sensitivity.csv'));
assert(~any(T.failed_30|T.failed_150));
fprintf('Budget sensitivity max absolute dB change: %.8f\n',max(abs(T.change_db)));
end
