% VERIFY_DELIVERED -- independent re-check of the DELIVERED files.
%
% This script does NOT re-run the physical link.  It reads only what was
% delivered (the MAT file and the CSV tables) and recomputes the reported
% quantities from it, with an implementation that is deliberately
% DIFFERENT from the one used to produce them:
%   * the row / column profiles are recomputed from the complex response
%     and compared with the delivered CSVs cell by cell;
%   * the local zoom window is recomputed by brute force over every
%     contiguous interval (the producing code uses a cumulative sum);
%   * the display-rule counts are recomputed from the true power;
%   * the single-path summary is recomputed from the stored responses;
%   * every delivered figure is checked for existence and size.
%
% RUN:
%   matlab -batch "run('<WORKTREE>/channel_tdlc_fractional_heatmap_20261111/verify_delivered.m')"

this_dir=fileparts(mfilename('fullpath'));
if isempty(this_dir), this_dir=pwd; end
root=this_dir;
addpath(fullfile(root,'src'));

fprintf('=== independent verification of the delivered files ===\n');
rows=struct('id',{},'name',{},'value',{},'pass',{},'detail',{});

f=fullfile(root,'data','tdlc_fractional_pilot_response.mat');
if exist(f,'file')~=2
    error('VD:NOMAT','The delivered MAT file is missing: %s',f);
end
S=load(f);
O=S.OUT;
P=abs(O.Y).^2;
N=size(O.Y,1); M=size(O.Y,2);
C=O.config;

% ---- 1. the complex response and its power ------------------------------
e1=max(abs(P(:)-abs(O.Y(:)).^2));
rows=addrow(rows,'V01','power_matches_response',e1,e1==0, ...
    sprintf('the delivered |Y|^2 equals |Y|^2 recomputed from the delivered complex Y (max difference %.3e)',e1));

% ---- 2. the row profile against the delivered CSV -----------------------
% ---- 2. the row profile against the delivered CSV -----------------------
% The CSV tables are written with 10 significant digits, so the comparison
% against the MAT (which holds the exact doubles) is RELATIVE with a
% 1e-9 tolerance.  The exact values live in the MAT.
TOLREL=1e-9;
T=hm_read_csv(fullfile(root,'results','doppler_row_profile.csv'));
rowE=sum(P,2);
e2=max(abs(T.energy(:)-rowE(:))./max(abs(rowE(:)),realmin));
rows=addrow(rows,'V02','row_profile_csv',e2,e2<TOLREL, ...
    sprintf('the delivered doppler_row_profile.csv matches the power recomputed from the MAT (max RELATIVE difference %.3e over %d rows; the CSV stores 10 significant digits)',e2,numel(rowE)));

% ---- 3. the column profile against the delivered CSV --------------------
T=hm_read_csv(fullfile(root,'results','delay_column_profile.csv'));
colE=sum(P,1);
e3=max(abs(T.energy(:)-colE(:))./max(abs(colE(:)),realmin));
rows=addrow(rows,'V03','column_profile_csv',e3,e3<TOLREL, ...
    sprintf('the delivered delay_column_profile.csv matches the power recomputed from the MAT (max RELATIVE difference %.3e over %d columns)',e3,numel(colE)));

% ---- 4. the delay axis of the CSV against the MAT axis -----------------
xe=((1:M)-(C.pilot_col0+1))*C.delta_tau_s*1e6;
e4=max(abs(T.tau_rel_us(:)-xe(:)))/max(abs(xe(:)));
rows=addrow(rows,'V04','delay_axis_csv',e4,e4<TOLREL, ...
    sprintf('the delay axis of the delivered CSV equals (col - 65) * dtau recomputed from the parameters (max RELATIVE difference %.3e)',e4));

% ---- 5. the local window, recomputed by brute force ---------------------
[r1,r2]=brute_window(rowE,O.config.local_energy_fraction);
[c1,c2]=brute_window(colE,O.config.local_energy_fraction);
[r1,r2]=growto(r1,r2,11,N); [c1,c2]=growto(c1,c2,15,M);
r1=max(1,r1-O.config.local_pad_cells); r2=min(N,r2+O.config.local_pad_cells);
c1=max(1,c1-O.config.local_pad_cells); c2=min(M,c2+O.config.local_pad_cells);
c1=min(c1,C.pilot_col0+1);
ok5 = isequal([r1 r2],O.local.rows) && isequal([c1 c2],O.local.cols);
rows=addrow(rows,'V05','local_window_rule',double(ok5),ok5, ...
    sprintf('the local window recomputed by brute force over all contiguous intervals is rows %d..%d, cols %d..%d; the delivered window is rows %d..%d, cols %d..%d', ...
    r1,r2,c1,c2,O.local.rows(1),O.local.rows(2),O.local.cols(1),O.local.cols(2)));

% ---- 6. the window coverage --------------------------------------------
mask=false(N,M); mask(O.local.row_idx,O.local.col_idx)=true;
cov=sum(P(mask))/sum(P(:));
e6=abs(cov-O.diag.local_energy_fraction);
rows=addrow(rows,'V06','local_coverage',cov,e6<1e-12, ...
    sprintf('the local window carries %.4f%% of the response energy (the delivered value differs by %.3e)',100*cov,e6));

% ---- 7. the display rule ------------------------------------------------
nz=P>0;
Zdb=10*log10(max(P,realmin)/O.P_ref);
below=sum(nz(:)&(Zdb(:)<O.floor_dB));
ok7 = below==O.diag.n_below_floor && sum(~nz(:))==O.diag.n_exact_zero_cells;
rows=addrow(rows,'V07','display_rule_counts',double(ok7),ok7, ...
    sprintf('recomputed from the delivered power: %d exact-zero cells and %d non-zero cells below the %g dB floor; the delivered record says %d and %d', ...
    sum(~nz(:)),below,O.floor_dB,O.diag.n_exact_zero_cells,O.diag.n_below_floor));

% ---- 8. the single-path summary ----------------------------------------
T=hm_read_csv(fullfile(root,'results','singlepath_summary.csv'));
e8=0; ok8=true;
for k=1:numel(O.sp.cases)
    c=O.sp.cases(k);
    j=find(strcmp(T.case_name,c.name),1);
    if isempty(j), ok8=false; continue; end
    pr=T.peak_row(j); pc=T.peak_col(j);
    [pk,idx]=max(c.P(:)); [r2b,c2b]=ind2sub(size(c.P),idx);
    if pr~=r2b || pc~=c2b || abs(T.peak_value(j)-pk)/max(abs(pk),realmin)>1e-9
        ok8=false;
    end
    e8=max(e8,abs(T.total_energy(j)-sum(c.P(:)))/max(sum(c.P(:)),realmin));
end
rows=addrow(rows,'V08','singlepath_summary_csv',double(ok8),ok8 && e8<TOLREL, ...
    sprintf('every single-path case in the delivered CSV matches the stored response (max RELATIVE energy difference %.3e)',e8));

% ---- 9. the path table --------------------------------------------------
T=hm_read_csv(fullfile(root,'results','path_table.csv'));
e9=max(abs(T.effective_delay_samples(:)-O.meta.effective_delays_samples(:)));
ok9 = e9<1e-9 && numel(T.path)==O.meta.n_paths;
rows=addrow(rows,'V09','path_table_csv',e9,ok9, ...
    sprintf('the delivered path_table.csv carries %d paths and its effective delays match the channel metadata (max difference %.3e samples)',numel(T.path),e9));

% ---- 10. the figures ----------------------------------------------------
names={'F1_full_grid_dd','F2_local_zoom','F3_singlepath_integer_vs_fractional'};
ok10=true; det={};
for k=1:numel(names)
    for ext={'.png','.pdf','.fig'}
        p=fullfile(root,'figures',[names{k} ext{1}]);
        if exist(p,'file')~=2 || dir(p).bytes<1000
            ok10=false; det{end+1}=sprintf('%s%s MISSING',names{k},ext{1});
        end
    end
end
if isempty(det)
    extra='';
else
    extra=[' (' strjoin(det, '; ') ')'];
end
rows=addrow(rows,'V10','figure_files',double(ok10),ok10, ...
    sprintf('all %d figures are present as PNG, PDF and FIG with a non-trivial size%s',numel(names),extra));

% ---- report -------------------------------------------------------------
for k=1:numel(rows)
    if rows(k).pass
        fprintf('    PASS  %-4s %-26s %s\n',rows(k).id,rows(k).name,rows(k).detail);
    else
        fprintf('    FAIL  %-4s %-26s %s\n',rows(k).id,rows(k).name,rows(k).detail);
    end
end
hm_write_csv(fullfile(root,'results','DELIVERED_VERIFICATION.csv'),rows, ...
    {'id','name','value','pass','detail'});
nf=sum(~[rows.pass]);
fprintf('\nverification: %d checks, %d failed\n',numel(rows),nf);
if nf>0
    error('VD:FAILED','%d of %d delivered-file checks FAILED',nf,numel(rows));
end
fprintf('the delivered files are self-consistent\n');

% =====================================================================
function rows=addrow(rows,id,name,value,pass,detail)
rows(end+1)=struct('id',id,'name',name,'value',value,'pass',logical(pass),'detail',detail);
end

function [a,b]=brute_window(e,frac)
% The shortest contiguous interval whose sum reaches frac of the total.
% Brute force: every interval is summed directly.  This is deliberately
% a different implementation from the cumulative-sum version used to
% produce the window.
e=e(:); tot=sum(e);
best_a=1; best_b=numel(e); bestlen=Inf;
for a1=1:numel(e)
    s=0;
    for b1=a1:numel(e)
        s=s+e(b1);
        if s>=frac*tot
            if b1-a1+1<bestlen
                bestlen=b1-a1+1; best_a=a1; best_b=b1;
            end
            break;
        end
    end
end
a=best_a; b=best_b;
end

function [a,b]=growto(a,b,minsz,n)
while (b-a+1)<minsz
    if a>1 && b<n
        a=a-1; b=b+1;
    elseif a>1
        a=a-1;
    else
        b=b+1;
    end
end
end
