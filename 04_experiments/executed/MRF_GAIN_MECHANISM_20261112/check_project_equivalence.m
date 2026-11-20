function check_project_equivalence()
% Does the paper Ising-BG posterior equal the project's BP at fixed eta,beta?
here=fileparts(mfilename('fullpath')); root=fileparts(here); addpath(fullfile(here,'src'));
mig=char([39033 30446 36801 31227]);
addpath(fullfile(root,mig,'experiments','BGMRF_TDLC_UAMP_BP_EM_DIAG_20261029','src'));
rows={};
for sz={[7,9],[21,40]}
    z=sz{1}; N=z(1); M=z(2); Q=N*M;
    I=reshape(1:Q,N,M);
    E=[reshape(I(1:end-1,:),[],1),reshape(I(2:end,:),[],1); ...
       reshape(I(:,1:end-1),[],1),reshape(I(:,2:end),[],1)];
    rng(1412,'twister'); r=(randn(N,M)+1i*randn(N,M))*.25;
    tau=.1; sd2=.08;
    for alpha=[.1,.4]
     for beta=[0,.2,.4]
        a=struct('kind','MRF','alpha',alpha,'beta',beta,'sd2',sd2, ...
            'pin',[],'perm',[],'bp_steps',200);
        [mp,~,wp]=focus_denoise(r,tau,a);
        L=log(tau/(tau+sd2))+abs(r).^2*sd2/(tau*(tau+sd2));
        o=tud_bp(L(:),E,beta*ones(size(E,1),1),Q,-2*alpha*ones(Q,1),0,200,1e-10);
        mu=o.rho.*((sd2/(tau+sd2))*r(:));
        dw=max(abs(wp(:)-o.rho)); dm=max(abs(mp(:)-mu));
        assert(dw<1e-8 && dm<1e-8);
        rows(end+1,:)={N,M,alpha,beta,dw,dm,o.converged};
     end
    end
end
T=cell2table(rows,'VariableNames',{'N','M','alpha','beta','max_activity_diff', ...
    'max_mean_diff','project_BP_converged'}); disp(T);
res=fullfile(here,'equivalence'); if ~exist(res,'dir'), mkdir(res); end
writetable(T,fullfile(res,'paper_vs_project_fixed_parameters.csv'));
fprintf('All fixed-parameter posterior equivalence checks passed.\n');
end
