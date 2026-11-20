function eva_pq_plot_results(csvFile)
% Exploratory mean NMSE curves; 3 seeds are NOT publication-grade statistics.
if nargin<1
    csvFile=fullfile(fileparts(mfilename('fullpath')),'eva_pq_results.csv');
end
T=readtable(csvFile);
alg={'BG','IsoMRF','AniMRF'};
snrs=unique(T.obs_snr_dB);
figure('Name','EVA P<Q exploratory NMSE'); hold on;
for ia=1:numel(alg)
    y=nan(numel(snrs),1);
    for is=1:numel(snrs)
        idx=strcmp(T.algorithm,alg{ia}) & (T.obs_snr_dB==snrs(is));
        vals=T.NMSE(idx);
        if ~isempty(vals)
            y(is)=10*log10(mean(vals)); % average LINEAR NMSE first
        end
    end
    plot(snrs,y,'-o','LineWidth',1.3,'DisplayName',alg{ia});
end
xlabel('Nominal pilot symbol SNR (dB)');
ylabel('10 log10(mean linear NMSE) (dB)');
grid on; legend('Location','best');
title('Exploratory only: check model residual before interpreting high-SNR NMSE');
end
