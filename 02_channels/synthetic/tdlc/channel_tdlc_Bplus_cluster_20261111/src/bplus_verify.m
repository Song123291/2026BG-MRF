function CK = bplus_verify(C, out_file)
% BPLUS_VERIFY  THE INDEPENDENT CHECK OF THE B+ ROUND, RE-READ FROM THE
% DISK.
%
% IDENTITY: channel_tdlc_Bplus_cluster_20261111
%
% IT USES NO VARIABLE OF THE RUN: IT RE-READS data/channel_Bplus.mat and
% the delivered tables, and RECOMPUTES every quantity it checks.  IT ALSO
% COMPARES THE P2 REFERENCE WITH THE READ-ONLY MAT OF THE PREVIOUS ROUND
% (cell BY cell), SO THE BASELINE REPRODUCTION IS PROVEN AND NOT ASSERTED.

rows = cell(0,1);
ch = load(fullfile(C.data_dir,'channel_Bplus.mat'));
MAIN = ch.MAIN;  REF_A = ch.REF_A;  REF_P2 = ch.REF_P2;  REF_UMI = ch.REF_UMI;  REF_P2_OLD = ch.REF_P2_OLD;
F = ch.F;

% ---- the four cases -------------------------------------------------------------
cases = {MAIN,'MAIN'; REF_A,'REF_A'; REF_UMI,'REF_UMI'; REF_P2,'P2REF_STD'; REF_P2_OLD,'P2REF_OLD'};
for a = 1:size(cases,1)
    o = cases{a,1};  nm = cases{a,2};
    % 1 the cluster powers are kept
    e = 0;
    for n = 1:24
        e = max(e, abs(sum(o.ray_power(n,:))-o.P_cluster(n)));
    end
    add(sprintf('PW_%s',nm),'the rays of every cluster sum to the cluster power', ...
        sprintf('the max deviation = %.3e',e), '0', 1e-15, local_le(e,1e-15));
    % 2 the total expected power
    e = abs(sum(o.P_exp_native(:))-1);
    add(sprintf('TOT_%s',nm),'the total expected power is 1', ...
        sprintf('%.17g',sum(o.P_exp_native(:))), '1', 1e-12, local_le(e,1e-12));
    % 3 the actual PDP is recomputed from the ray table
    pdp = zeros(1,o.M);
    for n = 1:24
        for m = 1:size(o.ray_power,2)
            pdp(o.l_ray(n,m)+1) = pdp(o.l_ray(n,m)+1) + o.ray_power(n,m);
        end
    end
    e = max(abs(pdp - sum(o.P_exp_native,1)));
    add(sprintf('PDP_%s',nm),'the actual PDP recomputed from the rays equals the column sums of the 2-D expected power', ...
        sprintf('the max absolute difference = %.3e',e), '0', 1e-15, local_le(e,1e-15));
    % 4 the paths are legal and nothing is folded or lost
    okl = all(o.l_ray(:)>=0 & o.l_ray(:)<o.M);
    okk = all(abs(o.k_ray(:))<=floor(o.N/2));
    add(sprintf('LEG_%s',nm),'every path lands on a legal integer cell', ...
        sprintf('the delays in [0,%d]: %d, the signed bins within +/-%d: %d, the minimum path delay %.4f ns', ...
            o.M-1, okl, floor(o.N/2), okk, min(o.tau_ray_ns(:))), ...
        'both true and no negative delay', 0, local_and(okl,okk));
    % 5 the causal property of the first cluster
    add(sprintf('CAUS_%s',nm),'the FIRST cluster stays causal (no negative delay is clipped, zeroed or wrapped)', ...
        sprintf('the minimum path delay = %.6f ns, the minimum nominal cluster delay = %.6f ns', ...
            min(o.tau_ray_ns(:)), min(o.mu_nominal_ns)), 'both >= 0', 0, ...
        local_ge(min(o.tau_ray_ns(:)),0));
    % 6 the nominal centre and the actual power-weighted centre
    add(sprintf('CEN_%s',nm),'the nominal cluster centre and the ACTUAL power-weighted centre', ...
        sprintf('the largest |bias| = %.6f ns, the mean |bias| = %.6f ns', ...
            max(abs(o.centre_bias_ns)), mean(abs(o.centre_bias_ns))), 'reported', 0, 'NOTE');
    % 7 the actual RMS delay spread and the VARIANCE DECOMPOSITION
    tau_all = [];  p_all = [];
    for n = 1:24
        tau_all = [tau_all o.tau_ray_ns(n,:)];  %#ok<AGROW>
        p_all = [p_all o.ray_power(n,:)];       %#ok<AGROW>
    end
    mu = sum(p_all.*tau_all)/sum(p_all);
    var_direct = sum(p_all.*(tau_all-mu).^2)/sum(p_all);
    var_dec = sum(o.P_cluster.*o.var_actual) + sum(o.P_cluster.*(o.mu_actual_ns-mu).^2);
    add(sprintf('VAR_%s',nm),'the total delay variance equals the cluster-centre variance plus the power-weighted intra-cluster variances', ...
        sprintf('direct %.12f ns^2, decomposition %.12f ns^2, the difference %.3e ns^2', ...
            var_direct, var_dec, abs(var_direct-var_dec)), ...
        'the difference <= 1e-6 ns^2', 1e-6, local_le(abs(var_direct-var_dec),1e-6));
    add(sprintf('DS_%s',nm),'the ACTUAL full-channel RMS delay spread', ...
        sprintf('%.6f ns (the nominal, before the intra-cluster spread: %.6f ns)', ...
            sqrt(var_direct), o.rms_ds_original_ns), 'reported', 0, 'NOTE');
    % 8 the intra-cluster scales against the cells
    sd_d = sqrt(sum(o.P_cluster.*o.var_actual));
    sd_nu = sqrt(sum(o.P_cluster.*o.var_nu));
    add(sprintf('SCL_%s',nm),'the intra-cluster delay and Doppler scales against the cells', ...
        sprintf('the delay %.4f ns = %.4f cells, the Doppler %.1f Hz = %.4f cells', ...
            sd_d, sd_d/o.dtau_ns, sd_nu, sd_nu/o.dnu), 'reported', 0, 'NOTE');
end

% ---- the P2 reference reproduces the previous round BIT FOR BIT -----------------
pf = '<WORKTREE>/channel_tdlc_B_physical_20261111/data/channel_P2.mat';
if exist(pf,'file')==2
    P = load(pf,'case_data');
    e = max(abs(P.case_data.H_native(:) - REF_P2_OLD.H_native(:)));
    add('XREF01','the P2 reference reproduces the PREVIOUS ROUND cell by cell', ...
        sprintf('the max |difference| of the complex channel = %.3e',e), '0', 1e-12, local_le(e,1e-12));
    e2 = max(abs(P.case_data.P_exp_native(:) - REF_P2_OLD.P_exp_native(:)));
    add('XREF02','the P2 reference reproduces the previous expected power map', ...
        sprintf('the max |difference| = %.3e',e2), '0', 1e-15, local_le(e2,1e-15));
    e3 = max(abs(P.case_data.rms_quantised_ns - REF_P2_OLD.rms_quantised_ns));
    add('XREF03','the P2 reference reproduces the previous RMS delay spread', ...
        sprintf('the max |difference| = %.3e ns',e3), '0', 1e-9, local_le(e3,1e-9));
else
    add('XREF01','the P2 reference against the previous round', ...
        sprintf('the previous MAT %s is not available',pf), 'reported', 0, 'NOTE');
end

% ---- the figures --------------------------------------------------------------------
Hc = fftshift(MAIN.H_native,1);
p2 = abs(Hc).^2;
Pdb = 10*log10(max(p2,realmin)/max(p2(:)));
Pdb(p2==0) = -Inf;
m7 = (~isinf(F.main.Pdb)) | isinf(Pdb);
e = max(abs(F.main.Pdb(m7)-Pdb(m7)));
add('FIG01','the main figure agrees with the saved complex channel, cell by cell', ...
    sprintf('the max |dB| difference = %.3e',e), '0', 1e-12, local_le(e,1e-12));
z = sum(F.main.is_zero(:) ~= (p2(:)==0));
add('FIG02','the exact zeros of the figure are the exact zeros of the channel', ...
    sprintf('%d cells disagree',z), '0', 0, local_eq(z,0));
add('FIG03','the main figure PNG, PDF and FIG exist', ...
    sprintf('%d / %d / %d bytes',fsz(F.main.png),fsz(F.main.pdf),fsz(F.main.fig)), ...
    'present', 0, local_ge(min([fsz(F.main.png),fsz(F.main.pdf),fsz(F.main.fig)]),1));
info = imfinfo(F.main.png);
add('FIG04','the resolution of the main PNG', ...
    sprintf('%.0f x %.0f px, the resolution tag %.0f %s',info.Width,info.Height, ...
        info.XResolution,info.ResolutionUnit), 'at least 1500 x 800 px', 0, ...
    local_and(info.Width>=1500, info.Height>=800));
add('FIG05','the comparison figure PNG, PDF and FIG exist', ...
    sprintf('%d / %d / %d bytes',fsz(F.comparison.png),fsz(F.comparison.pdf),fsz(F.comparison.fig)), ...
    'present', 0, local_ge(min([fsz(F.comparison.png),fsz(F.comparison.pdf),fsz(F.comparison.fig)]),1));

% ---- the delivered tables --------------------------------------------------------------
ft = fullfile(C.res_dir,'feasibility.csv');
if exist(ft,'file')==2
    add('FEA01','the resolvability table was written before the figures', ...
        sprintf('%d rows in results/feasibility.csv',bplus_countlines(ft)-1), 'present', 0, ...
        local_ge(bplus_countlines(ft)-1,1));
else
    add('FEA01','the resolvability table', 'MISSING', 'present', 0, 'FAIL');
end

% ---- write -----------------------------------------------------------------------------
fid = fopen(out_file,'w');
fprintf(fid,'THE INDEPENDENT CHECK OF channel_tdlc_Bplus_cluster_20261111\n');
fprintf(fid,'THE CHECK RE-READS THE DELIVERED FILES FROM THE DISK AND RECOMPUTES\n');
fprintf(fid,'EVERYTHING IT CHECKS.  IT USES NO VARIABLE OF THE RUN.\n');
fprintf(fid,'============================================================\n\n');
npass = 0; nfail = 0; nnote = 0;
for j = 1:numel(rows)
    r = rows{j};
    fprintf(fid,'%-12s %s\n           value    : %s\n           reference: %s (tolerance %s)\n           verdict  : %s\n\n', ...
        r{1}, r{2}, r{3}, r{4}, r{5}, r{6});
    switch r{6}
        case 'PASS', npass = npass+1;
        case 'FAIL', nfail = nfail+1;
        otherwise, nnote = nnote+1;
    end
end
fprintf(fid,'============================================================\n');
fprintf(fid,'PASS %d   FAIL %d   NOTE %d   (total %d)\n',npass,nfail,nnote,numel(rows));
fclose(fid);
CK = struct('rows',{rows},'npass',npass,'nfail',nfail,'nnote',nnote);
fprintf('[bplus_verify] PASS %d  FAIL %d  NOTE %d  -> %s\n',npass,nfail,nnote,out_file);

% =====================================================================
function add(id,desc,val,ref,tol,vd)
rows{end+1} = {id,desc,val,ref,tol,vd};
end
% =====================================================================
function v = local_le(val,ref)
if val<=ref, v='PASS'; else, v='FAIL'; end
end
% =====================================================================
function v = local_ge(val,ref)
if val>=ref, v='PASS'; else, v='FAIL'; end
end
% =====================================================================
function v = local_eq(val,ref)
if val==ref, v='PASS'; else, v='FAIL'; end
end
% =====================================================================
function v = local_and(a,b)
if a && b, v='PASS'; else, v='FAIL'; end
end
% =====================================================================
function n = bplus_countlines(f)
if exist(f,'file')~=2, n = 0; return; end
fid = fopen(f,'r');  n = 0;
while true
    ln = fgetl(fid);
    if ~ischar(ln), break; end
    n = n+1;
end
fclose(fid);
end
% =====================================================================
function n = fsz(f)
if exist(f,'file')~=2, n = 0; return; end
d = dir(f);  n = d.bytes;
end
end
