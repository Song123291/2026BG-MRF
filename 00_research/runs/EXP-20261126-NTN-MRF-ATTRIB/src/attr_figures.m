% identity_group: PRES

function attr_figures(C)
%ATTR_FIGURES -- THE FIGURES OF THE ATTRIBUTION ROUND.
%
% IDENTITY: EXP-20261126-NTN-MRF-ATTRIB
%
% FOUR FIGURES:
%   F1  THE DECOMPOSITION: THE HEADLINE AND ITS THREE TERMS, PER SNR.
%   F2  THE PAIRED GAINS OF THE SEVEN NAMED PAIRS, WITH THE 95 % INTERVALS
%       AND THE ZERO LINE.
%   F3  THE ADJACENCY STATISTIC OF THE TARGET: THE OBSERVED NUMBER OF
%       ADJACENT OCCUPIED PAIRS AND THE RANDOM-PLACEMENT EXPECTATION.
%   F4  THE PER-ARM NMSE AGAINST SNR.
%
% EVERY FIGURE's INPUT IS READ **FROM THE DELIVERED TABLES ON THE DISK**,
% SO A FIGURE CAN NEVER DISAGREE WITH ITS TABLE. THE SOURCE TABLES ARE
% COPIED INTO data/ FOR THE AUDIT.
maxNumCompThreads(6);
[gh,gD] = nt6_read_csv(fullfile(C.res_dir,'gains_by_snr.csv'));
[dh,dD] = nt6_read_csv(fullfile(C.res_dir,'decomposition.csv'));
[sh,sD] = nt6_read_csv(fullfile(C.res_dir,'case_structure.csv'));
[uh,uD] = nt6_read_csv(fullfile(C.res_dir,'summary_by_snr.csv'));
snrs = unique(str2double(dD(:,find(strcmp(dh,'the_snr_dB'),1))));
snrs = snrs(:)';
% THE SOURCE TABLES (THE AUDIT COPY). **THE NAME OF EACH FILE IS THE FIGURE's
% NAME PLUS `_source`** SO THAT THE FIGURE QA CAN MATCH THEM ONE TO ONE.
% **THE READ-BACK TABLES MUST BE UNWRAPPED** (SEE attr_unwrap.m).
nt6_write_table(fullfile(C.data_dir,'F1_decomposition_source.csv'), dh, attr_unwrap(dD));
nt6_write_table(fullfile(C.data_dir,'F2_gains_by_pair_source.csv'), gh, attr_unwrap(gD));
nt6_write_table(fullfile(C.data_dir,'F3_adjacency_source.csv'), sh, attr_unwrap(sD));
nt6_write_table(fullfile(C.data_dir,'F4_nmse_by_arm_source.csv'), uh, attr_unwrap(uD));

% ---- F1: the decomposition ---------------------------------------------
tot = str2double(dD(:,find(strcmp(dh,'the_total_gain_dB'),1)));
A   = str2double(dD(:,find(strcmp(dh,'the_A_coupling_dB'),1)));
B   = str2double(dD(:,find(strcmp(dh,'the_B_marginal_dB'),1)));
Cc  = str2double(dD(:,find(strcmp(dh,'the_C_engine_dB'),1)));
f = figure('Visible','off','Color','w','Position',[100 100 900 620]);
plot(snrs,tot,'-o','LineWidth',2,'Color',[0.85 0.33 0.10],'MarkerFaceColor',[0.85 0.33 0.10]); hold on;
plot(snrs,A,'-s','LineWidth',1.6,'Color',[0.00 0.35 0.75]);
plot(snrs,B,'-^','LineWidth',1.6,'Color',[0.00 0.60 0.30]);
plot(snrs,Cc,'-d','LineWidth',1.6,'Color',[0.60 0.20 0.75]);
plot(snrs,A+B+Cc,'--','LineWidth',1.2,'Color',[0.4 0.4 0.4]);
plot(snrs,zeros(size(snrs)),'-','LineWidth',0.8,'Color',[0.8 0.8 0.8]);
grid on; box on;
xlabel('SNR (dB)'); ylabel('paired gain (dB)');
title({'The decomposition of the headline gain', ...
       'total = coupling (A) + marginal learning (B) + engine (C)'});
legend({'total: BG+MRF vs BG','A: the coupling (MCL engine)','B: the marginal learning', ...
        'C: the engine (fixed marginal)','A+B+C (the identity)',''}, ...
        'Location','southwest','NumColumns',2);
set(gca,'FontName',C.font,'FontSize',11);
exportgraphics(f,fullfile(C.fig_dir,'F1_decomposition.png'),'Resolution',C.dpi);
exportgraphics(f,fullfile(C.fig_dir,'F1_decomposition.pdf'),'ContentType','vector');
savefig(f,fullfile(C.fig_dir,'F1_decomposition.fig'));
close(f);

% ---- F2: the named pairs ------------------------------------------------
pairs = {C.decomp_total{1},C.decomp_total{2},'the headline'; ...
         C.decomp_terms{1,2},C.decomp_terms{1,3},'A: the coupling'; ...
         C.decomp_terms{2,2},C.decomp_terms{2,3},'B: the marginal learning'; ...
         C.decomp_terms{3,2},C.decomp_terms{3,3},'C: the engine'; ...
         C.cross_checks{1,2},C.cross_checks{1,3},'cross-check: coupling (tud engine)'; ...
         C.cross_checks{2,2},C.cross_checks{2,3},'cross-check: marginal (BG engine)'; ...
         C.cross_checks{3,2},C.cross_checks{3,3},'cross-check: adjacency specificity'};
f = figure('Visible','off','Color','w','Position',[100 100 900 620]);
cols = lines(size(pairs,1));
hold on;
hh = gobjects(size(pairs,1),1);
for ip = 1:size(pairs,1)     % **THE ROWS** (THE PAIRS CELL IS 7-BY-3: numel WOULD BE 21)
    a = pairs{ip,1}; b = pairs{ip,2}; lab = pairs{ip,3};
    [m,lo,hi] = local_pair(gh,gD,a,b,snrs);
    hh(ip) = plot(snrs,m,'-','LineWidth',1.8,'Color',cols(ip,:)); hold on;
    plot(snrs,lo,'--','Color',cols(ip,:),'LineWidth',0.8,'HandleVisibility','off');
    plot(snrs,hi,'--','Color',cols(ip,:),'LineWidth',0.8,'HandleVisibility','off');
end
hz = plot(snrs,zeros(size(snrs)),'-','LineWidth',0.8,'Color',[0.8 0.8 0.8]);
grid on; box on;
xlabel('SNR (dB)'); ylabel('paired gain (dB)');
title({'The paired gains of the seven named pairs', ...
       'the dashed lines are the 95 % percentile intervals'});
% **THE LEGEND IS BUILT FROM THE HANDLES EXPLICITLY**: THE CI LINES AND THE
% ZERO LINE ARE PLOTTED TOO, AND A LEGEND THAT PICKS UP EVERY OBJECT WOULD
% ASK FOR A DISPLAY NAME FOR EACH OF THEM.
leg = cell(1,size(pairs,1)+1);
for ip = 1:size(pairs,1), leg{ip} = pairs{ip,3}; end %#ok<AGROW>
leg{size(pairs,1)+1} = 'the zero line';
legend([hh; hz], leg, 'Location','southwest','NumColumns',2);
set(gca,'FontName',C.font,'FontSize',11);
exportgraphics(f,fullfile(C.fig_dir,'F2_gains_by_pair.png'),'Resolution',C.dpi);
exportgraphics(f,fullfile(C.fig_dir,'F2_gains_by_pair.pdf'),'ContentType','vector');
savefig(f,fullfile(C.fig_dir,'F2_gains_by_pair.fig'));
close(f);

% ---- F3: the adjacency statistic ---------------------------------------
n_adj = str2double(sD(:,find(strcmp(sh,'the_adjacent_occupied_pairs'),1)));
exp_adj = str2double(sD(:,find(strcmp(sh,'the_expected_adjacent_pairs_random'),1)));
f = figure('Visible','off','Color','w','Position',[100 100 820 560]);
edges = -0.5:1:max(3,max(n_adj)+1);
h1 = histogram(n_adj,edges,'FaceColor',[0.00 0.35 0.75],'EdgeColor','w');
hold on;
for i = 1:numel(exp_adj)
    plot(exp_adj(i),0,'v','MarkerSize',7,'MarkerFaceColor',[0.90 0.00 0.35], ...
        'MarkerEdgeColor','w');
end
grid on; box on;
xlabel('the number of adjacent occupied pairs in the target'); ylabel('the number of channels');
title({'The adjacency the structural prior could use', ...
       'the triangles are the random-placement expectations'});
legend(h1,'the observed count','Location','northeast');
set(gca,'FontName',C.font,'FontSize',11);
exportgraphics(f,fullfile(C.fig_dir,'F3_adjacency.png'),'Resolution',C.dpi);
exportgraphics(f,fullfile(C.fig_dir,'F3_adjacency.pdf'),'ContentType','vector');
savefig(f,fullfile(C.fig_dir,'F3_adjacency.fig'));
close(f);

% ---- F4: the per-arm NMSE ----------------------------------------------
f = figure('Visible','off','Color','w','Position',[100 100 900 620]);
hold on;
for ia = 1:numel(C.arm_names)
    m = nan(numel(snrs),1); lo = m; hi = m;
    for is = 1:numel(snrs)
        for i = 1:size(uD,1)
            if strcmp(uD{i,find(strcmp(uh,'the_arm'),1)},C.arm_names{ia}) && ...
                    abs(str2double(uD{i,find(strcmp(uh,'the_snr_dB'),1)})-snrs(is))<1e-12
                m(is) = str2double(uD{i,find(strcmp(uh,'the_mean_nmse_dB'),1)});
                lo(is) = str2double(uD{i,find(strcmp(uh,'the_ci95_lo_dB'),1)});
                hi(is) = str2double(uD{i,find(strcmp(uh,'the_ci95_hi_dB'),1)});
            end
        end
    end
    plot(snrs,m,'-','LineWidth',1.8,'Color',C.arm_color(ia,:),'Marker','none');
    plot(snrs,lo,'--','Color',C.arm_color(ia,:),'LineWidth',0.7);
    plot(snrs,hi,'--','Color',C.arm_color(ia,:),'LineWidth',0.7);
end
grid on; box on;
xlabel('SNR (dB)'); ylabel('NMSE (dB)');
title({'The seven arms on the NTN integer-grid proxy', ...
       'the dashed lines are the 95 % percentile intervals'});
legend(C.arm_display_short,'Location','southwest','NumColumns',2);
set(gca,'FontName',C.font,'FontSize',11);
exportgraphics(f,fullfile(C.fig_dir,'F4_nmse_by_arm.png'),'Resolution',C.dpi);
exportgraphics(f,fullfile(C.fig_dir,'F4_nmse_by_arm.pdf'),'ContentType','vector');
savefig(f,fullfile(C.fig_dir,'F4_nmse_by_arm.fig'));
close(f);
fprintf('  FIGURES: 4 figures written to %s\n',C.fig_dir);
end
% ------------------------------------------------------------------------
function [m,lo,hi] = local_pair(hdr,D,a,b,snrs)
c_n = find(strcmp(hdr,'the_arm_new'),1);
c_r = find(strcmp(hdr,'the_arm_reference'),1);
c_s = find(strcmp(hdr,'the_snr_dB'),1);
c_m = find(strcmp(hdr,'the_mean_gain_dB'),1);
c_l = find(strcmp(hdr,'the_ci95_lo_dB'),1);
c_h = find(strcmp(hdr,'the_ci95_hi_dB'),1);
m = nan(numel(snrs),1); lo = m; hi = m;
for is = 1:numel(snrs)
    for i = 1:size(D,1)
        if strcmp(D{i,c_n},a) && strcmp(D{i,c_r},b) && abs(str2double(D{i,c_s})-snrs(is))<1e-12
            m(is) = str2double(D{i,c_m});
            lo(is) = str2double(D{i,c_l});
            hi(is) = str2double(D{i,c_h});
        end
    end
end
end
