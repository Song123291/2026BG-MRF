function conclude_eva_diagnosis()
root=fileparts(mfilename('fullpath')); cd(root); addpath(root);
addpath(fullfile(root,'attached_patch','eva_pq_matlab_patch','eva_pq_new'));
maxNumCompThreads(1); outdir=fullfile(root,'diagnosis');
D=load(fullfile(root,'checkpoint.mat')); J=load(fullfile(outdir,'diagnosis.mat'));
C=D.C; G=eva_pq_geom(C);
% No evidence: reveal the actual marginal activity induced by fixed fields.
prior_rows=cell(3,2); modes={'BG','IsoMRF','AniMRF'};
for im=1:3
 out=eva_pq_estimate(zeros(G.P,1),1e12,G,C,modes{im});
 prior_rows(im,:)={modes{im},mean(out.rho)};
end
prior=cell2table(prior_rows,'VariableNames',{'algorithm','no_evidence_mean_activity'});
writetable(prior,fullfile(outdir,'prior_marginals.csv')); disp(prior);
% Gaussian limiting prior checks the linear fixed point against exact LMMSE.
CC=C; CC.T=300; CC.prior_active=1-1e-12;
y=D.Y(:,1,4); sigma2=10^(-C.snrs_dB(4)/10);
exact=CC.v_act*G.A'*((CC.v_act*(G.A*G.A')+sigma2*eye(G.P))\y);
gauss_rows=cell(2,3);
for im=1:2
 damp=[0 .25]; CC.posterior_damping=damp(im);
 out=eva_pq_estimate(y,sigma2,G,CC,'BG');
 gauss_rows(im,:)={damp(im),norm(out.h_hat-exact)/norm(exact),out.rel(end)};
end
gaussian=cell2table(gauss_rows,'VariableNames',{'damping','relative_LMMSE_error','final_rel'});
writetable(gaussian,fullfile(outdir,'gaussian_limit.csv')); disp(gaussian);
f=figure('Visible','off','Color','w','Position',[50 50 1200 550]);
tiledlayout(f,1,2,'Padding','loose','TileSpacing','loose');
nexttile; hold on; grid on; box on;
colors=[.3 .3 .3;.82 .12 .12];
for model={'physical','matched'}
 for mode={'BG','AniMRF'}
  sel=strcmp(J.S.model,model{1}) & strcmp(J.S.algorithm,mode{1}) & J.S.T==30 & J.S.damping==.25;
  T=sortrows(J.S(sel,:),'snr_dB');
  if strcmp(model{1},'physical'), ls='-o'; else, ls='--s'; end
  color=colors(1+strcmp(mode{1},'AniMRF'),:);
  plot(T.snr_dB,T.mean_NMSE_dB,ls,'Color',color,'LineWidth',1.7,'DisplayName',[model{1} ' / ' mode{1}]);
 end
end
xlabel('Pilot reference SNR (dB)'); ylabel('Mean linear NMSE converted to dB');
title({'Same 10 channels and identical noise','Physical waveform vs exact y = Ah + w; T = 30'});
legend('Location','southwest','Interpreter','none');
nexttile; hold on; grid on; box on;
for model={'physical','matched'}
 key=[model{1} '_AniMRF_d25'];
 semilogy(1:300,J.H.(key).rel,'LineWidth',1.2,'DisplayName',[model{1} ' / AniMRF']);
end
set(gca,'YScale','log'); yline(1e-3,'k:','1e-3 reference','HandleVisibility','off');
xlabel('Outer iteration'); ylabel('Undamped proposal relative update');
title({'Convergence check: predetermined channel 1, SNR = 30 dB','Uploaded estimator and original damping = 0.25'});
legend('Location','southeast','Interpreter','none');
exportgraphics(f,fullfile(outdir,'EVA_DIAGNOSIS.png'),'Resolution',160);
savefig(f,fullfile(outdir,'EVA_DIAGNOSIS.fig')); close(f);
fprintf('DIAGNOSIS_FIGURE_COMPLETE\n');
end
