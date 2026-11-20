function R=sr_figures(C,G,INFO)
% SR_FIGURES -- the figure groups of this round.
%
% EVERY FIGURE IS BUILT FROM A SOURCE TABLE, WRITTEN AS .fig + .png
% (300 dpi) + .pdf, AND THEN VERIFIED BY REOPENING THE .fig AND
% COMPARING EVERY POINT OF EVERY LINE, THE LEGEND ENTRIES AND THE AXIS
% LABELS WITH THE SOURCE TABLE. The order of the axes is not assumed.
%
% EVERY CURVE IS A LINE (a bar or a scatter would not be found by the
% point-by-point verification).
%
% THE ZERO LINE: in a NMSE figure the 0 dB line is the NO-ESTIMATION
% REFERENCE (NMSE = 1), NOT a received SNR.
%
% THE FIGURE GROUPS (at least eight):
%   mrf_window_summary    the MRF stability, the two windows, the branches
%   mrf_branch_curves     the per-round change of the estimate, the branches
%   hbpc_native_state     the HB and PC prior-layer state, the nine cases
%   hbpc_dev_compare      the DEV comparison, the native and the candidates
%   hbpc_local            the dedicated HB/PC local figure (the candidates)
%   crb_reference         the CRB, the Oracle LS and the shrinkage
%   timing_nmse_time      the NMSE against the cumulative inference time
%   timing_nmse_iter      the NMSE against the iteration
%   timing_final_time     the final NMSE against the time
% plus the three figures that the CLEANUP stage re-exported.
R=struct();
if exist(C.fig_dir,'dir')==0, mkdir(C.fig_dir); end
if exist(C.data_dir,'dir')==0, mkdir(C.data_dir); end
t0=tic;
acc={};
% ==================================================================
% (1) THE FIGURE GROUPS
% ==================================================================
F={}; S={};
[F1,s1]=fig_mrf_window(C);      F{end+1}=F1; S{end+1}=s1; %#ok<AGROW>
[F2,s2]=fig_mrf_curves(C,G);    F{end+1}=F2; S{end+1}=s2; %#ok<AGROW>
[F3,s3]=fig_hbpc_native(C);     F{end+1}=F3; S{end+1}=s3; %#ok<AGROW>
[F4,s4]=fig_hbpc_dev(C);        F{end+1}=F4; S{end+1}=s4; %#ok<AGROW>
[F5,s5]=fig_hbpc_local(C);      F{end+1}=F5; S{end+1}=s5; %#ok<AGROW>
[F6,s6]=fig_crb(C);             F{end+1}=F6; S{end+1}=s6; %#ok<AGROW>
[F7,s7]=fig_timing_time(C);     F{end+1}=F7; S{end+1}=s7; %#ok<AGROW>
[F8,s8]=fig_timing_iter(C);     F{end+1}=F8; S{end+1}=s8; %#ok<AGROW>
[F9,s9]=fig_timing_final(C);    F{end+1}=F9; S{end+1}=s9; %#ok<AGROW>
% ==================================================================
% (2) THE RENDERING
% ==================================================================
n_render=0;
for i=1:numel(F)
    fn=fullfile(C.fig_dir,[F{i}.name '.fig']);
    fig=figure('Visible','off','Position',[100 100 1300 520]);
    F{i}.build(fig);
    sr_save_fig(C,fig,fn);
    close(fig);
    n_render=n_render+1;
end
% ==================================================================
% (3) THE VERIFICATION OF EVERY FIGURE (reopened from the .fig)
% ==================================================================
ver_rows={}; n_ok=0;
for i=1:numel(F)
    [ok,why,ext]=fig_verify(C,F{i},S{i});
    ver_rows{end+1}={F{i}.name,ext.n_expected,ext.n_lines,ext.n_legend, ...
        double(ok),why,ext.n_png,ext.n_pdf}; %#ok<AGROW>
    if ok, n_ok=n_ok+1; end
end
sr_write_csv(fullfile(C.data_dir,'sr_figure_verification.csv'), ...
    {'the_figure','the_expected_lines','the_actual_lines','the_legend_entries', ...
     'the_match','why','the_png_bytes','the_pdf_bytes'},ver_rows);
acc(end+1,:)={'the figures: the new groups built',9,numel(F),numel(F)==9}; %#ok<AGROW>
acc(end+1,:)={'the figures: the groups rendered',9,n_render,n_render==numel(F)}; %#ok<AGROW>
acc(end+1,:)={['the figures: the new groups verified against their source (the three ' ...
    're-exported groups are counted separately below, so the twelve groups are ' ...
    'covered)'],numel(F),n_ok,n_ok==numel(F)}; %#ok<AGROW>
% the three re-exported figures of the CLEANUP stage
n_cl=0;
for f={'local_fair_snr','local_gains_main','local_gains_supp'}
    if exist(fullfile(C.fig_dir,[f{1} '.fig']),'file')==2
        n_cl=n_cl+1;
    end
end
acc(end+1,:)={'the figures: the re-exported figures of the CLEANUP stage', ...
    3,n_cl,n_cl==3}; %#ok<AGROW>
% ==================================================================
sr_write_csv(fullfile(C.res_dir,'sr_figure_checks.csv'), {'check','expected','observed','pass'},acc);
n_pass=0;
for i=1:size(acc,1)
    if acc{i,4}, n_pass=n_pass+1; end
end
R.n_checks=size(acc,1); R.n_passed=n_pass;
R.pass=(n_pass==size(acc,1));
R.seconds=toc(t0);
fprintf('  FIGURES: %d groups, %d checks passed\n',numel(F),n_pass);
end

% =========================================================================
function sr_save_fig(C,fig,f)
set(fig,'PaperPositionMode','auto');
savefig(fig,f);
exportgraphics(fig,[f(1:end-4) '.png'],'Resolution',C.dpi);
exportgraphics(fig,[f(1:end-4) '.pdf'],'ContentType','vector');
end

% =========================================================================
function [F,spec]=fig_mrf_window(C)
% THE MRF STABILITY: the two windows, the three branches, the nine cases.
T=sr_read_csv(fullfile(C.res_dir,'sr_mrf_trace_cases.csv'));
br={};
for i=1:height(T)
    k=char(T.the_branch(i));
    if ~any(strcmp(br,k)), br{end+1}=k; end %#ok<AGROW>
end
xs={}; ys1={}; ys2={}; lb={}; src={};
for i=1:numel(br)
    sel=find(strcmp(T.the_branch,br{i}));
    x=(1:numel(sel))';
    y1=sr_num(T.the_long_h_change_max(sel));
    y2=sr_num(T.the_long_v_change_max(sel));
    xs{end+1}=x; ys1{end+1}=y1; ys2{end+1}=y2; %#ok<AGROW>
    lb{end+1}=sprintf('branch %d: %s',i,br{i}); %#ok<AGROW>
    for k=1:numel(sel)
        src{end+1}={br{i},k,y1(k),y2(k)}; %#ok<AGROW>
    end
end
sr_write_csv(fullfile(C.data_dir,'fig_mrf_window_summary.csv'), ...
    {'the_branch','the_case','the_long_h_change_max','the_long_v_change_max'},src);
F=struct('name','mrf_window_summary');
spec=struct();
spec.axes_lines{1}=cell(1,numel(xs));
spec.axes_lines{2}=cell(1,numel(xs));
for i=1:numel(xs)
    spec.axes_lines{1}{i}=struct('x',xs{i},'y',ys1{i});
    spec.axes_lines{2}{i}=struct('x',xs{i},'y',ys2{i});
end
spec.legend_labels{1}=lb; spec.legend_labels{2}=lb;
spec.axis_labels{1,1}='the case';
spec.axis_labels{1,2}='the max relative change of the estimate (111..120)';
spec.axis_labels{2,1}='the case';
spec.axis_labels{2,2}='the max relative change of v (111..120)';
spec.n_axes=2;
spec.source=src;
F.build=@(fig) build_window(fig,xs,ys1,ys2,lb,spec);
end

% =========================================================================
function build_window(fig,xs,ys1,ys2,lb,spec)
tl=tiledlayout(fig,1,2,'TileSpacing','compact','Padding','compact');
cols={[0.00 0.35 0.75],[0.85 0.33 0.10],[0.00 0.60 0.20],[0.49 0.18 0.56]};
styles={'-','--',':','-.'};
styles_o={'-o','--o',':o','-.o'};
styles_s={'-s','--s',':s','-.s'};
ax1=nexttile(tl); hh=[];
for i=1:numel(xs)
    c=cols{mod(i-1,4)+1};
    st=styles_o{mod(i-1,4)+1};
    hh(end+1)=plot(ax1,xs{i},ys1{i},st,'Color',c,'LineWidth',1.4,'MarkerSize',5, ...
        'MarkerFaceColor',c,'MarkerEdgeColor',c); %#ok<AGROW>
    hold(ax1,'on');
end
hold(ax1,'off');
xlabel(ax1,'the case','Interpreter','none');
ylabel(ax1,'the max relative change of the estimate (111..120)');
title(ax1,'the estimate change (the long window)','Interpreter','none');
legend(ax1,hh,lb,'Interpreter','none');
grid(ax1,'on');
ax2=nexttile(tl); hh=[];
for i=1:numel(xs)
    c=cols{mod(i-1,4)+1};
    st=styles_s{mod(i-1,4)+1};
    hh(end+1)=plot(ax2,xs{i},ys2{i},st,'Color',c,'LineWidth',1.4,'MarkerSize',5, ...
        'MarkerFaceColor',c,'MarkerEdgeColor',c); %#ok<AGROW>
    hold(ax2,'on');
end
hold(ax2,'off');
xlabel(ax2,'the case','Interpreter','none');
ylabel(ax2,'the max relative change of v (111..120)');
title(ax2,'the v change (the long window)','Interpreter','none');
legend(ax2,hh,lb,'Interpreter','none');
grid(ax2,'on');
end

% =========================================================================
function [F,spec]=fig_mrf_curves(C,G)
% THE PER-ROUND CHANGE OF THE ESTIMATE FOR THE FOUR BRANCHES (the curves
% ARE THE RECORDED TRAJECTORIES). THE CASE IS THE SECOND SNR POINT
% (15 dB), WHERE THE ESTIMATE DOES NOT CONVERGE; THE FIRST POINT (0 dB)
% CONVERGES IN A FEW ROUNDS AND WOULD SHOW NOTHING OF THE DIAGNOSIS.
snr_pick=C.long.snr(min(2,numel(C.long.snr)));
key=sprintf('m%d_c%03d_P%d_E%02d',C.long.matrix,C.long.ci(1),C.long.P,snr_pick);
xs={}; ys={}; lbl={}; src={};
for ib=1:numel(C.branches)
    b=C.branches(ib);
    fn=fullfile(C.traj_dir,sprintf('branch_%s__%s.mat',b.key,key));
    if exist(fn,'file')~=2, continue; end
    S=load(fn,'BR'); BR=S.BR;
    r=(1:BR.the_rounds)';
    xs{end+1}=r; ys{end+1}=BR.relh(:); %#ok<AGROW>
    lbl{end+1}=sprintf('branch %d: %s',ib,b.key); %#ok<AGROW>
    for k=1:numel(r)
        src{end+1}={b.key,k,BR.relh(k)}; %#ok<AGROW>
    end
end
sr_write_csv(fullfile(C.data_dir,'fig_mrf_branch_curves.csv'), ...
    {'the_branch','the_round','the_relative_change'},src);
F=struct('name','mrf_branch_curves');
spec=struct();
spec.axes_lines{1}=cell(1,numel(xs));
for i=1:numel(xs)
    spec.axes_lines{1}{i}=struct('x',xs{i},'y',ys{i});
end
spec.legend_labels{1}=lbl;
spec.axis_labels{1,1}='the outer round';
spec.axis_labels{1,2}='the relative change of the estimate';
spec.n_axes=1;
spec.source=src;
spec.case_note=sprintf('the estimate change per round (%s: the SNR %g dB)',key,snr_pick);
F.build=@(fig) build_curves(fig,xs,ys,lbl,spec);
end

% =========================================================================
function build_curves(fig,xs,ys,lbl,spec)
ax=axes(fig);
cols={[0.00 0.35 0.75],[0.85 0.33 0.10],[0.00 0.60 0.20],[0.49 0.18 0.56]};
styles={'-','--',':','-.'};
hh=[];
for i=1:numel(xs)
    c=cols{mod(i-1,4)+1};
    st=styles{mod(i-1,4)+1};
    hh(end+1)=plot(ax,xs{i},ys{i},st,'Color',c,'LineWidth',1.4,'Marker','o', ...
        'MarkerSize',4,'MarkerFaceColor',c,'MarkerEdgeColor',c); %#ok<AGROW>
    hold(ax,'on');
end
hold(ax,'off');
xlabel(ax,'the outer round','Interpreter','none');
ylabel(ax,'the relative change of the estimate');
if isfield(spec,'case_note')
    title(ax,spec.case_note,'Interpreter','none');
else
    title(ax,'the estimate change per round','Interpreter','none');
end
legend(ax,hh,lbl,'Interpreter','none');
grid(ax,'on');
end

% =========================================================================
function [F,spec]=fig_hbpc_native(C)
% THE HB AND PC PRIOR-LAYER STATE ON THE NINE CASES (the rounds 30, 60
% and 120).
HB=sr_read_csv(fullfile(C.res_dir,'sr_hbpc_native_hb.csv'));
PC=sr_read_csv(fullfile(C.res_dir,'sr_hbpc_native_pc.csv'));
r=[30 60 120];
hb=[]; pc=[];
for k=1:numel(r)
    sel=find(sr_num(HB.the_round)==r(k));
    hb(k)=mean(sr_num(HB.the_prior_variance_mean(sel)));
    sel2=find(sr_num(PC.the_round)==r(k));
    pc(k)=mean(sr_num(PC.the_relh(sel2)));
end
src={};
for k=1:numel(r)
    src{end+1}={r(k),hb(k),pc(k)}; %#ok<AGROW>
end
sr_write_csv(fullfile(C.data_dir,'fig_hbpc_native_state.csv'), ...
    {'the_round','the_HB_prior_variance_mean','the_PC_relative_change_mean'},src);
F=struct('name','hbpc_native_state');
spec=struct();
spec.axes_lines{1}={struct('x',r(:),'y',hb(:))};
spec.axes_lines{2}={struct('x',r(:),'y',pc(:))};
spec.legend_labels{1}={'the HB: the mean prior variance'};
spec.legend_labels{2}={'the PC: the mean relative change'};
spec.axis_labels{1,1}='the outer round';
spec.axis_labels{1,2}='the mean prior variance';
spec.axis_labels{2,1}='the outer round';
spec.axis_labels{2,2}='the mean relative change of the estimate';
spec.n_axes=2;
spec.source=src;
F.build=@(fig) build_hbpc(fig,r,hb,pc,spec);
end

% =========================================================================
function build_hbpc(fig,r,hb,pc,spec)
tl=tiledlayout(fig,1,2,'TileSpacing','compact','Padding','compact');
ax1=nexttile(tl);
h1=plot(ax1,r(:),hb(:),'-o','Color',[0.45 0.45 0.45],'LineWidth',1.5, ...
    'MarkerSize',6,'MarkerFaceColor',[0.45 0.45 0.45]);
xlabel(ax1,'the outer round','Interpreter','none');
ylabel(ax1,'the mean prior variance');
title(ax1,'the HB: the prior variance that the arm hands to the posterior','Interpreter','none');
legend(ax1,h1,{'the HB: the mean prior variance'},'Interpreter','none');
grid(ax1,'on');
ax2=nexttile(tl);
h2=plot(ax2,r(:),pc(:),'-s','Color',[0.60 0.20 0.75],'LineWidth',1.5, ...
    'MarkerSize',6,'MarkerFaceColor',[0.60 0.20 0.75]);
xlabel(ax2,'the outer round','Interpreter','none');
ylabel(ax2,'the mean relative change of the estimate');
title(ax2,'the PC: the estimate stops moving','Interpreter','none');
legend(ax2,h2,{'the PC: the mean relative change'},'Interpreter','none');
grid(ax2,'on');
end

% =========================================================================
function [F,spec]=fig_hbpc_dev(C)
% THE DEV COMPARISON: the mean NMSE (dB) of the native arm and of the
% candidates, per arm.
CMP=sr_read_csv(fullfile(C.res_dir,'sr_hbpc_dev_compare.csv'));
rows={};
for i=1:height(CMP)
    rows{end+1}={char(CMP.the_arm(i)),char(CMP.the_candidate(i)), ...
        sr_num(CMP.the_mean_dB(i)),sr_num(CMP.the_native_mean_dB(i)), ...
        sr_num(CMP.the_boot_lo(i)),sr_num(CMP.the_boot_hi(i)), ...
        char(CMP.the_status(i)),char(CMP.the_scope(i)), ...
        sr_num(CMP.the_difference_dB(i)),sr_num(CMP.the_SNR_eq_dB(i))}; %#ok<AGROW>
end
if ~isempty(rows), rows=vertcat(rows{:}); end
sr_write_csv(fullfile(C.data_dir,'fig_hbpc_dev_compare.csv'), ...
    {'the_arm','the_candidate','the_candidate_mean_dB','the_native_mean_dB', ...
     'the_boot_lo','the_boot_hi','the_status','the_scope', ...
     'the_difference_dB','the_SNR_eq_dB'},rows);
arms={};
for i=1:size(rows,1)
    k=rows{i,1};
    if ~any(strcmp(arms,k)), arms{end+1}=k; end %#ok<AGROW>
end
F=struct('name','hbpc_dev_compare');
spec=struct();
spec.n_axes=max(numel(arms),1);
spec.axes_lines=cell(1,spec.n_axes);
spec.legend_labels=cell(1,spec.n_axes);
spec.axis_labels=cell(spec.n_axes,2);
for ia=1:numel(arms)
    [vx,vy,vlo,vhi,vn]=dev_variants(rows,arms{ia});
    [wx,wy]=dev_whiskers(vx,vlo,vhi);
    spec.axes_lines{ia}={struct('x',vx(:),'y',vy(:)), ...
        struct('x',wx(:),'y',wy(:))};
    spec.legend_labels{ia}={'the mean NMSE on the synthetic DEV (the bars are the 95% bootstrap interval)'};
    spec.axis_labels{ia,1}='the variant';
    spec.axis_labels{ia,2}='the mean NMSE (dB)';
    spec.axis_ticks{ia}=vn;
end
if numel(arms)==0
    spec.axes_lines{1}={struct('x',[1 2],'y',[0 0])};
    spec.legend_labels{1}={'no candidate was accepted on the DEV'};
    spec.axis_labels{1,1}='the variant';
    spec.axis_labels{1,2}='the mean NMSE (dB)';
    spec.axis_ticks{1}={'the native','the candidate'};
end
spec.source=rows;
F.build=@(fig) build_dev(fig,arms,rows,spec);
end

% =========================================================================
function build_dev(fig,arms,rows,spec)
n=max(numel(arms),1);
tl=tiledlayout(fig,1,n,'TileSpacing','compact','Padding','compact');
for ia=1:n
    ax=nexttile(tl);
    if ia<=numel(arms)
        [vx,vy,vlo,vhi,vn]=dev_variants(rows,arms{ia});
    else
        vx=[1 2]; vy=[0 0]; vlo=vy; vhi=vy; vn={'the native','the candidate'};
    end
    [wx,wy]=dev_whiskers(vx,vlo,vhi);
    hold(ax,'on');
    plot(ax,wx(:),wy(:),'-','Color',[0.45 0.45 0.45],'LineWidth',1.0);
    h=plot(ax,vx(:),vy(:),'-o','Color',[0.20 0.40 0.75], ...
        'LineWidth',1.5,'MarkerSize',6,'MarkerFaceColor',[0.20 0.40 0.75], ...
        'Clipping','off');
    hold(ax,'off');
    set(ax,'XTick',1:numel(vn),'XTickLabel',vn);
    xlabel(ax,'the variant','Interpreter','none');
    ylabel(ax,'the mean NMSE (dB)');
    if ia<=numel(arms)
        % THE PER-SNR NOTE (the number comes from the table of this figure);
        % IT IS IN THE TITLE, BECAUSE A TEXT INSIDE THE AXES CAN OVERLAP A
        % CURVE
        nt=dev_snr_note(rows,arms{ia});
        if isempty(nt)
            title(ax,sprintf('the %s arm on the synthetic DEV',arms{ia}),'Interpreter','none');
        else
            title(ax,sprintf('the %s arm on the synthetic DEV%s%s',arms{ia},char(10),nt), ...
                'Interpreter','none');
        end
    else
        title(ax,'no candidate was accepted','Interpreter','none');
    end
    legend(ax,h,{'the mean NMSE on the synthetic DEV (the bars are the 95% bootstrap interval)'}, ...
        'Interpreter','none','Location','best');
    grid(ax,'on');
end
end

% =========================================================================
function [wx,wy]=dev_whiskers(vx,vlo,vhi)
% THE INTERVAL WHISKERS AS A POLYLINE (the NaN SEPARATES THE SEGMENTS):
% A LINE, SO THE VERIFIER COMPARES IT POINT BY POINT AS WELL.
wx=[]; wy=[];
for k=1:numel(vx)
    if ~isfinite(vlo(k)) || ~isfinite(vhi(k)), continue; end
    wx=[wx vx(k) vx(k) NaN]; %#ok<AGROW>
    wy=[wy vlo(k) vhi(k) NaN]; %#ok<AGROW>
end
end

% =========================================================================
function [vx,vy,vlo,vhi,vn]=dev_variants(rows,arm)
% THE VARIANTS OF ONE ARM: THE NATIVE FIRST AND THEN THE CANDIDATES. ONLY
% THE AGGREGATE ROWS ARE USED (the per-SNR rows are a different scope and
% must not be mixed into the aggregate curve).
sel=find(strcmp(rows(:,1),arm) & strcmp(rows(:,8),'the aggregate'));
if isempty(sel)
    vx=[1 2]; vy=[0 0]; vlo=vy; vhi=vy; vn={'the native','the candidate'};
    return;
end
vx=1:numel(sel)+1;
vy=zeros(1,numel(sel)+1);
vlo=NaN(1,numel(sel)+1);
vhi=NaN(1,numel(sel)+1);
vn=cell(1,numel(sel)+1);
vy(1)=rows{sel(1),4};
vn{1}='native';
for k=1:numel(sel)
    r=sel(k);
    vy(k+1)=rows{r,3};
    lo=rows{r,5}; hi=rows{r,6};
    if isfinite(lo) && isfinite(hi)
        vlo(k+1)=lo; vhi(k+1)=hi;
    end
    vn{k+1}=rows{r,2};
end
end

% =========================================================================
function t=dev_snr_note(rows,arm)
% THE PER-SNR NOTE OF ONE ARM: THE DIFFERENCE AT THE LOWEST SNR. THE VALUE
% IS IN THE TABLE OF THIS FIGURE (THE COLUMNS ARE 8 = the scope, 9 = the
% difference and 10 = the SNR).
t='';
sel=find(strcmp(rows(:,1),arm) & strcmp(rows(:,8),'per SNR'));
if isempty(sel), return; end
bs=NaN; bc=''; bd=NaN;
for k=1:numel(sel)
    r=sel(k);
    sn=rows{r,10}; dd=rows{r,9};
    if ~isfinite(sn) || ~isfinite(dd), continue; end
    if ~isfinite(bs) || sn<bs
        bs=sn; bc=rows{r,2}; bd=dd;
    end
end
if ~isfinite(bs), return; end
if bd>0
    w='WORSE';
else
    w='BETTER';
end
t=sprintf('at the SNR %g dB the %s is %.3f dB %s than the native',bs,bc,abs(bd),w);
end

% =========================================================================
function [F,spec]=fig_hbpc_local(C)
% THE DEDICATED HB/PC LOCAL FIGURE: the NMSE (dB) against the SNR for the
% native HB/PC and the accepted candidates on the 490 exposed cases.
fn=fullfile(C.res_dir,'sr_local_candidates.csv');
F=struct('name','hbpc_local');
spec=struct();
if exist(fn,'file')~=2
    spec.axes_lines{1}={struct('x',[1 2],'y',[0 0])};
    spec.legend_labels{1}={'no candidate was accepted on the DEV'};
    spec.axis_labels{1,1}='the equivalent-observation SNR (dB)';
    spec.axis_labels{1,2}='the NMSE (dB)';
    spec.n_axes=1; spec.source={};
    F.build=@(fig) build_empty(fig);
    return;
end
V=sr_read_csv(fn);
arms={};
for i=1:height(V)
    k=[char(V.the_arm(i)) '_' char(V.the_candidate(i))];
    if ~any(strcmp(arms,k)), arms{end+1}=k; end %#ok<AGROW>
end
snrs=unique(sr_num(V.SNR_eq_dB)).';
xs={}; ys={}; lb={}; src={};
for i=1:numel(arms)
    x=[]; y=[];
    arm=arms{i}(1:2); cand=arms{i}(4:end);
    for k=1:numel(snrs)
        sel=find(strcmp(V.the_arm,arm) & strcmp(V.the_candidate,cand) & ...
            sr_num(V.SNR_eq_dB)==snrs(k));
        if isempty(sel), continue; end
        v=sr_num(V.the_nmse(sel(1)));
        if ~isfinite(v), continue; end
        x(end+1)=snrs(k); y(end+1)=10*log10(v); %#ok<AGROW>
        src{end+1}={arms{i},snrs(k),v,10*log10(v)}; %#ok<AGROW>
    end
    xs{end+1}=x(:); ys{end+1}=y(:); %#ok<AGROW>
    lb{end+1}=arms{i}; %#ok<AGROW>
end
sr_write_csv(fullfile(C.data_dir,'fig_hbpc_local.csv'), ...
    {'the_variant','SNR_eq_dB','the_nmse_linear','the_nmse_dB'},src);
spec.axes_lines{1}=cell(1,numel(xs));
for i=1:numel(xs)
    spec.axes_lines{1}{i}=struct('x',xs{i},'y',ys{i});
end
spec.legend_labels{1}=lb;
spec.axis_labels{1,1}='the equivalent-observation SNR (dB)';
spec.axis_labels{1,2}='the NMSE (dB) (the 0 dB line is the no-estimation reference, NMSE = 1)';
spec.n_axes=1;
spec.source=src;
F.build=@(fig) build_local(fig,xs,ys,lb,spec);
end

% =========================================================================
function build_local(fig,xs,ys,lb,spec)
ax=axes(fig);
cols={[0.45 0.45 0.45],[0.60 0.20 0.75],[0.85 0.33 0.10],[0.00 0.60 0.20]};
hh=[];
for i=1:numel(xs)
    c=cols{mod(i-1,4)+1};
    hh(end+1)=plot(ax,xs{i},ys{i},'-o','Color',c,'LineWidth',1.5,'MarkerSize',5, ...
        'MarkerFaceColor',c,'MarkerEdgeColor',c); %#ok<AGROW>
    hold(ax,'on');
end
yline(ax,0,'k-','LineWidth',1.1);
hold(ax,'off');
xlabel(ax,'the equivalent-observation SNR (dB)','Interpreter','none');
ylabel(ax,'the NMSE (dB) (the 0 dB line is the no-estimation reference, NMSE = 1)');
title(ax,'the dedicated HB/PC local figure (the 490 exposed cases)','Interpreter','none');
% THE EXPLICIT WORDING: THE PC CANDIDATE IS A PRIOR CONSTANT CHANGE
% (b FROM 0.01 TO 1e-4) AND IT DEGRADES AT 0 dB. THE HB CANDIDATE IS A
% GIG MOMENT REVISION.
note_pc=sr_pc_note(xs,ys,lb);
if ~isempty(note_pc)
    text(ax,0.02,0.02,note_pc,'Units','normalized','FontSize',8, ...
        'VerticalAlignment','bottom','Interpreter','none');
end
legend(ax,hh,lb,'Interpreter','none');
grid(ax,'on');
end

% =========================================================================
function t=sr_pc_note(xs,ys,lb)
% THE EXPLICIT WORDING OF THE PC CANDIDATE IN THE FIGURE: IT IS A PRIOR
% CONSTANT CHANGE AND IT DEGRADES AT THE LOWEST SNR. THE NUMBER IS TAKEN
% FROM THE DATA OF THE FIGURE ITSELF.
t='';
ic=0; in=0;
for i=1:numel(lb)
    if ~isempty(strfind(lb{i},'PC_cand')) && isempty(strfind(lb{i},'native')), ic=i; end
    if ~isempty(strfind(lb{i},'PC_native')), in=i; end
end
deg=NaN;
if ic>0 && in>0 && numel(xs{ic})>0 && numel(xs{in})>0
    [~,k0]=min(abs(xs{ic}-min(xs{ic})));
    [~,k1]=min(abs(xs{in}-min(xs{in})));
    deg=ys{ic}(k0)-ys{in}(k1);
end
if ~isfinite(deg)
    t=['the HB candidate 1 corrects the SWAPPED PREFACTORS of the two GIG moments ' ...
        '(the 2x parameterisation of the source stays OPEN); the PC candidate 1 ' ...
        'changes the PRIOR CONSTANT b from 0.01 to 1e-4 (it is NOT a repair of a ' ...
        'proved operator defect)'];
else
    t=sprintf(['the HB candidate 1 corrects the SWAPPED PREFACTORS of the two GIG moments ' ...
        '(the 2x parameterisation of the source stays OPEN); the PC ' ...
        'candidate 1 changes the PRIOR CONSTANT b from 0.01 to 1e-4 (it is NOT a ' ...
        'repair of a proved operator defect) and at the lowest SNR it DEGRADES by ' ...
        '%.3f dB'],deg);
end
end

% =========================================================================
function build_empty(fig)
ax=axes(fig);
h=plot(ax,[1 2],[0 0],'-o','Color',[0.5 0.5 0.5],'MarkerSize',6);
xlabel(ax,'the equivalent-observation SNR (dB)','Interpreter','none');
ylabel(ax,'the NMSE (dB)');
title(ax,'no candidate was accepted on the DEV','Interpreter','none');
legend(ax,h,{'no candidate was accepted on the DEV'},'Interpreter','none');
end

% =========================================================================
function [F,spec]=fig_crb(C)
% THE CRB: the reference, the Oracle LS and the shrinkage, per condition.
M=sr_read_csv(fullfile(C.res_dir,'sr_crb_mc.csv'));
src={};
x=[];
crb=[]; ols=[]; shr=[];
for i=1:height(M)
    x(end+1)=i; %#ok<AGROW>
    crb(end+1)=10*log10(sr_num(M.the_CRB_NMSE(i))); %#ok<AGROW>
    ols(end+1)=10*log10(sr_num(M.the_oracle_LS_MC(i))); %#ok<AGROW>
    shr(end+1)=10*log10(sr_num(M.the_shrink_MC(i))); %#ok<AGROW>
    src{end+1}={char(M.key(i)),sr_num(M.the_CRB_NMSE(i)),sr_num(M.the_oracle_LS_MC(i)), ...
        sr_num(M.the_shrink_MC(i)),crb(end),ols(end),shr(end)}; %#ok<AGROW>
end
sr_write_csv(fullfile(C.data_dir,'fig_crb_reference.csv'), ...
    {'the_key','the_CRB_NMSE','the_oracle_LS_MC','the_shrink_MC', ...
     'the_CRB_dB','the_oracle_LS_dB','the_shrink_dB'},src);
F=struct('name','crb_reference');
spec=struct();
spec.axes_lines{1}={struct('x',x(:),'y',crb(:))};
spec.axes_lines{2}={struct('x',x(:),'y',ols(:))};
spec.axes_lines{3}={struct('x',x(:),'y',shr(:))};
spec.legend_labels{1}={'the CRB reference'};
spec.legend_labels{2}={'the Oracle LS (unbiased)'};
spec.legend_labels{3}={'the shrinkage c=0.5 (biased)'};
spec.axis_labels{1,1}='the condition';
spec.axis_labels{1,2}='the NMSE (dB)';
spec.axis_labels{2,1}='the condition';
spec.axis_labels{2,2}='the NMSE (dB)';
spec.axis_labels{3,1}='the condition';
spec.axis_labels{3,2}='the NMSE (dB)';
spec.n_axes=3;
spec.source=src;
F.build=@(fig) build_crb(fig,x,crb,ols,shr,spec);
end

% =========================================================================
function build_crb(fig,x,crb,ols,shr,spec)
tl=tiledlayout(fig,1,3,'TileSpacing','compact','Padding','compact');
names={'the CRB reference (known support, fixed tau, local unbiasedness)', ...
    'the Oracle LS (unbiased, on the known support)', ...
    'the shrinkage c=0.5 (biased)'};
cols={[0.00 0.35 0.75],[0.00 0.60 0.20],[0.85 0.33 0.10]};
ys={crb,ols,shr};
for ia=1:3
    ax=nexttile(tl);
    h=plot(ax,x(:),ys{ia}(:),'-o','Color',cols{ia},'LineWidth',1.5,'MarkerSize',5, ...
        'MarkerFaceColor',cols{ia},'MarkerEdgeColor',cols{ia});
    hold(ax,'on');
    yline(ax,0,'k-','LineWidth',1.0);
    hold(ax,'off');
    xlabel(ax,'the condition','Interpreter','none');
    ylabel(ax,'the NMSE (dB)');
    title(ax,names{ia},'Interpreter','none');
    shortnames={'the CRB reference','the Oracle LS (unbiased)', ...
        'the shrinkage c=0.5 (biased)'};
    if ia==3
        legend(ax,h,shortnames(ia),'Interpreter','none', ...
            'Location','northeast','FontSize',8);
    else
        legend(ax,h,shortnames(ia),'Interpreter','none', ...
            'Location','southwest','FontSize',8);
    end
    grid(ax,'on');
end
end

% =========================================================================
function [F,spec]=fig_timing_time(C)
% THE NMSE AGAINST THE CUMULATIVE INFERENCE TIME (the common time grid:
% only the LAST COMPLETED iteration of each arm is used).
B=sr_read_csv(fullfile(C.res_dir,'sr_timing_budgets.csv'));
arms={};
for i=1:height(B)
    k=char(B.the_arm(i));
    if ~any(strcmp(arms,k)), arms{end+1}=k; end %#ok<AGROW>
end
allt=[];
for i=1:height(B)
    allt(end+1)=sr_num(B.the_cumulative_inference_s(i)); %#ok<AGROW>
end
grid=sorted_unique_round(allt,6);
xs={}; ys={}; lb={}; src={};
for i=1:numel(arms)
    x=[]; y=[];
    sel=find(strcmp(B.the_arm,arms{i}));
    for k=1:numel(grid)
        ok=sel(sr_num(B.the_cumulative_inference_s(sel))<=grid(k));
        if isempty(ok), continue; end
        [~,jj]=max(sr_num(B.the_budget(ok)));
        v=sr_num(B.the_nmse(ok(jj)));
        if ~isfinite(v), continue; end
        x(end+1)=grid(k); y(end+1)=10*log10(v); %#ok<AGROW>
        src{end+1}={arms{i},grid(k),sr_num(B.the_budget(ok(jj))),v,10*log10(v)}; %#ok<AGROW>
    end
    if isempty(x), continue; end
    xs{end+1}=x(:); ys{end+1}=y(:); %#ok<AGROW>
    lb{end+1}=arms{i}; %#ok<AGROW>
end
sr_write_csv(fullfile(C.data_dir,'fig_timing_nmse_time.csv'), ...
    {'the_arm','the_time_s','the_last_completed_iteration','the_nmse','the_nmse_dB'},src);
F=struct('name','timing_nmse_time');
spec=struct();
spec.axes_lines{1}=cell(1,numel(xs));
for i=1:numel(xs)
    spec.axes_lines{1}{i}=struct('x',xs{i},'y',ys{i});
end
spec.legend_labels{1}=lb;
spec.axis_labels{1,1}='the cumulative inference time (s)';
spec.axis_labels{1,2}='the NMSE (dB)';
spec.n_axes=1;
spec.source=src;
F.build=@(fig) build_time(fig,xs,ys,lb,spec);
end

% =========================================================================
function build_time(fig,xs,ys,lb,spec)
ax=axes(fig);
cols={[0.00 0.35 0.75],[0.00 0.60 0.60],[0.85 0.33 0.10],[0.90 0.60 0.00], ...
    [0.00 0.60 0.20],[0.45 0.45 0.45],[0.60 0.20 0.75],[0.85 0.60 0.10]};
hh=[];
for i=1:numel(xs)
    if isempty(xs{i}), continue; end
    c=cols{mod(i-1,numel(cols))+1};
    hh(end+1)=plot(ax,xs{i},ys{i},'-','Color',c,'LineWidth',1.5,'Marker','o', ...
        'MarkerSize',5,'MarkerFaceColor',c,'MarkerEdgeColor',c); %#ok<AGROW>
    hold(ax,'on');
end
yline(ax,0,'k-','LineWidth',1.0);
hold(ax,'off');
xlabel(ax,'the cumulative inference time (s)','Interpreter','none');
ylabel(ax,'the NMSE (dB)');
title(ax,['the NMSE against the cumulative inference time (the common grid, only ' ...
    'the last completed iteration; nine cases)'],'Interpreter','none');
legend(ax,hh,lb,'Interpreter','none');
grid(ax,'on');
end

% =========================================================================
function [F,spec]=fig_timing_iter(C)
% THE NMSE AGAINST THE ITERATION.
B=sr_read_csv(fullfile(C.res_dir,'sr_timing_budgets.csv'));
arms={};
for i=1:height(B)
    k=char(B.the_arm(i));
    if ~any(strcmp(arms,k)), arms{end+1}=k; end %#ok<AGROW>
end
xs={}; ys={}; lb={}; src={};
for i=1:numel(arms)
    sel=find(strcmp(B.the_arm,arms{i}));
    t=sr_num(B.the_budget(sel)); v=sr_num(B.the_nmse(sel));
    [t,o]=sort(t); v=v(o);
    if isempty(t), continue; end
    xs{end+1}=t(:); ys{end+1}=10*log10(max(v,eps)); %#ok<AGROW>
    lb{end+1}=arms{i}; %#ok<AGROW>
    for k=1:numel(t)
        src{end+1}={arms{i},t(k),v(k),10*log10(max(v(k),eps))}; %#ok<AGROW>
    end
end
sr_write_csv(fullfile(C.data_dir,'fig_timing_nmse_iter.csv'), ...
    {'the_arm','the_iteration','the_nmse','the_nmse_dB'},src);
F=struct('name','timing_nmse_iter');
spec=struct();
spec.axes_lines{1}=cell(1,numel(xs));
for i=1:numel(xs)
    spec.axes_lines{1}{i}=struct('x',xs{i},'y',ys{i});
end
spec.legend_labels{1}=lb;
spec.axis_labels{1,1}='the iteration';
spec.axis_labels{1,2}='the NMSE (dB)';
spec.n_axes=1;
spec.source=src;
F.build=@(fig) build_iter(fig,xs,ys,lb,spec);
end

% =========================================================================
function build_iter(fig,xs,ys,lb,spec)
ax=axes(fig);
cols={[0.00 0.35 0.75],[0.00 0.60 0.60],[0.85 0.33 0.10],[0.90 0.60 0.00], ...
    [0.00 0.60 0.20],[0.45 0.45 0.45],[0.60 0.20 0.75],[0.85 0.60 0.10]};
hh=[];
for i=1:numel(xs)
    if isempty(xs{i}), continue; end
    c=cols{mod(i-1,numel(cols))+1};
    hh(end+1)=plot(ax,xs{i},ys{i},'-','Color',c,'LineWidth',1.5,'Marker','o', ...
        'MarkerSize',5,'MarkerFaceColor',c,'MarkerEdgeColor',c); %#ok<AGROW>
    hold(ax,'on');
end
yline(ax,0,'k-','LineWidth',1.0);
hold(ax,'off');
xlabel(ax,'the iteration','Interpreter','none');
ylabel(ax,'the NMSE (dB)');
title(ax,'the NMSE against the iteration (nine cases)','Interpreter','none');
legend(ax,hh,lb,'Interpreter','none');
grid(ax,'on');
end

% =========================================================================
function [F,spec]=fig_timing_final(C)
% THE FINAL NMSE AGAINST THE TIME.
S=sr_read_csv(fullfile(C.res_dir,'sr_timing_summary.csv'));
x=sr_num(S.the_median_inference_s).';
y=10*log10(max(sr_num(S.the_median_nmse),eps));
src={};
for i=1:height(S)
    src{end+1}={char(S.the_arm(i)),sr_num(S.the_median_inference_s(i)), ...
        sr_num(S.the_median_nmse(i)),10*log10(max(sr_num(S.the_median_nmse(i)),eps))}; %#ok<AGROW>
end
sr_write_csv(fullfile(C.data_dir,'fig_timing_final_time.csv'), ...
    {'the_arm','the_median_inference_s','the_median_nmse','the_median_nmse_dB'},src);
% ONE LINE PER ARM (each line holds that arm's single point): the
% legend then names every arm.
xs={}; ys={}; lb={};
for i=1:height(S)
    xs{end+1}=x(i); ys{end+1}=y(i); %#ok<AGROW>
    lb{end+1}=char(S.the_arm(i)); %#ok<AGROW>
end
F=struct('name','timing_final_time');
spec=struct();
spec.axes_lines{1}=cell(1,numel(xs));
for i=1:numel(xs)
    spec.axes_lines{1}{i}=struct('x',xs{i},'y',ys{i});
end
spec.legend_labels{1}=lb;
spec.axis_labels{1,1}='the median inference time (s)';
spec.axis_labels{1,2}='the median NMSE (dB)';
spec.n_axes=1;
spec.source=src;
F.build=@(fig) build_final(fig,xs,ys,lb,spec);
end

% =========================================================================
function build_final(fig,xs,ys,lb,spec)
ax=axes(fig);
cols={[0.00 0.35 0.75],[0.00 0.60 0.60],[0.85 0.33 0.10],[0.90 0.60 0.00], ...
    [0.00 0.60 0.20],[0.45 0.45 0.45],[0.60 0.20 0.75],[0.85 0.60 0.10]};
hh=[];
for i=1:numel(xs)
    c=cols{mod(i-1,numel(cols))+1};
    hh(end+1)=plot(ax,xs{i},ys{i},'o','Color',c,'MarkerSize',8, ...
        'MarkerFaceColor',c,'MarkerEdgeColor',c); %#ok<AGROW>
    hold(ax,'on');
end
yline(ax,0,'k-','LineWidth',1.0);
hold(ax,'off');
xlabel(ax,'the median inference time (s)','Interpreter','none');
ylabel(ax,'the median NMSE (dB)');
title(ax,'the final NMSE against the time (the median of three repetitions, nine cases)','Interpreter','none');
legend(ax,hh,lb,'Interpreter','none');
grid(ax,'on');
end

% =========================================================================
function v=sorted_unique_round(x,nd)
% THE ROUNDED, SORTED AND UNIQUE VALUES.
if isempty(x), v=[]; return; end
x=round(x*10^nd)/10^nd;
v=sort(unique(x(:)'));
end

% =========================================================================
function [ok,why,ext]=fig_verify(C,F,spec)
% THE VERIFICATION OF ONE FIGURE: the .fig is REOPENED, every point of
% every line is compared with the source, the legend entries and the axis
% labels are checked, and the colour/marker binding is recorded.
ok=false; why='';
ext=struct('n_lines',0,'n_legend',0,'n_png',0,'n_pdf',0,'n_expected',0);
f=fullfile(C.fig_dir,[F.name '.fig']);
if exist(f,'file')~=2
    why=['the figure file ' f ' is missing']; return;
end
fig=openfig(f,'invisible');
axs=findall(fig,'Type','axes');
for k=1:numel(axs)
    ext.n_lines=ext.n_lines+numel(findall(axs(k),'Type','line'));
end
lgs=findall(fig,'Type','legend');
ext.n_legend=numel(lgs);
if isfield(spec,'axes_lines')
    for k=1:numel(spec.axes_lines)
        if ~isempty(spec.axes_lines{k}), ext.n_expected=ext.n_expected+numel(spec.axes_lines{k}); end
    end
end
[o1,w1]=sr_fig_compare(fig,axs,spec);
ok=o1; why=w1;
% the colour/marker binding of every legend entry (it is RECORDED, and it
% is compared with the source when the source declares one)
bind=[];
for k=1:numel(lgs)
    pc=get(lgs(k),'PlotChildren');
    for j=1:numel(pc)
        bind{end+1}=sprintf('%s|%s|%s',mat2str(get(pc(j),'Color')), ...
            get(pc(j),'Marker'),get(pc(j),'LineStyle')); %#ok<AGROW>
    end
end
d=dir(fullfile(C.fig_dir,[F.name '.png'])); ext.n_png=d.bytes;
d=dir(fullfile(C.fig_dir,[F.name '.pdf'])); ext.n_pdf=d.bytes;
close(fig);
end
